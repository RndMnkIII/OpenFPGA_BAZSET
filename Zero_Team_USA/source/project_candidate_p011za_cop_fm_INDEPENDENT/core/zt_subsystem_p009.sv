// OPTIONAL P005 sound SRAM alternate; not active baseline.
// SPDX-License-Identifier: GPL-3.0-or-later
// P005 integrated board/memory-link candidate. The enclosing APF shell owns
// independent host supervisor, descriptor admission, CDC and physical pins.
// IMAGE_WORDS=0 remains fail-closed. Only cold reset enables another image.
module zt_pocket_subsystem_p005 #(
 parameter integer IMAGE_WORDS=0, parameter [2:0] SCALER_SLOT=0
)(
 input wire clk_sys,clk_video,clk_fwd,clk_cap,mclk_12m288,
 input wire cold_reset_common,cold_reset_sys,pll_locked,clock_fault_sticky,external_fault,
 input wire audio_locked,host_reset,independent_host_fault,
 input wire begin_load,finish_load,in_valid,
 input wire [26:0] in_address,input wire [15:0] in_data,
 output wire in_ready,asset_valid,load_fault,game_reset,
 output wire begin_commit,finish_commit,storage_ready,transport_epoch_reset,
 input wire [31:0] pad1,pad2,pad3,pad4,
 input wire service_enable,
 input wire [15:0] dsw,system_config,
 input wire menu_pause,flip_screen,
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
 wire phy_ready,raw_asset_valid,loader_fault,epoch_fault,guard_epoch,guard_ready,permit_begin;
 wire native_wait,native_busy,download,word_wr;
 wire [26:0] word_address;
 wire [15:0] word_data;
 wire raw_native_wait,raw_native_busy,native_word_wr,route_qualified,route_fault;
 wire sound_begin,sound_load_valid,sound_load_ready,sound_load_retired,sound_online,sound_fatal;
 wire [26:0] sound_load_addr;
 wire [15:0] sound_load_data;
 wire sound_program_fault,sound_req_valid,sound_req_ready,sound_rsp_valid,sound_rsp_ready;
 wire sound_rsp_error,sound_rsp_write,sound_mem_reset;
 wire [16:0] sound_word_addr;
 wire [15:0] sound_rsp_data;
 // Never clear this latch with route/transport reset that it generates.
 // Independent host fault isolates physical SRAM pins without sys clock.
 reg sound_fault_sticky=0;
 always @(posedge clk_sys) begin
     if(cold_reset_sys) sound_fault_sticky<=0;
     else if(route_fault||sound_fatal||sound_program_fault) sound_fault_sticky<=1;
 end
 // Keep asynchronous fault assertion but release the SRAM state only locally.
 wire sound_epoch_reset;
 zt_p005_reset_release sound_epoch_release(clk_sys,transport_epoch_reset||independent_host_fault,sound_epoch_reset);
 // A fatal fault is sticky in either owner. Never clear one side of a pending
 // SDRAM transaction independently. Menu/game soft reset does not touch req/ack.
 zt_pocket_epoch_guard epoch(
 .clk_sys(clk_sys),.cold_reset_sys(cold_reset_sys),.pll_locked(pll_locked),
 .phy_ready(phy_ready),.clock_fault_sticky(clock_fault_sticky||external_fault||sound_fault_sticky),
 .host_reset(host_reset),.game_reset(game_reset),.begin_load(begin_load),
 .permit_begin(permit_begin),.storage_ready(guard_ready),
 .transport_epoch_reset(guard_epoch),.epoch_fault(epoch_fault));
 assign load_fault=loader_fault||epoch_fault||external_fault||clock_fault_sticky||sound_fault_sticky||route_fault||sound_fatal||sound_program_fault;
 assign transport_epoch_reset=guard_epoch||loader_fault||sound_fault_sticky;
 assign storage_ready=guard_ready&&!loader_fault&&!external_fault&&!sound_fault_sticky&&!route_fault&&!sound_fatal&&!sound_program_fault;
 assign asset_valid=route_qualified&&storage_ready&&!load_fault;
 wire loader_ready;
 assign in_ready=loader_ready&&!transport_epoch_reset;
 zt_pocket_word_loader #(.TOTAL_WORDS(IMAGE_WORDS)) loader(
 .clk(clk_sys),.reset(cold_reset_sys),.storage_ready(storage_ready),
 .begin_load(permit_begin),.finish_load(finish_load),.in_valid(in_valid),
 .in_ready(loader_ready),.in_address(in_address),.in_data(in_data),
 .native_wait(native_wait),.native_busy(native_busy),.download(download),
 .word_wr(word_wr),.word_address(word_address),.word_data(word_data),
 .asset_valid(raw_asset_valid),.fault(loader_fault));
 zt_p005_sound_load_route #(.TOTAL_WORDS(IMAGE_WORDS)) sound_route(
  .clk(clk_sys),.epoch_reset(sound_epoch_reset),.admitted_begin(permit_begin),
  .word_wr(word_wr),.word_address(word_address),.word_data(word_data),
  .loader_asset_valid(raw_asset_valid),.loader_fault(loader_fault),
  .native_wait_raw(raw_native_wait),.native_busy_raw(raw_native_busy),.native_word_wr(native_word_wr),
  .download_wait(native_wait),.download_busy(native_busy),.sound_begin(sound_begin),
  .sound_load_valid(sound_load_valid),.sound_load_addr(sound_load_addr),.sound_load_data(sound_load_data),
  .sound_load_ready(sound_load_ready),.sound_load_retired(sound_load_retired),
  .sound_online(sound_online),.sound_fatal(sound_fatal),.asset_qualified(route_qualified),.route_fault(route_fault));
 zt_p005_sound_sram_bridge sound_sram(
  .clk(clk_sys),.epoch_reset(sound_epoch_reset),.load_begin(sound_begin),
  .load_valid(sound_load_valid),.load_byte_addr(sound_load_addr),.load_word(sound_load_data),
  .load_ready(sound_load_ready),.load_retired(sound_load_retired),.retired_words(),
  .program_online(sound_online),.program_mem_reset(sound_mem_reset),.program_fault(sound_program_fault),
  .fatal_fault(sound_fatal),.program_req_valid(sound_req_valid),.program_req_ready(sound_req_ready),
  .program_word_addr(sound_word_addr),.program_rsp_valid(sound_rsp_valid),.program_rsp_ready(sound_rsp_ready),
  .program_rsp_error(sound_rsp_error),.program_rsp_write(sound_rsp_write),.program_rsp_data(sound_rsp_data),
  .sram_dq(sram_dq),.sram_a(sram_a),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),
  .sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n));
 // ACK the one-cycle command only after the loader/guard edge has accepted
 // it. Finish ACK denotes event acceptance, never final asset retirement.
 reg begin_pending=0,finish_pending=0;
 always @(posedge clk_sys) begin
  if(cold_reset_sys||transport_epoch_reset) begin begin_pending<=0;finish_pending<=0;end
  else begin begin_pending<=permit_begin;finish_pending<=finish_load;end
 end
 assign begin_commit=begin_pending&&!load_fault&&storage_ready;
 assign finish_commit=finish_pending&&!load_fault&&storage_ready;
 wire [15:0] joy0,joy1,joy2,joy3,pcm_l,pcm_r;
 wire audio_sample;
 zt_pocket_pad_p005 controls(.clk_sys(clk_sys),.reset(game_reset||transport_epoch_reset),
 .enable(asset_valid),.service_enable(service_enable),.pad1(pad1),.pad2(pad2),.pad3(pad3),.pad4(pad4),
 .joy0(joy0),.joy1(joy1),.joy2(joy2),.joy3(joy3));
 wire [23:0] native_addr[0:3];
 wire [15:0] native_data[0:3],native_write_data;
 wire [3:0] native_req,native_ack;
 wire native_write,native_beat0;
 wire [1:0] native_len0;
 wire [23:0] native_rgb;
 wire native_hs,native_vs,native_de,native_ce;
 zeroteam_pocket_native_p005 board(
 .clk_sys(clk_sys),.clk_cpu(clk_video),.pll_locked(pll_locked),.sdram_ready(storage_ready),
 .host_reset(host_reset||load_fault),.transport_epoch_reset(transport_epoch_reset),
 .asset_valid(asset_valid),.rom_download(download||!asset_valid),.word_wr(native_word_wr),
 .word_address(word_address),.word_data(word_data),.download_wait(raw_native_wait),.download_busy(raw_native_busy),
 .sound_mem_reset(sound_mem_reset),.sound_online(sound_online),.sound_req_valid(sound_req_valid),
 .sound_req_ready(sound_req_ready),.sound_word_addr(sound_word_addr),.sound_rsp_valid(sound_rsp_valid),
 .sound_rsp_ready(sound_rsp_ready),.sound_rsp_error(sound_rsp_error),.sound_rsp_write(sound_rsp_write),
 .sound_rsp_data(sound_rsp_data),.sound_program_fault(sound_program_fault),
 .joy0(joy0),.joy1(joy1),.joy2(joy2),.joy3(joy3),.dsw(dsw),.system_config(system_config),
 .menu_pause(menu_pause),.flip_screen(flip_screen),.sd_addr(native_addr),
 .sd_write_data(native_write_data),.sd_req(native_req),.sd_ack(native_ack),.sd_data(native_data),
 .sd_write(native_write),.sd_len0(native_len0),.sd_beat0(native_beat0),
 .audio_l(pcm_l),.audio_r(pcm_r),.audio_sample(audio_sample),
 .video_rgb(native_rgb),.video_hs(native_hs),.video_vs(native_vs),.video_de(native_de),
 .video_ce(native_ce),.game_reset(game_reset));
 zt_pocket_sdram_link_safe_p005 memory_link(
 .independent_host_fault(independent_host_fault),
 .clk_sys(clk_sys),.clk_fwd(clk_fwd),.clk_cap(clk_cap),.transport_epoch_reset(transport_epoch_reset),
 .storage_ready(phy_ready),.sd_addr(native_addr),.sd_write_data(native_write_data),
 .sd_req(native_req),.sd_write(native_write),.sd_len0(native_len0),.sd_ack(native_ack),
 .sd_data(native_data),.sd_beat0(native_beat0),.dram_dq(dram_dq),.dram_a(dram_a),
 .dram_ba(dram_ba),.dram_dqm(dram_dqm),.dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),
 .dram_we_n(dram_we_n),.dram_clk(dram_clk),.dram_cke(dram_cke));
 zt_pocket_video_transport #(.SCALER_SLOT(SCALER_SLOT)) video(
 .src_clk(clk_sys),.video_clk(clk_video),.cold_reset(cold_reset_common||load_fault),
 .src_ce(native_ce),.src_run(!game_reset&&asset_valid&&!load_fault),.src_de(native_de),
 .src_hs(native_hs),.src_vs(native_vs),.src_rgb(native_rgb),
 .video_rgb(video_rgb),.video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs));
 zt_pocket_audio_transport audio(
 .clk_sys(clk_sys),.mclk_12m288(mclk_12m288),
 .reset(cold_reset_common||game_reset||!audio_locked||load_fault),
 .audio_sample(audio_sample),.pcm_l(pcm_l),.pcm_r(pcm_r),
 .audio_mclk(audio_mclk),.audio_lrck(audio_lrck),.audio_dac(audio_dac));
endmodule
