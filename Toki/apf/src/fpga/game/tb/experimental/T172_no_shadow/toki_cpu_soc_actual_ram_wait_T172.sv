// Copyright (c) 2026 BAZSET. Independently authored CPU/ROM/RAM/video timing
// integration prototype for original TAD Toki hardware.
// NOT a MiSTer top; no ROM loader/SDRAM arbitration, sound, or picture renderer.
// CPU is independent Jorge Cwik FX68K, GPLv3, vendor/fx68k/. No JT/Jotego code.
module toki_cpu_soc_actual_ram_wait_T150 #(
    parameter integer ENABLE_VBLANK_IRQ=0
)(
    input  wire        clk_sys, // Candidate sys+video clock: 60MHz
    input  wire        reset,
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
    always @(posedge clk_sys) begin
        if (reset) begin
            cpu_phase<=3'd0;
            pixel_phase<=4'd0;
            prev_bus_active<=1'b0;
        end else begin
            cpu_phase <= (cpu_phase==3'd5) ? 3'd0 : cpu_phase+3'd1;
            pixel_phase <= (pixel_phase==4'd9) ? 4'd0 : pixel_phase+4'd1;
            prev_bus_active <= cpu_bus_active;
        end
    end
    wire en_phi1 = (cpu_phase==3'd0) && !reset;
    wire en_phi2 = (cpu_phase==3'd3) && !reset;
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
    wire [15:0] cpu_data_with_wait =
        external_program_read ? ext_cpu_word :
        external_work_ram ? real_ram_read_word : cpu_read_data;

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
            .vblank_rising(vblank_irq_rise),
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
