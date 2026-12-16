// OPTIONAL P005 sound SRAM alternate; not active baseline.
// SPDX-License-Identifier: GPL-3.0-or-later
// P005 assembled command-level Pocket platform, not installable core_top.
// Decoded APF request/complete and normalized 16-bit aperture writes belong
// to stable clk_host. No production descriptor until IMAGE_WORDS is qualified.
// Real physical SPI and PLL/APF pin shell remain separate signoff gates.
module zt_pocket_platform_p005 #(
 parameter integer IMAGE_WORDS=0,
 parameter [15:0] SLOT_ID=0,
 parameter integer HOST_TIMEOUT_CYCLES=1000000000
)(
 input wire clk_host,clk_sys,clk_video,clk_fwd,clk_cap,mclk_12m288,
 input wire cold_reset,pll_locked_async,audio_locked_async,
 input wire host_reset_n,dataslot_requestwrite,
 input wire [15:0] dataslot_requestwrite_id,
 input wire [31:0] dataslot_requestwrite_size,
 output wire dataslot_requestwrite_ack,dataslot_requestwrite_ok,
 input wire dataslot_allcomplete,
 output wire dataslot_allcomplete_ack,dataslot_allcomplete_ok,
 input wire host_word_valid,input wire [26:0] host_word_addr,input wire [15:0] host_word_data,
 input wire host_stream_fault,host_source_pending,host_ingress_config_valid,
 output wire host_word_ready,stream_permit,status_boot_done,status_setup_done,status_running,
 output wire reset_exit_allowed,platform_fault,
 input wire [31:0] pad1,pad2,pad3,pad4,
 input wire [15:0] dsw,system_config,
 input wire service_enable,menu_pause,flip_screen,
 inout wire [15:0] sram_dq,
 output wire [16:0] sram_a,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 inout wire [15:0] dram_dq,
 output wire [12:0] dram_a,
 output wire [1:0] dram_ba,dram_dqm,
 output wire dram_ras_n,dram_cas_n,dram_we_n,dram_clk,dram_cke,
 output wire audio_mclk,audio_lrck,audio_dac,
 output wire [23:0] video_rgb,
 output wire video_de,video_skip,video_hs,video_vs
);
 wire main_ready_host,main_fault_host,main_ready_sys,main_fault_sys;
 wire epoch_reset,reset_host,reset_sys,video_safe,audio_safe,audio_ready_host,audio_fault_host;
 zt_p005_clock_supervisor clocks(
 .clk_host(clk_host),.clk_sys(clk_sys),.clk_video(clk_video),.mclk_12m288(mclk_12m288),
 .cold_reset(cold_reset),.pll_locked_async(pll_locked_async),.audio_locked_async(audio_locked_async),
 .main_ready_host(main_ready_host),.main_fault_host(main_fault_host),
 .main_ready_sys(main_ready_sys),.main_fault_sys(main_fault_sys),.epoch_reset(epoch_reset),
 .reset_host(reset_host),.reset_sys(reset_sys),.reset_video(),.audio_reset(),
 .video_safe(video_safe),.audio_safe(audio_safe),.audio_ready_host(audio_ready_host),.audio_fault_host(audio_fault_host));
 wire fifo_ready,fifo_empty,fifo_host_up,fifo_sys_up,fifo_valid,fifo_pop;
 // Compact only when the legal loader address is a 24-bit aligned byte offset.
 localparam integer FIFO_ADDR_BITS=(IMAGE_WORDS>0 && IMAGE_WORDS<=8388608)?24:27;
 wire [FIFO_ADDR_BITS-1:0] fifo_addr_narrow,fifo_in_addr;
 wire [26:0] fifo_addr;
 generate if(FIFO_ADDR_BITS==24) begin: ingress_addr_compact
  assign fifo_in_addr={host_word_addr[23:1],host_word_addr[0]||(|host_word_addr[26:24])};
  // Illegal high addresses become odd; the exact loader compares aligned addresses.
  assign fifo_addr={3'b000,fifo_addr_narrow};
 end else begin: ingress_addr_full
  assign fifo_in_addr=host_word_addr;
  assign fifo_addr=fifo_addr_narrow;
 end endgenerate
 wire [15:0] fifo_data;
 wire begin_req,finish_req,begin_ack,finish_ack,begin_pulse,finish_pulse,begin_commit,finish_commit;
 wire begin_fault_host,finish_fault_host,begin_fault_sys,finish_fault_sys;
 wire admission_fault,storage_ready_sys,asset_valid_sys,load_fault_sys,game_reset_sys;
 wire transport_epoch_reset;
 wire adm_setup,adm_running,adm_wr_ack,adm_wr_ok,adm_complete_ack,adm_complete_ok;
 // Only independent stable clock owns host command status/admission.
 // SPI/parser itself must remain alive throughout the data epoch reset.
 // Coherent held status snapshot plus independent sticky fault crossing.
 wire ready_h,asset_h,fault_h,fifo_up_h,game_reset_h;
 zt_p010c_status_cdc status_cdc(
  .clk_sys(clk_sys),.clk_host(clk_host),.reset_sys(reset_sys),.reset_host(reset_host),
  .storage_ready_sys(storage_ready_sys),.asset_valid_sys(asset_valid_sys),
  .load_fault_sys(load_fault_sys),.fifo_sys_up(fifo_sys_up),.game_reset_sys(game_reset_sys),
  .ready_host(ready_h),.asset_host(asset_h),.fault_host(fault_h),
  .fifo_up_host(fifo_up_h),.game_reset_host(game_reset_h));
 wire command_fault=begin_fault_host||finish_fault_host;
 // Observe protocol violations on host edges, avoiding a combinational
 // fault/permit feedback loop. Invalid words never enter the FIFO.
 reg early_word_fault=0;
 always @(posedge clk_host or posedge reset_host)
  if(reset_host) early_word_fault<=0;
  else if(host_word_valid&&!stream_permit) early_word_fault<=1;
 wire combined_stream_fault=host_stream_fault||command_fault||early_word_fault;
 wire host_fault=admission_fault||combined_stream_fault;
 assign platform_fault=host_fault||main_fault_host||fault_h;
 // Stage composite host signals before ordinary asynchronous data sampling.
 reg host_fault_registered=0,audio_ready_registered=0;
 always @(posedge clk_host or posedge reset_host)
  if(reset_host) begin host_fault_registered<=0;audio_ready_registered<=0;end
  else begin host_fault_registered<=host_fault_registered||host_fault;
   audio_ready_registered<=audio_ready_host&&!audio_fault_host;end
 (* async_reg="true" *) reg [1:0] host_reset_s=0,host_fault_s=0,audio_ready_s=0;
 always @(posedge clk_sys or posedge reset_sys)
  if(reset_sys) begin host_reset_s<=0;host_fault_s<=0;audio_ready_s<=0;end
  else begin host_reset_s<={host_reset_s[0],host_reset_n};host_fault_s<={host_fault_s[0],host_fault_registered};
   audio_ready_s<={audio_ready_s[0],audio_ready_registered};end
 wire external_fault_sys=host_fault_s[1]||begin_fault_sys||finish_fault_sys;
 wire transport_ready=main_ready_host&&!reset_host&&ready_h&&!fault_h&&fifo_up_h&&fifo_host_up&&host_ingress_config_valid;
 assign host_word_ready=stream_permit&&fifo_ready&&!platform_fault;
 // FIFO source valid honors permit and external sticky fault; physical SPI
 // overflow/invalid addresses are the serializer's responsibility.
 zt_pocket_async_ingress_p005 #(.ADDR_BITS(FIFO_ADDR_BITS)) ingress(.cold_reset(epoch_reset),.clk_host(clk_host),
 .in_valid(host_word_valid&&stream_permit&&!platform_fault),.in_ready(fifo_ready),
 .in_addr(fifo_in_addr),.in_data(host_word_data),.host_empty(fifo_empty),.host_epoch_up(fifo_host_up),
 .clk_sys(clk_sys),.out_valid(fifo_valid),.out_ready(fifo_pop),.out_addr(fifo_addr_narrow),.out_data(fifo_data),.sys_epoch_up(fifo_sys_up));
 zt_p005_command_cdc begin_cross(epoch_reset,clk_host,clk_sys,begin_req,begin_ack,begin_fault_host,begin_pulse,begin_commit,begin_fault_sys);
 zt_p005_command_cdc finish_cross(epoch_reset,clk_host,clk_sys,finish_req,finish_ack,finish_fault_host,finish_pulse,finish_commit,finish_fault_sys);
 zt_pocket_apf_admission_p005 #(.IMAGE_WORDS(IMAGE_WORDS),.SLOT_ID(SLOT_ID),.TIMEOUT_CYCLES(HOST_TIMEOUT_CYCLES)) admission(
 .clk_host(clk_host),.cold_reset(reset_host),.transport_ready(transport_ready),.host_reset_n(host_reset_n),
 .dataslot_requestwrite(dataslot_requestwrite),.dataslot_requestwrite_id(dataslot_requestwrite_id),
 .dataslot_requestwrite_size(dataslot_requestwrite_size),.dataslot_requestwrite_ack(adm_wr_ack),
 .dataslot_requestwrite_ok(adm_wr_ok),.dataslot_allcomplete(dataslot_allcomplete),
 .dataslot_allcomplete_ack(adm_complete_ack),.dataslot_allcomplete_ok(adm_complete_ok),
 .begin_req(begin_req),.begin_commit_ack(begin_ack),.finish_req(finish_req),.finish_commit_ack(finish_ack),
 .stream_word_accepted(host_word_valid&&host_word_ready),.stream_fault(combined_stream_fault),
 .fifo_host_empty(fifo_empty),.ingress_source_pending(host_source_pending),.loader_asset_valid(asset_h&&!fault_h),.loader_fault(fault_h),
 .stream_permit(stream_permit),.status_boot_done(status_boot_done),.status_setup_done(adm_setup),
 .status_running(adm_running),.reset_exit_allowed(reset_exit_allowed),.admission_fault(admission_fault));
 // Host parser is alive even when a clock fault holds the data epoch reset.
 assign dataslot_requestwrite_ack=adm_wr_ack||(main_fault_host&&dataslot_requestwrite);
 assign dataslot_requestwrite_ok=adm_wr_ok&&!main_fault_host;
 assign dataslot_allcomplete_ack=adm_complete_ack||(main_fault_host&&dataslot_allcomplete);
 assign dataslot_allcomplete_ok=adm_complete_ok&&!main_fault_host;
 assign status_setup_done=adm_setup||(adm_running&&game_reset_h);
 assign status_running=adm_running&&!game_reset_h;
 wire [31:0] p1_sys,p2_sys,p3_sys,p4_sys;
 wire [15:0] dsw_sys,config_sys;
 wire service_sys,menu_sys,flip_sys;
 zt_p005_control_mailbox #(.WIDTH(163)) control_cdc(
 .cold_reset(epoch_reset),.clk_host(clk_host),.clk_sys(clk_sys),
 .host_control({pad1,pad2,pad3,pad4,dsw,system_config,service_enable,menu_pause,flip_screen}),
 .sys_control({p1_sys,p2_sys,p3_sys,p4_sys,dsw_sys,config_sys,service_sys,menu_sys,flip_sys}));
 wire raw_am,raw_al,raw_ad,raw_de,raw_skip,raw_hs,raw_vs;
 wire [23:0] raw_rgb;
 zt_pocket_subsystem_p005 #(.IMAGE_WORDS(IMAGE_WORDS)) native(
 .clk_sys(clk_sys),.clk_video(clk_video),.clk_fwd(clk_fwd),.clk_cap(clk_cap),.mclk_12m288(mclk_12m288),
 .cold_reset_common(epoch_reset),.cold_reset_sys(reset_sys),.pll_locked(main_ready_sys),
 .clock_fault_sticky(main_fault_sys),.external_fault(external_fault_sys),
 .audio_locked(audio_ready_s[1]),.host_reset(!host_reset_s[1]),.independent_host_fault(platform_fault),
 .begin_load(begin_pulse),.finish_load(finish_pulse),.in_valid(fifo_valid),
 .in_address(fifo_addr),.in_data(fifo_data),.in_ready(fifo_pop),.asset_valid(asset_valid_sys),
 .load_fault(load_fault_sys),.game_reset(game_reset_sys),.begin_commit(begin_commit),.finish_commit(finish_commit),
 .storage_ready(storage_ready_sys),.transport_epoch_reset(transport_epoch_reset),
 .pad1(p1_sys),.pad2(p2_sys),.pad3(p3_sys),.pad4(p4_sys),.service_enable(service_sys),
 .dsw(dsw_sys),.system_config(config_sys),.menu_pause(menu_sys),.flip_screen(flip_sys),
 .sram_dq(sram_dq),.sram_a(sram_a),.sram_oe_n(sram_oe_n),
 .sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
 .dram_dq(dram_dq),.dram_a(dram_a),.dram_ba(dram_ba),.dram_dqm(dram_dqm),
 .dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n),.dram_clk(dram_clk),.dram_cke(dram_cke),
 .audio_mclk(raw_am),.audio_lrck(raw_al),.audio_dac(raw_ad),
 .video_rgb(raw_rgb),.video_de(raw_de),.video_skip(raw_skip),.video_hs(raw_hs),.video_vs(raw_vs));
 // Independent fault still asserts with a stopped destination clock,
 // but deassertion now occurs only on that output domain's clock.
 wire video_fault_local;
 zt_p005_reset_release av_video_fault(clk_video,platform_fault,video_fault_local);
 (* async_reg="true" *) reg [1:0] av_audio_fault=2'b11;
 always @(negedge mclk_12m288 or posedge platform_fault)
  if(platform_fault) av_audio_fault<=2'b11;
  else av_audio_fault<={av_audio_fault[0],1'b0};
 zt_p005_av_safe av_clamp(.video_safe(video_safe||video_fault_local),.audio_safe(audio_safe||av_audio_fault[1]),
 .raw_video_rgb(raw_rgb),.raw_video_de(raw_de),.raw_video_skip(raw_skip),.raw_video_hs(raw_hs),.raw_video_vs(raw_vs),
 .raw_audio_mclk(raw_am),.raw_audio_lrck(raw_al),.raw_audio_dac(raw_ad),
 .video_rgb(video_rgb),.video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs),
 .audio_mclk(audio_mclk),.audio_lrck(audio_lrck),.audio_dac(audio_dac));
