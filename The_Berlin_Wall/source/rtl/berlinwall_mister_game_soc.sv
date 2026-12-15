// SPDX-License-Identifier: GPL-3.0-only
// BAZSET â€” Berlin Wall: combined original 68000/VIEW2/BG15/VU002/
// YM2149/OKI GAME + 8-port REAL MiSTer SDRAM + HPS ROM0 loader.
// This is the functional FPGA SOC to place INSIDE the eventual owner
// V3.3 MiSTer emu/platform top. NOT a diagnostic RBF and not a release.
// Inputs for actual hps_io WIDE=1, main/SDRAM clock PLL, controls, OSD.
// ROM0 0x620000 HPS transfer and all game ROM clients now connected.
// Core still needs V3.3 video and HPS carrier, Quartus FIT/STA,
// SDRAM stall test, sprite gameplay MAME parity and hardware gameplay.
module berlinwall_mister_game_soc #(
 parameter integer SYS_HZ=47185920,
 parameter integer SDR_AW=25
)(
 output wire [16:0] sram_a, input wire [15:0] sram_dq_in,
 output wire [15:0] sram_dq_out, output wire sram_dq_oe,sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 input wire clk_sys,clk_sdram_fast,clk_sdram_ps,clk_sdram_read,
 input wire crt_enable,
 input wire [6:0]crt_hpos,
 input wire [4:0]crt_vpos,
 input wire [5:0]crt_hsize,
 input wire [4:0]crt_vsize,
 input wire pll_locked,core_reset,paused,
 input wire [2:0]sdram_capture_delay,
 input wire ioctl_download,ioctl_wr,
 input wire [15:0]ioctl_index,ioctl_dout,
 input wire [26:0]ioctl_addr,
 output wire ioctl_wait,loader_overflow,rom_loaded,
 output wire [7:0]boot_diag,
 output wire [3:0] pocket_native_events,
 output wire pocket_cpu_completion,
 output wire diag_run,diag_accept,diag_fault,
 output wire [63:0] diag_bus,
 output wire [7:0]bw1092_reset_vector_trace,
 output wire [63:0]bw1100_cpu_reset_words,
 output wire [63:0]bw1103_raw_sdram_burst,
 output wire bw1103_raw_sdram_seen,
 output wire [3:0]bw1092_cpu_trace,
 output wire [63:0]bw1127_illegal_bus_trace,
 input wire [6:0] player1_pressed,player2_pressed,
 input wire start1,start2,coin1,coin2,service_dip,tilt,service1,
 input wire [7:0]dip1,dip2,
 output wire pixel_valid,pixel_de,
 output wire [7:0]pixel_x,pixel_y,
 output wire [23:0]pixel_rgb,
 // Uniform DV1-friendly V3.3 **carrier candidate**; full OSD CRT geometry
 // and physical MiSTer official framework integration still P0.
 output wire v33_ce,v33_de,v33_hs,v33_vs,
 output wire [23:0]v33_rgb,
 output wire [8:0]v33_hpos,
 output wire [8:0]v33_vpos,
 output wire signed[15:0]mono_audio,
 output wire [15:0]sprite_overruns,bg15_overruns,
 output wire SDRAM_CLK,SDRAM_CKE,SDRAM_nCS,SDRAM_nRAS,
 output wire SDRAM_nCAS,SDRAM_nWE,
 output wire [1:0]SDRAM_BA,
 output wire [12:0]SDRAM_A,
 output wire SDRAM_DQMH,SDRAM_DQML,
 inout wire [15:0]SDRAM_DQ
);
 wire [17:0]cpu_program_addr,oki_addr;
 wire cpu_rom_req,cpu_rom_ready,bitmap_req,oki_ready;
 wire [15:0]cpu_word,bitmap_raw;
 wire [24:0]bitmap_rom0_addr,tile_rom0_addr0,tile_rom0_addr1;
 wire [20:0]bitmap_source_word;
 wire bitmap_line_start;
 wire [7:0]bitmap_line_y,bitmap_select;
 wire [15:0]bitmap_scroll;
 wire [7:0]tile_rombyte0,tile_rombyte1,oki_data;
 wire tile_hit0,tile_hit1;
 wire[1:0]s_req,s_ack;
 wire[1:0][SDR_AW:1]s_addr;
 wire[1:0][63:0]s_data;
 wire mem_init,mem_ready;
 // BW870 sticky witnesses; reset only on PLL lock loss, not game reset.
 reg [3:0] bw870_seen=0;
 always @(posedge clk_sys or negedge pll_locked) begin
  if(!pll_locked) bw870_seen<=4'd0;
  else begin
   if(ioctl_download && ioctl_wr && ioctl_index==16'd0)
    bw870_seen[0]<=1'b1;
   if(rom_loaded && mem_ready && cpu_rom_req && !core_reset)
    bw870_seen[1]<=1'b1;
   if(rom_loaded && mem_ready && cpu_rom_req && cpu_rom_ready && !core_reset)
    bw870_seen[2]<=1'b1;
   if(rom_loaded && mem_ready && cpu_rom_req && cpu_program_addr>18'h000008 && !core_reset)
    bw870_seen[3]<=1'b1;
  end
 end
 assign boot_diag={bw870_seen[3:1],loader_overflow,rom_loaded,
                  bw870_seen[0],mem_ready,pll_locked};
 // First four ORIGINAL MAME 68000 reset-vector words, genuine game CPU ROM
 // bus return only, not HPS download bytes or synthetic debug memory.
 // Original owner berlwall.zip big-endian 68000: 0020 DFF0 0000 055E.
 // The "seen" and "match" bits reset on game-only reset: final auto timing
 // phase is measured independently instead of sticky PASS across bad retries.
 reg [3:0]bw1092_seen=0,bw1092_match=0;
 always @(posedge clk_sys or negedge pll_locked) begin
  if(!pll_locked)begin bw1092_seen<=0;bw1092_match<=0;end
  else if(core_reset)begin bw1092_seen<=0;bw1092_match<=0;end
  else if(rom_loaded && cpu_rom_req && cpu_rom_ready)begin
   case(cpu_program_addr)
    18'h00000:begin bw1092_seen[0]<=1;bw1092_match[0]<=cpu_word==16'h0020;end
    18'h00002:begin bw1092_seen[1]<=1;bw1092_match[1]<=cpu_word==16'hdff0;end
    18'h00004:begin bw1092_seen[2]<=1;bw1092_match[2]<=cpu_word==16'h0000;end
    18'h00006:begin bw1092_seen[3]<=1;bw1092_match[3]<=cpu_word==16'h055e;end
    default:;
   endcase
  end
 end
 assign bw1092_reset_vector_trace={bw1092_match,bw1092_seen};
 // BW1100 observation only. Record the actual original CPU-side ROM data
 // returned from its real SDRAM/cache path, not an MRA-derived substitute.
 reg [63:0] bw1100_cpu_raw=64'd0;
 always @(posedge clk_sys or negedge pll_locked) begin
  if(!pll_locked) bw1100_cpu_raw<=64'd0;
  else if(core_reset) bw1100_cpu_raw<=64'd0;
  else if(rom_loaded && cpu_rom_req && cpu_rom_ready) begin
   case(cpu_program_addr)
    18'h00000: bw1100_cpu_raw[63:48]<=cpu_word;
    18'h00002: bw1100_cpu_raw[47:32]<=cpu_word;
    18'h00004: bw1100_cpu_raw[31:16]<=cpu_word;
    18'h00006: bw1100_cpu_raw[15:0]<=cpu_word;
    default:;
   endcase
  end
 end
 assign bw1100_cpu_reset_words=bw1100_cpu_raw;
 wire [3:0] bw1092_fabric_trace;
 assign bw1092_cpu_trace=bw1092_fabric_trace;
 wire bitmap_burst_req,bitmap_burst_ack;
 wire[SDR_AW:1]bitmap_burst_word_addr;
 wire[63:0]bitmap_burst_data;
 // Passive actual native observations: memory issue, completion,
 // CPU ROM activity, graphics read. No reset/arbiter feedback.
 wire cpu_completed=cpu_rom_req&&cpu_rom_ready&&!core_reset;
 reg cpu_completed_d=0;
 always @(posedge clk_sys)cpu_completed_d<=cpu_completed;
 assign pocket_cpu_completion=cpu_completed&&!cpu_completed_d;
 assign pocket_native_events={!core_reset&&(bitmap_burst_req||(|s_req)),
                              !core_reset&&cpu_rom_req,
                              !core_reset&&(cpu_completed||bitmap_burst_ack||(|s_ack)),
                              !core_reset&&(cpu_rom_req||bitmap_burst_req||(|s_req))};
 berlinwall_game_fabric #(.SYS_HZ(SYS_HZ),.SDR_AW(SDR_AW))
 u_authentic_original_game(
  .sram_a(sram_a),.sram_dq_in(sram_dq_in),.sram_dq_out(sram_dq_out),
  .sram_dq_oe(sram_dq_oe),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
    .clk_sys(clk_sys),
  .reset(core_reset||!pll_locked),
  // Core Doctor NS-001: stable sync during user Reset Game and HPS ROM load.
  .video_reset(!pll_locked),
  .paused(paused),.rom_download_complete(rom_loaded),
  .player1_pressed(player1_pressed),
  .player2_pressed(player2_pressed),
  .start1(start1),.start2(start2),
  .coin1(coin1),.coin2(coin2),.service_dip(service_dip),
  .tilt(tilt),.service1(service1),.dip1(dip1),.dip2(dip2),
  .cpu_rom_byte_addr(cpu_program_addr),.cpu_rom_req(cpu_rom_req),
  .cpu_rom_word_data(cpu_word),.cpu_rom_ready(cpu_rom_ready),
  .bw1092_cpu_trace(bw1092_fabric_trace),
  .bw1127_illegal_bus_trace(bw1127_illegal_bus_trace),
  .diag_run(diag_run),.diag_accept(diag_accept),.diag_fault(diag_fault),.diag_bus(diag_bus),
  .bitmap_rom_req(bitmap_req),.bitmap_rom0_byte_addr(bitmap_rom0_addr),
  .bitmap_source_word_addr(bitmap_source_word),
  .bitmap_line_start(bitmap_line_start),.bitmap_line_y(bitmap_line_y),
  .bitmap_select(bitmap_select),.bitmap_scroll(bitmap_scroll),
  .bitmap_rom_word_one_sysclk_later(bitmap_raw),
  .tile_rom0_byte_addr0(tile_rom0_addr0),
  .tile_rom0_byte_addr1(tile_rom0_addr1),
  .tile_byte0(tile_rombyte0),.tile_byte1(tile_rombyte1),
  .tile_hit0(tile_hit0),.tile_hit1(tile_hit1),
  .sprite_sdr_req(s_req),.sprite_sdr_addr(s_addr),
  .sprite_sdr_ack(s_ack),.sprite_sdr_data(s_data),
  .oki_rom_byte_addr(oki_addr),.oki_rom_byte_data(oki_data),
  .oki_rom_valid(oki_ready),
  .pixel_valid(pixel_valid),.pixel_de(pixel_de),
  .pixel_x(pixel_x),.pixel_y(pixel_y),.pixel_rgb(pixel_rgb),
  .audio_mono(mono_audio),
  .memory_initialized(mem_init),
  .sprite_frame_overruns(sprite_overruns)
 );
 // BW-046 output-only retime MUST match actual selected native raster
 // 320*10 == 400*8 system clocks per line. Never reset output sync
 // while HPS ROM downloads or GAME RESET, only on PLL loss.
 // Pocket uses native 320x256 raster and RGB, not MiSTer CRT retime.
 assign v33_ce=0; assign v33_de=0; assign v33_hs=0; assign v33_vs=0;
 assign v33_rgb=0; assign v33_hpos=0; assign v33_vpos=0;
 berlinwall_bg15_sdram_line_prefetch #(.SDR_AW(SDR_AW))
 u_real_background_line_dma(
  .clk_sys(clk_sys),.reset(core_reset||!rom_loaded),
  .rom_loaded(rom_loaded),.line_start(bitmap_line_start),
  .raster_y(bitmap_line_y),.bg_select(bitmap_select),
  .bg_scroll(bitmap_scroll),
  .display_bitmap_word_addr(bitmap_source_word),
  .display_bitmap_word(bitmap_raw),
  .sdr_req(bitmap_burst_req),.sdr_word_addr(bitmap_burst_word_addr),
  .sdr_ack(bitmap_burst_ack),.sdr_burst(bitmap_burst_data),
  .busy(),.line_overruns(bg15_overruns),.prefetched_lines()
 );
 berlinwall_mister_rom0_sdram #(.SDR_AW(SDR_AW))
 u_hps_to_actual_sdram_rom0(
  .clk_sys(clk_sys),.clk_sdram_fast(clk_sdram_fast),
  .clk_sdram_ps(clk_sdram_ps),.clk_sdram_read(clk_sdram_read),.pll_locked(pll_locked),
  // BW1120: retry game-only reset must also flush stale CPU/tile/OKI cache.
  // HPS loader and physical SDRAM remain initialized through every retry.
  .game_cache_reset(core_reset),
  .sdram_capture_delay(sdram_capture_delay),
  .ioctl_download(ioctl_download),.ioctl_wr(ioctl_wr),
  .ioctl_index(ioctl_index),.ioctl_dout(ioctl_dout),
  .ioctl_addr(ioctl_addr),.ioctl_wait(ioctl_wait),
  .rom_loaded(rom_loaded),.loader_overflow(loader_overflow),
  .mem_ready(mem_ready),
  .cpu_rom_req(cpu_rom_req),
  .cpu_rom_byte_addr(cpu_program_addr),
  .cpu_rom_word_data(cpu_word),.cpu_rom_ready(cpu_rom_ready),
  .bw1103_first_burst(bw1103_raw_sdram_burst),
  .bw1103_burst_seen(bw1103_raw_sdram_seen),
  .tile_rom0_byte_addr0(tile_rom0_addr0),
  .tile_rom0_byte_addr1(tile_rom0_addr1),
  .tile_byte0(tile_rombyte0),.tile_byte1(tile_rombyte1),
  .tile_hit0(tile_hit0),.tile_hit1(tile_hit1),
  .oki_rom_byte_addr(oki_addr),.oki_rom_byte_data(oki_data),
  .oki_rom_ready(oki_ready),
  .bitmap_burst_req(bitmap_burst_req),
  .bitmap_burst_word_addr(bitmap_burst_word_addr),
  .bitmap_burst_ack(bitmap_burst_ack),
  .bitmap_burst_data(bitmap_burst_data),
  .sprite_burst_req(s_req),.sprite_burst_word_addr(s_addr),
  .sprite_burst_ack(s_ack),.sprite_burst_data(s_data),
  .SDRAM_CLK(SDRAM_CLK),.SDRAM_CKE(SDRAM_CKE),
  .SDRAM_nCS(SDRAM_nCS),.SDRAM_nRAS(SDRAM_nRAS),
  .SDRAM_nCAS(SDRAM_nCAS),.SDRAM_nWE(SDRAM_nWE),
  .SDRAM_BA(SDRAM_BA),.SDRAM_A(SDRAM_A),
  .SDRAM_DQMH(SDRAM_DQMH),.SDRAM_DQML(SDRAM_DQML),
  .SDRAM_DQ(SDRAM_DQ)
 );
endmodule
