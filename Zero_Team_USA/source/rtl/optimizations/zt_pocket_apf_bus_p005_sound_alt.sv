// OPTIONAL P005 sound SRAM alternate; not active baseline.
// P005 APF decoded bridge bus assembly, for forthcoming stock apf_top/core_top.
// This preserves the guarded APF parser and ties off optional host features.
// FPGA cold configuration initializes the command parser; physical OS reset
// is its own 0010, not an image-epoch rearm. No arbitrary hot reconfiguration.
// IMAGE_WORDS=0 deliberately prevents installable config/slot advertisement.
module zt_pocket_apf_bus_p005 #(
 parameter integer IMAGE_WORDS=0,
 parameter [15:0] SLOT_ID=0,
 parameter [31:0] APERTURE_BASE=32'h10000000,
 parameter BRIDGE_LITTLE=1'b0
)(
 input wire clk_host,clk_sys,clk_video,clk_fwd,clk_cap,mclk_12m288,
 input wire cold_reset,pll_locked_async,audio_locked_async,
 input wire [31:0] bridge_addr,bridge_wr_data,
 input wire bridge_rd,bridge_wr,
 output wire [31:0] bridge_rd_data,
 input wire [31:0] pad1,pad2,pad3,pad4,
 input wire [15:0] dsw,system_config,
 input wire service_enable,flip_screen,
 output wire platform_fault,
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
 wire [31:0] cmd_rd_data;
 wire host_reset_n,exit_allowed,boot,setup,running,menu_pause;
 wire read_req,write_req,write_ack,write_ok,complete,complete_ack,complete_ok;
 wire [15:0] write_id;wire [31:0] write_size;
 assign bridge_rd_data=(bridge_addr[31:24]==8'hf8)?cmd_rd_data:32'h0;
 zt_core_bridge_cmd_guarded_p005 commands(
 .clk(clk_host),.reset_n(host_reset_n),.reset_exit_allowed(exit_allowed),.bridge_endian_little(BRIDGE_LITTLE),
 .bridge_addr(bridge_addr),.bridge_rd(bridge_rd),.bridge_rd_data(cmd_rd_data),.bridge_wr(bridge_wr),.bridge_wr_data(bridge_wr_data),
 .status_boot_done(boot),.status_setup_done(setup),.status_running(running),
 .dataslot_requestread(read_req),.dataslot_requestread_id(),.dataslot_requestread_ack(read_req),.dataslot_requestread_ok(1'b0),
 .dataslot_requestwrite(write_req),.dataslot_requestwrite_id(write_id),.dataslot_requestwrite_size(write_size),
 .dataslot_requestwrite_ack(write_ack),.dataslot_requestwrite_ok(write_ok),
 .dataslot_update(),.dataslot_update_id(),.dataslot_update_size(),.dataslot_allcomplete(complete),
 .dataslot_allcomplete_ack(complete_ack),.dataslot_allcomplete_ok(complete_ok),
 .rtc_epoch_seconds(),.rtc_date_bcd(),.rtc_time_bcd(),.rtc_valid(),
 .savestate_supported(1'b0),.savestate_addr(32'd0),.savestate_size(32'd0),.savestate_maxloadsize(32'd0),
 .osnotify_inmenu(menu_pause),.savestate_start(),.savestate_start_ack(1'b0),.savestate_start_busy(1'b0),
 .savestate_start_ok(1'b0),.savestate_start_err(1'b0),.savestate_load(),.savestate_load_ack(1'b0),
 .savestate_load_busy(1'b0),.savestate_load_ok(1'b0),.savestate_load_err(1'b0),
 .target_dataslot_read(1'b0),.target_dataslot_write(1'b0),.target_dataslot_getfile(1'b0),.target_dataslot_openfile(1'b0),
 .target_dataslot_ack(),.target_dataslot_done(),.target_dataslot_err(),.target_dataslot_id(16'd0),
 .target_dataslot_slotoffset(32'd0),.target_dataslot_bridgeaddr(32'd0),.target_dataslot_length(32'd0),
 .target_buffer_param_struct(32'd0),.target_buffer_resp_struct(32'd0),
 .datatable_addr(10'd0),.datatable_wren(1'b0),.datatable_data(32'd0),.datatable_q());
 wire stream_permit,word_valid,word_ready,source_pending,stream_fault,config_valid;
 wire [26:0] word_addr;
 wire [15:0] word_data;
 zt_pocket_apf_dword_ingress_p005 #(.IMAGE_WORDS(IMAGE_WORDS),.APERTURE_BASE(APERTURE_BASE),.BRIDGE_LITTLE(BRIDGE_LITTLE)) aperture(
 .clk_host(clk_host),.cold_reset(cold_reset),.stream_permit(stream_permit),.apf_allcomplete(complete),
 .bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_wr_data(bridge_wr_data),
 .out_valid(word_valid),.out_ready(word_ready),.out_addr(word_addr),.out_data(word_data),
 .source_pending(source_pending),.stream_fault(stream_fault),.aperture_selected(),.config_valid(config_valid));
 zt_pocket_platform_p005 #(.IMAGE_WORDS(IMAGE_WORDS),.SLOT_ID(SLOT_ID)) platform(
 .clk_host(clk_host),.clk_sys(clk_sys),.clk_video(clk_video),.clk_fwd(clk_fwd),.clk_cap(clk_cap),.mclk_12m288(mclk_12m288),
 .cold_reset(cold_reset),.pll_locked_async(pll_locked_async),.audio_locked_async(audio_locked_async),
 .host_reset_n(host_reset_n),.dataslot_requestwrite(write_req),.dataslot_requestwrite_id(write_id),
 .dataslot_requestwrite_size(write_size),.dataslot_requestwrite_ack(write_ack),.dataslot_requestwrite_ok(write_ok),
 .dataslot_allcomplete(complete),.dataslot_allcomplete_ack(complete_ack),.dataslot_allcomplete_ok(complete_ok),
 .host_word_valid(word_valid),.host_word_addr(word_addr),.host_word_data(word_data),
 .host_stream_fault(stream_fault),.host_source_pending(source_pending),.host_ingress_config_valid(config_valid),
 .host_word_ready(word_ready),.stream_permit(stream_permit),.status_boot_done(boot),.status_setup_done(setup),.status_running(running),
 .reset_exit_allowed(exit_allowed),.platform_fault(platform_fault),
 .pad1(pad1),.pad2(pad2),.pad3(pad3),.pad4(pad4),.dsw(dsw),.system_config(system_config),
 .service_enable(service_enable),.menu_pause(menu_pause),.flip_screen(flip_screen),
 .sram_dq(sram_dq),.sram_a(sram_a),.sram_oe_n(sram_oe_n),
 .sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
 .dram_dq(dram_dq),.dram_a(dram_a),.dram_ba(dram_ba),.dram_dqm(dram_dqm),.dram_ras_n(dram_ras_n),
 .dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n),.dram_clk(dram_clk),.dram_cke(dram_cke),
 .audio_mclk(audio_mclk),.audio_lrck(audio_lrck),.audio_dac(audio_dac),
 .video_rgb(video_rgb),.video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs));
endmodule
