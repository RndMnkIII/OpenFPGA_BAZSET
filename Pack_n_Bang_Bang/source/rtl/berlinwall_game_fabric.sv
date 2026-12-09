// SPDX-License-Identifier: GPL-3.0-only
// BAZSET The Berlin Wall / Kaneko BW-002: complete ORIGINAL-ROM GAME
// datapath fabric intended for integration below real MiSTer emu top.
// NO diagnostic bypasses, no test image and no altered original ROM.
// The physical MiSTer SDRAM/video/OSD/PLL carrier is still separate;
// do NOT produce an RBF until that connection, FIT/STA and boot proof.
// This module integrates real FX68K, BW002 bus/windows, 3 sound chips,
// MAME native bitmap+2 VIEW2 layers+VU002 sprite+priority/palette mixer.
// ROM interfaces carry real ready/data and must be serviced by SDRAM
// buffered caches; BG15 port REQUIRES a one-sys-clk response every
// visible pixel, so ROM cache deadline proof is a release P0.
module berlinwall_game_fabric #(
 parameter integer SYS_HZ = 47185920,
 parameter integer SDR_AW = 25
)(
 // Separate PLL-only reset for the always-running video raster.
 // CPU reset/HPS download/OSD game-reset must NEVER stop HS/VS.
 input wire clk_sys,reset,video_reset,paused,rom_download_complete,
 output wire [16:0] pocket_sram_a,
 inout wire [15:0] pocket_sram_dq,
 output wire pocket_sram_oe_n,pocket_sram_we_n,pocket_sram_ub_n,pocket_sram_lb_n,

 input wire [6:0] player1_pressed,player2_pressed,
 input wire start1,start2,coin1,coin2,service_dip,tilt,service1,
 input wire [7:0] dip1,dip2,
 // CPU ROM 0x000000..0x03ffff, 16-bit original byte-lane order.
 output wire [17:0] cpu_rom_byte_addr,
 output wire cpu_rom_req,
 input wire [15:0] cpu_rom_word_data,
 input wire cpu_rom_ready,
 // Bitmap encrypted 15bpp word, original ROM0 0x1e0000..5dffff.
 output wire bitmap_rom_req,
 output wire [24:0] bitmap_rom0_byte_addr,
 output wire [20:0] bitmap_source_word_addr,
 output wire bitmap_line_start,
 output wire [7:0] bitmap_line_y,bitmap_select,
 output wire [15:0] bitmap_scroll,
 input wire [15:0] bitmap_rom_word_one_sysclk_later,
 // VIEW2 original 512KiB tile ROM 2 independently cacheable ports.
 output wire [24:0] tile_rom0_byte_addr0,tile_rom0_byte_addr1,
 input wire [7:0] tile_byte0,tile_byte1,
 input wire tile_hit0,tile_hit1,
 // Sprite original ROM 64-bit SDRAM feeder/2 parallel lanes.
 output wire [1:0] sprite_sdr_req,
 output wire [1:0][SDR_AW:1] sprite_sdr_addr,
 input wire [1:0] sprite_sdr_ack,
 input wire [1:0][63:0] sprite_sdr_data,
 // OKI original 0x40000 bytes; one-byte real-time audio ROM port.
 output wire [17:0] oki_rom_byte_addr,
 input wire [7:0] oki_rom_byte_data,
 input wire oki_rom_valid,
 // Native RGB/DE/CE before owner V3.3 MiSTer transport/OSD.
 output wire pixel_valid,pixel_de,
 output wire [7:0] pixel_x,pixel_y,
 output wire [23:0] pixel_rgb,
 output wire signed [15:0] audio_mono,
 output wire memory_initialized,
 output wire cpu_address_error,
 output wire [23:0] cpu_fault_address,
 output wire [3:0] bw1092_cpu_trace,
 output wire [63:0] bw1127_illegal_bus_trace,
 output wire [15:0] sprite_frame_overruns,
 // Passive PB009 epoch, frame, sprite and sound witnesses only.
 output wire [5:0] diag_observer_witness,
 output wire [1:0] diag_cpu_state,
 output wire [63:0] diag_cpu_words,
 output wire [15:0] diag_cpu_last_fetch_data,
 output wire [15:0] diag_cpu_last_reads,diag_cpu_last_writes,
 output wire [31:0] diag_cpu_last_max_wait_clocks,
 output wire diag_cpu_detail_valid
);
 wire game_reset=reset || !rom_download_complete;
 wire wram_initialized;
 wire reset_cpu=game_reset || !memory_initialized || !wram_initialized;
 // BW1092 observational debugger. CPU DTACK and address witnesses, no feedback.
 reg bw1092_dtack_seen=0,bw1092_nonvector_seen=0;
 always @(posedge clk_sys) begin
  if(reset_cpu) begin bw1092_dtack_seen<=0; bw1092_nonvector_seen<=0; end
  else begin
   if(!cpu_dtack_n)bw1092_dtack_seen<=1;
   if(cycle_active && a > 24'h000008)bw1092_nonvector_seen<=1;
  end
 end
 assign bw1092_cpu_trace={bw1092_nonvector_seen,bw1092_dtack_seen,wram_initialized,!reset_cpu};
 wire [23:1] caddr23;
 wire [23:0] a={caddr23,1'b0};
 wire cpu_raw_address_error,cpu_address_bit0;
 assign cpu_address_error=cpu_raw_address_error&&!reset_cpu;
 assign cpu_fault_address={caddr23,cpu_address_bit0};
 wire [15:0]cwrite;
 wire as_n,uds_n,lds_n,read_n,phi1,phi2;
 wire [2:0]fc;
 wire cycle_active=!as_n&&(!uds_n||!lds_n);
 wire iack=!as_n&&fc==3'b111;
 // Match the existing CPU socket's bus-drain pause condition. No reset/gate
 // on the pixel clock, native raster, parser, SDRAM or sound device clocks.
 wire pb013_pause_quiescent=paused && as_n;
 reg bus_held=0;
 always @(posedge clk_sys)begin
  if(reset_cpu||as_n||(!cycle_active))bus_held<=0;
  else bus_held<=1;
 end
 wire [2:0]ipl_n;
 wire vpa_n,irq_ack,irq_line_tick;
 wire[8:0]irq_scanline;
 wire[31:0]irq_frames;
 // Use ONE native VIDEO raster for both IRQ and BG15/VIEW2/VU002.
 // Do not synthesize the old independent 60Hz CPU interrupt timer.
 wire ce_pix,frame_end,native_line_start;
 wire[7:0]raster_x,raster_y;
 berlinwall_scanline_irq #(.CLK_SYS_HZ(SYS_HZ)) u_cpu_irqs(
  .clk_sys(clk_sys),.reset(reset_cpu),.as_n(as_n),.function_code(fc),.iack_level(caddr23[3:1]),
  .raster_line_tick(native_line_start && !pb013_pause_quiescent),.raster_line_y(raster_y),
  .ipl_n(ipl_n),.vpa_n(vpa_n),.irq_ack(irq_ack),
  .scanline(irq_scanline),.frame_count(irq_frames),
  .line_tick(irq_line_tick));
 wire [15:0]cpu_rdata;
 wire cpu_dtack_n;
 berlinwall_m68k_socket #(.CLK_SYS_HZ(SYS_HZ)) u_original_fx68k(
  .clk_sys(clk_sys),.reset(reset_cpu),.pause(paused),
  .read_data(cpu_rdata),.dtack_n(cpu_dtack_n),
  .ipl_n(ipl_n),.vpa_n(vpa_n),
  .word_address(caddr23),.write_data(cwrite),
  .as_n(as_n),.uds_n(uds_n),.lds_n(lds_n),.read_n(read_n),
  .function_code(fc),.cpu_phi1(phi1),.cpu_phi2(phi2),.address_error(cpu_raw_address_error),.address_bit0(cpu_address_bit0));
 assign cpu_rom_byte_addr={a[17:1],1'b0};
 assign cpu_rom_req=cycle_active&&!iack&&read_n&&a<24'h040000;
 wire rom_sel=cpu_rom_req;
 // BW1127 observation-only illegal-instruction exception doctor:
 // 68000 fetch of vector #4 at byte address 0x10 signals original ROM
 // illegal exception. Preserve last actual program-space bus word fetched
 // before vector. Prefetch can make this differ from faulting instruction.
 // Latch once until CPU game reset; NEVER change CPU data/DTACK/ROM contents.
 reg [23:0]bw1127_last_program_addr=24'd0;
 reg [15:0]bw1127_last_program_word=16'd0;
 reg [23:0]bw1127_pre_vector4_addr=24'd0;
 reg [15:0]bw1127_pre_vector4_word=16'd0;
 reg bw1127_vector4_seen=1'b0;
 reg bw1127_accept_held=1'b0;
 always @(posedge clk_sys)begin
  if(reset_cpu)begin
   bw1127_last_program_addr<=0;bw1127_last_program_word<=0;
   bw1127_pre_vector4_addr<=0;bw1127_pre_vector4_word<=0;
   bw1127_vector4_seen<=0;bw1127_accept_held<=0;
  end else begin
   if(as_n || !cycle_active)bw1127_accept_held<=1'b0;
   else if(!cpu_dtack_n && !bw1127_accept_held)begin
    bw1127_accept_held<=1'b1;
    if(rom_sel && read_n)begin
     if(a==24'h000010 && !bw1127_vector4_seen)begin
      bw1127_vector4_seen<=1'b1;
      bw1127_pre_vector4_addr<=bw1127_last_program_addr;
      bw1127_pre_vector4_word<=bw1127_last_program_word;
     end else if(!bw1127_vector4_seen && (fc==3'b110 || fc==3'b010))begin
      bw1127_last_program_addr<=a;
      bw1127_last_program_word<=cpu_rdata;
     end
    end
   end
  end
 end
 // Passive native CPU progress only.
 pb090_cpu_progress_detail u_pb089_cpu_progress(
  .clk(clk_sys),.reset_cpu(reset_cpu),.frame_boundary(frame_end),.paused(paused),
  .cycle_active(cycle_active),.iack(iack),.dtack_n(cpu_dtack_n),.read_n(read_n),
  .function_code(fc),.byte_addr(a),.read_data(cpu_rdata),
  .state(diag_cpu_state),.words(diag_cpu_words),.last_fetch_data(diag_cpu_last_fetch_data),
  .last_reads(diag_cpu_last_reads),.last_writes(diag_cpu_last_writes),
  .last_max_wait_clocks(diag_cpu_last_max_wait_clocks),.detail_valid(diag_cpu_detail_valid));
 // Hex HUD: first 8 hex nibbles = last program ROM address (00 + 24bits),
 // next four = last prefetched word, last four = 0001 when vector4 taken.
 assign bw1127_illegal_bus_trace={
   8'h00,bw1127_pre_vector4_addr,bw1127_pre_vector4_word,
   15'd0,bw1127_vector4_seen};
 // Authentic 3 synchronous CPU RAM consumers in proven alphanu1
 // banked M10K layout: both tile layers/scroll, palette and sprite.
 wire mem_sel,mem_ready;
 wire[15:0]mem_cpu_data;
 wire[9:0]v2tile0,v2tile1;
 wire[10:0]v2scroll0,v2scroll1;
 wire[31:0]v2pair0,v2pair1;
 wire[15:0]v2row0,v2row1;
 wire[10:0]rgb_palette_addr;
 wire[15:0]rgb_palette_data;
 wire[11:0]spr_ram_video_word;
 wire[15:0]spr_ram_video_data;
 wire snapshot_capture,snapshot_release,snapshot_ready,snapshot_frozen;
 wire snapshot_frame_start,snapshot_admit,snapshot_parser_done;
 wire sprite_render_busy;
 pb094_sprite_snapshot_phase u_snapshot_phase(
 .clk(clk_sys),.reset(reset_cpu),.line224(native_line_start&&raster_y==8'd224),
 .line0(native_line_start&&raster_y==8'd0),.frozen(snapshot_frozen),
 .renderer_busy(sprite_render_busy),.parser_done(snapshot_parser_done),
 .capture(snapshot_capture),.release_snapshot(snapshot_release),
 .frame_start(snapshot_frame_start),.snapshot_admit(snapshot_admit),.in_use(),.started());
 berlinwall_banked_fpga_memory u_game_ram(
  .clk_sys(clk_sys),.reset(game_reset),
  .cpu_byte_addr(a),.as_n(as_n),.uds_n(uds_n),.lds_n(lds_n),
  .read_n(read_n),.cpu_write_data(cwrite),
  .selected(mem_sel),.ready(mem_ready),.cpu_read_data(mem_cpu_data),
  .initialized(memory_initialized),
  .layer0_tile_index(v2tile0),.layer1_tile_index(v2tile1),
  .layer0_scroll_index(v2scroll0),.layer1_scroll_index(v2scroll1),
  .layer0_tile_pair(v2pair0),.layer1_tile_pair(v2pair1),
  .layer0_scroll_word(v2row0),.layer1_scroll_word(v2row1),
  .sprite_snapshot_capture(snapshot_capture),.sprite_snapshot_release(snapshot_release),
  .sprite_snapshot_ready(snapshot_ready),.sprite_snapshot_frozen(snapshot_frozen),
  .sprite_video_word_addr(spr_ram_video_word),
  .sprite_video_word_data(spr_ram_video_data),
  .palette_video_word_addr(rgb_palette_addr),
  .palette_video_word_data(rgb_palette_data));
 // Dedicated physically inferable 64KB work RAM is essential: CPU
 // initial SP=0x20DFF0 is inside it. Prior game fabric omitted WRAM,
 // which would strand the 68000's real reset/boot path.
 wire wram_sel,wram_ready;
 wire [15:0]wram_rdata;
 packbang_pocket_wram u_cpu_work_ram(
  .clk_sys(clk_sys),.reset(game_reset),
  .cpu_byte_addr(a),.as_n(as_n),.uds_n(uds_n),.lds_n(lds_n),
  .read_n(read_n),.cpu_write_data(cwrite),
  .selected(wram_sel),.ready(wram_ready),
  .cpu_read_data(wram_rdata),.initialized(wram_initialized),
   .sram_a(pocket_sram_a),.sram_dq(pocket_sram_dq),.sram_oe_n(pocket_sram_oe_n),
   .sram_we_n(pocket_sram_we_n),.sram_ub_n(pocket_sram_ub_n),.sram_lb_n(pocket_sram_lb_n));
 // Independent 16-word sprite/view2 register files, byte combines.
 wire sprite_bus_sel,sprite_backend_sel,sprite_backend_write;
 wire[7:0]sprite_reg_index;
 wire[1:0]sprite_be;
 wire[15:0]sprite_rd,sprite_back_rd;
 wire[255:0]sprite_regs_flat;
 berlinwall_sprite_reg_adapter u_sprite_bus(
  .cpu_byte_addr(a),.as_n(as_n),.uds_n(uds_n),.lds_n(lds_n),
  .read_n(read_n),.sprite_backend_read(sprite_back_rd),
  .selected(sprite_bus_sel),.backend_selected(sprite_backend_sel),
  .backend_write(sprite_backend_write),.backend_reg_word(sprite_reg_index),
  .backend_byte_en(sprite_be),.cpu_read_data(sprite_rd));
 kaneko_unified_regs16 u_sprite_regs(
  .clk(clk_sys),.reset(reset_cpu),.we(sprite_backend_write&&!bus_held),
  .addr(sprite_reg_index[3:0]),.din(cwrite),
  .uds(sprite_be[1]),.lds(sprite_be[0]),
  .rd_addr(sprite_reg_index[3:0]),.rd_q(sprite_back_rd),
  .regs_flat(sprite_regs_flat));
 wire vreg_sel,vreg_wr;
 wire[3:0]vreg_index;
 wire[1:0]vreg_be;
 wire[15:0]vreg_rd,vreg_back_rd;
 wire[255:0]vreg_flat;
 berlinwall_view2_reg_adapter u_view2_bus(
  .as_n(as_n),.uds_n(uds_n),.lds_n(lds_n),.read_n(read_n),
  .cpu_byte_addr(a),.selected(vreg_sel),.backend_write(vreg_wr),
  .reg_word_addr(vreg_index),.byte_en(vreg_be),
  .backend_data(vreg_back_rd),.read_data(vreg_rd));
 kaneko_unified_regs16 u_view2_regs(
  .clk(clk_sys),.reset(reset_cpu),.we(vreg_wr&&!bus_held),
  .addr(vreg_index),.din(cwrite),.uds(vreg_be[1]),.lds(vreg_be[0]),
  .rd_addr(vreg_index),.rd_q(vreg_back_rd),.regs_flat(vreg_flat));
 wire bgsel,bgwr,bgflip;
 wire[15:0]bgrd,bgscroll;
 wire[7:0]bgbright,bgpage_select;
 wire[4:0]bgpage;
 berlinwall_bg15_control u_bg_control(
  .clk_sys(clk_sys),.reset(reset_cpu),.cpu_byte_addr(a),
  .as_n(as_n),.uds_n(uds_n),.lds_n(lds_n),.read_n(read_n),
  .cpu_write_data(cwrite),.selected(bgsel),.cpu_read_data(bgrd),
  .cpu_write_pulse(bgwr),.scroll_word(bgscroll),
  .bright_byte(bgbright),.select_byte(bgpage_select),
  .bitmap_page(bgpage),.bitmap_flip(bgflip));
 wire inp_sel,coin_impulse1,coin_impulse2;
 wire[15:0]inprd;
 berlinwall_inputs u_real_game_controls(
  .clk_sys(clk_sys),.reset(reset_cpu),
  .frame_tick(irq_line_tick&&irq_scanline==9'd0),.pause_quiescent(pb013_pause_quiescent),
  .p1_pressed(player1_pressed),.p2_pressed(player2_pressed),
  .start1(start1),.start2(start2),.coin1(coin1),.coin2(coin2),
  .service_dip(service_dip),.tilt(tilt),.service1(service1),
  .cpu_byte_addr(a),.as_n(as_n),.uds_n(uds_n),.lds_n(lds_n),
  .read_n(read_n),.selected(inp_sel),.cpu_read_data(inprd),
  .p1_port_hi(),.p2_port_hi(),.sys_port_hi(),
  .coin_impulse1(coin_impulse1),.coin_impulse2(coin_impulse2));
 wire coin_sel,coin_wr;
 berlinwall_coin_meter u_mame_coin_device(
 .clk_sys(clk_sys),.reset(reset_cpu),.cpu_byte_addr(a),
 .as_n(as_n),.uds_n(uds_n),.read_n(read_n),.cpu_write_data(cwrite),
 .selected(coin_sel),.cpu_write_pulse(coin_wr),
 .last_data(),.lockout(),.meter0(),.meter1());
 wire wdogsel,wdogkick;
 wire[15:0]wdogrd;
 berlinwall_watchdog_read u_watchdog(
 .clk_sys(clk_sys),.reset(reset_cpu),.as_n(as_n),.uds_n(uds_n),
 .lds_n(lds_n),.read_n(read_n),.cpu_byte_addr(a),
 .selected(wdogsel),.kick(wdogkick),.read_data(wdogrd));
 wire ym_sel,ym_write,ym_ce;
 wire[15:0]ym_rd;
 wire[9:0]ym_audio0,ym_audio1;
 wire[10:0]ym_mono;
 berlinwall_dual_ym2149 #(.CLK_SYS_HZ(SYS_HZ)) u_real_ym2149(
 .clk_sys(clk_sys),.reset(reset_cpu),.cpu_byte_addr(a),
 .as_n(as_n),.uds_n(uds_n),.lds_n(lds_n),.read_n(read_n),
 .cpu_write_data(cwrite),.dip1(dip1),.dip2(dip2),
 .selected(ym_sel),.cpu_read_data(ym_rd),
 .cpu_write_pulse(ym_write),.psg_ce_1mhz(ym_ce),
 .psg_mono_unsigned(ym_mono),
 .psg0_unsigned(ym_audio0),.psg1_unsigned(ym_audio1));
 wire oki_sel,oki_device_sel,oki_nop_sel,oki_wr,oki_sample_ce;
 wire[15:0]oki_rd;
 wire signed [13:0]oki_signed;
 wire[3:0]oki_busy;
 berlinwall_oki6295_bridge #(.CLK_SYS_HZ(SYS_HZ)) u_original_oki6295(
 .clk_sys(clk_sys),.reset(reset_cpu),.cpu_byte_addr(a),
 .as_n(as_n),.uds_n(uds_n),.lds_n(lds_n),.read_n(read_n),
 .cpu_write_data(cwrite),.selected(oki_sel),
 .oki_selected(oki_device_sel),.nop_selected(oki_nop_sel),
 .oki_write_pulse(oki_wr),.cpu_read_data(oki_rd),
 .sample_rom_addr(oki_rom_byte_addr),.sample_rom_data(oki_rom_byte_data),
 .sample_rom_ok(oki_rom_valid),.sample_signed(oki_signed),
 .sample_ce(oki_sample_ce),.voice_busy(oki_busy));
 // Per-MAME mix gain 0.5 for each YM and 0.5 for OKI; final owner
 // V3.3 audio output and reference audio waveform comparison still P0.
 wire signed [15:0]ym_centered=$signed({1'b0,ym_mono}); // BW332 source: original YM silence is zero
 wire signed [15:0]oki_extended={{2{oki_signed[13]}},oki_signed};
 assign audio_mono=(ym_centered<<<2)+(oki_extended<<<1);
 wire known_io=mem_sel||sprite_bus_sel||vreg_sel||bgsel||
               inp_sel||coin_sel||wdogsel||ym_sel||oki_sel;
 // Packbang writes a checksum result to ROM space during authentic boot.
 // A ROM write is acknowledged and discarded; no loader or ROM write path is enabled.
 wire rom_write_discard=cycle_active&&!iack&&!read_n&&(a<24'h040000);
 wire io_ready=(known_io||rom_write_discard)&&bus_held;
 wire accepted=cycle_active&&!iack&&(rom_sel?cpu_rom_ready:(wram_sel?wram_ready:(mem_sel?mem_ready:io_ready)));
 assign cpu_dtack_n=!(accepted && !reset_cpu);
 assign cpu_rdata=rom_sel?cpu_rom_word_data:
                  wram_sel?wram_rdata:
                  mem_sel?mem_cpu_data:
                  sprite_bus_sel?sprite_rd:
                  vreg_sel?vreg_rd:
                  bgsel?bgrd:
                  inp_sel?inprd:
                  wdogsel?wdogrd:
                  ym_sel?ym_rd:
                  oki_sel?oki_rd:16'hffff;
 // Final native ROM-layer/video path; the IRQ controller now shares its
 // exact line start and line index with original MAME BG15/VIEW2/VU002.
 wire bgpixel_valid,bgpixel_de;
 wire[7:0]bgpixel_x,bgpixel_y;
 wire[23:0]bgpixel_rgb;
 // CORE DOCTOR NS-001: Native HS/VS/pixel CE MUST RUN even while
 // ROM0 loads, SDRAM initializes, CPU is reset or RAM clears.
 // Only the original game machinery is held reset_cpu.
wire [7:0] frame_bgbright,frame_bgpage;
 wire [15:0] frame_bgscroll;
 pb095_bg15_frame_controls u_bg15_frame_controls(
  .clk(clk_sys),.reset(reset_cpu),.line_start(native_line_start),.row(raster_y),
  .live_brightness(bgbright),.live_page(bgpage_select),.live_scroll(bgscroll),
  .render_brightness(frame_bgbright),.render_page(frame_bgpage),.render_scroll(frame_bgscroll));
 berlinwall_native_bg15_video #(.PIX_DIV(10),.H_TOTAL(320)) u_bg15_real_video(
 .clk_sys(clk_sys),.reset(video_reset),
 .bg_select(frame_bgpage),.bg_bright(frame_bgbright),
 .bg_scroll(frame_bgscroll),
 .rom_req(bitmap_rom_req),.bitmap_word_addr(bitmap_source_word_addr),
 .rom0_byte_addr(bitmap_rom0_byte_addr),
 .rom_word(bitmap_rom_word_one_sysclk_later),
 .native_ce_pixel(ce_pix),.native_line_start(native_line_start),.native_frame_end(frame_end),
 .raster_x(raster_x),.raster_y(raster_y),
 .pix_valid(bgpixel_valid),.pix_de(bgpixel_de),
 .pix_x(bgpixel_x),.pix_y(bgpixel_y),.pix_rgb(bgpixel_rgb));
 wire[18:0]tile_pixel0,tile_pixel1;
 wire lines_busy;
 // The 320-pixel transport wraps raster_x[7:0] at 256 too.
 // Use the TRUE 9-bit H=0 line-start pulse, never just x==0.
 wire first_x=native_line_start;
 assign bitmap_line_start=first_x;
 assign bitmap_line_y=raster_y;
 assign bitmap_select=frame_bgpage;
 assign bitmap_scroll=frame_bgscroll;
 wire[8:0]next_mapline={1'b0,raster_y}+9'd1;
 wire [255:0] view2_frame_regs;
 pb094_view2_frame_scroll u_frame_scroll(.clk(clk_sys),.reset(reset_cpu),
  .line_start(native_line_start),.row(raster_y),.live_regs(vreg_flat),.render_regs(view2_frame_regs));
 berlinwall_view2_production_lines u_view2_live_video(
 .clk_sys(clk_sys),.reset(reset_cpu),
 .start_line(first_x),.map_scanline(next_mapline),
 .display_x({1'b0,bgpixel_x}),
 .view2_reg_flat(view2_frame_regs),.busy(lines_busy),
 .tile_index0(v2tile0),.tile_index1(v2tile1),
 .tile_pair0(v2pair0),.tile_pair1(v2pair1),
 .scroll_index0(v2scroll0),.scroll_index1(v2scroll1),
 .scroll_word0(v2row0),.scroll_word1(v2row1),
 .rom0_byte_addr0(tile_rom0_byte_addr0),
 .rom0_byte_addr1(tile_rom0_byte_addr1),
 .tile_gfx_byte0(tile_byte0),.tile_gfx_byte1(tile_byte1),
 .hit0(tile_hit0),.hit1(tile_hit1),
 .line_pixel0(tile_pixel0),.line_pixel1(tile_pixel1));
 wire[13:0]sprite_current;
 wire[1:0]sprite_cat;
 berlinwall_vu002_game_sprites #(.SDR_AW(SDR_AW)) u_sprites_live(
 .clk_sys(clk_sys),.reset(reset_cpu),
 .frame_start(snapshot_frame_start),.snapshot_admit(snapshot_admit),.snapshot_parser_done(snapshot_parser_done),
 .original_sprite_regs_flat(sprite_regs_flat),
 .sprite_ram_video_word(spr_ram_video_word),
 .sprite_ram_video_data(spr_ram_video_data),
 .sprite_sdr_req(sprite_sdr_req),.sprite_sdr_addr(sprite_sdr_addr),
 .sprite_sdr_ack(sprite_sdr_ack),.sprite_sdr_data(sprite_sdr_data),
 .display_x(bgpixel_x),.display_y_total(bgpixel_y),
 .sprite_pixel(sprite_current),.sprite_priority(sprite_cat),
 .drawing_busy(sprite_render_busy),.overruns(sprite_frame_overruns));
 reg bgpixel_valid_d=0,bgpixel_de_d=0;
 reg[7:0]bgpixel_x_d=0,bgpixel_y_d=0;
 reg[23:0]bgpixel_rgb_d=0;
 always @(posedge clk_sys)begin
   bgpixel_valid_d<=bgpixel_valid;
   bgpixel_de_d<=bgpixel_de;
   bgpixel_x_d<=bgpixel_x;bgpixel_y_d<=bgpixel_y;
   bgpixel_rgb_d<=bgpixel_rgb;
 end
 wire[1:0]rgb_source;
 wire sprite_won;
 // CORE DOCTOR NS-001: mixer pixel_valid/de must NOT be held reset by
 // rom_loaded or RAM readiness: otherwise MiSTer sees NO SYNC.
berlinwall_final_rgb_mixer u_final_mame_rgb(
 .clk_sys(clk_sys),.reset(video_reset),
 .pixel_ce(bgpixel_valid_d),
 .display_enable(1'b1),.video_de(bgpixel_de_d),
 .x(bgpixel_x_d),.y(bgpixel_y_d),.bg15_rgb(bgpixel_rgb_d),
 .tile_enable({!vreg_flat[68],!vreg_flat[76]}), // MAME VIEW2 reg4 bits4/12
 .tile_layer0(tile_pixel0),.tile_layer1(tile_pixel1),
 .sprite_pixel(sprite_current),.sprite_priority(sprite_cat),
 .palette_bram_addr(rgb_palette_addr),
 .palette_bram_q(rgb_palette_data),
 .rgb_valid(pixel_valid),.rgb_de(pixel_de),
 .rgb_x(pixel_x),.rgb_y(pixel_y),.rgb888(pixel_rgb),
 .pixel_source(rgb_source),.sprite_wins(sprite_won));
 assign diag_observer_witness={reset_cpu,(native_line_start && raster_y==8'd0),
                               sprite_render_busy,ym_write,oki_wr,(|oki_busy)};
endmodule
