// Modified 2026-12-10 by Javier (RndMnkIII): Passes blanking signals through to the Analogizer video path. Analogizer support only; core logic unchanged. See Analogizer.md.
// P001 Pocket native boundary: fail-closed pre-load scratch SDRAM training.
// Physical IO timing and cold-boot tests remain release gates.
module brap_pocket_native(
 output wire [16:0] sram_a,
 input wire [15:0] sram_dq_in,
 output wire [15:0] sram_dq_out,
 output wire sram_dq_oe,sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 input wire clk_sys,clk_sdram,pll_locked,platform_reset,host_play_enable,
 input wire [63:0] status,
 input wire [15:0] joystick_0,joystick_1,joystick_2,
 input wire begin_load,
 input wire [31:0] asset_bytes,
 input wire in_valid,in_last,abort_load,
 input wire [15:0] in_word,
 output wire hardware_ready,begin_ready,in_ready,transfer_complete,transfer_failed,play_ready,
 output wire SDRAM_CKE,SDRAM_nCS,SDRAM_nRAS,SDRAM_nCAS,SDRAM_nWE,
 output wire [1:0] SDRAM_BA,
 output wire [12:0] SDRAM_A,
 output wire [1:0] SDRAM_DQM,
 input wire [15:0] SDRAM_DQ_IN,
 output wire [15:0] SDRAM_DQ_OUT,
 output wire SDRAM_DQ_OE,
 output wire video_running,
 output wire video_ce,video_hs,video_vs,video_de,
 output wire video_hblank,video_vblank, // Analogizer export
 output wire [23:0] video_rgb,
 output wire [15:0] audio_l,audio_r
);
 wire mem_ready,rom_loaded,overflow,io_wait,download,wr;
 wire [26:0] addr;
 wire [15:0] dout;
 wire [9:0] req,we,ack;
 wire [9:0][24:0] maddr;
 wire [9:0][15:0] din;
 wire [9:0][1:0] be;
 wire [9:0][63:0] data;
 wire wr_req,wr_ack;
 wire [24:0] wr_addr;
 wire [15:0] wr_din;
 wire [1:0] wr_be;
 wire [23:0] rgb_raw;
 wire [15:0] al,ar;
 wire epoch_ok=pll_locked&&!platform_reset;
 wire fast_run,sys_run,raw_dq_oe;
 brap_pocket_lock_reset_candidate fast_q(.clk(clk_sdram),.epoch_ok(epoch_ok),.local_run(fast_run));
 brap_pocket_lock_reset_candidate sys_q(.clk(clk_sys),.epoch_ok(epoch_ok),.local_run(sys_run));
 assign SDRAM_DQ_OE=raw_dq_oe; // Asynchronously cleared by fast_run inside the controller.
 // Training transactions live exclusively on the raw 96 MHz controller.
 // Game-side adapter sees neither training requests nor their acknowledgements.
 wire raw_mem_ready,train_done,train_failed,stream_failed;
 wire train_wr_req,train_rd_req,raw_wr_ack;
 wire [24:0] train_wr_addr,train_rd_addr;
 wire [15:0] train_wr_data;
 wire [1:0] train_wr_be,trained_sel;
 wire [9:0] raw_ack;
 wire [9:0][63:0] raw_data;
 wire game_owner=fast_run&&train_done&&!train_failed;
 // Related 48/96 PLL clocks; keep paths timed, no false path on status pipes.
 reg [1:0] train_done_s=2'b00,train_fail_s=2'b00;
 always @(posedge clk_sys or negedge sys_run) begin
  if(!sys_run)begin train_done_s<=0;train_fail_s<=0;end
  else begin
   train_done_s<={train_done_s[0],train_done};
   train_fail_s<={train_fail_s[0],train_failed};
  end
 end
 assign hardware_ready=sys_run&&train_done_s[1]&&!train_fail_s[1];
 assign mem_ready=hardware_ready;
 assign transfer_failed=stream_failed||train_fail_s[1];
 assign ack=game_owner?raw_ack:10'd0;
 // The x2 adapter latches raw data only on qualified ACK; avoid 640 bit mux.
 assign data=raw_data;
 assign wr_ack=game_owner&&raw_wr_ack;
 brap_pocket_sdram_train_candidate trainer(
  .clk(clk_sdram),.reset(!fast_run),.start(raw_mem_ready),
  .wr_req(train_wr_req),.wr_addr(train_wr_addr),.wr_data(train_wr_data),
  .wr_be(train_wr_be),.wr_ack(raw_wr_ack),
  .rd_req(train_rd_req),.rd_addr(train_rd_addr),.rd_ack(raw_ack[0]),.rd_data(raw_data[0]),
  .capture_sel(trained_sel),.done(train_done),.failed(train_failed),.passing_phases());
 assign play_ready=hardware_ready&&transfer_complete&&rom_loaded&&!transfer_failed;
 assign video_running=play_ready&&host_play_enable;
 assign video_rgb=video_running?rgb_raw:24'd0;
 assign audio_l=play_ready&&host_play_enable?al:16'd0;
 assign audio_r=play_ready&&host_play_enable?ar:16'd0;
 brap_pocket_stream stream(
  .clk(clk_sys),.reset(!hardware_ready),.begin_load(begin_load),.abort_load(abort_load),
  .asset_bytes(asset_bytes),.in_valid(in_valid),.in_last(in_last),.in_word(in_word),
  .ioctl_wait(io_wait),.rom_loaded(rom_loaded),.overflow(overflow),
  .begin_ready(begin_ready),.in_ready(in_ready),.ioctl_download(download),.ioctl_wr(wr),
  .ioctl_dout(dout),.ioctl_addr(addr),.complete(transfer_complete),.failed(stream_failed));
 brap_pocket_game game(
 .sram_a(sram_a),
 .sram_dq_in(sram_dq_in),
 .sram_dq_out(sram_dq_out),
 .sram_dq_oe(sram_dq_oe),
 .sram_oe_n(sram_oe_n),
 .sram_we_n(sram_we_n),
 .sram_ub_n(sram_ub_n),
 .sram_lb_n(sram_lb_n),
   .clk_sys(clk_sys),.clk_sdram(clk_sdram),.pll_locked(sys_run),
  .RESET(!host_play_enable||!transfer_complete||transfer_failed||!hardware_ready),
  .status(status),.joystick_0(joystick_0),.joystick_1(joystick_1),.joystick_2(joystick_2),
  .ioctl_download(download),.ioctl_wr(wr),.ioctl_upload(1'b0),
  .ioctl_index(16'd0),.ioctl_dout(dout),.ioctl_addr(addr),.ioctl_wait(io_wait),
  .ioctl_din(),.save_request(),.mem_ready(mem_ready),
  .f_req(req),.f_we(we),.f_addr(maddr),.f_din(din),.f_be(be),.f_ack(ack),.f_dout(data),
  .f_wr_req(wr_req),.f_wr_addr(wr_addr),.f_wr_din(wr_din),.f_wr_be(wr_be),.f_wr_ack(wr_ack),
  .rom_loaded(rom_loaded),.ldr_overflow(overflow),.CLK_VIDEO(),
  .CE_PIXEL(video_ce),.VGA_HS(video_hs),.VGA_VS(video_vs),.VGA_DE(video_de),
  .VGA_HB(video_hblank),.VGA_VB(video_vblank),
  .VGA_R(rgb_raw[23:16]),.VGA_G(rgb_raw[15:8]),.VGA_B(rgb_raw[7:0]),.AUDIO_L(al),.AUDIO_R(ar));
 kaneko_sdram #(.COL_BITS(10),.NP(10),.T_REFI(700),
  .URGENT(10'b1100111111),.AUDIO_CRIT(10'b1000100000)) memory(
  .clk(clk_sdram),.rst_n(fast_run),.ready(raw_mem_ready),
  .rd_lat_sel(trained_sel),.deadline_boost(1'b0),.gp2_p0_fair_mode(1'b0),
  .sd_cke(SDRAM_CKE),.sd_cs_n(SDRAM_nCS),.sd_ras_n(SDRAM_nRAS),
  .sd_cas_n(SDRAM_nCAS),.sd_we_n(SDRAM_nWE),.sd_ba(SDRAM_BA),.sd_a(SDRAM_A),
  .sd_dqm(SDRAM_DQM),.sd_dq_i(SDRAM_DQ_IN),.sd_dq_o(SDRAM_DQ_OUT),.sd_dq_oe(raw_dq_oe),
  .wr_req(game_owner?wr_req:train_wr_req),
  .wr_addr(game_owner?wr_addr:train_wr_addr),
  .wr_din(game_owner?wr_din:train_wr_data),
  .wr_be(game_owner?wr_be:train_wr_be),.wr_ack(raw_wr_ack),
  .p_req(game_owner?req:{9'b0,train_rd_req}),
  .p_we({we[9:1],game_owner&&we[0]}),
  .p_addr({maddr[9:1],game_owner?maddr[0]:train_rd_addr}),
  .p_din(din),
  .p_be(be),.p_ack(raw_ack),.p_dout(raw_data),
  .dbg_req(),.dbg_grant());
endmodule
