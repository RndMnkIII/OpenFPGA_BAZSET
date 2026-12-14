// SPDX-License-Identifier: GPL-3.0-or-later
// Physical openFPGA wrapper for the original Japanese Irem M77 hardware path.
// 48MHz board/video, 96MHz SDRAM, independent 12.288MHz audio.
module m77_pocket_glue(
 input wire host_clk,host_reset_n,input wire [31:0] bridge_addr,bridge_data,input wire bridge_wr,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output wire slot_ack,slot_ok,input wire allcomplete,
 input wire [31:0] pad1,pad2,input wire in_menu,
 output wire boot_done,setup_done,error,
 output wire [23:0] video_rgb,output wire video_rgb_clock,video_rgb_clock_90,
 output wire video_de,video_skip,video_hs,video_vs,
 output wire audio_mclk,audio_lrck,audio_dac,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,inout wire [15:0] dram_dq,
 output wire [1:0] dram_dqm,output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n
);
 wire [2:0] clocks;
 wire locked,aud_locked,mem_ready;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("normal"),.number_of_clocks(3),
  .output_clock_frequency0("48.000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .output_clock_frequency1("48.000 MHz"),.phase_shift1("5208 ps"),.duty_cycle1(50),
  .output_clock_frequency2("96.000 MHz"),.phase_shift2("0 ps"),.duty_cycle2(50),
  .pll_type("General"),.pll_subtype("General"))
 game_pll(.refclk(host_clk),.rst(1'b0),.outclk(clocks),.locked(locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("normal"),.number_of_clocks(1),.output_clock_frequency0("12.288 MHz"),
  .phase_shift0("0 ps"),.duty_cycle0(50),.pll_type("General"),.pll_subtype("General"))
 audio_pll(.refclk(host_clk),.rst(1'b0),.outclk(audio_mclk),.locked(aud_locked),.fboutclk(),.fbclk(1'b0));
 wire board_clk=clocks[0],mem_clk=clocks[2];
 assign video_rgb_clock=clocks[0];assign video_rgb_clock_90=clocks[1];
 (* async_reg="true" *) reg [1:0] host_lock=0;
 always @(posedge host_clk or negedge locked)if(!locked)host_lock<=0;else host_lock<={host_lock[0],mem_ready&&aud_locked};
 assign boot_done=host_lock[1];
 wire write_valid,write_ready,write_idle,mem_fault,run_host;
 wire [31:0] write_data,write_index;
 apf_word_loader #(.WORDS(245760),.AB(12)) stream(
  .host_clk(host_clk),.board_clk(mem_clk),.reset_n(boot_done),.host_run(host_reset_n),
  .slot_req(slot_req),.slot_id(slot_id),.slot_size(slot_size),.slot_ack(slot_ack),.slot_ok(slot_ok),
  .bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),.allcomplete(allcomplete),
  .word_valid(write_valid),.word_data(write_data),.word_index(write_index),.word_ready(write_ready),
  .sink_idle(write_idle),.sink_error(mem_fault),.setup_done(setup_done),.running(run_host),.load_error(error));
 wire read_req,read_accept,read_valid,read_idle,range_error;
 wire [17:0] read_addr;
 wire [31:0] read_data;
 m77_sdram_pins memory(mem_clk,board_clk,locked,boot_done,
  write_valid,write_index,write_data,write_ready,write_idle,
  read_req,read_addr,read_accept,read_valid,read_data,mem_ready,mem_fault,
  dram_a,dram_ba,dram_dq,dram_dqm,dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n);
 wire [33:0] controls;
 m62_pocket_mailbox #(.W(34)) ctrl_mail(.src_clk(host_clk),.dst_clk(board_clk),.reset(!boot_done),
  .src_data({run_host,in_menu,pad2[15:0],pad1[15:0]}),.dst_data(controls));
 (* async_reg="true" *) reg [1:0] br=0;
 always @(posedge board_clk or negedge boot_done)
  if(!boot_done)br<=0;else br<={br[0],1'b1};
 wire board_reset=!br[1],run=controls[33];
 wire [5:0] p1_n,p2_n;wire [3:0] start_n,coin_n;wire service_n,pause_n;
 m77_controls inputs(board_clk,board_reset,run,controls[32],controls[15:0],controls[31:16],p1_n,p2_n,start_n,coin_n,service_n,pause_n);
 wire [4:0] red,green,blue;
 wire h_active,v_active,hs,vs,ce;
 wire signed [15:0] fm_l,fm_r;wire signed [7:0] pcm;
 m77_native_board board(board_clk,board_reset,run,p1_n,p2_n,start_n,coin_n,service_n,pause_n,16'hd5ff,
  red,green,blue,h_active,v_active,hs,vs,ce,fm_l,fm_r,pcm,
  read_req,read_addr,read_accept,read_valid,read_data,read_idle,range_error,
  mem_clk,write_valid&&write_ready,write_index,write_data);
 m77_video_out video(board_clk,board_reset,run,ce,h_active,v_active,hs,vs,red,green,blue,
  video_rgb,video_de,video_skip,video_hs,video_vs);
 wire signed [15:0] mixed;
 wire [15:0] audio_sample;
 m77_audio_mix mix(board_clk,board_reset,run&&pause_n,fm_l,fm_r,pcm,mixed);
 m62_pocket_mailbox #(.W(16)) audio_mail(.src_clk(board_clk),.dst_clk(audio_mclk),.reset(!boot_done),
  .src_data((run&&pause_n)?mixed:16'd0),.dst_data(audio_sample));
 m62_pocket_i2s i2s(.mclk(audio_mclk),.reset(!aud_locked),.pcm(audio_sample),.lrck(audio_lrck),.dac(audio_dac));
endmodule


