// Actual game/cache/APF parser/ingress/CRC/readback/owner/CDC/physical pin hierarchy.
// APF bridge words and qualified clock phases external; not a vendor core_top.
// Cold-reset contract: assert only before config or proven idle/reconfiguration.
// Runtime warm reset is intentionally terminal/fail-closed until producer quiescence.
module p008_pocket_qos_shell #(parameter bit ENABLE_STREAM=0, parameter bit ENABLE_PASSIVE_DIAG=0, parameter bit ENABLE_LANE3_STREAM=0)(
 input logic host_clk,sys_clk,clk24,vid_clk,vid_clk90,mclk,mem_clk,
 input logic dram_clk_fwd,cram0_clk_fwd,cram1_clk_fwd,
 input logic cold_reset,pll_locked,audio_ready,
 input logic [2:0] clock_diag,
 // Palette/queue sideband status must come from the same sys_clk domain.
 output wire [16:0] sram_a,
 input wire [15:0] sram_dq_in,
 output wire [15:0] sram_dq_out,
 output wire sram_dq_oe,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 input logic bridge_rd,bridge_wr,
 input logic [31:0] bridge_addr,bridge_wr_data,
 output wire [31:0] bridge_rd_data,
 output wire bridge_endian_little,
 input logic [31:0] cont1_key,cont2_key,
 output wire host_online,host_setup,host_running,host_fault,
 output wire game_reset,reconfigure_required,
 output wire [31:0] accepted_bytes,issued_bytes,retired_bytes,
 output wire [31:0] expected_crc,observed_crc,written_bytes,readback_bytes,
 output wire [23:0] video_rgb,
 output wire video_rgb_clock,video_rgb_clock_90,video_de,video_skip,video_hs,video_vs,
 output wire audio_mclk,audio_bclk,audio_lrck,audio_dac,audio_fault,
 output wire [12:0] dram_a,
 output wire [1:0] dram_ba,dram_dqm,
 inout wire [15:0] dram_dq,
 output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n,
 output wire [21:16] cram0_a,cram1_a,
 inout wire [15:0] cram0_dq,cram1_dq,
 input wire cram0_wait,cram1_wait,
 output wire cram0_clk,cram0_adv_n,cram0_cre,cram0_ce0_n,cram0_ce1_n,cram0_oe_n,cram0_we_n,cram0_ub_n,cram0_lb_n,
 output wire cram1_clk,cram1_adv_n,cram1_cre,cram1_ce0_n,cram1_ce1_n,cram1_oe_n,cram1_we_n,cram1_ub_n,cram1_lb_n,
    output wire selection_identity_verified,sel_monitor_active,
    output wire sel_profile_valid,
    output wire [1:0] sel_profile_id,
    output wire sel_locked,
    output wire [7:0] sel_picked1,sel_picked2,sel_picked_aux
);
 wire palette_initialized,palette_terminal,palette_cold_reset,palette_allow;
 wire raw_online,raw_setup,raw_running,raw_fault,begin_valid,begin_response;
 wire [1:0] begin_status;
 wire [15:0] begin_slot;
 wire [47:0] begin_size;
 wire bridge_valid,host_finish,enter_event,exit_event;
 logic exit_seen,host_cmd_fault;
 wire asset_wr,asset_done,verify_req,verify_valid,verify_ok,header_ready;
 wire [1:0] profile;
 wire [31:0] session_expected_bytes,profile_size,profile_crc;
 wire [1:0] asset_bank;
 wire [25:0] asset_addr;
 wire [127:0] asset_data;
 wire header_bad,sys_fault,sys_setup,stream_retire;
 wire runtime_identity_allow;
 wire [31:0] stream_addr,stream_data;
 wire runtime_req,runtime_wr,runtime_done,runtime_fault,runtime_stream;
 wire runtime_stream_valid,runtime_stream_retired,runtime_stream_fault,runtime_stream_take;
 wire [15:0] runtime_stream_data;
 
  wire sd_request,sd_valid,sd_resp_error,sd_fault,sd_active;
  wire [18:0] sd_line_addr;
  wire [127:0] sd_data;
  wire sd_target_read,sd_target_ack,sd_target_done,sd_slot0_update,sd_slot0_begin;
  wire [15:0] sd_target_id;
  wire [31:0] sd_target_offset,sd_target_addr,sd_target_length;
  wire [2:0] sd_target_err;
  wire sd_table_valid,sd_boot_fault;
 wire sd_sys_si,sd_title_admit,sd_title_cdc_fault,sd_host_profile2,sd_host_si,sd_host_title_ready,sd_host_title_fault;
  logic sd_session;
  wire runtime_side_req,runtime_side_done;
 wire [23:0] runtime_side_pa;
 wire [127:0] runtime_side_dout;
 logic [127:0] runtime_dout_hi;
 wire [127:0] pair_hi_raw;
 wire gfx_wait,cpu_wait;
 wire [15:0] pair_status,wait_status,diag_qos,bank_status,extra_status,cpu_status;
 wire [2:0] diag_owner;
 wire diag_strict,diag_cpu_ce,diag_cpu_stall;
 (* async_reg="true", preserve *) logic [111:0] perf_meta,perf_sync;
 wire [15:0] parallel_status;
 generate if(ENABLE_PASSIVE_DIAG) begin : g_passive_perf
 always_ff @(posedge host_clk)begin
  if(apf_power_reset)begin perf_meta<=0;perf_sync<=0;end
  else begin perf_meta<={parallel_status,cpu_status,diag_qos,bank_status,extra_status,pair_status,wait_status};perf_sync<=perf_meta;end
 end
 p062_perf_diag perf(.clk(sys_clk),.rst(game_reset),.frame(diag_frame),.pair_req(runtime_req&&runtime_addr[0]&&diag_owner==0),.done(runtime_done),.gfx_wait,.cpu_wait,.pair_status,.wait_status);
 p065_extra_diag extra(.clk(sys_clk),.rst(game_reset),.frame(diag_frame),.cpu_ps(runtime_side_req||(runtime_req&&runtime_bank!=0&&diag_owner==3)),.char_ps(runtime_req&&runtime_bank!=0&&diag_owner==0),.strict(diag_strict),.map_pair(runtime_req&&runtime_done&&runtime_addr[0]&&diag_owner==4),.bank_status,.extra_status);
 p100_parallel_diag parallel_diag_count(.clk(sys_clk),.rst(game_reset),.frame(diag_frame),
  .side_done(runtime_side_done),.overlap(runtime_side_req&&runtime_req&&runtime_bank==0),.status(parallel_status));
 p065_cpu_diag cpu_diag_count(.clk(sys_clk),.rst(game_reset),.frame(diag_frame),.cpu_ce(diag_cpu_ce),.cpu_stall(diag_cpu_stall),.cpu_status);
 end else begin : g_no_passive_perf
  assign perf_meta=112'b0;
  assign perf_sync=112'b0;
  assign pair_status=16'b0;
  assign wait_status=16'b0;
  assign bank_status=16'b0;
  assign extra_status=16'b0;
  assign cpu_status=16'b0;
  assign parallel_status=16'b0;
 end endgenerate
 wire [1:0] runtime_bank;
 wire [25:0] runtime_addr;
 wire [127:0] runtime_din,runtime_dout;
 wire physical_ready,pipeline_fault,source_idle,destination_idle;
 wire load_mode,select_verify,verify_enable,runtime_release,terminal;
 wire [31:0] total_stream_bytes;
 wire [1:0] id_total_match,id_crc_match;
 wire id_readback_match;
 wire verifier_valid,verifier_ok,abort_busy,verifier_fault,rd_req;
 wire [7:0] verifier_detail;
 wire [1:0] rd_bank;
 wire [25:0] rd_addr;
 wire guard_req,guard_wr,guard_stream,guard_fault,game_done;
 wire [1:0] guard_bank;
 wire [25:0] guard_addr;
 wire [127:0] guard_din,game_dout;
 (* async_reg="true", preserve *) logic dst_meta,dst_sync,hfault_meta,hfault_sync;
 (* async_reg="true", preserve *) logic init_meta_h,init_sync_h,release_meta_h,release_sync_h,run_meta_h,run_sync_h,term_meta_h,term_sync_h;
 wire pll_sync,host_lock_ready,host_lock_fault,sys_lock_fault;
 (* async_reg="true", preserve *) logic [1:0] host_release,sys_release;
 always_ff @(posedge host_clk or posedge cold_reset)
   if(cold_reset)host_release<=0;else host_release<={host_release[0],1'b1};
 always_ff @(posedge sys_clk or posedge cold_reset)
   if(cold_reset)sys_release<=0;else sys_release<={sys_release[0],1'b1};
 wire host_rst=!host_release[1],sys_rst=!sys_release[1];
 p008_apf_lock_monitor lock_monitor(.host_clk,.sys_clk,.host_rst,.sys_rst,.raw_lock(pll_locked),
  .host_ready(host_lock_ready),.host_fault(host_lock_fault),.sys_ready(pll_sync),.sys_fault(sys_lock_fault));
 wire healthy=!sys_lock_fault&&!pipeline_fault&&!runtime_fault&&!guard_fault&&!sys_fault&&!hfault_sync&&!palette_terminal;
 wire memory_ready=!sys_rst&&physical_ready&&pll_sync&&healthy&&(!terminal||(verify_valid&&!verify_ok))&&!abort_busy;
 assign palette_cold_reset=sys_rst;
 assign palette_allow=memory_ready&&palette_initialized&&runtime_release&&!game_reset;
 wire system_terminal=terminal||!healthy;
 assign reconfigure_required=system_terminal||host_lock_fault;
 always_ff @(posedge sys_clk or posedge sys_rst)begin
  if(sys_rst)begin dst_meta<=0;dst_sync<=0;hfault_meta<=0;hfault_sync<=0;end
  else begin
    dst_meta<=destination_idle;dst_sync<=dst_meta;
    hfault_meta<=host_cmd_fault;hfault_sync<=hfault_meta;
  end
 end
 always_ff @(posedge host_clk or posedge host_rst)begin
  if(host_rst)begin
    init_meta_h<=0;init_sync_h<=0;release_meta_h<=0;release_sync_h<=0;
    run_meta_h<=0;run_sync_h<=0;term_meta_h<=0;term_sync_h<=0;
    exit_seen<=0;host_cmd_fault<=0;
  end else begin
    init_meta_h<=memory_ready;init_sync_h<=init_meta_h;
    release_meta_h<=runtime_release;release_sync_h<=release_meta_h;
    run_meta_h<=!game_reset;run_sync_h<=run_meta_h;
    term_meta_h<=system_terminal;term_sync_h<=term_meta_h;
    if(exit_event)begin
      if(!host_setup||exit_seen)host_cmd_fault<=1;
      else exit_seen<=1;
    end
    if(enter_event&&exit_seen)host_cmd_fault<=1;
    // Raw asset writes have no APF ready/ack. Never silently drop a
    // premature offline write and later let the session look healthy.
         if(bridge_valid&&!host_online)host_cmd_fault<=1;
     if(sd_session&&sd_slot0_update&&exit_seen)host_cmd_fault<=1;
  end
 end
   assign host_fault=raw_fault||term_sync_h||host_cmd_fault||host_lock_fault||(sd_session&&(sd_boot_fault||sd_host_title_fault||sd_title_cdc_fault));
 assign host_online=raw_online&&init_sync_h&&host_lock_ready&&!host_fault&&!host_rst;
   assign host_setup=raw_setup&&release_sync_h&&host_online&&(!sd_session||sd_table_valid);
 assign host_running=run_sync_h&&exit_seen&&host_online;
 // The raw 74.25 MHz framework responder comes online before PLL/memory.
 // FPGA configuration initializes the shift register; cold_reset is a game
 // reset, NOT the APF interface reset. Status 1 is readable during startup.
 wire apf_power_reset;
 wire [2:0] boot_bank_ready;
 wire [15:0] boot_status_diag,base_boot_status_diag;
 wire [7:0] psram_fault_detail;
 (* async_reg="true", preserve *) logic [7:0] detail_meta,detail_sync;
 always_ff @(posedge host_clk)begin
  if(apf_power_reset)begin detail_meta<=0;detail_sync<=0;end
  else begin detail_meta<=psram_fault_detail;detail_sync<=detail_meta;end
 end
 assign boot_status_diag=(base_boot_status_diag[15]&&base_boot_status_diag[14]&&detail_sync!=0)?{4'hd,1'b0,base_boot_status_diag[6:4],detail_sync}:base_boot_status_diag;
 p027_boot_diag boot_diag(.clk(host_clk),.reset(apf_power_reset),
  .flags({host_fault,system_terminal,healthy,raw_online,host_lock_ready,!host_rst,
          palette_initialized,physical_ready,boot_bank_ready,pll_locked,clock_diag}),
  .status(base_boot_status_diag));
 // Record progress and faults in their source domains. These sticky flags
 // cross independently and have no feedback into game, memory or APF resets.
 logic [11:0] runtime_history;
 logic video_sync_seen=1'b0;
 // APF POR is host-clocked; diagnostic video flags release only on video edges.
 (* async_reg="true", preserve *) logic [1:0] video_por_release=2'b00;
 wire video_por_reset=!video_por_release[1];
 always_ff @(posedge vid_clk or posedge apf_power_reset)
   if(apf_power_reset) video_por_release<=0;else video_por_release<={video_por_release[0],1'b1};
 (* async_reg="true" *) logic [12:0] runtime_diag_meta,runtime_diag_sync;
 always_ff @(posedge sys_clk) begin
   if(sys_rst) runtime_history<=0;
   else runtime_history<=runtime_history|{(runtime_done||runtime_side_done)&&!game_reset,
     (runtime_req||runtime_side_req)&&!game_reset,terminal,header_bad,sys_lock_fault,sys_fault,
     guard_fault,runtime_fault,pipeline_fault,palette_terminal,palette_initialized,!game_reset};
 end
 always_ff @(posedge vid_clk or posedge video_por_reset) begin
   if(video_por_reset) video_sync_seen<=0;
   else if(video_vs) video_sync_seen<=1;
 end
 always_ff @(posedge host_clk) begin
   if(apf_power_reset) begin runtime_diag_meta<=0;runtime_diag_sync<=0;end
   else begin
     runtime_diag_meta<={video_sync_seen,runtime_history};
     runtime_diag_sync<=runtime_diag_meta;
   end
 end
 wire diag_line,diag_frame,diag_miss,map_active;
 wire [15:0] map_status;
 (* async_reg="true", preserve *) logic [16:0] map_diag_meta,map_diag_sync;
 generate if(ENABLE_PASSIVE_DIAG) begin : g_passive_map
 p060_memory_diag diag(.clk(sys_clk),.cold_rst(sys_rst),.active(header_ready),.bank_check(profile==0),
   .asset_req(asset_wr),.asset_done,.verify_req(rd_req),.verify_pass(verifier_valid&&verifier_ok),
   .asset_bank,.verify_bank(rd_bank),.runtime_bank,.runtime_req,.runtime_done,.runtime_wr,
   .diag_line(diag_line&&!game_reset),.diag_frame(diag_frame&&!game_reset),.diag_miss,
   .active_seen(map_active),.status(map_status));
 always_ff @(posedge host_clk) begin
   if(apf_power_reset)begin map_diag_meta<=0;map_diag_sync<=0;end
   else begin map_diag_meta<={map_active,map_status};map_diag_sync<=map_diag_meta;end
 end
 end else begin : g_no_passive_map
  assign map_active=1'b0;
  assign map_status=16'b0;
  assign map_diag_meta=17'b0;
  assign map_diag_sync=17'b0;
 end endgenerate
 wire [6:0] native_progress;
 wire [7:0] ingress_fault_diag;
 // P1154: nonfault live progress display is superseded by the recorder.
 (* async_reg="true", preserve *) logic [15:0] runtime_progress_meta,runtime_progress_sync;
 always_ff @(posedge host_clk) begin
  if(apf_power_reset) begin runtime_progress_meta<=0;runtime_progress_sync<=0;end
  else begin
   runtime_progress_meta<=verifier_fault?{8'hf1,verifier_detail}:sys_fault?{8'hf0,ingress_fault_diag}:16'b0;
   runtime_progress_sync<=runtime_progress_meta;
  end
 end
 wire [15:0] runtime_diag={host_cmd_fault||host_lock_fault,run_sync_h,exit_seen,runtime_diag_sync};
   p024_apf_poweron apf_por(.clk(host_clk),.reset(apf_power_reset));
  // This host-side assembly is provisional until exact full-loader and shell tests.
  // Boot stream addresses are absolute file byte offsets; normalization matches
  // p025_batch_mapper. Commit only after original verifier/setup release.
  wire sd_boot_begin=sd_slot0_begin;
  wire sd_invalidate=sd_slot0_update;
  wire sd_runtime_cancel=sd_slot0_begin||sd_slot0_update||enter_event||term_sync_h||host_rst;
  logic [1:0] sd_host_profile;
  always_ff @(posedge host_clk or posedge host_rst)begin
    if(host_rst)sd_host_profile<=0;
    else if(sd_boot_begin)begin
      case(begin_size)
       48'd46661664,48'd48758816,48'd50855968:sd_host_profile<=0;
       48'd55050272,48'd57147424:sd_host_profile<=1;
       48'd67633184,48'd69730336,48'd73924640:sd_host_profile<=2;
       default:sd_host_profile<=3;
      endcase
    end
  end
  p2_host_title_select sd_title_host(.clk(host_clk),.rst(host_rst),.invalidate(sd_invalidate),.boot_begin(sd_boot_begin),.begin_size,
    .word_valid(sd_session&&bridge_valid&&host_online),.word_addr(bridge_addr),.word_data(bridge_wr_data),
    .profile2(sd_host_profile2),.p2_si(sd_host_si),.title_ready(sd_host_title_ready),.fault(sd_host_title_fault));
  p521_sd_title_admit sd_title_epoch(.epoch_rst(cold_reset),.host_clk,.host_rst,.host_begin(sd_boot_begin),.host_invalidate(sd_invalidate),
    .host_profile2(sd_host_profile2),.host_title_ready(sd_host_title_ready),.host_si(sd_host_si),.host_title_fault(sd_host_title_fault),
    .sys_clk,.sys_rst,.sys_header_retire(stream_retire&&stream_addr==32'd28&&header_ready&&!header_bad),
    .sys_si(sd_sys_si),.sys_profile2(profile==2||profile==0),.admit(sd_title_admit),.fault(sd_title_cdc_fault));
  wire [31:0] sd_gfx_base=sd_host_profile==0?32'h00880020:32'h01080020;
  wire [31:0] sd_gfx_offset=bridge_addr-sd_gfx_base;
  wire sd_boot_cold;wire [1:0] sd_boot_slot;
  p519_sd_regions boot_cold(.profile(sd_host_profile),.p2_si(sd_host_si),.region(sd_gfx_offset[25:21]),.cold(sd_boot_cold),.slot(sd_boot_slot));
  wire [31:0] sd_gfx_len=sd_host_profile==3?32'h04000000:sd_host_profile==2?32'h03000000:32'h02400000;
  wire sd_boot_word=sd_session&&bridge_valid&&host_online&&sd_gfx_offset<sd_gfx_len&&sd_boot_cold&&(!sd_host_profile2||sd_host_title_ready);
  wire [31:0] sd_packed_word={9'd0,sd_boot_slot,sd_gfx_offset[20:0]};
  wire sd_fully_resident=sd_host_profile==1||(sd_host_title_ready&&(sd_host_profile==0||(sd_host_profile==2&&sd_host_si)));
   wire [21:0] sd_word_limit=sd_fully_resident?22'd0:sd_host_profile==3?22'd2097152:22'd1048576;
  wire [31:0] sd_boot_data={bridge_wr_data[7:0],bridge_wr_data[15:8],bridge_wr_data[23:16],bridge_wr_data[31:24]};
  wire sd_commit=sd_session&&!sd_table_valid&&!sd_boot_fault&&sd_title_admit&&raw_setup&&release_sync_h&&host_online;
  always_ff @(posedge host_clk or posedge host_rst) begin
    if(host_rst) sd_session<=0;
    else if(sd_slot0_begin)sd_session<=sd_boot_begin;
    else if(sd_slot0_update)sd_session<=0;
  end
  wire cache_fill_req,cache_fill_idle,cache_fill_wr,cache_fill_done,cache_fill_error;
  wire [31:0] cache_fill_offset,cache_fill_data;
  wire [9:0] cache_fill_index;
  wire transport_fill_req,transport_fill_idle,transport_fill_wr,transport_fill_done,transport_fill_error;
  wire [31:0] transport_fill_offset,transport_fill_data;
  wire [9:0] transport_fill_index;
  wire sd_transport_busy,sd_transport_timeout,sd_cache_busy,sd_cache_fault,sd_filtered_ingress;
  // Host-only passive first failing fill witness, no CDC and no gameplay control.
  wire [4:0] sd_failure_detail;
  reg [31:0] trace_sd_witness;
  reg trace_sd_ack_seen;
  wire trace_sd_first_error=(transport_fill_done&&transport_fill_error)||(cache_fill_done&&cache_fill_error);
  wire [14:0] trace_sd_page=sd_failure_detail[0]?sd_physical_fill[26:12]:sd_target_offset[26:12];
  always @(posedge host_clk)begin
    if(apf_power_reset)begin trace_sd_witness<=0;trace_sd_ack_seen<=0;end
    else begin
      if(sd_target_read)trace_sd_ack_seen<=0;
      else if(apf_ack)trace_sd_ack_seen<=1;
      if(!trace_sd_witness[31]&&trace_sd_first_error)
        trace_sd_witness<={1'b1,transport_fill_error,cache_fill_error&&!transport_fill_error,trace_sd_ack_seen||apf_ack,sd_failure_detail,apf_err,5'd0,trace_sd_page};
    end
  end

 // P585: slot 0 runtime SD reads own the target command lane; no diagnostic export.
 wire apf_done,apf_ack;
 wire [2:0] apf_err;
 wire sd_done_mux=apf_done;
 wire sd_ack_mux=apf_ack;
 wire [2:0] sd_err_mux=apf_err;
 
  p517_sd_page_cache #(.LINE_ADDR_WIDTH(19),.ROM_BASE(32'd0)) sd_cache(.host_clk,.game_clk(sys_clk),.reset(game_reset||sys_rst||sd_slot0_update),
    .request(sd_request&&runtime_identity_allow),.line_addr(sd_line_addr),.valid(sd_valid),.data(sd_data),.resp_error(sd_resp_error),.busy(sd_cache_busy),.fault(sd_cache_fault),
    .fill_request(cache_fill_req),.fill_offset(cache_fill_offset),.fill_idle(cache_fill_idle),.fill_wr(cache_fill_wr),
    .fill_word_index(cache_fill_index),.fill_data(cache_fill_data),.fill_done(cache_fill_done),.fill_error(cache_fill_error));
  p517_sd_crc_guard #(.TAIL_START(32'd0)) sd_crc(.host_clk,.config_reset(apf_power_reset),.asset_invalidate(sd_invalidate),.runtime_cancel(sd_runtime_cancel),
    .boot_begin(sd_boot_begin),.boot_word_valid(sd_boot_word),.boot_word_offset(sd_packed_word),.word_limit(sd_word_limit),.boot_word_data(sd_boot_data),
    .boot_commit(sd_commit),.boot_full_crc_ok(sd_commit),.table_valid(sd_table_valid),.boot_fault(sd_boot_fault),
    .cache_fill_request(cache_fill_req),.cache_fill_offset(cache_fill_offset),.cache_fill_idle(cache_fill_idle),.cache_fill_wr(cache_fill_wr),
    .cache_fill_word_index(cache_fill_index),.cache_fill_data(cache_fill_data),.cache_fill_done(cache_fill_done),.cache_fill_error(cache_fill_error),
    .transport_fill_request(transport_fill_req),.transport_fill_offset(transport_fill_offset),.transport_fill_idle(transport_fill_idle),
    .transport_fill_wr(transport_fill_wr),.transport_fill_word_index(transport_fill_index),.transport_fill_data(transport_fill_data),
    .transport_fill_done(transport_fill_done),.transport_fill_error(transport_fill_error));
  wire [31:0] sd_physical_fill;
  p519_sd_file file_map(.profile(sd_host_profile),.p2_si(sd_host_si),.packed_offset(transport_fill_offset[22:0]),.file_offset(sd_physical_fill));
  p517_sd_apf_transport #(.TAIL_START(32'h00880020),.TAIL_END(32'h05080020)) sd_transport(.host_clk,.config_reset(apf_power_reset),.runtime_enable(sd_session&&sd_table_valid&&host_running&&!sd_fully_resident),
    .session_cancel(sd_runtime_cancel),.fill_request(transport_fill_req),.fill_offset(sd_physical_fill),.fill_idle(transport_fill_idle),
    .fill_wr(transport_fill_wr),.fill_word_index(transport_fill_index),.fill_data(transport_fill_data),.fill_done(transport_fill_done),.fill_error(transport_fill_error),
    .target_grant(1'b1),.target_wants(),.target_read(sd_target_read),.target_id(sd_target_id),.target_offset(sd_target_offset),.target_addr(sd_target_addr),.target_length(sd_target_length),
    .target_ack(sd_ack_mux),.target_done(sd_done_mux),.target_err(sd_err_mux),.bridge_wr,.bridge_addr,.bridge_data(bridge_wr_data),
    .boot_bridge_valid(bridge_valid),.ingress_valid(sd_filtered_ingress),.busy(sd_transport_busy),.timed_out(sd_transport_timeout),.failure_detail(sd_failure_detail));

 // P585: preserve status aperture, remove recording/file export only.
 wire diag_pcm_source_valid,diag_pcm_deadline_miss;
 wire diag_shadow_source_valid,diag_shadow_overflow,diag_shadow_fault,diag_shadow_fault_wr;
 wire [10:0] diag_shadow_used;
 wire [26:0] diag_shadow_fault_addr;
 wire [2:0] diag_shadow_fault_owner,diag_shadow_fault_status;

// P1145 passive native save journal; one recording per normal core launch.
// Existing slot 103 native nonvolatile read on normal exit, no target commands.
 wire [31:0] trace_base_rd,trace_rd,publish_bytes,trace_upload_data;
 wire [7:0] trace_table_index;
 wire [11:0] trace_upload_offset;
 wire trace_upload_begin,trace_upload_write,trace_publish,trace_ready,trace_full,trace_read_ready,trace_fault,trace_existing,trace_bad_existing;
 wire trace_recoverable_fault,trace_recover_committed,trace_recover_request;
 wire [4:0] trace_word,trace_used;
 wire [31:0] trace_capture_word;
 wire trace_recording,trace_sealed,trace_video_frame,trace_black,trace_yellow,trace_band;
 wire [3:0] trace_status;
 wire trace_enable;
 wire trace_exit_stop;
 wire trace_save_busy=trace_enable||trace_status==4'd3||trace_status==4'd4;
 (* async_reg="true" *) logic trace_en_meta,trace_en_sync,trace_rec_meta,trace_rec_sync,trace_seal_meta,trace_seal_sync;
 wire trace_table_write=bridge_wr&&bridge_addr[31:24]==8'hf8&&bridge_addr[15:12]==4'h2&&bridge_addr[11:8]==0&&bridge_addr[1:0]==0;
 wire trace_payload=bridge_addr>=32'h20000400&&bridge_addr<32'h20000808&&bridge_addr[1:0]==0;
 wire trace_stop=trace_exit_stop||(bridge_wr&&(bridge_addr==32'h20000004||bridge_addr==32'hf7000004)&&bridge_wr_data==1);
 wire trace_start=bridge_wr&&(bridge_addr==32'h20000000||bridge_addr==32'hf7000000)&&bridge_wr_data==1;
 wire trace_append,trace_clear_journal;
  wire trace_reset_file=bridge_wr&&(bridge_addr==32'h2000000c||bridge_addr==32'hf700000c)&&bridge_wr_data==1;
  // The audio rate fault is independently synchronized before passive logging.
  (* async_reg="true" *) reg trace_rate_meta,trace_rate_sync;
  always @(posedge sys_clk)begin
   if(sys_rst)begin trace_rate_meta<=0;trace_rate_sync<=0;end
   else begin trace_rate_meta<=diag_qos[12];trace_rate_sync<=trace_rate_meta;end
  end
  wire [15:0] trace_qos={diag_qos[15:13],trace_rate_sync,diag_qos[11:0]};
 always_ff @(posedge sys_clk)begin
  if(sys_rst)begin trace_en_meta<=0;trace_en_sync<=0;end
  else begin trace_en_meta<=trace_enable;trace_en_sync<=trace_en_meta;end
 end
 always_ff @(posedge host_clk)begin
  if(apf_power_reset)begin trace_rec_meta<=0;trace_rec_sync<=0;trace_seal_meta<=0;trace_seal_sync<=0;end
  else begin trace_rec_meta<=trace_recording;trace_rec_sync<=trace_rec_meta;trace_seal_meta<=trace_sealed;trace_seal_sync<=trace_seal_meta;end
 end
 p1146_record_control trace_control(.clk(host_clk),.rst(apf_power_reset),.host_running,.ready(trace_ready),.full(trace_full),.fault(trace_fault),
  .recording(trace_rec_sync),.sealed(trace_seal_sync),.read_ready(trace_read_ready),.start(trace_start),.stop(trace_stop),.reset_file(trace_reset_file),.clear_journal(trace_clear_journal),.recoverable_fault(trace_recoverable_fault),.recover_committed(trace_recover_committed),.recover_fault_request(trace_recover_request),
  .enable(trace_enable),.append(trace_append),.menu_status(trace_status));
 // video output clock reset is independently synchronized; no game logic dependence.
 (* async_reg="true" *) logic [1:0] trace_vreset=2'b11;
 always_ff @(posedge vid_clk or posedge cold_reset)begin
  if(cold_reset)trace_vreset<=2'b11;else trace_vreset<={trace_vreset[0],1'b0};
 end
 p1154_unified_video_monitor trace_video(.vclk(vid_clk),.vrst(trace_vreset[1]),.video_de,.video_vs,.rgb(video_rgb),
 .gclk(sys_clk),.grst(sys_rst),.frame_event(trace_video_frame),.black_frame(trace_black),.yellow_frame(trace_yellow),.band_frame(trace_band));
 p1153_byte_status #(.BUILD(32'd1240)) trace_capture(.clk(sys_clk),.rst(sys_rst),.enable(trace_en_sync),.game_running(!game_reset&&runtime_identity_allow),
 .frame_pulse(diag_frame),.line_pulse(diag_line),.line_miss(diag_miss),.cpu_ce(diag_cpu_ce),.cpu_stall(diag_cpu_stall),.gfx_wait,
 .mem_req(runtime_req),.mem_done(runtime_done),.owner(diag_owner),.bank(runtime_bank),.addr(runtime_addr),
 .qos_detail(trace_qos),.faults({(|trace_qos[15:12]),sd_fault,(diag_shadow_source_valid&&(diag_shadow_fault||diag_shadow_overflow)),(diag_pcm_source_valid&&diag_pcm_deadline_miss),(system_terminal||runtime_fault)}),
 .rom_crc(profile_crc),.rom_bytes(profile_size),.observed_crc,.identity_verified(selection_identity_verified),
 .video_frame(trace_video_frame),.black_frame(trace_black),.yellow_frame(trace_yellow),.band_frame(trace_band),
 .recording(trace_recording),.sealed(trace_sealed),.word_index(trace_word),.word_data(trace_capture_word));
 p1145_native_journal trace_journal(.clk(host_clk),.rst(apf_power_reset),.table_write(trace_table_write),.table_word(bridge_addr[9:2]),.table_data(bridge_wr_data),
 .upload_begin(trace_upload_begin),.upload_size(begin_size),.upload_write(trace_upload_write),.upload_offset(trace_upload_offset),.upload_data(trace_upload_data),
 .boot_complete(host_finish),.append_start(trace_append),.clear_journal(trace_clear_journal),.recover_fault_request(trace_recover_request),.recoverable_fault(trace_recoverable_fault),.recover_committed(trace_recover_committed),.capture_word(trace_word),.capture_data(trace_capture_word),.sd_witness(trace_sd_witness),
 .read_word({bridge_addr[11],bridge_addr[9:2]}),.read_data(trace_rd),.ready(trace_ready),.full(trace_full),.read_ready(trace_read_ready),.existing(trace_existing),.bad_existing(trace_bad_existing),
 .publish(trace_publish),.publish_word(trace_table_index),.publish_size(publish_bytes),.fault(trace_fault),.used(trace_used));
 assign bridge_rd_data=(bridge_addr==32'h20000008||bridge_addr==32'hf7000008)?{28'd0,((trace_status==4'd1&&trace_bad_existing)?4'd6:(trace_status==4'd1&&trace_existing)?4'd5:(trace_status==4'd4) ? 4'd3 : trace_status)}:
  (bridge_addr==32'h20000018||bridge_addr==32'hf7000018)?{27'd0,trace_used}:
  (bridge_addr==32'h2000001c||bridge_addr==32'hf700001c)?{31'd0,trace_existing}:
  trace_payload?(trace_read_ready?trace_rd:32'd0):trace_base_rd;

  p008_apf_spi apf(.host_clk,.bridge_reset(apf_power_reset),.rd(bridge_rd),.wr(bridge_wr),
  .trace_read_ready,.trace_publish,.trace_save_busy,.trace_exit_stop,.trace_publish_word(trace_table_index),.trace_publish_size(publish_bytes),
  .bridge_addr,.bridge_data(bridge_wr_data),.read_data(trace_base_rd),.diag_open(1'b0),.diag_write(1'b0),
  .archive_reserve(1'b0),.archive_commit(1'b0),.archive_capture_full(1'b0),.archive_commit_page(4'b0),.archive_present(16'b0),.archive_busy(1'b0),.uploaded_present(16'b0),
  .upload_begin(trace_upload_begin),.upload_cancel(),.upload_write(trace_upload_write),.upload_page(),.upload_write_page(),.upload_offset(trace_upload_offset),.upload_data(trace_upload_data),
  .archive_allocate_valid(),.archive_allocate_page(),.archive_commit_allow(),.archive_commit_abort(),.archive_slot_full(),.archive_table_ready(),.archive_read_ready(),
  .diag_done(),.diag_err(),.diag_dock(),.diag_rtc_valid(),.diag_date(),.diag_time(),
  .host_online,.host_fault,.host_setup,.host_running,.boot_status_diag,.runtime_diag,.runtime_progress_diag(runtime_progress_sync),.map_diag_active(map_diag_sync[16]),.map_diag(map_diag_sync[15:0]),.pair_diag(perf_sync[31:16]),.wait_diag(perf_sync[15:0]),.qos_diag(perf_sync[79:64]),.bank_diag(perf_sync[63:48]),.extra_diag(perf_sync[47:32]),.cpu_diag(perf_sync[95:80]),.parallel_diag(perf_sync[111:96]),.begin_valid,.begin_slot,.begin_size,.begin_response,.begin_status,
     .diag_target_open(1'b0),.diag_target_write(1'b0),.diag_epoch(),.dynamic_mode(),.mode_valid(),.mixed_mode(),
     .sd_target_read(sd_target_read),.sd_target_id(sd_target_id),.sd_target_offset(sd_target_offset),
     .sd_target_addr(sd_target_addr),.sd_target_length(sd_target_length),.sd_target_ack(apf_ack),.sd_target_done(apf_done),.sd_target_err(apf_err),.sd_slot0_update,.sd_slot0_begin,
   .bridge_valid,.host_finish,.reset_enter(enter_event),.reset_exit(exit_event));
 p008_qos_game_batch_shell #(.HOST_TIMING_SPLIT(1),.ENABLE_STREAM(ENABLE_STREAM),.ENABLE_LANE3_STREAM(ENABLE_LANE3_STREAM)) game(.sram_a,.sram_dq_in,.sram_dq_out,.sram_dq_oe,.sram_oe_n,.sram_we_n,.sram_ub_n,.sram_lb_n,.palette_initialized,.palette_terminal,.palette_cold_reset,.palette_allow,.host_clk,.sys_clk,.clk24,.vid_clk,.vid_clk90,.mclk,.host_reset(host_rst),
  .reset(sys_rst),.pll_locked(pll_sync),.audio_ready(audio_ready),.memory_ready,.runtime_release,.terminal_hold(system_terminal),
     .begin_valid,.begin_slot,.begin_size,.bridge_valid(sd_filtered_ingress&&host_online),.bridge_payload_select(sd_filtered_ingress),.bridge_addr,.bridge_data(bridge_wr_data),
  .host_finish,.reset_enter(enter_event&&!exit_seen),.reset_exit(exit_event&&host_setup&&!exit_seen),.clear_session(1'b0),
  .host_online(raw_online),.host_fault(raw_fault),.host_setup(raw_setup),.host_running(raw_running),.begin_response,.begin_status,
  .bridge_endian_little,.cont1_key,.cont2_key,.asset_wr,.asset_bank,.asset_addr,.asset_data,.asset_done,
  .verify_req,.verify_valid,.verify_ok,.header_ready,.sd_sys_si,.profile,.session_expected_bytes,.profile_size,.profile_crc,.game_reset,.header_bad,.sys_fault,.sys_setup,.runtime_identity_allow,
  .selection_stream_crc(expected_crc),.selection_total_bytes(total_stream_bytes),.selection_readback_bytes(readback_bytes),.id_total_match,.id_crc_match,.id_readback_match,.selection_identity_verified,.sel_monitor_active,.sel_profile_valid,.sel_profile_id,.sel_locked,.sel_picked1,.sel_picked2,.sel_picked_aux,
  .stream_retire,.stream_addr,.stream_data,.accepted_bytes,.issued_bytes,.retired_bytes,
  .video_rgb,.video_rgb_clock,.video_rgb_clock_90,.video_de,.video_skip,.video_hs,.video_vs,
  .audio_mclk,.audio_bclk,.audio_lrck,.audio_dac,.audio_fault,
     .sd_enable(1'b1),.sd_request,.sd_line_addr,.sd_valid,.sd_resp_error,.sd_data,.sd_fault,.sd_active,
   .runtime_side_req,.runtime_side_pa,.runtime_side_done,.runtime_side_dout,.runtime_req,.runtime_wr,.runtime_stream,.runtime_stream_valid,.runtime_stream_retired,.runtime_stream_fault,.runtime_stream_data,.runtime_stream_take,.runtime_bank,.runtime_addr,.runtime_din,.runtime_done,.runtime_dout,.runtime_dout_hi,.gfx_wait,.cpu_wait,.runtime_fault,.native_progress,.ingress_fault_diag,.diag_line,.diag_frame,.diag_miss,.diag_owner,.diag_strict,.diag_qos,.diag_cpu_ce,.diag_cpu_stall,.diag_pcm_source_valid,.diag_pcm_deadline_miss,.diag_shadow_source_valid,.diag_shadow_used,.diag_shadow_overflow,.diag_shadow_fault,.diag_shadow_fault_wr,.diag_shadow_fault_addr,.diag_shadow_fault_owner,.diag_shadow_fault_status);
 p006_setup_supervisor supervise(.clk(sys_clk),.rst(sys_rst),.healthy,.initialized(memory_ready&&palette_initialized),.verify_req,
  .source_idle,.destination_idle(dst_sync),.asset_req(asset_wr),.verifier_valid,.verifier_ok,
  .verifier_busy(abort_busy),.verifier_rd(rd_req),.verifier_fault,.game_reset,
  .load_mode,.select_verify,.verify_enable,.verify_valid,.verify_ok,.runtime_release,.terminal);
 p025_asset_readback #(.RD_DATA_HELD(1)) verifier(.clk(sys_clk),.rst(sys_rst),.stream_retire,.stream_addr, .stream_data,.header_bad,.header_ready,.profile,.p2_si(sd_sys_si),.session_expected_bytes,.profile_size,.profile_crc,
  .verify_req(verify_enable),.verify_valid(verifier_valid),.verify_ok(verifier_ok),
  .rd_req,.rd_bank,.rd_addr,.rd_done(game_done&&select_verify),.rd_data(game_dout),
  .abort_busy,.fault(verifier_fault),.fault_detail(verifier_detail),.expected_crc,.observed_crc,.written_bytes,.readback_bytes,.total_stream_bytes,.id_total_match,.id_crc_match,.id_readback_match);
 p006_runtime_guard #(.ENABLE_STREAM(ENABLE_STREAM)) runtime_guard(.clk(sys_clk),.rst(sys_rst),.allow(runtime_release&&!game_reset&&runtime_identity_allow),
  .source_req(runtime_req),.source_wr(runtime_wr),.source_stream(runtime_stream),.source_bank(runtime_bank),.source_addr(runtime_addr),.source_din(runtime_din),
  .source_done(runtime_done),.source_dout(runtime_dout),.req(guard_req),.wr(guard_wr),.stream(guard_stream),.bank(guard_bank),.addr(guard_addr),.din(guard_din),
  .done(game_done&&!select_verify&&!load_mode),.dout(game_dout),.fault(guard_fault));
 // Raw paired payload is stable before game_done via the existing completion CDC.
 // Capture one cycle before the adapter consumes the registered runtime_done.
 // Unqualified payload is unobservable; no reset/control mux is required.
 always_ff @(posedge sys_clk) if(game_done) runtime_dout_hi<=pair_hi_raw;
 assign asset_done=game_done&&load_mode;
 p006_memory_pipeline #(.ENABLE_STREAM(ENABLE_STREAM),.ENABLE_LANE3_STREAM(ENABLE_LANE3_STREAM)) physical(.clk(sys_clk),.mem_clk,.rst(cold_reset),
  .side_allow(runtime_release&&!game_reset&&runtime_identity_allow),.side_source_req(runtime_side_req),.side_source_addr(runtime_side_pa),.side_source_done(runtime_side_done),.side_source_data(runtime_side_dout),.dram_clk_fwd,.cram0_clk_fwd,.cram1_clk_fwd,
  // Physical owner always uses the full-line transport, selected above it.
  // Supervisor load_mode still changes only after source AND destination drain.
  .load_mode(1'b0),.asset_req(1'b0),.asset_bank(2'b0),.asset_addr(26'b0),.asset_data(32'b0),.asset_done(),
  .game_req(load_mode?asset_wr:select_verify?rd_req:guard_req),
  .game_wr(load_mode?1'b1:!select_verify&&guard_wr),
  .game_stream(!load_mode&&!select_verify&&guard_stream),.game_stream_take(runtime_stream_take),
  .game_stream_valid(runtime_stream_valid),.game_stream_retired(runtime_stream_retired),.game_stream_fault(runtime_stream_fault),.game_stream_data(runtime_stream_data),
  .game_bank(load_mode?asset_bank:select_verify?rd_bank:guard_bank),
  .game_addr(load_mode?asset_addr:select_verify?rd_addr:guard_addr),
  .game_din(load_mode?asset_data:select_verify?128'b0:guard_din),.game_done,.game_dout,.pair_hi(pair_hi_raw),
  .memory_ready(physical_ready),.boot_bank_ready,.psram_fault_detail,.fault(pipeline_fault),.source_idle,.destination_idle,
  .dram_a,.dram_ba,.dram_dqm,.dram_dq,.dram_clk,.dram_cke,.dram_ras_n,.dram_cas_n,.dram_we_n,
  .cram0_a,.cram0_dq,.cram0_wait,.cram0_clk,.cram0_adv_n,.cram0_cre,.cram0_ce0_n,.cram0_ce1_n,.cram0_oe_n,.cram0_we_n,.cram0_ub_n,.cram0_lb_n,
  .cram1_a,.cram1_dq,.cram1_wait,.cram1_clk,.cram1_adv_n,.cram1_cre,.cram1_ce0_n,.cram1_ce1_n,.cram1_oe_n,.cram1_we_n,.cram1_ub_n,.cram1_lb_n);
endmodule



// Passive P060 memory observability. NO output participates in game control.
module p060_memory_diag(
 input logic clk,cold_rst,active,bank_check,asset_req,asset_done,verify_req,verify_pass,
 input logic [1:0] asset_bank,verify_bank,runtime_bank,
 input logic runtime_req,runtime_done,runtime_wr,diag_line,diag_frame,diag_miss,
 output logic active_seen, output wire [15:0] status
);
 logic load_seen,verified,read_seen,write_seen,slow_seen,miss_wait_seen;
 logic [1:0] bad_stage;
 logic [7:0] age,misses,last_misses;
 logic frame_seen;
 assign status={load_seen,verified,read_seen,write_seen,bad_stage,slow_seen,miss_wait_seen,last_misses};
 always_ff @(posedge clk) begin
  if(cold_rst) begin
   active_seen<=0;load_seen<=0;verified<=0;read_seen<=0;write_seen<=0;
   slow_seen<=0;miss_wait_seen<=0;bad_stage<=0;age<=0;misses<=0;last_misses<=8'hff;frame_seen<=0;
  end else if(active||active_seen) begin
   active_seen<=1;
   if(asset_req&&asset_done)load_seen<=1;
   if(verify_pass)verified<=1;
   if(runtime_req&&runtime_done)begin if(runtime_wr)write_seen<=1;else read_seen<=1;end
   if(bank_check&&bad_stage==0)begin
    if(asset_req&&asset_bank==2)bad_stage<=1;
    else if(verify_req&&verify_bank==2)bad_stage<=2;
    else if(runtime_req&&runtime_bank==2)bad_stage<=3;
   end
   if(!runtime_req||runtime_done)age<=0;
   else if(!(&age))age<=age+1'b1;
   if(runtime_req&&!runtime_done&&age>=8'd127)slow_seen<=1;
   if(diag_line&&diag_miss&&runtime_req&&!runtime_done)miss_wait_seen<=1;
   if(diag_frame)begin
    if(frame_seen)last_misses<=misses;
    frame_seen<=1;misses<={7'b0,diag_miss};
   end else if(diag_line&&diag_miss&&frame_seen&&!(&misses))misses<=misses+1'b1;
  end
 end
endmodule

// P062 frame snapshots; no feedback to game. Counts saturate, sample phase free-running.
module p062_perf_diag(input logic clk,rst,frame,pair_req,done,gfx_wait,cpu_wait,
 output logic [15:0] pair_status,wait_status);
 logic [11:0] pairs;
 logic [7:0] age,peak,gfx,cpu;
 logic [12:0] sample_div;
 always_ff @(posedge clk)begin
  if(rst)begin pairs<=0;age<=0;peak<=0;gfx<=0;cpu<=0;sample_div<=0;pair_status<=0;wait_status<=0;end
  else begin
   sample_div<=sample_div+1'b1;
   if(!pair_req||done)age<=0;else if(!(&age))age<=age+1'b1;
   if(frame)begin pair_status<={pairs[11:4],peak};wait_status<={gfx,cpu};pairs<=0;peak<=0;gfx<=0;cpu<=0;end
   else begin
    if(pair_req&&done)begin if(!(&pairs))pairs<=pairs+1'b1;if(age>peak)peak<=age;end
    if(&sample_div)begin if(gfx_wait&&!(&gfx))gfx<=gfx+1'b1;if(cpu_wait&&!(&cpu))cpu<=cpu+1'b1;end
   end
  end
 end
endmodule

// Extra passive sampled counters, all profile-independent. Map pairs saturate at 255*16.
module p065_extra_diag(input logic clk,rst,frame,cpu_ps,char_ps,strict,map_pair,
 output logic [15:0] bank_status,extra_status);
 logic [12:0] div;
 logic [7:0] cpu_count,char_count,strict_count;
 logic [11:0] map_count;
 always_ff @(posedge clk)begin
  if(rst)begin div<=0;cpu_count<=0;char_count<=0;strict_count<=0;map_count<=0;bank_status<=0;extra_status<=0;end
  else begin
   div<=div+1'b1;
   if(frame)begin
    bank_status<={cpu_count,char_count};extra_status<={strict_count,map_count[11:4]};
    cpu_count<=0;char_count<=0;strict_count<=0;map_count<=0;
   end else begin
    if(&div)begin
     if(cpu_ps&&!(&cpu_count))cpu_count<=cpu_count+1'b1;
     if(char_ps&&!(&char_count))char_count<=char_count+1'b1;
     if(strict&&!(&strict_count))strict_count<=strict_count+1'b1;
    end
    if(map_pair&&!(&map_count))map_count<=map_count+1'b1;
   end
  end
 end
endmodule

// Actual SH2 CE_R and CE_R with WAIT_N low, including all external bus clients.
// Count exact rising phase enables, not a periodic sample which aliases 25/96.
module p065_cpu_diag(input logic clk,rst,frame,cpu_ce,cpu_stall,
 output logic [15:0] cpu_status);
 logic [18:0] total,stall;
 always_ff @(posedge clk)begin
  if(rst)begin total<=0;stall<=0;cpu_status<=0;end
  else if(frame)begin
   cpu_status<={total[18:11],stall[18:11]};
   total<={18'd0,cpu_ce};stall<={18'd0,cpu_stall};
  end else begin
   if(cpu_ce&&!(&total))total<=total+1'b1;
   if(cpu_stall&&!(&stall))stall<=stall+1'b1;
  end
 end
endmodule

// C04A: per-frame completed side fills (saturating 8-bit) and sampled
// simultaneous in-flight side and SDR requests. Not a physical pin cycle count.
module p100_parallel_diag(input logic clk,rst,frame,side_done,overlap,output logic [15:0] status);
 logic [7:0] complete_count; logic [3:0] overlap_count;
 logic [12:0] div;
 always_ff @(posedge clk)begin
  if(rst)begin complete_count<=0;overlap_count<=0;status<=0;div<=0;end
  else begin
   div<=div+1'b1;
   if(frame)begin
    status<={complete_count,4'b0,overlap_count};
    complete_count<={7'b0,side_done};overlap_count<={3'b0,overlap&&(&div)};
   end else begin
    if(side_done&&!(&complete_count))complete_count<=complete_count+1'b1;
    if(overlap&&(&div)&&!(&overlap_count))overlap_count<=overlap_count+1'b1;
   end
  end
 end
endmodule
