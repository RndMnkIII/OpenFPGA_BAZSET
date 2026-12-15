// P001 pre-APF external-memory integration candidate.
// All external endpoints below are synchronous to sys_clk. The physical backend
// must accept stable valid requests, return exactly one response per read and
// preserve little-endian byte lanes. ext_done acknowledges a durable flush.
// transaction_reset is an abort notification; discard/drain outstanding writes,
// reset mapper/CDC caches, and do not admit new work until backend ready.
// read_phase_request indicates a completed load & desired read phase. ext_run_ready
// must mean reads can be accepted and prior reset-epoch responses drained;
// it must not depend on !read_reset (which is held until ext_run_ready).
// No physical PLL/SDRAM controller, APF pin shell or saves here.
module sega_pocket_external_integrated_candidate #(
 parameter integer PAYLOAD_BYTES=524288, FIFO_AW=9, LIVE_DIP_ENABLE=0, SPECIAL_CONTROLS_ENABLE=0, WBML_CHEATS_ENABLE=0, MAME_DAC_RGB=0, WBML_HISCORE_ENABLE=0, WBML_JUKEBOX_ENABLE=0
)(
 input wire host_clk,sys_clk,reset,boot_ready,
 input wire rearm,host_run,request,allcomplete,bridge_wr,bridge_rd,
 input wire [15:0] request_id,
 input wire [31:0] request_size,bridge_addr,bridge_data,
 input wire [15:0] joy1,joy2,
 input wire key_start1,key_start2,key_coin1,key_coin2,
 input wire key_service,key_test,osd_service,osd_test,
 input wire pause,enhanced_stereo,
 input wire special_control_supported,special_pause,special_soft_reset,
 input wire [7:0] special_inp0,special_inp1,special_inp2,
 output wire control_session_ready,
 output wire request_ack,request_ok,loader_ready,word_ready,
 output wire setup_done,transport_running,host_fault,session_fault,
 output wire common_supported,board_ready,
 output wire [31:0] sysmode,
 output wire [7:0] dip0,dip1,
 output wire dip_reg_hit,
 output wire [31:0] dip_reg_rd_data,
 output wire cheat_reg_hit,cheat_tainted,
 output wire [31:0] cheat_reg_rd_data,
 output wire jukebox_reg_hit,
 output wire [31:0] jukebox_reg_rd_data,
 output wire pixel_ce,hblank,vblank,hs,vs,
 output wire [23:0] rgb,
 output wire [15:0] audio_l,audio_r,
 output wire mux_clock,
 output wire transaction_reset,transaction_reset_sys,
 output wire ext_write,
 output wire [16:0] ext_word_addr,
 output wire [15:0] ext_data,
 output wire [1:0] ext_be,
 input wire ext_ready,
 output wire ext_flush,
 input wire ext_flush_ready,ext_done,ext_fault,
 output wire read_phase_request,read_reset,
 input wire ext_run_ready,
 output wire tile_word_req,
 output wire [15:0] tile_word_addr,
 input wire tile_word_ready,tile_word_valid,
 input wire [15:0] tile_word_data,
 output wire sprite_word_req,
 output wire [15:0] sprite_word_addr,
 input wire sprite_word_ready,sprite_word_valid,
 input wire [15:0] sprite_word_data,
 output wire [1:0] wbml_variant,
 output reg runtime_graphics_fault,
 input wire save_load_begin,save_load_word_valid,save_load_end,save_capture_request,
 input wire [1:0] save_load_word_index,
 input wire [31:0] save_load_bytes,
 output wire [127:0] save_record,
 output wire save_ready,save_capture_complete,save_abort
);
 wire transport_ready,sink_write,sink_flush,sink_ready,sink_done,store_fault;
 wire raw_setup_done,loader_run,dip_valid;
 wire [7:0] header_dip0,header_dip1;
 generate if(LIVE_DIP_ENABLE)begin : live_dip_cfg
  wire cfg_initialized,cfg_caught_up;
  wire [15:0] board_dips;
  pocket_apf_live_dips_candidate dip_register(
   .host_clk(host_clk),.sys_clk(sys_clk),.epoch_reset(transaction_reset),
   .host_loaded(raw_setup_done),.host_fault(host_fault),
   .sys_fault(session_fault||store_fault||runtime_graphics_fault),
   .host_run_raw(host_run),.sys_defaults({header_dip1,header_dip0}),
   .bridge_rd(bridge_rd),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
   .bridge_hit(dip_reg_hit),.bridge_rd_data(dip_reg_rd_data),
   .config_initialized_host(cfg_initialized),.config_caught_up_host(cfg_caught_up),
   .host_run_qualified(loader_run),.config_valid_sys(dip_valid),.sys_dips(board_dips));
  assign setup_done=raw_setup_done&&cfg_initialized;
  assign {dip1,dip0}=board_dips;
 end else begin : static_dip_cfg
  assign setup_done=raw_setup_done;
  assign loader_run=host_run;
  assign {dip1,dip0}={header_dip1,header_dip0};
  assign dip_reg_hit=1'b0;
  assign dip_reg_rd_data=32'd0;
  assign dip_valid=1'b1;
 end endgenerate
 wire [24:0] sink_addr,local_addr;
 wire [7:0] sink_byte,local_byte,inp0,inp1,inp2,common_inp0,common_inp1,common_inp2;
 wire local_write;
 wire tile_req,sprite_req,tile_fault,sprite_fault;
 // Renderer faults can clear upon board reset, so latch the first fault in
 // the transport epoch independent of board_reset. Rearm alone clears it.
 always @(posedge sys_clk or posedge transaction_reset_sys)begin
  if(transaction_reset_sys)runtime_graphics_fault<=0;

  else if(tile_fault||sprite_fault)runtime_graphics_fault<=1;
 end
 pocket_load_supervisor_external #(.PAYLOAD_BYTES(PAYLOAD_BYTES),.FIFO_AW(FIFO_AW),.DIP_HEADER_BUNDLE(LIVE_DIP_ENABLE)) loader(
  .host_clk(host_clk),.sys_clk(sys_clk),.reset(reset),.boot_ready(boot_ready),
  .rearm(rearm),.host_run(loader_run),.request(request),.allcomplete(allcomplete),
  .bridge_wr(bridge_wr),.request_id(request_id),.request_size(request_size),
  .bridge_addr(bridge_addr),.bridge_data(bridge_data),
  .request_ack(request_ack),.request_ok(request_ok),.loader_ready(loader_ready),
  .word_ready(word_ready),.setup_done(raw_setup_done),.running(transport_running),
  .host_fault(host_fault),.session_fault(session_fault),.game_ready(transport_ready),
  .sysmode(sysmode),.dip0(header_dip0),.dip1(header_dip1),
  .sink_ready(sink_ready),.sink_done(sink_done),.sink_fault(store_fault||runtime_graphics_fault||save_abort),
  .sink_write(sink_write),.sink_flush(sink_flush),.sink_addr(sink_addr),.sink_byte(sink_byte),
  .tx_reset_raw(transaction_reset),.tx_reset_sys(transaction_reset_sys)
 );
 pocket_external_rom_store storage(
  .clk(sys_clk),.reset(transaction_reset_sys),
  .sink_write(sink_write),.sink_flush(sink_flush),.sink_addr(sink_addr),.sink_byte(sink_byte),
  .sink_ready(sink_ready),.sink_done(sink_done),.sink_fault(store_fault),
  .local_write(local_write),.local_addr(local_addr),.local_byte(local_byte),
  .ext_write(ext_write),.ext_word_addr(ext_word_addr),.ext_data(ext_data),.ext_be(ext_be),
  .ext_ready(ext_ready),.ext_flush(ext_flush),.ext_flush_ready(ext_flush_ready),
  .ext_done(ext_done),.ext_fault(ext_fault)
 );
  // Exact known regional payload guard. Option exposure must additionally
 // be gated by board_ready and a verified cheat capability table.
 wire [1:0] wbml_id;
 pocket_wbml_identity_guard wbml_guard(
  .clk(sys_clk),.reset(transaction_reset_sys),.session_start(transaction_reset_sys),
  .transport_fault(session_fault||store_fault||runtime_graphics_fault),
  .payload_write(sink_write),.payload_addr(sink_addr),.payload_byte(sink_byte),
  .loaded(transport_ready),.sysmode(sysmode),.identity(wbml_id),.compatible()
 );
 assign wbml_variant=board_ready?wbml_id:2'd0;
 // English-only, host-shadow RMW to atomic system-domain cheat records.
 // Do not gate board_ready on update_busy (identity would be revoked).
 wire [128:0] cheat_code;
 wire cheat_clear,cheat_enable;
 generate if(WBML_CHEATS_ENABLE)begin : wbml_cheats
  pocket_apf_wbml_cheat_bridge cheat_register(
   .host_clk(host_clk),.sys_clk(sys_clk),.epoch_reset(transaction_reset),
   .host_fault(host_fault),.sys_fault(session_fault||store_fault||runtime_graphics_fault),
   .session_ready(board_ready),.wbml_variant(wbml_variant),
   .bridge_rd(bridge_rd),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
   .bridge_hit(cheat_reg_hit),.bridge_rd_data(cheat_reg_rd_data),
   .eligible_host(),.eligible_sys(),.selected_mask(),.applied_mask(),.update_busy(),
   .cheat_clear(cheat_clear),.cheat_enable(cheat_enable),.cheat_code(cheat_code),.cheat_tainted(cheat_tainted));
 end else begin : no_wbml_cheats
  assign cheat_reg_hit=1'b0;
  assign cheat_reg_rd_data=32'd0;
  assign cheat_tainted=1'b0;
  assign cheat_code=129'd0;
  assign cheat_clear=1'b1;
  assign cheat_enable=1'b0;
 end endgenerate
 // Exact Japan New original-ROM jukebox. Keep option and pause independent
 // of board_ready, not gating transport readiness on cue updates.
 wire music_allowed,jukebox_on,jukebox_pause,jukebox_busy;
 wire [7:0] jukebox_id;
 generate if(WBML_JUKEBOX_ENABLE)begin : wbml_jukebox
  pocket_apf_wbml_jukebox_bridge jukebox_register(
   .host_clk(host_clk),.sys_clk(sys_clk),.epoch_reset(transaction_reset),
   .host_fault(host_fault),.sys_fault(session_fault||store_fault||runtime_graphics_fault||save_abort),
   .session_ready(board_ready),.wbml_variant(wbml_variant),
   .bridge_rd(bridge_rd),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
   .jukebox_busy(jukebox_busy),.bridge_hit(jukebox_reg_hit),.bridge_rd_data(jukebox_reg_rd_data),
   .eligible_host(),.music_allowed(music_allowed),.jukebox_on(jukebox_on),.pause_request(jukebox_pause),
   .selected_track(),.jukebox_id(jukebox_id));
 end else begin : no_wbml_jukebox
  assign jukebox_reg_hit=1'b0;
  assign jukebox_reg_rd_data=32'd0;
  assign music_allowed=1'b0;
  assign jukebox_on=1'b0;
  assign jukebox_pause=1'b0;
  assign jukebox_id=8'd0;
 end endgenerate
 // Score work RAM is available only for the two CRC-qualified identities.
 // Cheat taint suppresses host publication, not a legitimate staged restore.
 wire score_pause_request,score_ram_write,score_ram_quiescent;
 wire [15:0] score_ram_addr;
 wire [7:0] score_ram_wdata,score_ram_rdata;
 generate if(WBML_HISCORE_ENABLE)begin : wbml_scores
  pocket_wbml_hiscore_candidate score_engine(
   .clk(sys_clk),.reset(reset),.session_start(transaction_reset_sys),
   .transport_fault(session_fault||store_fault||runtime_graphics_fault),
   .rom_identity(wbml_id),.board_ready(board_ready),
   .load_begin(save_load_begin),.load_word_valid(save_load_word_valid),.load_end(save_load_end),
   .load_word_index(save_load_word_index),.load_bytes(save_load_bytes),
   .capture_request(save_capture_request&&!cheat_tainted),.ram_quiescent(score_ram_quiescent),
   .ram_read(score_ram_rdata),.ram_pause_request(score_pause_request),.ram_write(score_ram_write),
   .ram_address(score_ram_addr),.ram_write_data(score_ram_wdata),.restore_done(),.restore_rejected(),
   .session_abort_required(save_abort),.save_ready(save_ready),.capture_complete(save_capture_complete),.save_record(save_record));
 end else begin : no_wbml_scores
  assign score_pause_request=1'b0;
  assign score_ram_write=1'b0;
  assign score_ram_addr=16'd0;
  assign score_ram_wdata=8'd0;
  assign save_abort=1'b0;
  assign save_ready=1'b0;
  assign save_capture_complete=1'b0;
  assign save_record=128'd0;
 end endgenerate
 // Enable only the exact two qualified special-profile mode headers.
 // The special mapper readiness is the admitted running game session, NOT
 // graphics board release. The latter may be stopped/drained by keyboard F3.
 // Original B24 iRST includes key_reset; the Dakko row mux uses RESET only.
 wire special_selected;
 generate if(SPECIAL_CONTROLS_ENABLE)begin : special_profile
  assign special_selected=special_control_supported&&
      (sysmode==32'h0000000e||sysmode==32'h5f010401);
 end else begin : common_only
  assign special_selected=1'b0;
 end endgenerate
 wire board_soft_reset=special_selected&&sysmode==32'h5f010401&&special_soft_reset;
 wire selected_pause=special_selected?special_pause:pause;
 assign inp0=special_selected?special_inp0:common_inp0;
 assign inp1=special_selected?special_inp1:common_inp1;
 assign inp2=special_selected?special_inp2:common_inp2;
 // A combinational readiness/fault cone must not drive CPU, controls or
 // video/audio resets and data muxes directly. Keep raw admission fail-closed
 // for memory transactions. Dedicated two-flop local release barriers assert
 // immediately on any revocation, including fault/epoch/F3, and release only
 // after two SYS edges of continuous readiness. Normal gameplay cadence is
 // unchanged; only reset release is delayed. No raw reset fed downstream.
 wire control_admit_now=transport_ready&&dip_valid&&(common_supported||special_selected)&&!transaction_reset_sys&&!reset;
 wire control_hold;
 pocket_reset_release control_release(.clk(sys_clk),.assert_reset(!control_admit_now),.local_reset(control_hold));
 assign control_session_ready=!control_hold;
 // F3 temporarily drops read phase so the existing SDRAM frontend masks and
 // drains stale accepted requests; no loader epoch reset or loss of committed memory.
 assign read_phase_request=control_admit_now&&control_session_ready&&!board_soft_reset;
 wire board_admit_now=read_phase_request&&ext_run_ready&&!tile_fault&&!sprite_fault;
 wire game_hold;
 pocket_reset_release game_release(.clk(sys_clk),.assert_reset(!board_admit_now),.local_reset(game_hold));
 assign board_ready=!game_hold;
 assign read_reset=!board_ready;
 // The immediate raw guard independently blocks external transactions even
 // within the delta it takes for asynchronous assertion to settle.
 wire read_live=board_admit_now&&board_ready;
 assign tile_word_req=read_live&&tile_req;
 assign sprite_word_req=read_live&&sprite_req;
 pocket_common_controls controls(
  .clk(sys_clk),.reset(reset),.session_ready(board_ready),.sysmode(sysmode),
  .joy1(joy1),.joy2(joy2),.key_start1(key_start1),.key_start2(key_start2),
  .key_coin1(key_coin1),.key_coin2(key_coin2),.key_service(key_service),
  .key_test(key_test),.osd_service(osd_service),.osd_test(osd_test),
  .common_supported(common_supported),.inp0(common_inp0),.inp1(common_inp1),.inp2(common_inp2)
 );
 sega_pocket_external_board_boundary #(.WBML_CHEATS_ENABLE(WBML_CHEATS_ENABLE),.MAME_DAC_RGB(MAME_DAC_RGB), .WBML_HISCORE_ENABLE(WBML_HISCORE_ENABLE),.WBML_JUKEBOX_ENABLE(WBML_JUKEBOX_ENABLE)) board(
  .clk_sys(sys_clk),.reset(reset),.ready(board_ready),.pause(selected_pause),
  .sysmode(sysmode),.inp0(inp0),.inp1(inp1),.inp2(inp2),.dip0(dip0),.dip1(dip1),
  .rom_write(local_write),.rom_addr(local_addr),.rom_byte(local_byte),.enhanced_stereo(enhanced_stereo),
   .cheat_code(cheat_code),.cheat_clear(cheat_clear),.cheat_enable(cheat_enable),
  .music_allowed(music_allowed),.jukebox_on(jukebox_on),.jukebox_pause(jukebox_pause),.jukebox_id(jukebox_id),.jukebox_busy(jukebox_busy),
  .score_pause_request(score_pause_request),.score_ram_write(score_ram_write),.score_mode_eligible((wbml_id==1||wbml_id==2)),
  .score_ram_addr(score_ram_addr),.score_ram_wdata(score_ram_wdata),
  .score_ram_rdata(score_ram_rdata),.score_ram_quiescent(score_ram_quiescent),
  .pixel_ce(pixel_ce),.hblank(hblank),.vblank(vblank),.hs(hs),.vs(vs),.rgb(rgb),
  .audio_l(audio_l),.audio_r(audio_r),.mux_clock(mux_clock),
  .tile_word_req(tile_req),.tile_word_addr(tile_word_addr),.tile_word_ready(tile_word_ready&&read_live),
  .tile_word_valid(tile_word_valid&&read_live),.tile_word_data(tile_word_data),.tile_fetch_fault(tile_fault),
  .sprite_word_req(sprite_req),.sprite_word_addr(sprite_word_addr),.sprite_word_ready(sprite_word_ready&&read_live),
  .sprite_word_valid(sprite_word_valid&&read_live),.sprite_word_data(sprite_word_data),.sprite_fetch_fault(sprite_fault)
 );
endmodule

