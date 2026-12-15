// P001 pre-platform physical-memory and APF command candidate.
// Inputs are APF bridge-space transactions (not physical SPI), actual raw
// PAD snapshots, and externally supplied locked clocks (74.25/40/80/12.288 MHz).
// Physical pin constraints, generated PLLs, and real gameplay remain unqualified.
module sega_pocket_apf_memory_candidate #(
 parameter integer PAYLOAD_BYTES=524288,FIFO_AW=10,LIVE_DIP_ENABLE=1,SPECIAL_CONTROLS_ENABLE=0,WBML_CHEATS_ENABLE=0,MAME_DAC_RGB=0,WBML_HISCORE_ENABLE=0,WBML_JUKEBOX_ENABLE=0
)(
 input wire host_clk,sys_clk,mem_clk,audio_mclk,reset,
 input wire bridge_rd,bridge_wr,
 input wire [31:0] bridge_addr,bridge_data,pad1_key,pad2_key,
 input wire [31:0] pad3_key,pad3_joy,input wire [15:0] pad3_trig,
 input wire pad_timeout,in_menu,pause_when_menu,enhanced_stereo,
 output wire [31:0] bridge_rd_data,
 output wire [23:0] video_rgb,
 output wire video_de,video_skip,video_hs,video_vs,
 output wire audio_bclk,audio_lrck,audio_sdata,
 output wire board_ready,setup_done,host_fault,session_fault,runtime_graphics_fault,
 output wire [31:0] sysmode,
 output wire [1:0] wbml_variant,
 output wire cheat_tainted,
 inout wire [15:0] dram_dq,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,dram_dqm,
 output wire dram_nras,dram_ncas,dram_nwe,dram_ncs,dram_cke
);
 wire boot_sys,read_phase,read_reset,ext_run_ready;
 // Host Running status is observational only: register the fail-closed sys-domain
 // board-ready cone before its two host-domain synchronizer stages. Actual board
 // reset/video/audio gating retain immediate original board_ready.
 reg board_ready_status_s=0;
 always @(posedge sys_clk or posedge reset)
  if(reset)board_ready_status_s<=0;else board_ready_status_s<=board_ready;
 (* async_reg="true" *) reg [1:0] boot_h=0,board_h=0,stereo_s=0,menu_pause_s=0;
 always @(posedge host_clk or posedge reset)
  if(reset)begin boot_h<=0;board_h<=0;end
  else begin boot_h<={boot_h[0],boot_sys};board_h<={board_h[0],board_ready_status_s};end
 always @(posedge sys_clk or posedge reset)
  if(reset)begin stereo_s<=0;menu_pause_s<=0;end
  else begin stereo_s<={stereo_s[0],enhanced_stereo};menu_pause_s<={menu_pause_s[0],pause_when_menu};end
 wire menu_from_host;
 wire dip_hit,cheat_hit,save_hit,jukebox_hit; wire [31:0] dip_read,cmd_read,cheat_read,save_read,jukebox_read;
 wire raw_setup_done,save_allow_run;
 wire save_write_req,save_read_req,save_write_ack,save_write_ok,save_read_ack,save_read_ok;
 wire [15:0] save_write_id,save_read_id;
 wire [31:0] save_write_size;
 wire save_load_begin,save_load_word_valid,save_load_end,save_capture_request;
 wire [1:0] save_load_word_index;
 wire [31:0] save_load_bytes;
 wire [127:0] save_record;
 wire save_ready,save_capture_complete,save_abort;
 assign setup_done=raw_setup_done&&save_allow_run;
 assign bridge_rd_data=save_hit?save_read:jukebox_hit?jukebox_read:cheat_hit?cheat_read:dip_hit?dip_read:cmd_read;
 wire host_run,rearm,core_req,allcomplete,loader_ready,word_ready,core_ack,core_ok,transport_running;
 wire [31:0] request_size;
 pocket_apf_host_control #(.PAYLOAD_BYTES(PAYLOAD_BYTES),.WBML_HISCORE_ENABLE(WBML_HISCORE_ENABLE)) host(
 .host_clk(host_clk),.reset(reset),.boot_ready(boot_h[1]),.bridge_rd(bridge_rd),.bridge_wr(bridge_wr),
 .bridge_addr(bridge_addr),.bridge_data(bridge_data),.bridge_rd_data(cmd_read),
 .loader_ready(loader_ready),.setup_done(setup_done),.running(transport_running&&board_h[1]),.core_ack(core_ack),.core_ok(core_ok),
 .host_run(host_run),.rearm(rearm),.core_req(core_req),.allcomplete(allcomplete),.request_size(request_size),.osnotify_inmenu(menu_from_host),
 .save_write_req(save_write_req),.save_write_id(save_write_id),.save_write_size(save_write_size),
 .save_write_ack(save_write_ack),.save_write_ok(save_write_ok),
 .save_read_req(save_read_req),.save_read_id(save_read_id),.save_read_ack(save_read_ack),.save_read_ok(save_read_ok));
 wire [15:0] joy1,joy2;wire pause,pad_valid;
 pocket_apf_pad_binding pad_binding(host_clk,sys_clk,reset,board_ready,pad1_key,pad2_key,pad_timeout,in_menu||menu_from_host,menu_pause_s[1],joy1,joy2,pause,pad_valid);
 wire tx,txsys,ew,er,ef,efr,ed,ext_fault;
 generate if(WBML_HISCORE_ENABLE)begin : wbml_save_slot
  pocket_wbml_apf_slot2_candidate slot2(
   .host_clk(host_clk),.sys_clk(sys_clk),.reset(reset),
   .session_clear(tx||host_fault||session_fault||runtime_graphics_fault||save_abort),
   .host_run(host_run),.slot2_enabled(1'b1),
   .write_req(save_write_req),.write_id(save_write_id),.write_size(save_write_size),
   .write_ack(save_write_ack),.write_ok(save_write_ok),
   .read_req(save_read_req),.read_id(save_read_id),.read_ack(save_read_ack),.read_ok(save_read_ok),
   .allcomplete(allcomplete),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
   .bridge_select(save_hit),.bridge_rd_data(save_read),.allow_run(save_allow_run),
   .load_durable(),.load_fault(),.upload_snapshot_valid(),.board_ready_sys(board_ready),
   .compatible_sys((wbml_variant==1||wbml_variant==2)&&!cheat_tainted),
   .engine_save_ready(save_ready),.engine_capture_complete(save_capture_complete),.engine_save_record(save_record),
   .engine_load_begin(save_load_begin),.engine_load_word_valid(save_load_word_valid),.engine_load_end(save_load_end),
   .engine_word_index(save_load_word_index),.engine_load_bytes(save_load_bytes),.engine_capture_request(save_capture_request));
 end else begin : no_wbml_save
  assign save_hit=1'b0;assign save_read=32'd0;assign save_allow_run=1'b1;
  assign save_write_ack=1'b0;assign save_write_ok=1'b0;assign save_read_ack=1'b0;assign save_read_ok=1'b0;
  assign save_load_begin=1'b0;assign save_load_word_valid=1'b0;assign save_load_end=1'b0;
  assign save_load_word_index=2'd0;assign save_load_bytes=32'd0;assign save_capture_request=1'b0;
 end endgenerate
 wire [16:0] wa;wire [15:0] wd;wire [1:0] be;
 wire tr,sr,trdy,srdy,tv,sv;
 wire [15:0] ta,sa,td,sd;
 wire [23:0] rgb;wire pc,hb,vb,hs,vs,mc,common_supported;
 wire [7:0] dip0,dip1;wire [15:0] al,ar;
 wire control_session_ready,special_supported,special_pause,special_soft_reset;
 wire [7:0] special_inp0,special_inp1,special_inp2;
 generate if(SPECIAL_CONTROLS_ENABLE)begin : special_controls
  wire water_supported,dakko_supported,water_pause,dakko_pause,dakko_reset;
  wire [7:0] water0,water1,water2,dakko0,dakko1,dakko2;
  wire water_pad_valid,dakko_pad_valid,dakko_keyboard_ready;
  wire [15:0] waterjoy1,waterjoy2;
  pocket_apf_water_match_candidate water(
   .host_clk(host_clk),.sys_clk(sys_clk),.reset(reset),.session_ready(control_session_ready),
   .sysmode(sysmode),.pad1_key(pad1_key),.pad2_key(pad2_key),
   .pad_timeout(pad_timeout),.in_menu(in_menu||menu_from_host),.pause_when_menu(menu_pause_s[1]),
   .water_match_supported(water_supported),.pause_game(water_pause),.pad_snapshot_valid(water_pad_valid),
   .joy1(waterjoy1),.joy2(waterjoy2),.inp0(water0),.inp1(water1),.inp2(water2));
  pocket_apf_dakko_keyboard_candidate dakko(
   .host_clk(host_clk),.sys_clk(sys_clk),.reset(reset),.session_ready(control_session_ready),
   .sysmode(sysmode),.pad1_key(pad1_key),.pad2_key(pad2_key),.pad3_key(pad3_key),.pad3_joy(pad3_joy),.pad3_trig(pad3_trig),
   .pad_timeout(pad_timeout),.in_menu(in_menu||menu_from_host),.pause_when_menu(menu_pause_s[1]),.mux_clock(mc),
   .osd_service(1'b0),.osd_test(1'b0),
   .dakko_supported(dakko_supported),.pause_game(dakko_pause),.soft_reset_game(dakko_reset),
   .keyboard_ready(dakko_keyboard_ready),.pad_snapshot_valid(dakko_pad_valid),
   .inp0(dakko0),.inp1(dakko1),.inp2(dakko2));
  assign special_supported=water_supported||dakko_supported;
  assign special_pause=dakko_supported?dakko_pause:water_pause;
  assign special_soft_reset=dakko_supported&&dakko_reset;
  assign special_inp0=dakko_supported?dakko0:water0;
  assign special_inp1=dakko_supported?dakko1:water1;
  assign special_inp2=dakko_supported?dakko2:water2;
 end else begin : no_special_controls
  assign special_supported=1'b0;
  assign special_pause=1'b0;
  assign special_soft_reset=1'b0;
  assign special_inp0=8'hff;
  assign special_inp1=8'hff;
  assign special_inp2=8'hff;
 end endgenerate
 sega_pocket_external_integrated_candidate #(.PAYLOAD_BYTES(PAYLOAD_BYTES),.FIFO_AW(FIFO_AW),.LIVE_DIP_ENABLE(LIVE_DIP_ENABLE),.SPECIAL_CONTROLS_ENABLE(SPECIAL_CONTROLS_ENABLE),.WBML_CHEATS_ENABLE(WBML_CHEATS_ENABLE),.MAME_DAC_RGB(MAME_DAC_RGB), .WBML_HISCORE_ENABLE(WBML_HISCORE_ENABLE),.WBML_JUKEBOX_ENABLE(WBML_JUKEBOX_ENABLE)) board(
 .host_clk(host_clk),.sys_clk(sys_clk),.reset(reset),.boot_ready(boot_h[1]),.rearm(rearm),.host_run(host_run&&save_allow_run),.request(core_req),.allcomplete(allcomplete),.bridge_wr(bridge_wr),.bridge_rd(bridge_rd),
 .request_id(16'd0),.request_size(request_size),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
 .joy1(joy1),.joy2(joy2),.key_start1(1'b0),.key_start2(1'b0),.key_coin1(1'b0),.key_coin2(1'b0),.key_service(1'b0),.key_test(1'b0),.osd_service(1'b0),.osd_test(1'b0),.pause(pause),.enhanced_stereo(stereo_s[1]),
 .special_control_supported(special_supported),.special_pause(special_pause),.special_soft_reset(special_soft_reset),.special_inp0(special_inp0),.special_inp1(special_inp1),.special_inp2(special_inp2),.control_session_ready(control_session_ready),
 .request_ack(core_ack),.request_ok(core_ok),.loader_ready(loader_ready),.word_ready(word_ready),.setup_done(raw_setup_done),.transport_running(transport_running),.host_fault(host_fault),.session_fault(session_fault),.common_supported(common_supported),.board_ready(board_ready),.sysmode(sysmode),.dip0(dip0),.dip1(dip1),.dip_reg_hit(dip_hit),.dip_reg_rd_data(dip_read),.cheat_reg_hit(cheat_hit),.cheat_reg_rd_data(cheat_read),.cheat_tainted(cheat_tainted),.jukebox_reg_hit(jukebox_hit),.jukebox_reg_rd_data(jukebox_read),.pixel_ce(pc),.hblank(hb),.vblank(vb),.hs(hs),.vs(vs),.rgb(rgb),.audio_l(al),.audio_r(ar),.mux_clock(mc),
 .transaction_reset(tx),.transaction_reset_sys(txsys),.ext_write(ew),.ext_word_addr(wa),.ext_data(wd),.ext_be(be),.ext_ready(er),.ext_flush(ef),.ext_flush_ready(efr),.ext_done(ed),.ext_fault(ext_fault),.read_phase_request(read_phase),.read_reset(read_reset),.ext_run_ready(ext_run_ready),
 .tile_word_req(tr),.tile_word_addr(ta),.tile_word_ready(trdy),.tile_word_valid(tv),.tile_word_data(td),.sprite_word_req(sr),.sprite_word_addr(sa),.sprite_word_ready(srdy),.sprite_word_valid(sv),.sprite_word_data(sd),.runtime_graphics_fault(runtime_graphics_fault),.wbml_variant(wbml_variant),
 .save_load_begin(save_load_begin),.save_load_word_valid(save_load_word_valid),.save_load_end(save_load_end),
 .save_load_word_index(save_load_word_index),.save_load_bytes(save_load_bytes),.save_capture_request(save_capture_request),
 .save_record(save_record),.save_ready(save_ready),.save_capture_complete(save_capture_complete),.save_abort(save_abort));
 pocket_graphics_memory_frontend memory(sys_clk,mem_clk,reset,tx,read_phase,boot_sys,ext_run_ready,ext_fault,ew,wa,wd,be,er,ef,efr,ed,tr,sr,ta,sa,trdy,tv,srdy,sv,td,sd,dram_dq,dram_a,dram_ba,dram_dqm,dram_nras,dram_ncas,dram_nwe,dram_ncs,dram_cke);
 wire [23:0] raster_rgb;
 pocket_video_adapter video(sys_clk,reset||!board_ready,pc,rgb,hb,vb,hs,vs,raster_rgb,video_de,video_skip,video_hs,video_vs);
 pocket_apf_video_profile scaler(sys_clk,reset||!board_ready,sysmode,raster_rgb,video_de,video_hs,video_vs,video_rgb);
 pocket_audio_stream audio(sys_clk,audio_mclk,reset||!board_ready,al,ar,audio_bclk,audio_lrck,audio_sdata);
endmodule


