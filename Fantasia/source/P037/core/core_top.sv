// SPDX-License-Identifier: GPL-3.0-only
// Independent EXPRO02 wiring. APF generic port names and directions checked
// against locally provided vendor APF top-level instantiation; no Qix game logic.
`default_nettype none
module core_top (
 input wire clk_74a,
 input wire clk_74b,
 inout wire [7:0] cart_tran_bank2,
 output wire cart_tran_bank2_dir,
 inout wire [7:0] cart_tran_bank3,
 output wire cart_tran_bank3_dir,
 inout wire [7:0] cart_tran_bank1,
 output wire cart_tran_bank1_dir,
 inout wire [7:4] cart_tran_bank0,
 output wire cart_tran_bank0_dir,
 inout wire cart_tran_pin30,
 output wire cart_tran_pin30_dir,
 output wire cart_pin30_pwroff_reset,
 inout wire cart_tran_pin31,
 output wire cart_tran_pin31_dir,
 input wire port_ir_rx,
 output wire port_ir_tx,
 output wire port_ir_rx_disable,
 inout wire port_tran_si,
 output wire port_tran_si_dir,
 inout wire port_tran_so,
 output wire port_tran_so_dir,
 inout wire port_tran_sck,
 output wire port_tran_sck_dir,
 inout wire port_tran_sd,
 output wire port_tran_sd_dir,
 output wire [21:16] cram0_a,
 inout wire [15:0] cram0_dq,
 input wire cram0_wait,
 output wire cram0_clk,
 output wire cram0_adv_n,
 output wire cram0_cre,
 output wire cram0_ce0_n,
 output wire cram0_ce1_n,
 output wire cram0_oe_n,
 output wire cram0_we_n,
 output wire cram0_ub_n,
 output wire cram0_lb_n,
 output wire [21:16] cram1_a,
 inout wire [15:0] cram1_dq,
 input wire cram1_wait,
 output wire cram1_clk,
 output wire cram1_adv_n,
 output wire cram1_cre,
 output wire cram1_ce0_n,
 output wire cram1_ce1_n,
 output wire cram1_oe_n,
 output wire cram1_we_n,
 output wire cram1_ub_n,
 output wire cram1_lb_n,
 output wire [12:0] dram_a,
 output wire [1:0] dram_ba,
 inout wire [15:0] dram_dq,
 output wire [1:0] dram_dqm,
 output wire dram_clk,
 output wire dram_cke,
 output wire dram_ras_n,
 output wire dram_cas_n,
 output wire dram_we_n,
 output wire [16:0] sram_a,
 inout wire [15:0] sram_dq,
 output wire sram_oe_n,
 output wire sram_we_n,
 output wire sram_ub_n,
 output wire sram_lb_n,
 input wire vblank,
 output wire dbg_tx,
 input wire dbg_rx,
 output wire user1,
 input wire user2,
 inout wire aux_sda,
 output wire aux_scl,
 output wire vpll_feed,
 output wire [23:0] video_rgb,
 output wire video_rgb_clock,
 output wire video_rgb_clock_90,
 output wire video_de,
 output wire video_skip,
 output wire video_vs,
 output wire video_hs,
 output wire audio_mclk,
 input wire audio_adc,
 output wire audio_dac,
 output wire audio_lrck,
 output wire bridge_endian_little,
 input wire [31:0] bridge_addr,
 input wire bridge_rd,
 output wire [31:0] bridge_rd_data,
 input wire bridge_wr,
 input wire [31:0] bridge_wr_data,
 input wire [31:0] cont1_key,
 input wire [31:0] cont2_key,
 input wire [31:0] cont3_key,
 input wire [31:0] cont4_key,
 input wire [31:0] cont1_joy,
 input wire [31:0] cont2_joy,
 input wire [31:0] cont3_joy,
 input wire [31:0] cont4_joy,
 input wire [15:0] cont1_trig,
 input wire [15:0] cont2_trig,
 input wire [15:0] cont3_trig,
 input wire [15:0] cont4_trig
);
// Non-game interfaces disabled according to Pocket APF pin-direction contract.
 assign cart_tran_bank3=8'hzz;assign cart_tran_bank3_dir=1'b0;
 assign cart_tran_bank2=8'hzz;assign cart_tran_bank2_dir=1'b0;
 assign cart_tran_bank1=8'hzz;assign cart_tran_bank1_dir=1'b0;
 assign cart_tran_bank0=4'hf; assign cart_tran_bank0_dir=1'b1;
 assign cart_tran_pin30=1'b0;assign cart_tran_pin30_dir=1'bz;
 assign cart_pin30_pwroff_reset=1'b0;
 assign cart_tran_pin31=1'bz;assign cart_tran_pin31_dir=1'b0;
 assign port_ir_tx=1'b0;assign port_ir_rx_disable=1'b1;
 assign port_tran_so=1'bz;assign port_tran_so_dir=1'b0;
 assign port_tran_si=1'bz;assign port_tran_si_dir=1'b0;
 assign port_tran_sck=1'bz;assign port_tran_sck_dir=1'b0;
 assign port_tran_sd=1'bz;assign port_tran_sd_dir=1'b0;
 assign sram_a=17'd0;assign sram_dq=16'hzzzz;
 assign sram_oe_n=1'b1;assign sram_we_n=1'b1;assign sram_lb_n=1'b1;assign sram_ub_n=1'b1;
 assign dbg_tx=1'bz;assign user1=1'bz;assign aux_sda=1'bz;assign aux_scl=1'bz;assign vpll_feed=1'bz;

 wire clk,clk90,clk_mem,mclk,clock_ok,config_reset,board_reset,audio_locked,cram_clk_pll;
 expro02_pocket_clocks clocks(.refclk(clk_74a),.sys_clk(clk),.sys_clk90(clk90),
  .mem_clk(clk_mem),.mclk(mclk),.clock_ok(clock_ok),.config_reset(config_reset),.board_reset(board_reset),.audio_locked(audio_locked),.cram_clk(cram_clk_pll));
 wire [3:0] ps0_dst,ps1_dst;wire [2:0] ps0_dstep,ps1_dstep;wire [15:0] ps0_ddq,ps1_ddq;wire [1:0] ps0_dwhy,ps1_dwhy;wire [15:0] ps0_dat,ps0_dbcr,ps1_dat,ps1_dbcr;wire [14:0] ps0_wh,ps1_wh;wire ps0_rsk,ps0_wsk,ps1_rsk,ps1_wsk;wire [1:0] ps0_rdd,ps1_rdd;wire [15:0] ps0_qa,ps0_qb,ps0_qc,ps1_qa,ps1_qb,ps1_qc;
 wire memory_ready,sd_init,ps0_init,ps1_init,ps0_fault,ps1_fault;
 wire ps_fault=ps0_fault||ps1_fault;
 assign memory_ready=sd_init&&ps0_init&&ps1_init&&!ps_fault&&!board_reset;
 wire asset_start,asset_word_valid,asset_word_ready,asset_end,run_enable,run_status;
 wire [31:0] asset_word_addr,asset_word_data;
 wire setup_ready,asset_start_ready,asset_start_ready_status,board_fault,game_reset,guest_reset_active,av_warm_reset;
 wire host_fault,session_fault,av_fault;
 // P020 boot diagnostic vector (decoded in BOOT_DIAG_DECODE.txt)
 wire [15:0] ps0_dbcr1,ps0_ddidr,ps1_dbcr1,ps1_ddidr; wire [3:0] ps0_cal,ps1_cal;
 wire [59:0] ps0_codes={ps0_wh,ps0_qa[14:0],ps0_qb[14:0],ps0_qc[14:0]};
 // P026 slots (16 bits each, bit15 replaced by 1 in the reply): see decode_p026_log.py
 wire [159:0] boot_diag={
   1'b0,ps0_codes[14:0], 1'b0,ps0_codes[29:15], 1'b0,ps0_codes[44:30], 1'b0,ps0_codes[59:45],
   1'b0,ps0_dat[14:0], 1'b0,ps0_ddidr[14:0],
   1'b0,ps0_dbcr1[15],ps0_dbcr1[13:0], 1'b0,ps0_dbcr[15],ps0_dbcr[13:0],
   2'b0,ps0_dst,ps0_dstep,ps1_dst,ps1_dstep,
   1'b0,ps0_wsk,ps1_cal[1:0],ps0_cal,audio_locked,ps1_fault,ps0_fault,ps1_init,ps0_init,sd_init,board_reset,clock_ok};
 // Capture AV failure independently of game reset; raw av_fault is cleared
 // asynchronously by game_reset and otherwise forms a self-clearing loop.
 logic av_fault_latched;
 always_ff @(posedge clk or posedge board_reset) begin
  if(board_reset)av_fault_latched<=1'b0;
  else if(av_fault)av_fault_latched<=1'b1;
 end
 wire [7:0] board_metadata;
 wire dip1_wr,dip2_wr;wire [15:0] dip1_data,dip2_data,dip_current;
 wire [15:0] dsw1,dsw2,system_in;wire pause;
 expro02_pocket_apf #(.FIFO_AW(8),.BUILD_DATE(32'h20270105),.BUILD_ID(32'h45585002)) loader(
  .host_clk(clk_74a),.sys_clk(clk),.config_reset(config_reset),.clock_ok(clock_ok),
  .bridge_addr(bridge_addr),.bridge_wr_data(bridge_wr_data),.bridge_wr(bridge_wr),.bridge_rd(bridge_rd),
  .bridge_rd_data(bridge_rd_data),.bridge_endian_little(bridge_endian_little),
  .memory_ready(memory_ready),.board_start_ready(asset_start_ready),.board_start_ready_status(asset_start_ready_status),.board_setup_ready(setup_ready),
  .board_fault(board_fault||ps_fault||av_fault_latched),.board_guest_reset_active(guest_reset_active),
  .asset_start(asset_start),.asset_word_valid(asset_word_valid),.asset_word_ready(asset_word_ready),
  .asset_word_addr(asset_word_addr),.asset_word_data(asset_word_data),.asset_end(asset_end),.run_enable(run_enable),.run_status(run_status),
  .host_fault(host_fault),.session_fault(session_fault),.dip1_wr(dip1_wr),.dip2_wr(dip2_wr),
  .dip1_data(dip1_data),.dip2_data(dip2_data),.boot_diag(boot_diag));
 expro02_pocket_controls controls(.clk(clk),.host_clk(clk_74a),.reset(board_reset),
  .session_reset(!setup_ready),.game_active(run_status&&!av_warm_reset),.board_mode(board_metadata[3:0]),
  .cont1_key(cont1_key),.cont2_key(cont2_key),.dip1_wr(dip1_wr),.dip2_wr(dip2_wr),
  .dip1_data(dip1_data),.dip2_data(dip2_data),.dsw1(dsw1),.dsw2(dsw2),.system_in(system_in),.pause(pause),.dip_current(dip_current));
 wire ce_pix,hblank,vblank_i,hsync,vsync,out_ce,out_on,ce_sample;
 wire [8:0] hcount,vcount,out_x,out_y;
 wire [23:0] rgb_out;wire signed [19:0] pcm_out;
 wire [22:0] ext_a_addr,spr_addr;wire ext_a_we,ext_a_req,ext_a_new,ext_a_ack,ext_idle;
 wire [1:0] ext_a_be;wire [15:0] ext_a_din,ext_a_dout,spr_q;
 wire spr_req,spr_busy,spr_valid,spr_done;
 wire ps0_req,ps0_wr,ps0_ready,ps0_rsp,ps1_req,ps1_wr,ps1_ready,ps1_rsp;
 wire [16:0] ps0_addr,ps1_addr;wire [4:0] ps0_count;wire [7:0] ps1_count;wire [255:0] ps1_burst_wdata;
 wire [15:0] ps0_wdata,ps0_rdata,ps1_wdata,ps1_rdata;wire [1:0] ps0_be;
 expro02_pocket_board board(.clk(clk),.power_reset(board_reset),.memory_ready(memory_ready),
  .external_fault(ps_fault||session_fault||av_fault_latched),.run_enable(run_enable),.run_status(run_status),.asset_start(asset_start),
  .asset_word_valid(asset_word_valid),.asset_word_addr(asset_word_addr),.asset_word_data(asset_word_data),
  .asset_word_ready(asset_word_ready),.asset_end(asset_end),.setup_ready(setup_ready),
  .asset_start_ready(asset_start_ready),.asset_start_ready_status(asset_start_ready_status),.game_reset_out(game_reset),.guest_reset_active_out(guest_reset_active),.av_warm_reset_out(av_warm_reset),.fault(board_fault),.board_metadata(board_metadata),
  .video_rotate180(1'b0),.video_flip(1'b0),.pause(pause),.dsw1(dsw1),.dsw2(dsw2),.system_in(system_in),
  .ce_pix(ce_pix),.hblank(hblank),.vblank(vblank_i),.hsync(hsync),.vsync(vsync),.hcount(hcount),.vcount(vcount),
  .out_ce(out_ce),.out_on(out_on),.out_x(out_x),.out_y(out_y),.rgb_out(rgb_out),.pcm_out(pcm_out),.ce_sample(ce_sample),
  .ext_a_addr(ext_a_addr),.ext_a_we(ext_a_we),.ext_a_be(ext_a_be),.ext_a_din(ext_a_din),.ext_a_req(ext_a_req),
  .ext_a_new(ext_a_new),.ext_a_ack(ext_a_ack),.ext_a_dout(ext_a_dout),.ext_idle(ext_idle),
  .spr_addr(spr_addr),.spr_req(spr_req),.spr_busy(spr_busy),.spr_valid(spr_valid),.spr_q(spr_q),.spr_done(spr_done),
  .ps0_req(ps0_req),.ps0_wr(ps0_wr),.ps0_addr(ps0_addr),.ps0_count(ps0_count),.ps0_wdata(ps0_wdata),
  .ps0_be(ps0_be),.ps0_ready(ps0_ready),.ps0_rsp(ps0_rsp),.ps0_rdata(ps0_rdata),
  .ps1_req(ps1_req),.ps1_wr(ps1_wr),.ps1_addr(ps1_addr),.ps1_wdata(ps1_wdata),.ps1_ready(ps1_ready),
  .ps1_rsp(ps1_rsp),.ps1_rdata(ps1_rdata),.ps1_count(ps1_count),.ps1_burst_wdata(ps1_burst_wdata));
 expro02_pocket_sdram sdram(.clk(clk),.clk_mem(clk_mem),.clk_cap(clk90),.reset(board_reset),.ready(sd_init),
  .ext_a_addr(ext_a_addr),.ext_a_we(ext_a_we),.ext_a_be(ext_a_be),.ext_a_din(ext_a_din),.ext_a_req(ext_a_req),
  .ext_a_new(ext_a_new),.ext_a_ack(ext_a_ack),.ext_a_dout(ext_a_dout),.ext_idle(ext_idle),
  .spr_addr(spr_addr),.spr_req(spr_req),.spr_busy(spr_busy),.spr_valid(spr_valid),.spr_q(spr_q),.spr_done(spr_done),
  .dram_a(dram_a),.dram_ba(dram_ba),.dram_dq(dram_dq),.dram_dqm(dram_dqm),.dram_clk(dram_clk),
  .dram_cke(dram_cke),.dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n));
 expro02_pocket_psram_phy ps0(.clk(clk),.cram_clk_in(cram_clk_pll),.reset(board_reset),.req(ps0_req),.wr(ps0_wr),.addr(ps0_addr),
  .count({3'd0,ps0_count}),.wdata(ps0_wdata),.be(ps0_be),.ready(ps0_ready),.rsp(ps0_rsp),.rdata(ps0_rdata),
  .init_done(ps0_init),.fault(ps0_fault),.dbg_state(ps0_dst),.dbg_step(ps0_dstep),.dbg_dq(ps0_ddq),.dbg_why(ps0_dwhy),.dbg_atest(ps0_dat),.dbg_bcr(ps0_dbcr),.dbg_bcr1(ps0_dbcr1),.dbg_didr(ps0_ddidr),.dbg_cal(ps0_cal),.rd_skew_o(ps0_rsk),.rd_delay_o(ps0_rdd),.wr_skew_o(ps0_wsk),.dbg_wh(ps0_wh),.dbg_qa(ps0_qa),.dbg_qb(ps0_qb),.dbg_qc(ps0_qc),.cram_a(cram0_a),.cram_dq(cram0_dq),.cram_wait(cram0_wait),
  .cram_clk(cram0_clk),.cram_adv_n(cram0_adv_n),.cram_cre(cram0_cre),.cram_ce0_n(cram0_ce0_n),.cram_ce1_n(cram0_ce1_n),
  .cram_oe_n(cram0_oe_n),.cram_we_n(cram0_we_n),.cram_ub_n(cram0_ub_n),.cram_lb_n(cram0_lb_n),.burst_wdata(256'd0));
 expro02_pocket_psram_phy #(.MAX_ACTIVE_CYCLES(160)) ps1(.clk(clk),.cram_clk_in(cram_clk_pll),.reset(board_reset),.req(ps1_req),.wr(ps1_wr),.addr(ps1_addr),
  .count(ps1_count),.wdata(ps1_wdata),.be(2'b11),.ready(ps1_ready),.rsp(ps1_rsp),.rdata(ps1_rdata),
  .init_done(ps1_init),.fault(ps1_fault),.dbg_state(ps1_dst),.dbg_step(ps1_dstep),.dbg_dq(ps1_ddq),.dbg_why(ps1_dwhy),.dbg_atest(ps1_dat),.dbg_bcr(ps1_dbcr),.dbg_bcr1(ps1_dbcr1),.dbg_didr(ps1_ddidr),.dbg_cal(ps1_cal),.rd_skew_o(ps1_rsk),.rd_delay_o(ps1_rdd),.wr_skew_o(ps1_wsk),.dbg_wh(ps1_wh),.dbg_qa(ps1_qa),.dbg_qb(ps1_qb),.dbg_qc(ps1_qc),.cram_a(cram1_a),.cram_dq(cram1_dq),.cram_wait(cram1_wait),
  .cram_clk(cram1_clk),.cram_adv_n(cram1_adv_n),.cram_cre(cram1_cre),.cram_ce0_n(cram1_ce0_n),.cram_ce1_n(cram1_ce1_n),
  .cram_oe_n(cram1_oe_n),.cram_we_n(cram1_we_n),.cram_ub_n(cram1_ub_n),.cram_lb_n(cram1_lb_n),.burst_wdata(ps1_burst_wdata));
 // P019: one-cycle pipeline on the OKI mix output. The voice signal*vol sum is a
 // ~23 ns combinational chain at 48 MHz; sample strobe is delayed with it.
 // pcm path: OKI product reg (+1) and pcm_q (+1); strobe delayed by 2 to match.
 logic signed [19:0] pcm_q; logic [1:0] ce_sample_p; wire ce_sample_q=ce_sample_p[1];
 always_ff @(posedge clk) begin pcm_q<=pcm_out; ce_sample_p<={ce_sample_p[0],ce_sample}; end
 expro02_pocket_av av(.clk(clk),.reset(board_reset),.audio_locked(audio_locked),.game_reset(av_warm_reset),.clk90(clk90),.mclk(mclk),.out_ce(out_ce),.out_on(out_on),
  .out_x(out_x),.out_y(out_y),.rgb_out(rgb_out),.portrait(board_metadata[7]),.pcm_out(pcm_q),.ce_sample(ce_sample_q),
  .mute(pause),.video_rgb(video_rgb),.video_rgb_clock(video_rgb_clock),.video_rgb_clock_90(video_rgb_clock_90),
  .video_de(video_de),.video_skip(video_skip),.video_vs(video_vs),.video_hs(video_hs),
  .audio_mclk(audio_mclk),.audio_dac(audio_dac),.audio_lrck(audio_lrck),.contract_fault(av_fault));
endmodule
`default_nettype wire
