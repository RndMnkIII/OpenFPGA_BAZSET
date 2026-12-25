// Local candidate for actual APF command registers, not physical bridge pins.
// Slot 0 is host JSON, slot 1 is the flat ROM. Only an explicit rearm resets
// the load session, never the runtime memory controller. boot_ready must
// represent controller init and quiescence for admission.
module chq_pocket_apf_command_b02_score #(
 parameter integer IMAGE_BYTES=32'h00840000,FIFO_AW=9
)(
 input wire host_clk,sys_clk,reset,boot_ready,load_admit,runtime_running_sys,
 input wire bridge_rd,bridge_wr,input wire[31:0] bridge_addr,bridge_data,
 output wire[31:0] bridge_rd_data,
 output wire host_run,word_ready,setup_done,running,host_fault,game_ready,session_fault,
 output wire rom_loaded_sys,
 output wire ioctl_download,ioctl_wr,output wire[24:0] ioctl_addr,
 output wire[7:0] ioctl_dout,ioctl_index,input wire ioctl_wait,
 input wire score_load_admit_sys,score_boot_ready_sys,
 output wire score_load_delivered,score_load_fault_sys,host_save_protocol_fault,sys_save_protocol_fault,osnotify_inmenu,
 output wire nv_absent,nv_begin,output wire [31:0] nv_size,
 output wire nv_valid,output wire [7:0] nv_offset,nv_data,input wire nv_ready,output wire nv_end,
 input wire native_begin,input wire [15:0] native_slot_id,input wire [31:0] native_length,
 output wire native_begin_ready,input wire native_valid,input wire [7:0] native_offset,native_data,
 output wire native_ready,input wire native_finish,output wire native_finish_ready,
 input wire native_abort,output wire native_commit_valid,native_commit_ok,input wire native_commit_ready
);
 wire rearm,core_req,allcomplete; wire[31:0] request_size;
 reg active=0,front_fault=0;
 wire loader_ready=word_ready&&!front_fault;
 wire core_ack=core_req&&loader_ready&&load_admit;
 wire core_ok=core_ack&&request_size==IMAGE_BYTES;
 // rearm is state decode; register it before it drives an async reset.
 reg rearm_q=0;
 always @(posedge host_clk or posedge reset)if(reset)rearm_q<=0;else rearm_q<=rearm;
 wire reset_session=reset||rearm_q;
 wire aperture=(bridge_addr[31:28]==0);
 wire wr=bridge_wr&&aperture;
 wire ingress_fault,loaded,ready_raw;
 reg loaded_src=0,running_src=0,score_boot_src=0;
 always @(posedge sys_clk or posedge reset_session)
  if(reset_session)begin loaded_src<=0;running_src<=0;end
  else begin loaded_src<=loaded;running_src<=runtime_running_sys;end
 always @(posedge sys_clk or posedge reset)
  if(reset)score_boot_src<=0;else score_boot_src<=score_boot_ready_sys;
 (* async_reg="true" *) reg [1:0] load_sync=0,game_sync=0;
 always @(posedge host_clk or posedge reset_session)
  if(reset_session)begin active<=0;front_fault<=0;load_sync<=0;game_sync<=0;end
  else begin
   if(core_ok)active<=1;
   if(wr&&!active)front_fault<=1;
   load_sync<={load_sync[0],loaded_src};game_sync<={game_sync[0],running_src};
  end
 wire score_host_load_fault;
 (* async_reg="true" *) reg [1:0] score_boot_sync=0;
 always @(posedge host_clk or posedge reset)if(reset)score_boot_sync<=0;
  else score_boot_sync<={score_boot_sync[0],score_boot_src};
 assign host_fault=front_fault||ingress_fault||score_host_load_fault;
 assign setup_done=load_sync[1]&&score_boot_sync[1]&&!host_fault&&load_admit;
 assign running=game_sync[1]&&!host_fault&&host_run;
 assign rom_loaded_sys=loaded;
 assign game_ready=ready_raw; // front_fault prevents admission; cannot arise once active.
 wire [31:0] cmd_rd,score_rd;
 assign bridge_rd_data=bridge_addr[31:24]==8'h10 ? score_rd : cmd_rd;
 wire save_write_req,save_read_req,save_write_ack,save_write_ok,save_read_ack,save_read_ok;
 wire [15:0] save_write_id,save_read_id,target_id;
 wire [31:0] save_write_size,target_offset,target_addr,target_length;
 wire target_write,target_ack,target_done;
 wire [2:0] target_err;
 pocket_apf_host_control_score #(.PAYLOAD_BYTES(IMAGE_BYTES),.WBML_HISCORE_ENABLE(1)) cmd(
  .host_clk(host_clk),.reset(reset),.boot_ready(boot_ready),.load_admit(load_admit),
  .bridge_rd(bridge_rd),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
  .bridge_rd_data(cmd_rd),.loader_ready(loader_ready),.setup_done(setup_done),.running(running),
  .core_ack(core_ack),.core_ok(core_ok),.host_run(host_run),.rearm(rearm),.core_req(core_req),
  .allcomplete(allcomplete),.osnotify_inmenu(osnotify_inmenu),.request_size(request_size),
  .save_write_req(save_write_req),.save_read_req(save_read_req),.save_write_id(save_write_id),.save_read_id(save_read_id),.save_write_size(save_write_size),
  .save_write_ack(save_write_ack),.save_write_ok(save_write_ok),.save_read_ack(save_read_ack),.save_read_ok(save_read_ok),
  .target_write(target_write),.target_id(target_id),.target_offset(target_offset),.target_addr(target_addr),.target_length(target_length),
  .target_ack(target_ack),.target_done(target_done),.target_err(target_err)
 );
 p001_b02_score_apf_bridge scores(
  .host_clk(host_clk),.sys_clk(sys_clk),.reset(reset),.host_run(host_run),
  .boot_ready_host(boot_ready),.load_admit_host(load_admit),.allcomplete(allcomplete),
  .save_write_req(save_write_req),.save_write_id(save_write_id),.save_write_size(save_write_size),
  .save_write_ack(save_write_ack),.save_write_ok(save_write_ok),
  .save_read_req(save_read_req),.save_read_id(save_read_id),.save_read_ack(save_read_ack),.save_read_ok(save_read_ok),
  .bridge_wr(bridge_wr),.bridge_rd(bridge_rd),.bridge_addr(bridge_addr),.bridge_data(bridge_data),.score_rd_data(score_rd),
  .target_write(target_write),.target_id(target_id),.target_offset(target_offset),.target_addr(target_addr),.target_length(target_length),
  .target_ack(target_ack),.target_done(target_done),.target_err(target_err),.score_load_admit_sys(score_load_admit_sys),
  .nv_absent(nv_absent),.nv_begin(nv_begin),.nv_size(nv_size),.nv_valid(nv_valid),.nv_offset(nv_offset),.nv_data(nv_data),.nv_ready(nv_ready),.nv_end(nv_end),
  .score_load_delivered(score_load_delivered),.native_begin(native_begin),.native_slot_id(native_slot_id),.native_length(native_length),
  .native_begin_ready(native_begin_ready),.native_valid(native_valid),.native_offset(native_offset),.native_data(native_data),.native_ready(native_ready),
  .native_finish(native_finish),.native_finish_ready(native_finish_ready),.native_abort(native_abort),
  .native_commit_valid(native_commit_valid),.native_commit_ok(native_commit_ok),.native_commit_ready(native_commit_ready),
  .host_load_fault(score_host_load_fault),.score_load_fault_sys(score_load_fault_sys),.host_save_protocol_fault(host_save_protocol_fault),.sys_save_protocol_fault(sys_save_protocol_fault)
 );
 chq_pocket_loader_session #(.IMAGE_BYTES(IMAGE_BYTES),.FIFO_AW(FIFO_AW)) load(
  .host_clk(host_clk),.sys_clk(sys_clk),.reset(reset_session),.host_run(host_run),
  .word_wr(wr&&active),.host_complete(allcomplete&&active),.word_addr(bridge_addr),.word_data(bridge_data),
  .word_ready(word_ready),.host_fault(ingress_fault),.session_fault(session_fault),.loaded(loaded),
  .game_ready(ready_raw),.ioctl_download(ioctl_download),.ioctl_wr(ioctl_wr),.ioctl_addr(ioctl_addr),
  .ioctl_dout(ioctl_dout),.ioctl_index(ioctl_index),.ioctl_wait(ioctl_wait)
 );
endmodule

