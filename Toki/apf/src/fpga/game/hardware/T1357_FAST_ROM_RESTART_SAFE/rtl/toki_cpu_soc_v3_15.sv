// Copyright (c) 2026 BAZSET. Independently authored CPU/ROM/RAM/video timing
// integration prototype for original TAD Toki hardware.
// NOT a MiSTer top; no ROM loader/SDRAM arbitration, sound, or picture renderer.
// CPU is independent Jorge Cwik FX68K, GPLv3, vendor/fx68k/. No JT/Jotego code.
module toki_cpu_soc_v3_15 #(
    parameter integer ENABLE_VBLANK_IRQ=0
)(
    input  wire        clk_sys, // Candidate sys+video clock: 60MHz
    input  wire        reset,
    input wire native_vblank_irq,
    input wire pause_request, output wire pause_quiesced,
    input wire [2:0] cheat_weapon, input wire [2:0] start_level,
 input wire [3:0] victory_style,
 input wire artwork_japan,
 input wire title_japan,early_intro,early_player,early_hud,pink_weights,
 input wire [1:0] ice_artwork,
 input wire vertical_blastums,
 input wire invincible,freeze_timer,no_skulls,sneaker_jump,
 input wire [1:0] permanent_powerup,
    input  wire [15:0] rom_data,   // External 16-bit big-endian ROM word
    output wire [18:1] rom_word_address,
    input  wire [15:0] dsw,
    input  wire [15:0] inputs,
    input  wire [15:0] system_inputs,
    input  wire [7:0]  sound_read_data,
    output wire [7:0]  sound_write_data,
    output wire        sound_write_strobe,
    output wire        tile_dma_write_strobe,
    output wire        sprite_dma_write_strobe,
    input  wire [14:0] video_ram_word,
    output wire [15:0] video_ram_data,
    output wire [8:0]  bg_x,bg_y,fg_x,fg_y,
    output wire        bg_opaque_base,
    output wire        flip_screen,
    output wire [8:0]  h_count,v_count,
    output wire        active_video,
    output wire [23:1] cpu_address,
    output wire [15:0] cpu_write_data,
    output wire        cpu_write_commit,
    output wire        cpu_bus_active,
    output wire        cpu_read_cycle,
    output wire        cpu_halted_n,
    output wire [15:0] irq_vblank_events,irq_ack_events,
    output wire        irq1_pending,
    // External 68000 program ROM client, memory WORD addressed.
    output wire        ext_rom_request,
    output wire [19:0] ext_rom_word_addr,
    input wire         ext_rom_accept,
    input wire         ext_rom_response_valid,
    input wire [15:0]  ext_rom_response_data,
    output wire [31:0] ext_rom_starts,ext_rom_completes,
    output wire        ext_rom_dtack_n,
    // Genuine 68000 working-RAM phys port0, from T144.
    output wire [24:1] phy_addr0,
    output wire phy_wrl0,phy_wrh0,
    output wire [15:0] phy_din0,
    output wire phy_req0,
    input wire phy_ack0,
    input wire [15:0] phy_dout0,
    // T144 optional read-only 4owner ROM/tile/OAM/OKI
    // source port3. Test boot leaves this idle.
    input wire phy_mem_request,phy_mem_write,
    input wire [19:0] phy_mem_address,
    input wire [4:0] phy_mem_length,
    output wire phy_mem_accept,
    output wire phy_mem_beat_valid,
    output wire [15:0] phy_mem_beat_data,
    output wire phy_mem_beat_last,
    input wire phy_mem_beat_ready,
    output wire [24:1] phy_addr3,
    output wire [3:0] phy_len3,
    output wire phy_req3,
    input wire phy_ack3,
    input wire phy_burst_valid,phy_burst_owner,
    input wire [15:0] phy_burst_data,
    output wire [31:0] real_ram_started,real_ram_completed,
    output wire [31:0] real_ram_reads,real_ram_writes,
    output wire real_ram_dtack_n
);
    reg [2:0] cpu_phase;
    reg [3:0] pixel_phase;
    reg prev_bus_active;
    reg paused=0;
    // Freeze only before phi1 at the bus-idle boundary, after both memory
    // frontends drain. Keep the CPU phase counter; never reset the CPU.
    wire pause_grant=pause_request && cpu_phase==0 && as_n &&
       !bridge_busy && !real_ram_pending && ext_rom_starts==ext_rom_completes &&
       real_ram_started==real_ram_completed && phy_req0==phy_ack0;
    assign pause_quiesced=paused;
    always @(posedge clk_sys) begin
     if(reset) paused<=0;
     else if(!pause_request) paused<=0;
     else if(pause_grant) paused<=1;
    end
    always @(posedge clk_sys) begin
        if (reset) begin
            cpu_phase<=3'd0;
            pixel_phase<=4'd0;
            prev_bus_active<=1'b0;
        end else begin
            if(!paused && !pause_grant) cpu_phase <= (cpu_phase==3'd5) ? 3'd0 : cpu_phase+3'd1;
            pixel_phase <= (pixel_phase==4'd9) ? 4'd0 : pixel_phase+4'd1;
            prev_bus_active <= cpu_bus_active;
        end
    end
    wire en_phi1 = (cpu_phase==3'd0) && !reset && !paused && !pause_grant;
    wire en_phi2 = (cpu_phase==3'd3) && !reset && !paused && !pause_grant;
    wire ce_pixel = (pixel_phase==4'd0) && !reset;
    wire as_n, rw_n, uds_n, lds_n, cpu_reset_n;
    wire [15:0] cpu_read_data;

    // T072 real FX68K external read-stall experiment.
    // Program ROM from 0x000000 to 0x05FFFF is external and delayed.
    // Local RAM/IO and optional VBlank FC=111 autovector remain
    // on the original immediate bus until a real MiSTer RAM bridge exists.
    wire external_program_read=cpu_bus_active && rw_n &&
        (cpu_fc!=3'b111) &&
        ({cpu_address,1'b0}<=24'h05ffff);
    wire [15:0] ext_cpu_word;
    wire bridge_request,bridge_write,bridge_completed,bridge_busy;
    wire [15:0] bridge_write_data;
    wire [1:0] bridge_byte_enable;
    wire [31:0] stray_rom_replies;
    toki_68k_external_wait_T069 #(.ADDR_W(20)) program_wait(
      .clk_sys(clk_sys),.reset(reset),
      .cpu_as_n(as_n),.cpu_rw_n(rw_n),
      .cpu_uds_n(uds_n),.cpu_lds_n(lds_n),
      .external_memory_select(external_program_read),
      .cpu_address(cpu_address[20:1]),
      .cpu_write_data(cpu_write_data),
      .client_request(bridge_request),
      .client_write(bridge_write),
      .client_address(ext_rom_word_addr),
      .client_write_data(bridge_write_data),
      .client_byte_en(bridge_byte_enable),
      .client_accept(ext_rom_accept),
      .client_response_valid(ext_rom_response_valid),
      .client_response_data(ext_rom_response_data),
      .cpu_dtack_n(ext_rom_dtack_n),.cpu_read_data(ext_cpu_word),
      .cycle_completed(bridge_completed),
      .requests_started(ext_rom_starts),
      .requests_completed(ext_rom_completes),
      .unexpected_responses(stray_rom_replies),
      .pending(bridge_busy)
    );
    assign ext_rom_request=bridge_request;
    wire external_work_ram=
      cpu_bus_active && (cpu_fc!=3'b111) &&
      ({cpu_address,1'b0}>=24'h060000) &&
      ({cpu_address,1'b0}<=24'h06ffff);
    wire [15:0] real_ram_read_word;
    wire real_ram_pending;


    reg [2:0] t935_start_level=0;
    reg [1:0] t968_powerup_active=0;
    reg t968_title_active=0;
    reg t1115_dual_shoe_art=0;
    // Latch options at unmodified routine entry fetch; never clear stage on
    // speculative fetch after the clear loop. All overlay words remain
    // coherent until the next entry, even if an OSD change occurs.
    always @(posedge clk_sys) begin
     if(reset) begin
      t935_start_level<=0;
      t968_powerup_active<=0;
      t1115_dual_shoe_art<=0;
      t968_title_active<=title_japan;
     end else if(external_program_read && cpu_fc[1] && !ext_rom_dtack_n)begin
      case({cpu_address,1'b0})
       (artwork_japan?24'h000b7c:24'h000b18):t935_start_level<=start_level;
       (artwork_japan?24'h0014d4:24'h001464):t968_powerup_active<=permanent_powerup;
       (artwork_japan?24'h01846c:24'h0183fc):t1115_dual_shoe_art<=sneaker_jump && t968_powerup_active==2'd1;
       24'h025246:t968_title_active<=title_japan;
       default:;
      endcase
     end
    end
    reg [15:0] t935_level_word;
    always @* begin
     case(t935_start_level)
      1:t935_level_word=16'h010a;2:t935_level_word=16'h0212;
      3:t935_level_word=16'h0323;4:t935_level_word=16'h042f;
      5:t935_level_word=16'h053c;default:t935_level_word=16'h0000;
     endcase
    end

    wire unused_phy_busy;
    wire [31:0] unused_read_accepts,unused_read_completed,
      unused_subbursts,unused_phy_invalid,unused_phy_alias_errors;
    // This is the SAME T144 coherent frontend which passed
    // T145 native Quartus and T146 real original ROM RAM tests.
    // Under CPU IRQ ACK FC=111, T144 sees ASn high and must
    // never consume a spurious ordinary RAM request.
    toki_world_coherent_sdram_front_T144 physical_ram_front(
      .clk_sys(clk_sys),.reset(reset),
      .cpu_as_n(irq_ack_cycle?1'b1:as_n),
      .cpu_rw_n(rw_n),.cpu_uds_n(uds_n),.cpu_lds_n(lds_n),
      .cpu_68k_address(cpu_address),
      .cpu_68k_write_data(cpu_write_data),
      .cpu_dtack_n(real_ram_dtack_n),
      .cpu_68k_read_data(real_ram_read_word),
      .cpu_sdram_wait_pending(real_ram_pending),
      .phy_addr0(phy_addr0),.phy_wrl0(phy_wrl0),
      .phy_wrh0(phy_wrh0),.phy_din0(phy_din0),
      .phy_req0(phy_req0),.phy_ack0(phy_ack0),
      .phy_dout0(phy_dout0),
      .memory_request(phy_mem_request),
      .memory_write(phy_mem_write),
      .memory_address(phy_mem_address),
      .memory_length(phy_mem_length),
      .memory_accept(phy_mem_accept),
      .memory_beat_valid(phy_mem_beat_valid),
      .memory_beat_data(phy_mem_beat_data),
      .memory_beat_last(phy_mem_beat_last),
      .memory_beat_ready(phy_mem_beat_ready),
      .phy_addr3(phy_addr3),.phy_len3(phy_len3),
      .phy_req3(phy_req3),.phy_ack3(phy_ack3),
      .phy_burst_valid(phy_burst_valid),
      .phy_burst_owner(phy_burst_owner),
      .phy_burst_data(phy_burst_data),
      .phy_read_port_busy(unused_phy_busy),
      .cpu_bus_cycles_started(real_ram_started),
      .cpu_bus_cycles_completed(real_ram_completed),
      .cpu_donor_reads_completed(real_ram_reads),
      .cpu_donor_writes_completed(real_ram_writes),
      .read_commands_accepted(unused_read_accepts),
      .read_commands_completed(unused_read_completed),
      .physical_read_subbursts(unused_subbursts),
      .invalid_physical_read_offers(unused_phy_invalid),
      .invalid_source_regions(unused_phy_alias_errors)
    );
    // World set1 original ROM reads the weapon at 0x060AA1 (low byte).
    // Off is exact original data. No RAM write, no change to DTACK or ROM.
    wire weapon_override=cheat_weapon>=3'd1 && cheat_weapon<=3'd6 &&
      external_work_ram && rw_n && !lds_n &&
      {cpu_address,1'b0}==(artwork_japan?24'h060aa8:24'h060aa0);
    wire [7:0] weapon_value={5'd0,cheat_weapon-3'd1};
    wire [15:0] cheat_ram_word=weapon_override ?
      {real_ram_read_word[15:8],weapon_value}:real_ram_read_word;
    
// Original World program ROM read overlay, verified against authentic table.
// Never modify SDRAM/ROM data or address/DTACK. 0 and reserved values pass through.
// Mode 1 = six unused victory pairs, original stage selection retained.
// Modes 2..8 = original or one of six alternate pairs for every stage.
wire [23:0] arcade_addr={cpu_address,1'b0};
// Exact original per-region victory table, only 12 aligned words.
// Offset arithmetic is limited to the low byte; upper range decode excludes other pages.
wire [23:0] victory_base=artwork_japan?24'h0029ee:24'h00297e;
wire victory_addr=arcade_addr>=victory_base && arcade_addr<=(artwork_japan?24'h002a04:24'h002994);
wire [3:0] victory_offset=(arcade_addr[4:1] - victory_base[4:1]);
wire [15:0] victory_pair_base=
 victory_style==4'd1 ? (victory_offset<=6?16'h0807+victory_offset:16'h0827+victory_offset-16'd7) :
 victory_style==4'd2 ? 16'h0805+victory_offset[0] :
 victory_style==4'd3 ? 16'h0807+victory_offset[0] :
 victory_style==4'd4 ? 16'h0809+victory_offset[0] :
 victory_style==4'd5 ? 16'h080b+victory_offset[0] :
 victory_style==4'd6 ? (victory_offset[0]?16'h0827:16'h080d) :
 victory_style==4'd7 ? 16'h0828+victory_offset[0] :
 16'h082a+victory_offset[0];
wire [7:0] arcade_debug_bits={4'b0,no_skulls,invincible,freeze_timer,1'b0};
// Independent arcade-only regional title and intro options (V3-792).
// Original read addresses, timing, CPU program and caches remain unchanged.
reg [15:0] regional_program_word;
always @* begin
 regional_program_word=ext_cpu_word;
 if(vertical_blastums)begin
  case(arcade_addr)
   (artwork_japan?24'h024662:24'h0245d0):regional_program_word=16'h1700;
   (artwork_japan?24'h024698:24'h024606):regional_program_word=16'h1701;
   (artwork_japan?24'h0249bc:24'h02492a):regional_program_word=16'h1700;
   (artwork_japan?24'h0249ce:24'h02493c):regional_program_word=16'h1700;
   (artwork_japan?24'h0249f8:24'h024966):regional_program_word=16'h1700;
   default:;
  endcase
 end

 case(ice_artwork)
  2'd1:case(arcade_addr)
   24'h05a088:regional_program_word=16'h09bc;
   24'h05a08c:regional_program_word=16'h09be;
   default:;
  endcase
  2'd2:case(arcade_addr)
   24'h05a088:regional_program_word=16'h09c2;
   24'h05a08c:regional_program_word=16'h09c4;
   default:;
  endcase
  default:;
 endcase

 if(pink_weights)begin
  case(arcade_addr)
   24'h0599d8:regional_program_word=16'ha000;
   24'h0599de:regional_program_word=16'h0893;
   24'h0599e2:regional_program_word=16'h0894;
   24'h0599e6:regional_program_word=16'h0895;
   24'h0599ea:regional_program_word=16'h0896;
   24'h0599f2:regional_program_word=16'ha000;
   24'h0599f8:regional_program_word=16'h0897;
   24'h0599fc:regional_program_word=16'h0898;
   24'h059a00:regional_program_word=16'h0899;
   24'h059a04:regional_program_word=16'h089a;
   default:;
  endcase
 end

 if(early_hud)begin
  if(artwork_japan)begin
   case(arcade_addr)
    24'h001000:regional_program_word=16'h1380;
    24'h001002:regional_program_word=16'h1383;
    24'h001004:regional_program_word=16'h1386;
    24'h001006:regional_program_word=16'h1381;
    24'h001008:regional_program_word=16'h1384;
    24'h00100a:regional_program_word=16'h1387;
    24'h00100c:regional_program_word=16'h1382;
    24'h00100e:regional_program_word=16'h1385;
    24'h001010:regional_program_word=16'h1388;
    default:;
   endcase
  end else begin
  case(arcade_addr)
   24'h000f90:regional_program_word=16'h1380;
   24'h000f92:regional_program_word=16'h1383;
   24'h000f94:regional_program_word=16'h1386;
   24'h000f96:regional_program_word=16'h1381;
   24'h000f98:regional_program_word=16'h1384;
   24'h000f9a:regional_program_word=16'h1387;
   24'h000f9c:regional_program_word=16'h1382;
   24'h000f9e:regional_program_word=16'h1385;
   24'h000fa0:regional_program_word=16'h1388;
   default:;
  endcase
  end
 end

 if(t968_title_active)begin
  case(arcade_addr)
   24'h02546e:regional_program_word=16'h6000;
   24'h025d14:regional_program_word=16'h0232;
   24'h025d16:regional_program_word=16'h0243;
   24'h025d18:regional_program_word=16'h0254;
   24'h025d1a:regional_program_word=16'h0265;
   default:;
  endcase
 end
 if(early_intro)begin
  case(arcade_addr)
   24'h026be4:regional_program_word=16'h09de;
   24'h026bea:regional_program_word=16'h09df;
   24'h026bf0:regional_program_word=16'h09e0;
   24'h026c0a:regional_program_word=16'h09ea;
   24'h026c10:regional_program_word=16'h09eb;
   24'h026c16:regional_program_word=16'h09ec;
   default:;
  endcase
 end
 if(early_player)begin
  // Exact aligned groups from original early-player patch table; no new ROM addresses.
  casez(arcade_addr)
   24'b0000010010101001010???10:regional_program_word={13'h1b,arcade_addr[4:2]};
   24'b0000010010100111000???10:regional_program_word=16'h007e+{13'd0,arcade_addr[4:2]};
   24'b00000100101001001100??00:regional_program_word={14'h9,arcade_addr[3:2]};
   24'b00000100101001100010??10:regional_program_word={14'h16,arcade_addr[3:2]};
   24'b00000100101001101011??10:regional_program_word={14'h1c,arcade_addr[3:2]};
   24'b00000100101001110110??10:regional_program_word={14'h24,arcade_addr[3:2]};
   24'b00000100101001111011??10:regional_program_word={14'h58,arcade_addr[3:2]};
   24'b00000100101001111100??10:regional_program_word={14'h59,arcade_addr[3:2]};
   24'b00000100101010000000??10:regional_program_word={14'h28,arcade_addr[3:2]};
   24'b00000100101011100111??00:regional_program_word={14'h74,arcade_addr[3:2]};
   24'b00000100101011110000??00:regional_program_word={14'h7a,arcade_addr[3:2]};
   24'b00000100101011111001??00:regional_program_word={14'h80,arcade_addr[3:2]};
   24'b00000100101100000010??00:regional_program_word={14'h86,arcade_addr[3:2]};
   24'b00000100101100110010??00:regional_program_word={14'ha7,arcade_addr[3:2]};
   24'b00000101001000000101??10:regional_program_word={14'h59,arcade_addr[3:2]};
   24'b00000101001000000110??10:regional_program_word={14'h58,arcade_addr[3:2]};
   24'b00000101001010111100??00:regional_program_word={14'ha7,arcade_addr[3:2]};
   24'b00000100101001000110??00:regional_program_word=16'h0015+{14'd0,arcade_addr[3:2]};
   24'b00000100101001001000??00:regional_program_word=16'h001a+{14'd0,arcade_addr[3:2]};
   24'b00000100101001001010??00:regional_program_word=16'h001f+{14'd0,arcade_addr[3:2]};
   24'b00000100101001011101??10:regional_program_word=16'h004a+{14'd0,arcade_addr[3:2]};
   24'b00000100101001011111??10:regional_program_word=16'h004f+{14'd0,arcade_addr[3:2]};
   24'b00000100101001100100??10:regional_program_word=16'h005d+{14'd0,arcade_addr[3:2]};
   24'b00000100101001100111??10:regional_program_word=16'h0066+{14'd0,arcade_addr[3:2]};
   24'b00000100101001101001??10:regional_program_word=16'h006b+{14'd0,arcade_addr[3:2]};
   24'b00000100101001101110??10:regional_program_word=16'h0079+{14'd0,arcade_addr[3:2]};
   24'b00000100101001110011??10:regional_program_word=16'h0087+{14'd0,arcade_addr[3:2]};
   24'b00000100101001111110??10:regional_program_word=16'h009b+{14'd0,arcade_addr[3:2]};
   24'b00000100101010000011??10:regional_program_word=16'h00a9+{14'd0,arcade_addr[3:2]};
   24'b00000100101010010111??00:regional_program_word=16'h00e1+{14'd0,arcade_addr[3:2]};
   24'b00000100101010011001??10:regional_program_word=16'h00e7+{14'd0,arcade_addr[3:2]};
   24'b00000100101010100010??10:regional_program_word=16'h0101+{14'd0,arcade_addr[3:2]};
   24'b00000100101011101001??00:regional_program_word=16'h01d5+{14'd0,arcade_addr[3:2]};
   24'b00000100101011101110??00:regional_program_word=16'h01e3+{14'd0,arcade_addr[3:2]};
   24'b00000100101011110010??00:regional_program_word=16'h01ed+{14'd0,arcade_addr[3:2]};
   24'b00000100101011111011??00:regional_program_word=16'h0205+{14'd0,arcade_addr[3:2]};
   24'b00000100101100000000??00:regional_program_word=16'h0213+{14'd0,arcade_addr[3:2]};
   24'b00000100101100000101??00:regional_program_word=16'h0221+{14'd0,arcade_addr[3:2]};
   24'b00000100101100110101??00:regional_program_word=16'h02a5+{14'd0,arcade_addr[3:2]};
   24'b00000101000111111010??10:regional_program_word=16'h0082+{14'd0,arcade_addr[3:2]};
   24'b00000101000111111011??10:regional_program_word=16'h007e+{14'd0,arcade_addr[3:2]};
   24'b00000101001000001010??10:regional_program_word=16'h00a3+{14'd0,arcade_addr[3:2]};
   24'b00000101001010000011??00:regional_program_word=16'h01fd+{14'd0,arcade_addr[3:2]};
   24'b000001001010010000111?00:regional_program_word={15'h7,arcade_addr[2:2]};
   24'b000001001010010001000?00:regional_program_word={15'h8,arcade_addr[2:2]};
   24'b000001001010010011010?00:regional_program_word={15'h14,arcade_addr[2:2]};
   24'b000001001010010111001?10:regional_program_word={15'h24,arcade_addr[2:2]};
   24'b000001001010011000011?10:regional_program_word={15'h2b,arcade_addr[2:2]};
   24'b000001001010011001101?10:regional_program_word={15'h32,arcade_addr[2:2]};
   24'b000001001010011011000?10:regional_program_word={15'h3a,arcade_addr[2:2]};
   24'b000001001010011101011?10:regional_program_word={15'h47,arcade_addr[2:2]};
   24'b000001001010011101110?10:regional_program_word={15'h4a,arcade_addr[2:2]};
   24'b000001001010100000010?10:regional_program_word={15'h52,arcade_addr[2:2]};
   24'b000001001010100110111?00:regional_program_word={15'h77,arcade_addr[2:2]};
   24'b000001001010100111000?00:regional_program_word={15'h78,arcade_addr[2:2]};
   24'b000001001010100111011?10:regional_program_word={15'h7a,arcade_addr[2:2]};
   24'b000001001010100111100?10:regional_program_word={15'h7b,arcade_addr[2:2]};
   24'b000001001010111010111?00:regional_program_word={15'hee,arcade_addr[2:2]};
   24'b000001001010111011000?00:regional_program_word={15'hef,arcade_addr[2:2]};
   24'b000001001010111101001?00:regional_program_word={15'hfa,arcade_addr[2:2]};
   24'b000001001010111101010?00:regional_program_word={15'hfb,arcade_addr[2:2]};
   24'b000001001010111110001?00:regional_program_word={15'hff,arcade_addr[2:2]};
   24'b000001001010111111011?00:regional_program_word={15'h106,arcade_addr[2:2]};
   24'b000001001010111111100?00:regional_program_word={15'h107,arcade_addr[2:2]};
   24'b000001001011000000110?00:regional_program_word={15'h10e,arcade_addr[2:2]};
   24'b000001001011001100011?00:regional_program_word={15'h14d,arcade_addr[2:2]};
   24'b000001001011001100110?00:regional_program_word={15'h150,arcade_addr[2:2]};
   24'b000001010001110010111?00:regional_program_word={15'h6,arcade_addr[2:2]};
   24'b000001010001110011000?00:regional_program_word={15'h4,arcade_addr[2:2]};
   24'b000001010001110011100?00:regional_program_word={15'h7,arcade_addr[2:2]};
   24'b000001010001110011111?00:regional_program_word={15'hb,arcade_addr[2:2]};
   24'b000001010001110100001?00:regional_program_word={15'ha,arcade_addr[2:2]};
   24'b000001010001110101000?00:regional_program_word={15'h11,arcade_addr[2:2]};
   24'b000001010001111001110?10:regional_program_word={15'h25,arcade_addr[2:2]};
   24'b000001010001111010010?10:regional_program_word={15'h2a,arcade_addr[2:2]};
   24'b000001010001111010111?10:regional_program_word={15'h2d,arcade_addr[2:2]};
   24'b000001010001111011000?10:regional_program_word={15'h2c,arcade_addr[2:2]};
   24'b000001010001111011001?10:regional_program_word={15'h2b,arcade_addr[2:2]};
   24'b000001010001111011110?10:regional_program_word={15'h2e,arcade_addr[2:2]};
   24'b000001010001111100010?10:regional_program_word={15'h33,arcade_addr[2:2]};
   24'b000001010001111100110?10:regional_program_word={15'h37,arcade_addr[2:2]};
   24'b000001010001111100111?10:regional_program_word={15'h35,arcade_addr[2:2]};
   24'b000001010001111111111?10:regional_program_word={15'h49,arcade_addr[2:2]};
   24'b000001010010000000000?10:regional_program_word={15'h4a,arcade_addr[2:2]};
   24'b000001010010000000001?10:regional_program_word={15'h47,arcade_addr[2:2]};
   24'b000001010010000000010?10:regional_program_word={15'h48,arcade_addr[2:2]};
   24'b000001010010000010000?10:regional_program_word={15'h4f,arcade_addr[2:2]};
   24'b000001010010000010001?10:regional_program_word={15'h4d,arcade_addr[2:2]};
   24'b000001010010000010110?10:regional_program_word={15'h50,arcade_addr[2:2]};
   24'b000001010010011100110?00:regional_program_word={15'hec,arcade_addr[2:2]};
   24'b000001010010011101000?00:regional_program_word={15'heb,arcade_addr[2:2]};
   24'b000001010010011101111?00:regional_program_word={15'hf2,arcade_addr[2:2]};
   24'b000001010010011110001?00:regional_program_word={15'hf1,arcade_addr[2:2]};
   24'b000001010010011111000?00:regional_program_word={15'hf8,arcade_addr[2:2]};
   24'b000001010010011111010?00:regional_program_word={15'hf7,arcade_addr[2:2]};
   24'b000001010010011111110?00:regional_program_word={15'hfa,arcade_addr[2:2]};
   24'b000001010010100000101?00:regional_program_word={15'h101,arcade_addr[2:2]};
   24'b000001010010100001011?00:regional_program_word={15'h102,arcade_addr[2:2]};
   24'b000001010010100001100?00:regional_program_word={15'h103,arcade_addr[2:2]};
   24'b000001010010100010101?00:regional_program_word={15'h109,arcade_addr[2:2]};
   24'b000001010010100011000?00:regional_program_word={15'h10e,arcade_addr[2:2]};
   24'b000001010010100011101?00:regional_program_word={15'h111,arcade_addr[2:2]};
   24'b000001010010100011111?00:regional_program_word={15'h110,arcade_addr[2:2]};
   24'b000001010010101110111?00:regional_program_word={15'h150,arcade_addr[2:2]};
   24'b000001010010101111010?00:regional_program_word={15'h14d,arcade_addr[2:2]};
   24'b0000010010100100010?1000:regional_program_word={15'h9,arcade_addr[4:4]};
   24'b0000010010101110101?0100:regional_program_word={15'hed,arcade_addr[4:4]};
   24'b0000010010101110110?1000:regional_program_word={15'hf0,arcade_addr[4:4]};
   24'b0000010010101111110?0100:regional_program_word={15'h105,arcade_addr[4:4]};
   24'b0000010010101111111?1000:regional_program_word={15'h108,arcade_addr[4:4]};
   24'b000001001010010000011?00:regional_program_word=16'h0009+{15'd0,arcade_addr[2:2]};
   24'b000001001010010000100?00:regional_program_word=16'h000b+{15'd0,arcade_addr[2:2]};
   24'b000001001010010011101?00:regional_program_word=16'h002b+{15'd0,arcade_addr[2:2]};
   24'b000001001010010110101?10:regional_program_word=16'h0043+{15'd0,arcade_addr[2:2]};
   24'b000001001010010110110?10:regional_program_word=16'h0045+{15'd0,arcade_addr[2:2]};
   24'b000001001010011000000?10:regional_program_word=16'h0053+{15'd0,arcade_addr[2:2]};
   24'b000001001010011001010?10:regional_program_word=16'h0061+{15'd0,arcade_addr[2:2]};
   24'b000001001010011011011?10:regional_program_word=16'h0077+{15'd0,arcade_addr[2:2]};
   24'b000001001010011101000?10:regional_program_word=16'h008b+{15'd0,arcade_addr[2:2]};
   24'b000001001010011110001?10:regional_program_word=16'h0097+{15'd0,arcade_addr[2:2]};
   24'b000001001010011110011?10:regional_program_word=16'h015d+{15'd0,arcade_addr[2:2]};
   24'b000001001010100000101?10:regional_program_word=16'h00a7+{15'd0,arcade_addr[2:2]};
   24'b000001001010100110000?00:regional_program_word=16'h00e5+{15'd0,arcade_addr[2:2]};
   24'b000001001010100110100?10:regional_program_word=16'h00eb+{15'd0,arcade_addr[2:2]};
   24'b000001001010100111111?00:regional_program_word=16'h00f9+{15'd0,arcade_addr[2:2]};
   24'b000001001010101000000?00:regional_program_word=16'h00fb+{15'd0,arcade_addr[2:2]};
   24'b000001001010101000011?10:regional_program_word=16'h00ff+{15'd0,arcade_addr[2:2]};
   24'b000001001010111100110?00:regional_program_word=16'h01f1+{15'd0,arcade_addr[2:2]};
   24'b000001001010111101101?00:regional_program_word=16'h01f9+{15'd0,arcade_addr[2:2]};
   24'b000001001010111101110?00:regional_program_word=16'h01fb+{15'd0,arcade_addr[2:2]};
   24'b000001001011000001001?00:regional_program_word=16'h021f+{15'd0,arcade_addr[2:2]};
   24'b000001001011001101001?00:regional_program_word=16'h02a3+{15'd0,arcade_addr[2:2]};
   24'b000001010001110011011?00:regional_program_word=16'h0011+{15'd0,arcade_addr[2:2]};
   24'b000001010001110100100?00:regional_program_word=16'h001d+{15'd0,arcade_addr[2:2]};
   24'b000001010001110100101?00:regional_program_word=16'h0019+{15'd0,arcade_addr[2:2]};
   24'b000001010001110101001?00:regional_program_word=16'h001f+{15'd0,arcade_addr[2:2]};
   24'b000001010001110101100?00:regional_program_word=16'h0027+{15'd0,arcade_addr[2:2]};
   24'b000001010001110101110?00:regional_program_word=16'h0025+{15'd0,arcade_addr[2:2]};
   24'b000001010001111001101?10:regional_program_word=16'h004d+{15'd0,arcade_addr[2:2]};
   24'b000001010001111010011?10:regional_program_word=16'h0051+{15'd0,arcade_addr[2:2]};
   24'b000001010001111011101?10:regional_program_word=16'h005f+{15'd0,arcade_addr[2:2]};
   24'b000001010001111100011?10:regional_program_word=16'h0063+{15'd0,arcade_addr[2:2]};
   24'b000001010001111101010?10:regional_program_word=16'h0073+{15'd0,arcade_addr[2:2]};
   24'b000001010001111101100?10:regional_program_word=16'h0071+{15'd0,arcade_addr[2:2]};
   24'b000001010001111101111?10:regional_program_word=16'h007b+{15'd0,arcade_addr[2:2]};
   24'b000001010001111110001?10:regional_program_word=16'h0077+{15'd0,arcade_addr[2:2]};
   24'b000001010001111111010?10:regional_program_word=16'h008b+{15'd0,arcade_addr[2:2]};
   24'b000001010001111111100?10:regional_program_word=16'h0087+{15'd0,arcade_addr[2:2]};
   24'b000001010010000000101?10:regional_program_word=16'h015d+{15'd0,arcade_addr[2:2]};
   24'b000001010010000000111?10:regional_program_word=16'h0097+{15'd0,arcade_addr[2:2]};
   24'b000001010010000011001?10:regional_program_word=16'h00ab+{15'd0,arcade_addr[2:2]};
   24'b000001010010000011011?10:regional_program_word=16'h00a9+{15'd0,arcade_addr[2:2]};
   24'b000001010010011100010?00:regional_program_word=16'h01d3+{15'd0,arcade_addr[2:2]};
   24'b000001010010011100011?00:regional_program_word=16'h01cf+{15'd0,arcade_addr[2:2]};
   24'b000001010010011101011?00:regional_program_word=16'h01df+{15'd0,arcade_addr[2:2]};
   24'b000001010010011101100?00:regional_program_word=16'h01db+{15'd0,arcade_addr[2:2]};
   24'b000001010010011110100?00:regional_program_word=16'h01eb+{15'd0,arcade_addr[2:2]};
   24'b000001010010011110101?00:regional_program_word=16'h01e7+{15'd0,arcade_addr[2:2]};
   24'b000001010010100000010?00:regional_program_word=16'h01f9+{15'd0,arcade_addr[2:2]};
   24'b000001010010100001010?00:regional_program_word=16'h0209+{15'd0,arcade_addr[2:2]};
   24'b000001010010100001111?00:regional_program_word=16'h020f+{15'd0,arcade_addr[2:2]};
   24'b000001010010100010000?00:regional_program_word=16'h020b+{15'd0,arcade_addr[2:2]};
   24'b000001010010100010011?00:regional_program_word=16'h0215+{15'd0,arcade_addr[2:2]};
   24'b000001010010100011010?00:regional_program_word=16'h0219+{15'd0,arcade_addr[2:2]};
   24'b000001010010101111110?00:regional_program_word=16'h02a5+{15'd0,arcade_addr[2:2]};
   24'h04a414:regional_program_word=16'h0008;
   24'h04a428:regional_program_word=16'h000d;
   24'h04a45c:regional_program_word=16'h0014;
   24'h04a47c:regional_program_word=16'h0019;
   24'h04a490:regional_program_word=16'h001e;
   24'h04a4b0:regional_program_word=16'h0023;
   24'h04a4e4:regional_program_word=16'h002a;
   24'h04a4f0:regional_program_word=16'h002d;
   24'h04a5a6:regional_program_word=16'h0042;
   24'h04a5ba:regional_program_word=16'h0047;
   24'h04a5e2:regional_program_word=16'h004e;
   24'h04a60a:regional_program_word=16'h0055;
   24'h04a63e:regional_program_word=16'h005c;
   24'h04a666:regional_program_word=16'h0063;
   24'h04a68e:regional_program_word=16'h006a;
   24'h04a6a2:regional_program_word=16'h006f;
   24'h04a6d6:regional_program_word=16'h0076;
   24'h04a6f2:regional_program_word=16'h007d;
   24'h04a72e:regional_program_word=16'h0086;
   24'h04a74a:regional_program_word=16'h008d;
   24'h04a786:regional_program_word=16'h0096;
   24'h04a792:regional_program_word=16'h0099;
   24'h04a796:regional_program_word=16'h015c;
   24'h04a7a2:regional_program_word=16'h015f;
   24'h04a7de:regional_program_word=16'h009a;
   24'h04a7f2:regional_program_word=16'h009f;
   24'h04a81a:regional_program_word=16'h00a6;
   24'h04a842:regional_program_word=16'h00ad;
   24'h04a962:regional_program_word=16'h00e0;
   24'h04a9b4:regional_program_word=16'h00ed;
   24'h04a9c8:regional_program_word=16'h00f2;
   24'h04a9d6:regional_program_word=16'h00f3;
   24'h04a9ea:regional_program_word=16'h00f8;
   24'h04aa08:regional_program_word=16'h00fd;
   24'h04aa16:regional_program_word=16'h00fe;
   24'h04aa32:regional_program_word=16'h0105;
   24'h04ae6c:regional_program_word=16'h01cf;
   24'h04ae80:regional_program_word=16'h01d4;
   24'h04aea0:regional_program_word=16'h01d9;
   24'h04aedc:regional_program_word=16'h01e2;
   24'h04aefc:regional_program_word=16'h01e7;
   24'h04af10:regional_program_word=16'h01ec;
   24'h04af44:regional_program_word=16'h01f3;
   24'h04af64:regional_program_word=16'h01f8;
   24'h04af84:regional_program_word=16'h01fd;
   24'h04afac:regional_program_word=16'h0204;
   24'h04afc0:regional_program_word=16'h0209;
   24'h04affc:regional_program_word=16'h0212;
   24'h04b010:regional_program_word=16'h0217;
   24'h04b038:regional_program_word=16'h021e;
   24'h04b344:regional_program_word=16'h02a2;
   24'h04b360:regional_program_word=16'h02a9;
   24'h051cb4:regional_program_word=16'h000b;
   24'h051cc8:regional_program_word=16'h000a;
   24'h051ce8:regional_program_word=16'h0010;
   24'h051d00:regional_program_word=16'h0018;
   24'h051d04:regional_program_word=16'h0013;
   24'h051d1c:regional_program_word=16'h001c;
   24'h051d30:regional_program_word=16'h001b;
   24'h051d50:regional_program_word=16'h0021;
   24'h051d68:regional_program_word=16'h0029;
   24'h051d6c:regional_program_word=16'h0024;
   24'h051d84:regional_program_word=16'h002c;
   24'h051d88:regional_program_word=16'h002d;
   24'h051d8c:regional_program_word=16'h002a;
   24'h051d90:regional_program_word=16'h002b;
   24'h051e46:regional_program_word=16'h0046;
   24'h051e4a:regional_program_word=16'h0047;
   24'h051e4e:regional_program_word=16'h0044;
   24'h051e52:regional_program_word=16'h0045;
   24'h051e56:regional_program_word=16'h0042;
   24'h051e5a:regional_program_word=16'h0043;
   24'h051e7a:regional_program_word=16'h004c;
   24'h051e7e:regional_program_word=16'h0048;
   24'h051e82:regional_program_word=16'h0049;
   24'h051ea2:regional_program_word=16'h0053;
   24'h051ea6:regional_program_word=16'h004f;
   24'h051eaa:regional_program_word=16'h0050;
   24'h051ede:regional_program_word=16'h0061;
   24'h051ee2:regional_program_word=16'h0062;
   24'h051ee6:regional_program_word=16'h005e;
   24'h051f06:regional_program_word=16'h0068;
   24'h051f0a:regional_program_word=16'h0069;
   24'h051f0e:regional_program_word=16'h0065;
   24'h051f2e:regional_program_word=16'h006d;
   24'h051f42:regional_program_word=16'h006c;
   24'h051f5a:regional_program_word=16'h0075;
   24'h051f5e:regional_program_word=16'h0070;
   24'h051f76:regional_program_word=16'h007a;
   24'h051f82:regional_program_word=16'h007d;
   24'h051f86:regional_program_word=16'h0076;
   24'h051f92:regional_program_word=16'h0079;
   24'h051fce:regional_program_word=16'h008a;
   24'h051fda:regional_program_word=16'h008d;
   24'h051fde:regional_program_word=16'h0086;
   24'h051fea:regional_program_word=16'h0089;
   24'h052026:regional_program_word=16'h015c;
   24'h052032:regional_program_word=16'h015f;
   24'h052036:regional_program_word=16'h0096;
   24'h052042:regional_program_word=16'h0099;
   24'h05207e:regional_program_word=16'h009d;
   24'h052092:regional_program_word=16'h009c;
   24'h0520ba:regional_program_word=16'h00a2;
   24'h0520d2:regional_program_word=16'h00ad;
   24'h0520d6:regional_program_word=16'h00a8;
   24'h0520e2:regional_program_word=16'h00a7;
   24'h05270c:regional_program_word=16'h01d2;
   24'h052720:regional_program_word=16'h01d1;
   24'h052738:regional_program_word=16'h01da;
   24'h05273c:regional_program_word=16'h01d5;
   24'h052754:regional_program_word=16'h01de;
   24'h052768:regional_program_word=16'h01dd;
   24'h052780:regional_program_word=16'h01e6;
   24'h052784:regional_program_word=16'h01e1;
   24'h05279c:regional_program_word=16'h01ea;
   24'h0527b0:regional_program_word=16'h01e9;
   24'h0527c8:regional_program_word=16'h01f2;
   24'h0527cc:regional_program_word=16'h01ed;
   24'h0527e4:regional_program_word=16'h01f6;
   24'h0527e8:regional_program_word=16'h01f7;
   24'h0527ec:regional_program_word=16'h01f3;
   24'h052804:regional_program_word=16'h01fb;
   24'h052808:regional_program_word=16'h01fc;
   24'h05280c:regional_program_word=16'h01f8;
   24'h052824:regional_program_word=16'h0201;
   24'h05284c:regional_program_word=16'h0208;
   24'h052874:regional_program_word=16'h020e;
   24'h052888:regional_program_word=16'h020d;
   24'h0528a0:regional_program_word=16'h0217;
   24'h0528a4:regional_program_word=16'h0211;
   24'h0528b0:regional_program_word=16'h0214;
   24'h0528c8:regional_program_word=16'h021e;
   24'h0528cc:regional_program_word=16'h0218;
   24'h0528d8:regional_program_word=16'h021b;
   24'h0528f0:regional_program_word=16'h0224;
   24'h0528f4:regional_program_word=16'h021f;
   24'h052be4:regional_program_word=16'h02a8;
   24'h052be8:regional_program_word=16'h02a9;
   24'h052bec:regional_program_word=16'h02a4;
   24'h052bf8:regional_program_word=16'h02a7;
   24'h052bfc:regional_program_word=16'h02a2;
   24'h052c00:regional_program_word=16'h02a3;
   default:;
  endcase
 end
end
wire [15:0] base_arcade_program_word=
 sneaker_jump && arcade_addr==(artwork_japan?24'h002b32:24'h002ac2) ? 16'h6002 :
 victory_addr && victory_style>=1 && victory_style<=8 ? victory_pair_base :
 arcade_addr==24'h000488 ? {ext_cpu_word[15:8],ext_cpu_word[7:0]|arcade_debug_bits} :
 regional_program_word;
reg [15:0] arcade_program_word;
always @* begin
 arcade_program_word=base_arcade_program_word;
 if(t968_powerup_active==1 || t968_powerup_active==2)begin
  case(arcade_addr)
   (artwork_japan?24'h0014d6:24'h001466):arcade_program_word=16'h0005;
   (artwork_japan?24'h0014d8:24'h001468):arcade_program_word=16'hd000;
   24'h05d000:arcade_program_word=16'h40e7;
   24'h05d002:arcade_program_word=16'h48e7;
   24'h05d004:arcade_program_word=16'h000c;
   24'h05d006:arcade_program_word=16'h4a79;
   24'h05d008:arcade_program_word=16'h0006;
   24'h05d00a:arcade_program_word=(artwork_japan?16'h0868:16'h0860);
   24'h05d00c:arcade_program_word=16'h6a00;
   24'h05d00e:arcade_program_word=16'h0042;
   24'h05d010:arcade_program_word=16'h4a39;
   24'h05d012:arcade_program_word=16'h0006;
   24'h05d014:arcade_program_word=(artwork_japan?16'h0a66:16'h0a5e);
   24'h05d016:arcade_program_word=16'h6600;
   24'h05d018:arcade_program_word=16'h0038;
   24'h05d01a:arcade_program_word=16'h0c79;
   24'h05d01c:arcade_program_word=(t968_powerup_active==1?16'h0001:16'h0002);
   24'h05d01e:arcade_program_word=16'h0006;
   24'h05d020:arcade_program_word=(artwork_japan?16'h0aaa:16'h0aa2);
   24'h05d022:arcade_program_word=16'h6600;
   24'h05d024:arcade_program_word=16'h0026;
   24'h05d026:arcade_program_word=16'h0c79;
   24'h05d028:arcade_program_word=16'h8000;
   24'h05d02a:arcade_program_word=16'h0006;
   24'h05d02c:arcade_program_word=(artwork_japan?16'h52be:16'h52b6);
   24'h05d02e:arcade_program_word=16'h6600;
   24'h05d030:arcade_program_word=16'h001a;
   24'h05d032:arcade_program_word=16'h0c79;
   24'h05d034:arcade_program_word=(t968_powerup_active==1?16'h0007:16'h0008);
   24'h05d036:arcade_program_word=16'h0006;
   24'h05d038:arcade_program_word=(artwork_japan?16'h52e2:16'h52da);
   24'h05d03a:arcade_program_word=16'h6600;
   24'h05d03c:arcade_program_word=16'h000e;
   24'h05d03e:arcade_program_word=16'h0c79;
   24'h05d040:arcade_program_word=16'h0100;
   24'h05d042:arcade_program_word=16'h0006;
   24'h05d044:arcade_program_word=artwork_japan?(t968_powerup_active==1?16'h5308:16'h52c4):(t968_powerup_active==1?16'h5300:16'h52bc);
   24'h05d046:arcade_program_word=16'h6400;
   24'h05d048:arcade_program_word=16'h0008;
   24'h05d04a:arcade_program_word=16'h4eb9;
   24'h05d04c:arcade_program_word=16'h0001;
   24'h05d04e:arcade_program_word=artwork_japan?(t968_powerup_active==1?16'h9f54:16'h9f2c):(t968_powerup_active==1?16'h9ed2:16'h9eaa);
   24'h05d050:arcade_program_word=16'h4cdf;
   24'h05d052:arcade_program_word=16'h3000;
   24'h05d054:arcade_program_word=16'h44df;
   24'h05d056:arcade_program_word=16'h4ef9;
   24'h05d058:arcade_program_word=16'h0001;
   24'h05d05a:arcade_program_word=(artwork_japan?16'h7280:16'h7210);
   default:;
  endcase
 end
 // T1164: actual gameplay player flags at 60a7a are zero; original 1852c draws without testing sign.
 // Keep paid/alive/effect/pose guards. Never reject a live player on that flag.
 // T1115 independent Sneakers appearance when Helmet occupies original item slot.
 if(t1115_dual_shoe_art)begin
  case(arcade_addr)
   (artwork_japan?24'h01846e:24'h0183fe):arcade_program_word=16'h0005;
   (artwork_japan?24'h018470:24'h018400):arcade_program_word=16'hd100;
   24'h0184bc:if(!artwork_japan)arcade_program_word=16'h4ef9;
   24'h0184be:if(!artwork_japan)arcade_program_word=16'h0005;
   24'h0184c0:if(!artwork_japan)arcade_program_word=16'hd200;
   24'h05d200:if(!artwork_japan)arcade_program_word=16'hbdfc;
   24'h05d202:if(!artwork_japan)arcade_program_word=16'h0006;
   24'h05d204:if(!artwork_japan)arcade_program_word=16'hd800;
   24'h05d206:if(!artwork_japan)arcade_program_word=16'h6500;
   24'h05d208:if(!artwork_japan)arcade_program_word=16'h003a;
   24'h05d20a:if(!artwork_japan)arcade_program_word=16'hbdfc;
   24'h05d20c:if(!artwork_japan)arcade_program_word=16'h0006;
   24'h05d20e:if(!artwork_japan)arcade_program_word=16'hdf00;
   24'h05d210:if(!artwork_japan)arcade_program_word=16'h6200;
   24'h05d212:if(!artwork_japan)arcade_program_word=16'h0030;
   24'h05d214:if(!artwork_japan)arcade_program_word=16'h3619;
   24'h05d216:if(!artwork_japan)arcade_program_word=16'h0043;
   24'h05d218:if(!artwork_japan)arcade_program_word=16'h0400;
   24'h05d21a:if(!artwork_japan)arcade_program_word=16'h3819;
   24'h05d21c:if(!artwork_japan)arcade_program_word=16'h3a04;
   24'h05d21e:if(!artwork_japan)arcade_program_word=16'he74d;
   24'h05d220:if(!artwork_japan)arcade_program_word=16'h0244;
   24'h05d222:if(!artwork_japan)arcade_program_word=16'h0fff;
   24'h05d224:if(!artwork_japan)arcade_program_word=16'h8840;
   24'h05d226:if(!artwork_japan)arcade_program_word=16'h0245;
   24'h05d228:if(!artwork_japan)arcade_program_word=16'h8000;
   24'h05d22a:if(!artwork_japan)arcade_program_word=16'h8a41;
   24'h05d22c:if(!artwork_japan)arcade_program_word=16'h3cc3;
   24'h05d22e:if(!artwork_japan)arcade_program_word=16'h3cc4;
   24'h05d230:if(!artwork_japan)arcade_program_word=16'h3cc5;
   24'h05d232:if(!artwork_japan)arcade_program_word=16'h3cc2;
   24'h05d234:if(!artwork_japan)arcade_program_word=16'h0243;
   24'h05d236:if(!artwork_japan)arcade_program_word=16'h4000;
   24'h05d238:if(!artwork_japan)arcade_program_word=16'h6600;
   24'h05d23a:if(!artwork_japan)arcade_program_word=16'hffda;
   24'h05d23c:if(!artwork_japan)arcade_program_word=16'h4ef9;
   24'h05d23e:if(!artwork_japan)arcade_program_word=16'h0001;
   24'h05d240:if(!artwork_japan)arcade_program_word=16'h84e2;
   24'h05d242:if(!artwork_japan)arcade_program_word=16'h3619;
   24'h05d244:if(!artwork_japan)arcade_program_word=16'h0043;
   24'h05d246:if(!artwork_japan)arcade_program_word=16'h0400;
   24'h05d248:if(!artwork_japan)arcade_program_word=16'h3819;
   24'h05d24a:if(!artwork_japan)arcade_program_word=16'h3a04;
   24'h05d24c:if(!artwork_japan)arcade_program_word=16'he74d;
   24'h05d24e:if(!artwork_japan)arcade_program_word=16'h0244;
   24'h05d250:if(!artwork_japan)arcade_program_word=16'h0fff;
   24'h05d252:if(!artwork_japan)arcade_program_word=16'h8840;
   24'h05d254:if(!artwork_japan)arcade_program_word=16'h0245;
   24'h05d256:if(!artwork_japan)arcade_program_word=16'h8000;
   24'h05d258:if(!artwork_japan)arcade_program_word=16'h8a41;
   24'h05d25a:if(!artwork_japan)arcade_program_word=16'hbdfc;
   24'h05d25c:if(!artwork_japan)arcade_program_word=16'h0006;
   24'h05d25e:if(!artwork_japan)arcade_program_word=16'hd800;
   24'h05d260:if(!artwork_japan)arcade_program_word=16'h6500;
   24'h05d262:if(!artwork_japan)arcade_program_word=16'h0014;
   24'h05d264:if(!artwork_japan)arcade_program_word=16'hbdfc;
   24'h05d266:if(!artwork_japan)arcade_program_word=16'h0006;
   24'h05d268:if(!artwork_japan)arcade_program_word=16'hdff8;
   24'h05d26a:if(!artwork_japan)arcade_program_word=16'h6200;
   24'h05d26c:if(!artwork_japan)arcade_program_word=16'h000a;
   24'h05d26e:if(!artwork_japan)arcade_program_word=16'h3cc3;
   24'h05d270:if(!artwork_japan)arcade_program_word=16'h3cc4;
   24'h05d272:if(!artwork_japan)arcade_program_word=16'h3cc5;
   24'h05d274:if(!artwork_japan)arcade_program_word=16'h3cc2;
   24'h05d276:if(!artwork_japan)arcade_program_word=16'h0243;
   24'h05d278:if(!artwork_japan)arcade_program_word=16'h4000;
   24'h05d27a:if(!artwork_japan)arcade_program_word=16'h6600;
   24'h05d27c:if(!artwork_japan)arcade_program_word=16'hffc6;
   24'h05d27e:if(!artwork_japan)arcade_program_word=16'h4ef9;
   24'h05d280:if(!artwork_japan)arcade_program_word=16'h0001;
   24'h05d282:if(!artwork_japan)arcade_program_word=16'h84e2;
   24'h05d100:arcade_program_word=16'h4a79;
   24'h05d102:arcade_program_word=16'h0006;
   24'h05d104:arcade_program_word=(artwork_japan?16'h0868:16'h0860);
   24'h05d106:arcade_program_word=16'h6a00;
   24'h05d108:arcade_program_word=16'h0076;
   24'h05d10a:arcade_program_word=16'h4a39;
   24'h05d10c:arcade_program_word=16'h0006;
   24'h05d10e:arcade_program_word=(artwork_japan?16'h0a66:16'h0a5e);
   24'h05d110:arcade_program_word=16'h6600;
   24'h05d112:arcade_program_word=16'h006c;
   24'h05d114:arcade_program_word=16'h0c79;
   24'h05d116:arcade_program_word=16'h0001;
   24'h05d118:arcade_program_word=16'h0006;
   24'h05d11a:arcade_program_word=(artwork_japan?16'h0aaa:16'h0aa2);
   24'h05d11c:arcade_program_word=16'h6600;
   24'h05d11e:arcade_program_word=16'h0060;
   24'h05d120:arcade_program_word=16'h4e71;
   24'h05d122:arcade_program_word=16'h4e71;
   24'h05d124:arcade_program_word=16'h4e71;
   24'h05d126:arcade_program_word=16'h4e71;
   24'h05d128:arcade_program_word=16'h4e71;
   24'h05d12a:arcade_program_word=16'h3039;
   24'h05d12c:arcade_program_word=16'h0006;
   24'h05d12e:arcade_program_word=(artwork_japan?16'h0a86:16'h0a7e);
   24'h05d130:arcade_program_word=16'h0240;
   24'h05d132:arcade_program_word=16'hfbff;
   24'h05d134:arcade_program_word=16'h0c40;
   24'h05d136:arcade_program_word=16'h0073;
   24'h05d138:arcade_program_word=16'h6200;
   24'h05d13a:arcade_program_word=16'h0044;
   24'h05d13c:arcade_program_word=16'h48e7;
   24'h05d13e:arcade_program_word=16'hfffc;
   24'h05d140:arcade_program_word=16'h4fef;
   24'h05d142:arcade_program_word=16'hffa4;
   24'h05d144:arcade_program_word=16'h204f;
   24'h05d146:arcade_program_word=16'h7000;
   24'h05d148:arcade_program_word=16'h7e16;
   24'h05d14a:arcade_program_word=16'h20c0;
   24'h05d14c:arcade_program_word=16'h51cf;
   24'h05d14e:arcade_program_word=16'hfffc;
   24'h05d150:arcade_program_word=16'h204f;
   24'h05d152:arcade_program_word=16'h30bc;
   24'h05d154:arcade_program_word=16'h8000;
   24'h05d156:arcade_program_word=16'h317c;
   24'h05d158:arcade_program_word=16'h0500;
   24'h05d15a:arcade_program_word=16'h0006;
   24'h05d15c:arcade_program_word=16'h4eb9;
   24'h05d15e:arcade_program_word=16'h0001;
   24'h05d160:arcade_program_word=(artwork_japan?16'h7962:16'h78f2);
   24'h05d162:arcade_program_word=16'h3010;
   24'h05d164:arcade_program_word=16'h0240;
   24'h05d166:arcade_program_word=16'hc100;
   24'h05d168:arcade_program_word=16'h0c40;
   24'h05d16a:arcade_program_word=16'h8000;
   24'h05d16c:arcade_program_word=16'h6600;
   24'h05d16e:arcade_program_word=16'h0008;
   24'h05d170:arcade_program_word=16'h4eb9;
   24'h05d172:arcade_program_word=16'h0001;
   24'h05d174:arcade_program_word=(artwork_japan?16'h84d6:16'h8466);
   24'h05d176:arcade_program_word=16'h4fef;
   24'h05d178:arcade_program_word=16'h005c;
   24'h05d17a:arcade_program_word=16'h4cdf;
   24'h05d17c:arcade_program_word=16'h3fff;
   24'h05d17e:arcade_program_word=16'h4ef9;
   24'h05d180:arcade_program_word=16'h0001;
   24'h05d182:arcade_program_word=(artwork_japan?16'h870a:16'h8688);
   default:;
  endcase
 end
 if(t935_start_level>=1 && t935_start_level<=5)begin
  case(arcade_addr)
   (artwork_japan?24'h000b8e:24'h000b2a):arcade_program_word=16'h4eb9;
   (artwork_japan?24'h000b90:24'h000b2c):arcade_program_word=16'h0005;
   (artwork_japan?24'h000b92:24'h000b2e):arcade_program_word=16'hd080;
   (artwork_japan?24'h000b94:24'h000b30):arcade_program_word=16'h4e71;
   24'h05d080:arcade_program_word=16'h13fc;
   24'h05d082:arcade_program_word=16'h00ff;
   24'h05d084:arcade_program_word=16'h0006;
   24'h05d086:arcade_program_word=artwork_japan?16'h0a67:16'h0a5f;
   24'h05d088:arcade_program_word=16'h33fc;
   24'h05d08a:arcade_program_word=t935_level_word;
   24'h05d08c:arcade_program_word=16'h0006;
   24'h05d08e:arcade_program_word=artwork_japan?16'h0a68:16'h0a60;
   24'h05d090:arcade_program_word=16'h4e75;
   default:;
  endcase
 end

end


    wire [15:0] cpu_data_with_wait =
        external_program_read ? arcade_program_word :
        external_work_ram ? cheat_ram_word : cpu_read_data;

    wire [2:0] cpu_fc;
    wire irq_level1_n;
    wire irq_ack_cycle = (!as_n) && (cpu_fc==3'b111);
    reg [8:0] prior_v;
    always @(posedge clk_sys)begin
        if(reset)prior_v<=9'd0;
        else prior_v<=v_count;
    end
    wire vblank_irq_rise=(v_count==9'd240 && h_count==9'd0 &&
                          prior_v!=9'd240);
    generate if (ENABLE_VBLANK_IRQ!=0) begin: g_irq1
        toki_vblank_irq1 irq_latch(
            .clk_sys(clk_sys),.reset(reset),
            .vblank_rising(native_vblank_irq && !reset),
            .interrupt_ack_active(irq_ack_cycle),
            .irq1_n(irq_level1_n),.irq_pending(irq1_pending),
            .vblank_events(irq_vblank_events),
            .irq_ack_events(irq_ack_events)
        );
    end else begin: g_irq_disabled
        assign irq_level1_n=1'b1;
        assign irq1_pending=1'b0;
        assign irq_vblank_events=16'd0;
        assign irq_ack_events=16'd0;
    end endgenerate
    assign cpu_bus_active = !as_n && (!uds_n || !lds_n);
    assign cpu_read_cycle = rw_n;
    assign cpu_write_commit = cpu_bus_active && !rw_n && !prev_bus_active;
    fx68k cpu(
       .clk(clk_sys),.HALTn(1'b1),.extReset(reset),.pwrUp(reset),
       .enPhi1(en_phi1),.enPhi2(en_phi2),
       .eRWn(rw_n),.ASn(as_n),.LDSn(lds_n),.UDSn(uds_n),.E(),.VMAn(),
       .FC0(cpu_fc[0]),.FC1(cpu_fc[1]),.FC2(cpu_fc[2]),
       .BGn(),.oRESETn(cpu_reset_n),
       .oHALTEDn(cpu_halted_n),
       .DTACKn((ENABLE_VBLANK_IRQ!=0 && irq_ack_cycle) ? 1'b1 :
                (external_program_read ? ext_rom_dtack_n :
                 external_work_ram ? real_ram_dtack_n : ~cpu_bus_active)),
       .VPAn((ENABLE_VBLANK_IRQ!=0 && irq_ack_cycle) ? 1'b0 : 1'b1),
       .BERRn(1'b1),.BRn(1'b1),.BGACKn(1'b1),
       // Level1 IPL0n is optional; VPAn low during FC=111 IRQ-ACK
       // supplies M68000 autovector #25, original World ROM address 0x53E.
       .IPL0n(irq_level1_n),.IPL1n(1'b1),.IPL2n(1'b1),
       .iEdb(cpu_data_with_wait),.oEdb(cpu_write_data),.eab(cpu_address)
    );
    toki_68k_bus_no_shadow_T172 memio(
        .clk(clk_sys),.reset(reset),.address(cpu_address),
        .bus_read(cpu_bus_active && rw_n && !external_work_ram),
        .bus_write(cpu_bus_active && !rw_n && !external_work_ram),
        // Critical: DO NOT shadow genuine FX68K RAM writes in
        // old memio.main_ram, since T144 physical donor port0
        // is now the ONLY original CPU mutable RAM backing.
        .write_pulse(cpu_write_commit && !external_work_ram),
        .byte_en({~uds_n,~lds_n}),.write_data(cpu_write_data),
        .rom_data(rom_data),.rom_word_address(rom_word_address),
        .dsw(dsw),.inputs(inputs),.system_inputs(system_inputs),
        .sound_read_data(sound_read_data),.sound_write_data(sound_write_data),
        .sound_write_strobe(sound_write_strobe),
        .tile_dma_write_strobe(tile_dma_write_strobe),
        .sprite_dma_write_strobe(sprite_dma_write_strobe),
        .video_ram_word(video_ram_word),.video_ram_data(video_ram_data),
        .read_data(cpu_read_data),.bg_x(bg_x),.bg_y(bg_y),.fg_x(fg_x),.fg_y(fg_y),
        .bg_opaque_base(bg_opaque_base),.flip_screen(flip_screen)
    );
    toki_raster_counters raster(
       .clk(clk_sys),.reset(reset),.ce_pixel(ce_pixel),
       .h_count(h_count),.v_count(v_count),.active_video(active_video),
       .hblank(),.vblank(),.start_line(),.start_frame()
    );
endmodule