endmodule

// A coherent status mailbox, clocked in the reverse direction to the pad
// mailbox. Ready/asset/FIFO/run bits are delivered as one stable bundle;
// sticky fault has a separate two-stage fast path and dominates host status.
// Async assertion and local release of a common epoch reset are retained.
module zt_p010c_status_cdc(
 input wire clk_sys,clk_host,reset_sys,reset_host,
 input wire storage_ready_sys,asset_valid_sys,load_fault_sys,fifo_sys_up,game_reset_sys,
 output wire ready_host,asset_host,fault_host,fifo_up_host,game_reset_host
);
 reg ready_src=0,asset_src=0,fault_src=0,fifo_up_src=0,running_src=0;
 always @(posedge clk_sys) begin
  if(reset_sys) begin ready_src<=0;asset_src<=0;fault_src<=0;fifo_up_src<=0;running_src<=0;end
  else begin
   fault_src<=fault_src||load_fault_sys;
   ready_src<=storage_ready_sys&&!load_fault_sys&&!fault_src;
   asset_src<=asset_valid_sys&&storage_ready_sys&&!load_fault_sys&&!fault_src;
   fifo_up_src<=fifo_sys_up;running_src<=!game_reset_sys&&!load_fault_sys&&!fault_src;
  end
 end
 wire [3:0] status_h;
 zt_p005_control_mailbox #(.WIDTH(4)) status_mailbox(
  .cold_reset(reset_sys||reset_host),.clk_host(clk_sys),.clk_sys(clk_host),
  .host_control({ready_src,asset_src,fifo_up_src,running_src}),.sys_control(status_h));
 (* async_reg="true", altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg [1:0] fault_h=0;
 always @(posedge clk_host or posedge reset_host)
  if(reset_host) fault_h<=0;
  else fault_h<={fault_h[0],fault_src};
 assign fault_host=fault_h[1];
 assign ready_host=status_h[3]&&!fault_host&&!reset_host;
 assign asset_host=status_h[2]&&ready_host;
 assign fifo_up_host=status_h[1]&&!fault_host&&!reset_host;
 assign game_reset_host=!status_h[0]||fault_host||reset_host;
endmodule
