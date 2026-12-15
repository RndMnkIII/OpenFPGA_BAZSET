// P001 generic admission + store supervisor (no physical APF transport).
// Host-side rearm is an explicit pulse while stopped; it starts a fresh
// transaction and is NOT inferred from host_run.  All host-side status
// is synchronized and qualified; sink controls and game_ready are sys-domain.
module pocket_load_supervisor_external #(
 parameter integer PAYLOAD_BYTES=524288, FIFO_AW=9, DIP_HEADER_BUNDLE=0
)(
 input wire host_clk,sys_clk,reset,boot_ready,
 input wire rearm,host_run,request,allcomplete,bridge_wr,
 input wire [15:0] request_id,
 input wire [31:0] request_size,bridge_addr,bridge_data,
 output wire request_ack,request_ok,loader_ready,word_ready,
 output wire setup_done,running,host_fault,game_ready,session_fault,
 output wire [31:0] sysmode,
 output wire [7:0] dip0,dip1,
 input wire sink_ready,sink_done,sink_fault,
 output wire sink_write,sink_flush,
 output wire [24:0] sink_addr,
 output wire [7:0] sink_byte, output wire tx_reset_raw,tx_reset_sys
);
 wire hr;
 pocket_reset_release host_reset(.clk(host_clk),.assert_reset(reset),.local_reset(hr));
 reg rearm_d=0,transaction_reset=1,supervisor_fault=0;
 reg [1:0] settle=0;
 wire slot_write=bridge_wr&&(bridge_addr[31:28]==0);
 wire arm_edge=rearm&&!rearm_d;
 wire arm_ok=arm_edge&&!host_run&&!request&&!slot_write&&!allcomplete&&boot_ready;
 always @(posedge host_clk or posedge reset) begin
  if(reset) begin rearm_d<=0;transaction_reset<=1;settle<=0;supervisor_fault<=0;end
  else if(hr)begin rearm_d<=0;transaction_reset<=1;settle<=0;supervisor_fault<=0;end
  else begin
   rearm_d<=rearm;
   if(arm_ok)begin transaction_reset<=1;settle<=2;supervisor_fault<=0;end
   else if(arm_edge)supervisor_fault<=1;
   else if(!boot_ready)begin transaction_reset<=1;settle<=0;supervisor_fault<=1;end
   else if(settle!=0)begin
    settle<=settle-1'b1;
    if(settle==1)transaction_reset<=0;
   end
  end
 end
 wire tx_reset=reset||transaction_reset;
 wire sr;
 assign tx_reset_raw=tx_reset;
 assign tx_reset_sys=sr;
 pocket_reset_release sys_reset(.clk(sys_clk),.assert_reset(tx_reset),.local_reset(sr));
 (* async_reg="true" *) reg [1:0] ready_h=0;
 always @(posedge host_clk or posedge tx_reset)
  if(tx_reset)ready_h<=0;else ready_h<={ready_h[0],!sr};
 wire protocol_fault,admitted,word_wr,host_complete,ingress_fault;
 wire [31:0] word_addr;
 wire host_local_fault=protocol_fault||supervisor_fault||ingress_fault;
 (* async_reg="true" *) reg [1:0] host_fault_s=0;
 always @(posedge sys_clk or posedge sr)
  if(sr)host_fault_s<=0;else host_fault_s<={host_fault_s[0],host_local_fault};
 wire store_fault,store_loaded,store_running;
 // Capture each SYS-domain status cone before crossing to HOST. These are
 // observations only: game_ready/session_fault and sink controls stay direct
 // in SYS; transaction reset and host_stop still mask all HOST run status.
 reg store_fault_status_s=0,loaded_status_s=0,running_status_s=0;
 always @(posedge sys_clk or posedge sr)
  if(sr)begin store_fault_status_s<=0;loaded_status_s<=0;running_status_s<=0;end
  else begin
   store_fault_status_s<=store_fault;
   loaded_status_s<=store_loaded;
   running_status_s<=game_ready;
  end
 (* async_reg="true" *) reg [1:0] store_fault_h=0,loaded_h=0,running_h=0;
 always @(posedge host_clk or posedge tx_reset)
  if(tx_reset)begin store_fault_h<=0;loaded_h<=0;running_h<=0;end
  else begin
   store_fault_h<={store_fault_h[0],store_fault_status_s};
   loaded_h<={loaded_h[0],loaded_status_s};
   running_h<={running_h[0],running_status_s};
  end
 assign host_fault=!hr&&(host_local_fault||store_fault_h[1]);
 assign loader_ready=!hr&&!tx_reset&&ready_h[1]&&boot_ready&&!host_fault;
 // Setup status reflects a durable load, not merely producer completion.
 assign setup_done=!tx_reset&&loaded_h[1]&&!host_fault;
 assign running=setup_done&&host_run&&running_h[1];
 // Admission must remain alive during transaction reset to reject/flag early
 // writes and requests; loader_ready gates admission until both domains settle.
 pocket_load_admission #(.TOTAL_BYTES(PAYLOAD_BYTES+8)) admission(
  .clk(host_clk),.reset(hr),.rearm(arm_ok),.boot_ready(boot_ready),
  .loader_ready(loader_ready&&!arm_edge),.host_run(host_run),.request(request),
  .request_id(request_id),.request_size(request_size),.allcomplete(allcomplete),
  .bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.request_ack(request_ack),
  .request_ok(request_ok),.admitted(admitted),.protocol_fault(protocol_fault),
  .word_wr(word_wr),.host_complete(host_complete),.word_addr(word_addr)
 );
 pocket_loader_store_session #(.PAYLOAD_BYTES(PAYLOAD_BYTES),.FIFO_AW(FIFO_AW),.DIP_HEADER_BUNDLE(DIP_HEADER_BUNDLE)) store(
  .host_clk(host_clk),.sys_clk(sys_clk),.reset(tx_reset),.host_run(host_run),
  .word_wr(word_wr&&!supervisor_fault&&!arm_edge),.host_complete(host_complete&&!supervisor_fault&&!arm_edge),
  .word_addr(word_addr),.word_data(bridge_data),.word_ready(word_ready),
  .host_fault(ingress_fault),.session_fault(store_fault),.loaded(store_loaded),
  .game_ready(store_running),.sysmode(sysmode),.dip0(dip0),.dip1(dip1),
  .sink_ready(sink_ready),.sink_done(sink_done),.sink_fault(sink_fault||host_fault_s[1]),
  .sink_write(sink_write),.sink_flush(sink_flush),.sink_addr(sink_addr),.sink_byte(sink_byte)
 );
 assign session_fault=!sr&&(store_fault||host_fault_s[1]);
 assign game_ready=!sr&&store_running&&!session_fault;
endmodule


