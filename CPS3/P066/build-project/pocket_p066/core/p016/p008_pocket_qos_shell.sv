// Actual game/cache/APF parser/ingress/CRC/readback/owner/CDC/physical pin hierarchy.
// APF bridge words and qualified clock phases external; not a vendor core_top.
// Cold-reset contract: assert only before config or proven idle/reconfiguration.
// Runtime warm reset is intentionally terminal/fail-closed until producer quiescence.
module p008_pocket_qos_shell(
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
 output wire cram1_clk,cram1_adv_n,cram1_cre,cram1_ce0_n,cram1_ce1_n,cram1_oe_n,cram1_we_n,cram1_ub_n,cram1_lb_n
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
 wire [31:0] stream_addr,stream_data;
 wire runtime_req,runtime_wr,runtime_done,runtime_fault;
 wire [127:0] runtime_dout_hi;
 wire gfx_wait,cpu_wait;
 wire [15:0] pair_status,wait_status,diag_qos,bank_status,extra_status,cpu_status;
 wire [2:0] diag_owner;
 wire diag_strict,diag_cpu_ce,diag_cpu_stall;
 (* async_reg="true", preserve *) logic [95:0] perf_meta,perf_sync;
 always_ff @(posedge host_clk)begin
  if(apf_power_reset)begin perf_meta<=0;perf_sync<=0;end
  else begin perf_meta<={cpu_status,diag_qos,bank_status,extra_status,pair_status,wait_status};perf_sync<=perf_meta;end
 end
 p062_perf_diag perf(.clk(sys_clk),.rst(game_reset),.frame(diag_frame),.pair_req(runtime_req&&runtime_addr[0]&&diag_owner==0),.done(runtime_done),.gfx_wait,.cpu_wait,.pair_status,.wait_status);
 p065_extra_diag extra(.clk(sys_clk),.rst(game_reset),.frame(diag_frame),.cpu_ps(runtime_req&&runtime_bank!=0&&diag_owner==3),.char_ps(runtime_req&&runtime_bank!=0&&diag_owner==0),.strict(diag_strict),.map_pair(runtime_req&&runtime_done&&runtime_addr[0]&&diag_owner==4),.bank_status,.extra_status);
 p065_cpu_diag cpu_diag_count(.clk(sys_clk),.rst(game_reset),.frame(diag_frame),.cpu_ce(diag_cpu_ce),.cpu_stall(diag_cpu_stall),.cpu_status);
 wire [1:0] runtime_bank;
 wire [25:0] runtime_addr;
 wire [127:0] runtime_din,runtime_dout;
 wire physical_ready,pipeline_fault,source_idle,destination_idle;
 wire load_mode,select_verify,verify_enable,runtime_release,terminal;
 wire verifier_valid,verifier_ok,abort_busy,verifier_fault,rd_req;
 wire [7:0] verifier_detail;
 wire [1:0] rd_bank;
 wire [25:0] rd_addr;
 wire guard_req,guard_wr,guard_fault,game_done;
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
  end
 end
 assign host_fault=raw_fault||term_sync_h||host_cmd_fault||host_lock_fault;
 assign host_online=raw_online&&init_sync_h&&host_lock_ready&&!host_fault&&!host_rst;
 assign host_setup=raw_setup&&release_sync_h&&host_online;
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
 logic video_sync_seen;
 (* async_reg="true" *) logic [12:0] runtime_diag_meta,runtime_diag_sync;
 always_ff @(posedge sys_clk) begin
   if(sys_rst) runtime_history<=0;
   else runtime_history<=runtime_history|{runtime_done&&!game_reset,
     runtime_req&&!game_reset,terminal,header_bad,sys_lock_fault,sys_fault,
     guard_fault,runtime_fault,pipeline_fault,palette_terminal,palette_initialized,!game_reset};
 end
 always_ff @(posedge vid_clk or posedge apf_power_reset) begin
   if(apf_power_reset) video_sync_seen<=0;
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
 p060_memory_diag diag(.clk(sys_clk),.cold_rst(sys_rst),.active(header_ready),.bank_check(profile==0),
   .asset_req(asset_wr),.asset_done,.verify_req(rd_req),.verify_pass(verifier_valid&&verifier_ok),
   .asset_bank,.verify_bank(rd_bank),.runtime_bank,.runtime_req,.runtime_done,.runtime_wr,
   .diag_line(diag_line&&!game_reset),.diag_frame(diag_frame&&!game_reset),.diag_miss,
   .active_seen(map_active),.status(map_status));
 always_ff @(posedge host_clk) begin
   if(apf_power_reset)begin map_diag_meta<=0;map_diag_sync<=0;end
   else begin map_diag_meta<={map_active,map_status};map_diag_sync<=map_diag_meta;end
 end
 wire [6:0] native_progress;
 wire [7:0] ingress_fault_diag;
 logic nonblack_seen;
 logic [7:0] completion_count,completion_gray;
 wire [7:0] completion_next=completion_count+8'd1;
 always_ff @(posedge sys_clk) begin
  if(sys_rst) begin completion_count<=0;completion_gray<=0;end
  else if(runtime_done&&!game_reset) begin
   completion_count<=completion_next;
   completion_gray<=completion_next^(completion_next>>1);
  end
 end
 always_ff @(posedge vid_clk or posedge apf_power_reset) begin
  if(apf_power_reset) nonblack_seen<=0;
  else if(video_de&&|video_rgb) nonblack_seen<=1;
 end
 (* async_reg="true", preserve *) logic [15:0] runtime_progress_meta,runtime_progress_sync;
 always_ff @(posedge host_clk) begin
  if(apf_power_reset) begin runtime_progress_meta<=0;runtime_progress_sync<=0;end
  else begin
   runtime_progress_meta<=verifier_fault?{8'hf1,verifier_detail}:sys_fault?{8'hf0,ingress_fault_diag}:{nonblack_seen,native_progress,completion_gray};
   runtime_progress_sync<=runtime_progress_meta;
  end
 end
 wire [15:0] runtime_diag={host_cmd_fault||host_lock_fault,run_sync_h,exit_seen,runtime_diag_sync};
 p024_apf_poweron apf_por(.clk(host_clk),.reset(apf_power_reset));
 p008_apf_spi apf(.host_clk,.bridge_reset(apf_power_reset),.rd(bridge_rd),.wr(bridge_wr),
  .bridge_addr,.bridge_data(bridge_wr_data),.read_data(bridge_rd_data),
  .host_online,.host_fault,.host_setup,.host_running,.boot_status_diag,.runtime_diag,.runtime_progress_diag(runtime_progress_sync),.map_diag_active(map_diag_sync[16]),.map_diag(map_diag_sync[15:0]),.pair_diag(perf_sync[31:16]),.wait_diag(perf_sync[15:0]),.qos_diag(perf_sync[79:64]),.bank_diag(perf_sync[63:48]),.extra_diag(perf_sync[47:32]),.cpu_diag(perf_sync[95:80]),.begin_valid,.begin_slot,.begin_size,.begin_response,.begin_status,
  .bridge_valid,.host_finish,.reset_enter(enter_event),.reset_exit(exit_event));
 p008_qos_game_batch_shell game(.sram_a,.sram_dq_in,.sram_dq_out,.sram_dq_oe,.sram_oe_n,.sram_we_n,.sram_ub_n,.sram_lb_n,.palette_initialized,.palette_terminal,.palette_cold_reset,.palette_allow,.host_clk,.sys_clk,.clk24,.vid_clk,.vid_clk90,.mclk,.host_reset(host_rst),
  .reset(sys_rst),.pll_locked(pll_locked&&pll_sync&&!host_lock_fault),.audio_ready(audio_ready),.memory_ready,.runtime_release,.terminal_hold(system_terminal||host_lock_fault),
  .begin_valid,.begin_slot,.begin_size,.bridge_valid(bridge_valid&&host_online),.bridge_addr,.bridge_data(bridge_wr_data),
  .host_finish,.reset_enter(enter_event&&!exit_seen),.reset_exit(exit_event&&host_setup&&!exit_seen),.clear_session(1'b0),
  .host_online(raw_online),.host_fault(raw_fault),.host_setup(raw_setup),.host_running(raw_running),.begin_response,.begin_status,
  .bridge_endian_little,.cont1_key,.cont2_key,.asset_wr,.asset_bank,.asset_addr,.asset_data,.asset_done,
  .verify_req,.verify_valid,.verify_ok,.header_ready,.profile,.session_expected_bytes,.profile_size,.profile_crc,.game_reset,.header_bad,.sys_fault,.sys_setup,
  .stream_retire,.stream_addr,.stream_data,.accepted_bytes,.issued_bytes,.retired_bytes,
  .video_rgb,.video_rgb_clock,.video_rgb_clock_90,.video_de,.video_skip,.video_hs,.video_vs,
  .audio_mclk,.audio_bclk,.audio_lrck,.audio_dac,.audio_fault,
  .runtime_req,.runtime_wr,.runtime_bank,.runtime_addr,.runtime_din,.runtime_done,.runtime_dout,.runtime_dout_hi,.gfx_wait,.cpu_wait,.runtime_fault,.native_progress,.ingress_fault_diag,.diag_line,.diag_frame,.diag_miss,.diag_owner,.diag_strict,.diag_qos,.diag_cpu_ce,.diag_cpu_stall);
 p006_setup_supervisor supervise(.clk(sys_clk),.rst(sys_rst),.healthy,.initialized(memory_ready&&palette_initialized),.verify_req,
  .source_idle,.destination_idle(dst_sync),.asset_req(asset_wr),.verifier_valid,.verifier_ok,
  .verifier_busy(abort_busy),.verifier_rd(rd_req),.verifier_fault,.game_reset,
  .load_mode,.select_verify,.verify_enable,.verify_valid,.verify_ok,.runtime_release,.terminal);
 p025_asset_readback verifier(.clk(sys_clk),.rst(sys_rst),.stream_retire,.stream_addr, .stream_data,.header_bad,.header_ready,.profile,.session_expected_bytes,.profile_size,.profile_crc,
  .verify_req(verify_enable),.verify_valid(verifier_valid),.verify_ok(verifier_ok),
  .rd_req,.rd_bank,.rd_addr,.rd_done(game_done&&select_verify),.rd_data(game_dout),
  .abort_busy,.fault(verifier_fault),.fault_detail(verifier_detail),.expected_crc,.observed_crc,.written_bytes,.readback_bytes);
 p006_runtime_guard runtime_guard(.clk(sys_clk),.rst(sys_rst),.allow(runtime_release&&!game_reset),
  .source_req(runtime_req),.source_wr(runtime_wr),.source_bank(runtime_bank),.source_addr(runtime_addr),.source_din(runtime_din),
  .source_done(runtime_done),.source_dout(runtime_dout),.req(guard_req),.wr(guard_wr),.bank(guard_bank),.addr(guard_addr),.din(guard_din),
  .done(game_done&&!select_verify&&!load_mode),.dout(game_dout),.fault(guard_fault));
 assign asset_done=game_done&&load_mode;
 p006_memory_pipeline physical(.clk(sys_clk),.mem_clk,.rst(cold_reset),.dram_clk_fwd,.cram0_clk_fwd,.cram1_clk_fwd,
  // Physical owner always uses the full-line transport, selected above it.
  // Supervisor load_mode still changes only after source AND destination drain.
  .load_mode(1'b0),.asset_req(1'b0),.asset_bank(2'b0),.asset_addr(26'b0),.asset_data(32'b0),.asset_done(),
  .game_req(load_mode?asset_wr:select_verify?rd_req:guard_req),
  .game_wr(load_mode?1'b1:!select_verify&&guard_wr),
  .game_bank(load_mode?asset_bank:select_verify?rd_bank:guard_bank),
  .game_addr(load_mode?asset_addr:select_verify?rd_addr:guard_addr),
  .game_din(load_mode?asset_data:select_verify?128'b0:guard_din),.game_done,.game_dout,.pair_hi(runtime_dout_hi),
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
    if(asset_req&&asset_bank!=0)bad_stage<=1;
    else if(verify_req&&verify_bank!=0)bad_stage<=2;
    else if(runtime_req&&runtime_bank!=0)bad_stage<=3;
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
