// Modified 2026-12-10 by Javier (RndMnkIII): Exports video signals to the new packbang_analogizer_video module. Analogizer support only; core logic unchanged. See Analogizer.md.
// SPDX-License-Identifier: GPL-3.0-only
// Pocket game integration, separated from board PLL/APF physical shell.
module packbang_pocket_system(
 input wire host_clk,clk_sys,clk_sdram_fast,clk_sdram_ps,clk_audio,
 input wire config_reset,pll_locked,host_running,
 input wire request_write,input wire [15:0] slot_id,input wire [31:0] slot_size,
 input wire host_wr,input wire [31:0] host_addr,host_data,input wire allcomplete,
 input wire [31:0] pad1,pad2,
 output wire request_ack,request_ok,boot_done,setup_done,
 output wire [31:0] debug_word,
 output wire [16:0] sram_a,inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,dram_dqm,
 inout wire [15:0] dram_dq,output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n,
 output wire [23:0] video_rgb,output wire video_de,video_skip,video_hs,video_vs,
 output wire audio_lrck,audio_dac,
 // Analogizer-only analog video tap (see packbang_analogizer_video.sv).
 output wire ana_ce,ana_hs,ana_vs,ana_hblank,ana_vblank,output wire [23:0] ana_rgb
);
 wire host_reset,sys_reset,audio_reset;
 // The raw POR/lock-loss signal enters only local reset conditioners.
 packbang_pocket_reset_sync rst_host(host_clk,config_reset,host_reset);
 packbang_pocket_reset_sync rst_sys(clk_sys,config_reset,sys_reset);
 packbang_pocket_reset_sync rst_audio(clk_audio,config_reset,audio_reset);
 wire iwait,iw,dl,drained,loader_error,sys_error,admitted;
 wire [26:0] ia;wire [15:0] id;
 wire [23:0] host_bytes,sys_bytes;
 wire [7:0] boot_diag,vector_trace;
 wire cpu_address_error;wire [23:0] cpu_fault_address;
 wire [3:0] cpu_trace;
 wire [63:0] cpu_words;
 wire rom_loaded,overflow;
 (* async_reg="true" *) reg [1:0] mem_h=0,rom_h=0,err_h=0,run_s=0;
 always @(posedge host_clk or posedge host_reset)begin
  if(host_reset)begin mem_h<=0;rom_h<=0;err_h<=0;end
  else begin
   mem_h<={mem_h[0],boot_diag[1]};
   rom_h<={rom_h[0],rom_loaded&&drained&&!sys_error};
   err_h<={err_h[0],overflow||sys_error};
  end
 end
 always @(posedge clk_sys or posedge sys_reset)
  if(sys_reset)run_s<=0;else run_s<={run_s[0],host_running};
 assign boot_done=mem_h[1]&&!host_reset&&!err_h[1];
 assign setup_done=boot_done&&rom_h[1]&&!loader_error;
 packbang_pocket_loader loader(.host_clk(host_clk),.sys_clk(clk_sys),.config_reset(config_reset),
  .boot_ready(boot_done),.host_running(host_running),.request_write(request_write),
  .slot_id(slot_id),.slot_size(slot_size),.host_wr(host_wr),.host_addr(host_addr),
  .host_data(host_data),.allcomplete(allcomplete),.request_ack(request_ack),
  .request_ok(request_ok),.admitted(admitted),.host_error(loader_error),
  .ioctl_wait(iwait),.download(dl),.ioctl_wr(iw),.ioctl_addr(ia),.ioctl_dout(id),
  .drained(drained),.sys_error(sys_error),.host_bytes(host_bytes),.sys_bytes(sys_bytes));
 wire base_reset=sys_reset||!run_s[1]||!drained||!rom_loaded||overflow||sys_error;
 wire paused;wire [6:0] p1,p2;
 wire start1,start2,coin1,coin2,service1;
 wire retry_reset;wire [2:0] capture_sel,capture_active;wire exhausted;
 wire game_reset=base_reset||retry_reset;
 packbang_pocket_controls pads(.host_clk(host_clk),.sys_clk(clk_sys),.config_reset(config_reset),
  .game_reset(game_reset),.pad1(pad1),.pad2(pad2),.p1(p1),.p2(p2),
  .start1(start1),.start2(start2),.coin1(coin1),.coin2(coin2),.service1(service1),.paused(paused));
 wire [7:0] dip1,dip2;
 berlinwall_mame_dip_status dips(.difficulty(2'd0),.language(2'd0),.coin_a(3'd0),.coin_b(3'd0),
  .timer_slow(1'b0),.free_play_on(1'b0),.demo_sounds_off(1'b0),.service_on(1'b0),.flip_on(1'b0),.dsw1(dip1),.dsw2(dip2));
 berlinwall_boot_capture_autoretry auto_capture(.clk_sys(clk_sys),.pll_locked(!sys_reset),
  .rom_loaded(rom_loaded),.mem_ready(boot_diag[1]),.cpu_advanced(cpu_trace[0]&&cpu_words[21]&&(&vector_trace)),
  .external_game_reset(base_reset),.user_capture_mode(2'd0),.sdram_capture_sel(capture_sel),
  .game_retry_reset(retry_reset),.active_phase(capture_active),.exhausted(exhausted));
 wire pv,pde;wire [7:0] px,py;wire [23:0] prgb;wire signed [15:0] pcm;wire unused_cs;
 berlinwall_mister_game_soc #(.SYS_HZ(49218750),.SDR_AW(25)) game(
  .clk_sys(clk_sys),.clk_sdram_fast(clk_sdram_fast),.clk_sdram_ps(clk_sdram_ps),
  .pll_locked(!sys_reset),.pll_locked_raw(pll_locked),.core_reset(game_reset),.paused(paused),
  .crt_enable(1'b0),.crt_dv_lock(1'b0),.crt_hpos(7'd0),.crt_vpos(5'd0),.crt_hsize(6'd0),.crt_vsize(5'd0),
  .sdram_capture_delay(capture_sel),.ioctl_download(dl),.ioctl_wr(iw),.ioctl_index(16'd0),
  .ioctl_dout(id),.ioctl_addr(ia),.ioctl_wait(iwait),.loader_overflow(overflow),.rom_loaded(rom_loaded),
  .boot_diag(boot_diag),.cpu_address_error(cpu_address_error),.cpu_fault_address(cpu_fault_address),.bw1092_reset_vector_trace(vector_trace),.bw1092_cpu_trace(cpu_trace),.diag_cpu_words(cpu_words),
  .player1_pressed(p1),.player2_pressed(p2),.start1(start1),.start2(start2),.coin1(coin1),.coin2(coin2),
  .service_dip(1'b0),.tilt(1'b0),.service1(service1),.dip1(dip1),.dip2(dip2),
  .pixel_valid(pv),.pixel_de(pde),.pixel_x(px),.pixel_y(py),.pixel_rgb(prgb),.mono_audio(pcm),
  .pocket_sram_a(sram_a),.pocket_sram_dq(sram_dq),.pocket_sram_oe_n(sram_oe_n),.pocket_sram_we_n(sram_we_n),
  .pocket_sram_ub_n(sram_ub_n),.pocket_sram_lb_n(sram_lb_n),
  .SDRAM_CLK(dram_clk),.SDRAM_CKE(dram_cke),.SDRAM_nCS(unused_cs),.SDRAM_nRAS(dram_ras_n),
  .SDRAM_nCAS(dram_cas_n),.SDRAM_nWE(dram_we_n),.SDRAM_BA(dram_ba),.SDRAM_A(dram_a),
  .SDRAM_DQMH(dram_dqm[1]),.SDRAM_DQML(dram_dqm[0]),.SDRAM_DQ(dram_dq));
 wire video_locked,frame_started,video_fault;
 packbang_pocket_video video(.clk_sys(clk_sys),.reset(sys_reset),.source_valid(pv),
  .source_de(pde),.rgb_ready(!game_reset),.source_x(px),.source_y(py),.source_rgb(prgb),
  .rgb(video_rgb),.de(video_de),.skip(video_skip),.hs(video_hs),.vs(video_vs),
  .locked(video_locked),.frame_started(frame_started),.alignment_fault(video_fault));
 packbang_analogizer_video ana_video(.clk_sys(clk_sys),.reset(sys_reset),.source_valid(pv),
  .source_de(pde),.rgb_ready(!game_reset),.source_x(px),.source_y(py),.source_rgb(prgb),
  .ce(ana_ce),.hs(ana_hs),.vs(ana_vs),.hblank(ana_hblank),.vblank(ana_vblank),.rgb(ana_rgb));
 wire [15:0] audio_sample;
 packbang_pocket_mailbox #(.W(16)) pcm_mail(.src_clk(clk_sys),.dst_clk(clk_audio),.reset(config_reset),
  .src_data((game_reset||paused)?16'd0:pcm),.dst_data(audio_sample));
 packbang_pocket_i2s audio(.mclk(clk_audio),.reset(audio_reset),.pcm(audio_sample),.lrck(audio_lrck),.dac(audio_dac));
 // Passive APF read-only status; no overlay, game feedback, extra credits or RAM.
 wire [31:0] debug_normal={8'hb1,boot_diag,vector_trace,cpu_trace,exhausted,video_fault,frame_started,paused};
 wire [31:0] debug_sys;
 packbang_first_address_fault fault(.clk(clk_sys),.config_reset(sys_reset),.fault(cpu_address_error),.address(cpu_fault_address),.normal(debug_normal),.debug(debug_sys));
 packbang_pocket_mailbox #(.W(32)) debug_mail(.src_clk(clk_sys),.dst_clk(host_clk),.reset(config_reset),.src_data(debug_sys),.dst_data(debug_word));
endmodule

// 48kHz I2S at 12.288 MHz MCLK, 32-bit slots, 16-bit signed mono to both channels.
module packbang_pocket_i2s(input wire mclk,reset,input wire [15:0] pcm,
 output reg lrck=1,output reg dac=0);
 reg [7:0] count=0;reg [15:0] sample=0;
 wire [4:0] bitnum=count[6:2];
 always @(negedge mclk)begin
  if(reset)begin count<=0;sample<=0;lrck<=1;dac<=0;end
  else begin count<=count+1'b1;
   if(count[1:0]==2'b11)begin
    lrck<=count[7];if(count==8'd3)sample<=pcm;
    if(bitnum>=1&&bitnum<=16)dac<=sample[16-bitnum];else dac<=0;
   end
  end
 end
endmodule

// Passive first fault only. Never drives game reset, bus or renderer.
// E3xxxxxx = actual FX68K internal address-error, 24-bit offending byte address.
// Retain first fault over game reset and pause; clear only config reset.
module packbang_first_address_fault(
 input wire clk,config_reset,fault,input wire [23:0] address,
 input wire [31:0] normal,output wire [31:0] debug
);
 reg seen=0; reg [23:0] first_address=0;
 always @(posedge clk)begin
  if(config_reset)begin seen<=0; first_address<=0; end
  else if(fault&&!seen)begin seen<=1;first_address<=address;end
 end
 assign debug=seen?{8'he3,first_address}:normal;
endmodule
