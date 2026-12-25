// B02 isolated source-only memory and ROM transport composition.
// NOT compiled or board-qualified. sys_clk=96MHz; clk_fwd related PLL output
// nominal +180deg. Cold resets asserted together, released per domain.
// Actual B02 native score APF command derivative, no duplicate command core.
module chase_pocket_memory_b02_score_sram(
 input wire sys_clk,host_clk,clk_fwd,
 input wire cold_reset_sys,cold_reset_host,
 input wire bridge_rd,bridge_wr,
 input wire [31:0] bridge_addr,bridge_data,
 output wire [31:0] bridge_rd_data,
 input wire game_running,
 input wire sound_sram_image_complete,sound_sram_fault,
 input wire score_boot_ready,score_load_fault,score_load_admit,
 output wire score_load_delivered,score_apf_load_fault,host_save_protocol_fault,sys_save_protocol_fault,osnotify_inmenu,
 output wire nv_absent,nv_begin,output wire [31:0] nv_size,
 output wire nv_valid,output wire [7:0] nv_offset,nv_data,input wire nv_ready,output wire nv_end,
 input wire native_begin,input wire [15:0] native_slot_id,input wire [31:0] native_length,
 output wire native_begin_ready,input wire native_valid,input wire [7:0] native_offset,native_data,
 output wire native_ready,input wire native_finish,output wire native_finish_ready,
 input wire native_abort,output wire native_commit_valid,native_commit_ok,input wire native_commit_ready,
 output wire host_run,word_ready,setup_done,running,host_fault,
 output wire rom_loaded_sys,session_fault,
 output wire game_release,
 output wire mem_initialized,mem_fault,runtime_drained,runtime_quiesced,
 output wire p0_idle,boot_ready_host,load_admit_host,
 // Safe ROM stream, NOT a combined high-score ioctl bus.
 output wire safe_ioctl_download,safe_ioctl_wr,
 output wire [24:0] safe_ioctl_addr,
 output wire [7:0] safe_ioctl_dout,safe_ioctl_index,
 input wire game_ioctl_wait,
 input wire [24:1] sdram_addr0,sdram_addr1,sdram_addr2,sdram_addr3,
 input wire [15:0] sdram_din0,
 input wire sdram_wrl0,sdram_wrh0,
 input wire sdram_req0,sdram_req1,sdram_req2,sdram_req3,
 output wire sdram_ack0,sdram_ack1,sdram_ack2,sdram_ack3,
 input wire [3:0] sdram_len2,sdram_len3,
 output wire [15:0] sdram_dout0,sdram_dout1,burst2_dout,burst3_dout,
 output wire burst2_dout_valid,burst3_dout_valid,
 output wire [12:0] dram_a,
 output wire [1:0] dram_ba,dram_dqm,
 inout wire [15:0] dram_dq,
 output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n
);
 wire raw_download,raw_wr,raw_game_ready,loader_wait;
 wire apf_host_fault,apf_session_fault;
 reg sound_fault_src=0; // registered in source domain before crossing
 always @(posedge sys_clk)sound_fault_src<=!cold_reset_sys&&sound_sram_fault;
 (* async_reg="true" *) reg [1:0] sound_fault_h=0;
 always @(posedge host_clk or posedge cold_reset_host)
  if(cold_reset_host)sound_fault_h<=0;
  else sound_fault_h<={sound_fault_h[0],sound_fault_src};
 assign host_fault=apf_host_fault||sound_fault_h[1];
 assign session_fault=apf_session_fault||sound_sram_fault;
 wire runtime_quiesce,runtime_clients_reset,load_path_open_sys;
 wire [15:0] burst_dout;
 wire burst_dout_valid,burst_owner;
 assign p0_idle=(sdram_req0==sdram_ack0);
 assign burst2_dout=burst_dout;
 assign burst3_dout=burst_dout;
 assign burst2_dout_valid=burst_dout_valid&&!burst_owner;
 assign burst3_dout_valid=burst_dout_valid&&burst_owner;

 chq_pocket_apf_command_b02_score #(.IMAGE_BYTES(32'h00840000)) apf(
  .host_clk(host_clk),.sys_clk(sys_clk),.reset(cold_reset_host),
  .boot_ready(boot_ready_host),.load_admit(load_admit_host&&!sound_fault_h[1]),.runtime_running_sys(game_running&&!sound_sram_fault),
  .bridge_rd(bridge_rd),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
  .bridge_rd_data(bridge_rd_data),
  .host_run(host_run),.word_ready(word_ready),.setup_done(setup_done),.running(running),
  .host_fault(apf_host_fault),.game_ready(raw_game_ready),.session_fault(apf_session_fault),
  .rom_loaded_sys(rom_loaded_sys),
  .ioctl_download(raw_download),.ioctl_wr(raw_wr),.ioctl_addr(safe_ioctl_addr),
  .ioctl_dout(safe_ioctl_dout),.ioctl_index(safe_ioctl_index),.ioctl_wait(loader_wait),
  .score_load_admit_sys(score_load_admit),.score_boot_ready_sys(score_boot_ready&&sound_sram_image_complete&&!sound_sram_fault),
  .score_load_delivered(score_load_delivered),.score_load_fault_sys(score_apf_load_fault),
  .host_save_protocol_fault(host_save_protocol_fault),.sys_save_protocol_fault(sys_save_protocol_fault),
  .osnotify_inmenu(osnotify_inmenu),
  .nv_absent(nv_absent),.nv_begin(nv_begin),.nv_size(nv_size),.nv_valid(nv_valid),
  .nv_offset(nv_offset),.nv_data(nv_data),.nv_ready(nv_ready),.nv_end(nv_end),
  .native_begin(native_begin),.native_slot_id(native_slot_id),.native_length(native_length),
  .native_begin_ready(native_begin_ready),.native_valid(native_valid),.native_offset(native_offset),.native_data(native_data),
  .native_ready(native_ready),.native_finish(native_finish),.native_finish_ready(native_finish_ready),
  .native_abort(native_abort),.native_commit_valid(native_commit_valid),.native_commit_ok(native_commit_ok),
  .native_commit_ready(native_commit_ready)
 );
 chase_pocket_reload_sequencer seq(
  .sys_clk(sys_clk),.host_clk(host_clk),.cold_reset_sys(cold_reset_sys),.cold_reset_host(cold_reset_host),
  .mem_initialized(mem_initialized),.mem_fault(mem_fault),
  .runtime_drained(runtime_drained),.runtime_quiesced(runtime_quiesced),.p0_idle(p0_idle),
  .host_run_async(host_run),.host_fault_async(host_fault),
  .loader_game_ready(raw_game_ready&&score_boot_ready&&sound_sram_image_complete&&!sound_sram_fault),
  .loader_session_fault(session_fault||score_load_fault||score_apf_load_fault),
  .loader_download(raw_download),.loader_wr(raw_wr),.game_ioctl_wait(game_ioctl_wait),
  .game_release(game_release),.runtime_quiesce(runtime_quiesce),.runtime_clients_reset(runtime_clients_reset),
  .safe_ioctl_download(safe_ioctl_download),.safe_ioctl_wr(safe_ioctl_wr),.loader_ioctl_wait(loader_wait),
  .boot_ready_host(boot_ready_host),.load_admit_host(load_admit_host),
  .load_path_open_sys(load_path_open_sys)
 );
 chasehq_pocket_sdram_cl3_rephase memory(
  .clk(sys_clk),.clk_fwd(clk_fwd),.init(cold_reset_sys),
  .runtime_quiesce(runtime_quiesce),.runtime_clients_reset(runtime_clients_reset),
  .runtime_drained(runtime_drained),.runtime_quiesced(runtime_quiesced),.initialized(mem_initialized),.fault(mem_fault),
  .addr0(sdram_addr0),.addr1(sdram_addr1),.addr2(sdram_addr2),.addr3(sdram_addr3),
  .din0(sdram_din0),.wrl0(sdram_wrl0),.wrh0(sdram_wrh0),
  .req0(sdram_req0),.req1(sdram_req1),.req2(sdram_req2),.req3(sdram_req3),
  .ack0(sdram_ack0),.ack1(sdram_ack1),.ack2(sdram_ack2),.ack3(sdram_ack3),
  .len2(sdram_len2),.len3(sdram_len3),
  .dout0(sdram_dout0),.dout1(sdram_dout1),.burst_dout(burst_dout),
  .burst_dout_valid(burst_dout_valid),.burst_owner(burst_owner),
  .dram_a(dram_a),.dram_ba(dram_ba),.dram_dqm(dram_dqm),.dram_dq(dram_dq),
  .dram_clk(dram_clk),.dram_cke(dram_cke),.dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n)
 );
endmodule

