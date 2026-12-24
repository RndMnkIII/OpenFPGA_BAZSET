// B02 source-only board platform composition. Physical core_top supplies
// actual PLL clocks/resets, save UI CDC and untouched APF pin
// shell. No stub clocks, no permanent save disable, no board-fit claim.
module chase_pocket_b02_platform_score_sram(
 input wire host_clk,clk_sys,clk_fwd,video_clk,video_clk_90,audio_clk,
 input wire cold_reset_host,cold_reset_sys,video_reset_async,audio_reset_async,
 input wire bridge_rd,bridge_wr,
 input wire [31:0] bridge_addr,bridge_wr_data,
 output wire [31:0] bridge_rd_data,
 input wire [31:0] cont1_key,cont1_joy,
 input wire [7:0] pad_gas_host,
 input wire analog_enable_host,analog_gas_enable_host,
 input wire dips_valid_host,input wire [7:0] dip_a_host,dip_b_host,
 input wire audio_options_valid_host,
 input wire [2:0] music_gain_sel_host,sfx_gain_sel_host,
 input wire enhanced_stereo_opt_host,video_options_valid_host,mode_60hz_opt_host,
 // Explicit user save pulse already synchronized to clk_sys by outer host UI.
 input wire ui_save_req,
 output wire score_load_admit,score_load_delivered,score_apf_load_fault,
 output wire host_save_protocol_fault,sys_save_protocol_fault,osnotify_inmenu,
 output wire score_busy,score_durable_save_done,score_save_failed,
 output wire score_save_fault,score_boot_ready,score_load_fault,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,dram_dqm,
 inout wire [15:0] dram_dq,
 output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n,
 output wire [23:0] video_rgb,
 output wire video_rgb_clock,video_rgb_clock_90,video_de,video_skip,video_hs,video_vs,
 output wire audio_mclk,audio_lrck,audio_dac,
 output wire game_running,rom_loaded_sys,host_run,host_fault,session_fault,
 output wire mem_initialized,mem_fault,video_input_fault,video_output_fault,
 output wire raw_hs_save_done,raw_hs_restored,
 output wire sound_sram_load_busy,sound_sram_image_complete,sound_sram_fault,
 output wire [16:0] sound_sram_a,input wire [15:0] sound_sram_dq_in,
 output wire [15:0] sound_sram_dq_out,
 output wire sound_sram_dq_oe,sound_sram_oe_n,sound_sram_we_n,sound_sram_lb_n,sound_sram_ub_n
);
 wire cold_async=cold_reset_sys||cold_reset_host;
 wire game_release,word_ready,setup_done,running;
 wire sound_sram_raw_busy;
 wire game_held=!game_release||cold_reset_sys;
 wire runtime_drained,runtime_quiesced,p0_idle,boot_ready_host,load_admit_host;
 wire [15:0] pad_key;
 wire [7:0] pad_lstick_x,pad_gas,dip_a,dip_b;
 wire analog_enable,analog_gas_enable,in_menu,dips_valid,audio_options_valid;
 wire [2:0] music_gain_sel,sfx_gain_sel;
 wire enhanced_stereo_opt,video_options_valid,mode_60hz_opt;
 chase_pocket_pad_cdc_b02 pad(
  .host_clk(host_clk),.clk_sys(clk_sys),.transport_reset_async(cold_async),
  .cont1_key(cont1_key),.cont1_joy(cont1_joy),.pad_gas_host(pad_gas_host),
  .analog_enable_host(analog_enable_host),.analog_gas_enable_host(analog_gas_enable_host),
  .in_menu_host(osnotify_inmenu),.pad_key(pad_key),.pad_lstick_x(pad_lstick_x),
  .pad_gas(pad_gas),.analog_enable(analog_enable),.analog_gas_enable(analog_gas_enable),
  .in_menu(in_menu));
 chase_pocket_options_cdc_b02 options(
  .host_clk(host_clk),.clk_sys(clk_sys),.transport_reset_async(cold_async),
  .dips_valid_host(dips_valid_host),.dip_a_host(dip_a_host),.dip_b_host(dip_b_host),
  .audio_options_valid_host(audio_options_valid_host),.music_gain_sel_host(music_gain_sel_host),
  .sfx_gain_sel_host(sfx_gain_sel_host),.enhanced_stereo_opt_host(enhanced_stereo_opt_host),
  .video_options_valid_host(video_options_valid_host),.mode_60hz_opt_host(mode_60hz_opt_host),
  .dips_valid(dips_valid),.dip_a(dip_a),.dip_b(dip_b),.audio_options_valid(audio_options_valid),
  .music_gain_sel(music_gain_sel),.sfx_gain_sel(sfx_gain_sel),.enhanced_stereo_opt(enhanced_stereo_opt),
  .video_options_valid(video_options_valid),.mode_60hz_opt(mode_60hz_opt));

 // Native score APF CDC endpoint wires are internal, game synchronous.
 wire nv_absent,nv_begin,nv_valid,nv_ready,nv_end;
 wire [31:0] nv_size;
 wire [7:0] nv_offset,nv_data;
 wire native_begin,native_begin_ready,native_valid,native_ready;
 wire native_finish,native_finish_ready,native_commit_valid,native_commit_ok,native_commit_ready,native_abort;
 wire [15:0] native_slot_id;
 wire [31:0] native_length;
 wire [7:0] native_offset,native_data;
 wire [24:1] sdram_addr0,sdram_addr1,sdram_addr2,sdram_addr3;
 wire [15:0] sdram_din0,sdram_dout0,sdram_dout1,burst2_dout,burst3_dout;
 wire sdram_wrl0,sdram_wrh0,sdram_req0,sdram_req1,sdram_req2,sdram_req3;
 wire sdram_ack0,sdram_ack1,sdram_ack2,sdram_ack3,burst2_dout_valid,burst3_dout_valid;
 wire [3:0] sdram_len2,sdram_len3;
 wire safe_ioctl_download,safe_ioctl_wr,game_ioctl_wait;
 wire [24:0] safe_ioctl_addr;
 wire [7:0] safe_ioctl_dout,safe_ioctl_index;
 wire hs_load_download,hs_load_wr,hs_nv_ready,hs_load_fault;
 wire [24:0] hs_load_addr;
 wire [7:0] hs_load_dout,hs_load_index;
 wire hs_save_req,hs_upload,hs_addr_select,hs_upload_req,hs_busy_save,hs_save_refused;
 wire [24:0] hs_upload_addr;
 wire [7:0] hs_din;

 // Reject unsafe early score transfer or simultaneous ROM/score writes.
 // Fault is sticky until cold reload. No priority silently loses either.
 reg mux_fault=0;
 wire both_owners=safe_ioctl_download&&hs_load_download;
 wire nv_activity=nv_absent||nv_begin||nv_valid||nv_end;
 assign score_load_admit=!cold_reset_sys&&!mux_fault&&!score_apf_load_fault&&!sound_sram_fault&&sound_sram_image_complete&&!sound_sram_raw_busy&&rom_loaded_sys&&p0_idle&&
                        !safe_ioctl_download&&game_held&&!score_boot_ready;
 wire reject=both_owners||(nv_activity&&!score_load_admit)||
             (hs_load_download&&(!rom_loaded_sys||!p0_idle||!game_held||safe_ioctl_download));
 always @(posedge clk_sys)if(cold_reset_sys)mux_fault<=0;else if(reject)mux_fault<=1;
 wire permit=!cold_reset_sys&&!mux_fault&&!reject&&!hs_load_fault&&!score_apf_load_fault&&!sound_sram_fault;
 assign nv_ready=score_load_admit&&hs_nv_ready;
 assign score_load_fault=hs_load_fault||mux_fault||reject||score_apf_load_fault;
 wire ioctl_download=permit&&(safe_ioctl_download||hs_load_download);
 wire ioctl_wr=permit&&((safe_ioctl_download&&safe_ioctl_wr)||(hs_load_download&&hs_load_wr));
 wire [24:0] ioctl_addr=hs_load_download?hs_load_addr:safe_ioctl_addr;
 wire [7:0] ioctl_dout=hs_load_download?hs_load_dout:safe_ioctl_dout;
 wire [7:0] ioctl_index=hs_load_download?hs_load_index:safe_ioctl_index;

 p001_b02_hiscore_transport scores(
  .clk(clk_sys),.transport_reset_n(!cold_reset_sys),.game_reset(game_held),
  .nv_absent(nv_absent&&score_load_admit),.nv_begin(nv_begin&&score_load_admit),.nv_size(nv_size),
  .nv_valid(nv_valid&&score_load_admit),.nv_offset(nv_offset),.nv_data(nv_data),.nv_ready(hs_nv_ready),
  .nv_end(nv_end&&score_load_admit),.boot_ready(score_boot_ready),.load_fault(hs_load_fault),
  .hs_load_download(hs_load_download),.hs_load_wr(hs_load_wr),.hs_load_addr(hs_load_addr),
  .hs_load_dout(hs_load_dout),.hs_load_index(hs_load_index),.ui_save_req(ui_save_req&&!sound_sram_fault),
  .hs_save_req(hs_save_req),.hs_upload_req(hs_upload_req),.hs_busy_save(hs_busy_save),
  .hs_save_refused(hs_save_refused),.hs_din(hs_din),.hs_upload(hs_upload),
  .hs_addr_select(hs_addr_select),.hs_upload_addr(hs_upload_addr),
  .native_begin(native_begin),.native_begin_ready(native_begin_ready),
  .native_slot_id(native_slot_id),.native_length(native_length),
  .native_valid(native_valid),.native_ready(native_ready),.native_offset(native_offset),.native_data(native_data),
  .native_finish(native_finish),.native_finish_ready(native_finish_ready),
  .native_commit_valid(native_commit_valid),.native_commit_ok(native_commit_ok),
  .native_commit_ready(native_commit_ready),.native_abort(native_abort),
  .save_busy(score_busy),.durable_save_done(score_durable_save_done),
  .save_failed(score_save_failed),.save_fault_sticky(score_save_fault));

 chase_pocket_memory_b02_score_sram memory_platform(
  .sys_clk(clk_sys),.host_clk(host_clk),.clk_fwd(clk_fwd),
  .cold_reset_sys(cold_reset_sys),.cold_reset_host(cold_reset_host),
  .bridge_rd(bridge_rd),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_wr_data),
  .bridge_rd_data(bridge_rd_data),.game_running(game_running),
  .sound_sram_image_complete(sound_sram_image_complete),.sound_sram_fault(sound_sram_fault),
  .score_boot_ready(score_boot_ready&&!mux_fault),.score_load_fault(score_load_fault),
  .score_load_admit(score_load_admit),.score_load_delivered(score_load_delivered),
  .score_apf_load_fault(score_apf_load_fault),.host_save_protocol_fault(host_save_protocol_fault),
  .sys_save_protocol_fault(sys_save_protocol_fault),.osnotify_inmenu(osnotify_inmenu),
  .nv_absent(nv_absent),.nv_begin(nv_begin),.nv_size(nv_size),.nv_valid(nv_valid),
  .nv_offset(nv_offset),.nv_data(nv_data),.nv_ready(nv_ready),.nv_end(nv_end),
  .native_begin(native_begin),.native_slot_id(native_slot_id),.native_length(native_length),
  .native_begin_ready(native_begin_ready),.native_valid(native_valid),.native_offset(native_offset),.native_data(native_data),
  .native_ready(native_ready),.native_finish(native_finish),.native_finish_ready(native_finish_ready),
  .native_abort(native_abort),.native_commit_valid(native_commit_valid),.native_commit_ok(native_commit_ok),
  .native_commit_ready(native_commit_ready),
  .host_run(host_run),.word_ready(word_ready),.setup_done(setup_done),.running(running),.host_fault(host_fault),
  .rom_loaded_sys(rom_loaded_sys),.session_fault(session_fault),.game_release(game_release),
  .mem_initialized(mem_initialized),.mem_fault(mem_fault),.runtime_drained(runtime_drained),
  .runtime_quiesced(runtime_quiesced),.p0_idle(p0_idle),.boot_ready_host(boot_ready_host),
  .load_admit_host(load_admit_host),.safe_ioctl_download(safe_ioctl_download),.safe_ioctl_wr(safe_ioctl_wr),
  .safe_ioctl_addr(safe_ioctl_addr),.safe_ioctl_dout(safe_ioctl_dout),.safe_ioctl_index(safe_ioctl_index),
  .game_ioctl_wait(game_ioctl_wait||!permit),
  .sdram_addr0(sdram_addr0),.sdram_addr1(sdram_addr1),.sdram_addr2(sdram_addr2),.sdram_addr3(sdram_addr3),
  .sdram_din0(sdram_din0),.sdram_wrl0(sdram_wrl0),.sdram_wrh0(sdram_wrh0),
  .sdram_req0(sdram_req0),.sdram_req1(sdram_req1),.sdram_req2(sdram_req2),.sdram_req3(sdram_req3),
  .sdram_ack0(sdram_ack0),.sdram_ack1(sdram_ack1),.sdram_ack2(sdram_ack2),.sdram_ack3(sdram_ack3),
  .sdram_len2(sdram_len2),.sdram_len3(sdram_len3),.sdram_dout0(sdram_dout0),.sdram_dout1(sdram_dout1),
  .burst2_dout(burst2_dout),.burst3_dout(burst3_dout),.burst2_dout_valid(burst2_dout_valid),
  .burst3_dout_valid(burst3_dout_valid),.dram_a(dram_a),.dram_ba(dram_ba),.dram_dqm(dram_dqm),.dram_dq(dram_dq),
  .dram_clk(dram_clk),.dram_cke(dram_cke),.dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n));

 wire signed [15:0] pcm_l,pcm_r;
 wire native_ce,native_hblank,native_vblank,native_hs,native_vs;
 wire [8:0] native_h,native_v;
 wire [4:0] native_r,native_g,native_b;
 chase_pocket_game_wrapper_b02_sram_board #(.SOUND_SRAM(1'b1),.SOUND_SRAM_BASE_WORD(17'd0)) game(
  .clk_sys(clk_sys),.platform_reset(cold_reset_sys),.game_release(game_release),
  .pad_key(pad_key),.pad_lstick_x(pad_lstick_x),.analog_enable(analog_enable),.in_menu(in_menu),
  .pad_gas(pad_gas),.analog_gas_enable(analog_gas_enable),
  .dips_valid(dips_valid),.dip_a(dip_a),.dip_b(dip_b),.audio_options_valid(audio_options_valid),
  .music_gain_sel(music_gain_sel),.sfx_gain_sel(sfx_gain_sel),.enhanced_stereo_opt(enhanced_stereo_opt),
  .video_options_valid(video_options_valid),.mode_60hz_opt(mode_60hz_opt),
  .hs_save_req(hs_save_req),.hs_upload(hs_upload),.hs_addr_select(hs_addr_select),.hs_upload_addr(hs_upload_addr),
  .hs_din(hs_din),.hs_upload_req(hs_upload_req),.hs_busy_save(hs_busy_save),
  .hs_save_done(raw_hs_save_done),.hs_save_refused(hs_save_refused),.hs_restored(raw_hs_restored),
  .ioctl_download(ioctl_download),.ioctl_wr(ioctl_wr),.ioctl_addr(ioctl_addr),
  .ioctl_dout(ioctl_dout),.ioctl_index(ioctl_index),.ioctl_wait(game_ioctl_wait),
  .sdram_addr0(sdram_addr0),.sdram_din0(sdram_din0),.sdram_wrl0(sdram_wrl0),.sdram_wrh0(sdram_wrh0),
  .sdram_req0(sdram_req0),.sdram_ack0(sdram_ack0),.sdram_dout0(sdram_dout0),
  .sdram_addr1(sdram_addr1),.sdram_req1(sdram_req1),.sdram_ack1(sdram_ack1),.sdram_dout1(sdram_dout1),
  .sdram_addr2(sdram_addr2),.sdram_len2(sdram_len2),.sdram_req2(sdram_req2),.sdram_ack2(sdram_ack2),
  .burst2_dout(burst2_dout),.burst2_dout_valid(burst2_dout_valid),
  .sdram_addr3(sdram_addr3),.sdram_len3(sdram_len3),.sdram_req3(sdram_req3),.sdram_ack3(sdram_ack3),
  .burst3_dout(burst3_dout),.burst3_dout_valid(burst3_dout_valid),
  .video_rgb(),.video_de(),.video_skip(),.video_hs(),.video_vs(),.pcm_l(pcm_l),.pcm_r(pcm_r),
  .native_ce(native_ce),.native_hblank(native_hblank),.native_vblank(native_vblank),
  .native_hs(native_hs),.native_vs(native_vs),.native_h(native_h),.native_v(native_v),
  .native_r(native_r),.native_g(native_g),.native_b(native_b),.game_running(game_running),
  .main_fetch(),.sub_fetch(),.sub_running(),.debug_ctrl(),.dbg_main_pc(),.dbg_sub_pc(),
  .dbg_frame_count(),.dbg_irq_count(),
  .sound_sram_load_busy(sound_sram_load_busy),.sound_sram_raw_busy(sound_sram_raw_busy),.sound_sram_image_complete(sound_sram_image_complete),.sound_sram_fault(sound_sram_fault),
  .sound_sram_a(sound_sram_a),.sound_sram_dq_in(sound_sram_dq_in),.sound_sram_dq_out(sound_sram_dq_out),
  .sound_sram_dq_oe(sound_sram_dq_oe),.sound_sram_oe_n(sound_sram_oe_n),.sound_sram_we_n(sound_sram_we_n),
  .sound_sram_lb_n(sound_sram_lb_n),.sound_sram_ub_n(sound_sram_ub_n));

 assign video_rgb_clock=video_clk;
 assign video_rgb_clock_90=video_clk_90;
 chase_pocket_line_retimer_b02 retimer(
  .clk_sys(clk_sys),.video_clk(video_clk),.reset_async(cold_async||video_reset_async||!game_running),
  .native_ce(native_ce),.native_h(native_h),.native_v(native_v),
  .native_hblank(native_hblank),.native_vblank(native_vblank),.native_r(native_r),.native_g(native_g),.native_b(native_b),
  .video_rgb(video_rgb),.video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs),
  .sample_valid(),.input_fault(video_input_fault),.output_fault(video_output_fault));

 wire [31:0] pcm_pair;
 // Reset assertion asynchronous; serializer release synchronized to audio
 // falling edge, matching actual serial donor edge, not host or game reset.
 wire audio_reset=cold_async||audio_reset_async;
 (* async_reg="true" *) reg [1:0] audio_rs=2'b11;
 always @(negedge audio_clk or posedge audio_reset)
  if(audio_reset) audio_rs<=2'b11;else audio_rs<={audio_rs[0],1'b0};
 pocket_model2_audio_mailbox pcm_cdc(.src_clk(clk_sys),.dst_clk(audio_clk),.reset(audio_reset),
  .src_data({pcm_l,pcm_r}),.dst_data(pcm_pair));
 assign audio_mclk=audio_clk;
 pocket_model2_i2s serializer(.mclk(audio_clk),.reset(audio_rs[1]),
  .pcm_l($signed(pcm_pair[31:16])),.pcm_r($signed(pcm_pair[15:0])),.lrck(audio_lrck),.dac(audio_dac));
endmodule

