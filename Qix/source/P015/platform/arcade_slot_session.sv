// Generic one-slot platform session boundary, independent of the attached board.
// Host command inputs are synchronous to host_clk; sys inputs to sys_clk.
// No override of host admission failures; no game or ROM contents.
module arcade_slot_session #(
 parameter integer BYTES=64, FIFO_AW=4,
 parameter [15:0] SLOT_ID=16'd0
)(
 input wire host_clk,sys_clk,config_reset,clock_ok,
 input wire slot_request,input wire [15:0] slot_id,input wire [31:0] slot_size,
 input wire [31:0] host_addr,host_data,input wire host_wr,all_complete,reset_exit,
 output reg slot_ack, output reg slot_ok, output wire setup_done,
 output wire run_reset,output wire write_enable,
 output wire [26:0] write_addr,output wire [7:0] write_data,
 output wire [31:0] diagnostic_word,input wire alt_page
);
 wire loaded,stream_failed,raw_we; wire sys_reset;
 arcade_reset_release sys_por(sys_clk,config_reset,1'b1,sys_reset);
 reg admitted=0,request_seen=0,host_fault=0,complete_seen=0;
 reg exit_seen=0,exit_granted=0;
 // Capture even a lock-low pulse that falls between host clock edges.
 // Before admission a stable high lock may clear the latch; after admission
 // only configuration reset may re-arm the session.
 reg clock_lost=1'b1;
 always @(posedge host_clk or negedge clock_ok)
  if(!clock_ok)clock_lost<=1'b1;
  else if(config_reset||!admitted)clock_lost<=1'b0;
 reg [15:0] host_fault_detail=0;
 (* async_reg="true" *) reg [1:0] ld=0,fl=0,okh=0;
 always @(posedge host_clk or posedge config_reset) begin
  if(config_reset)begin
   admitted<=0;request_seen<=0;host_fault<=0;complete_seen<=0;
   host_fault_detail<=0;slot_ack<=0;slot_ok<=0;ld<=0;fl<=0;okh<=0;
   exit_seen<=0;exit_granted<=0;
  end else begin
   ld<={ld[0],loaded};fl<={fl[0],stream_failed};okh<={okh[0],clock_ok};
   slot_ack<=0;slot_ok<=0;
   if(!reset_exit)begin exit_seen<=0;exit_granted<=0;end else if(!exit_seen)begin exit_seen<=1;exit_granted<=setup_done;end if(!slot_request)request_seen<=0;
   if(slot_request&&!request_seen)begin
    request_seen<=1;slot_ack<=1;
    if(!admitted&&!host_fault&&!fl[1]&&okh[1]&&!clock_lost&&slot_id==SLOT_ID&&slot_size==BYTES)begin
     slot_ok<=1;admitted<=1;
    end
   end
   if(admitted&&all_complete)complete_seen<=1;
   if(!host_fault)begin
    if(host_wr&&(!admitted||complete_seen||all_complete))begin
     host_fault<=1;host_fault_detail<=16'h0101;
    end else if(all_complete&&!admitted)begin
     host_fault<=1;host_fault_detail<=16'h0102;
    end else if(admitted&&(!okh[1]||clock_lost))begin
     host_fault<=1;host_fault_detail<=16'h0103;
    end
   end
  end
 end
 assign setup_done=admitted&&ld[1]&&okh[1]&&!clock_lost&&!host_fault&&!fl[1];
 wire host_grant=setup_done&&reset_exit&&exit_granted;
 (* async_reg="true" *) reg [1:0] grant_sync=0,admitted_sync=0,fault_sync=0,exit_sync=0;
 (* async_reg="true" *) reg [1:0] clk_sync=0,host_completed_sync=0;
 (* async_reg="true" *) reg [15:0] detail_meta=0,detail_sync=0;
 // Fault detail is held stable; use validity only after one additional cycle.
 reg fault_stable=0;
 always @(posedge sys_clk or posedge sys_reset)begin
  if(sys_reset)begin
   grant_sync<=0;admitted_sync<=0;fault_sync<=0;exit_sync<=0;clk_sync<=0;
   host_completed_sync<=0;detail_meta<=0;detail_sync<=0;fault_stable<=0;
  end else begin
   grant_sync<={grant_sync[0],host_grant};admitted_sync<={admitted_sync[0],admitted};
   fault_sync<={fault_sync[0],host_fault};fault_stable<=fault_sync[1];
   detail_meta<=host_fault_detail;detail_sync<=detail_meta;
   exit_sync<={exit_sync[0],reset_exit};clk_sync<={clk_sync[0],clock_ok};
   host_completed_sync<={host_completed_sync[0],complete_seen};
  end
 end
 arcade_apf_boot_guard #(.BYTES(BYTES),.FIFO_AW(FIFO_AW)) boot(
  .host_clk(host_clk),.sys_clk(sys_clk),.reset(config_reset),
  .host_addr(host_addr),.host_data(host_data),
  .host_wr(host_wr&&admitted&&!host_fault&&!complete_seen&&!all_complete),
  .host_complete(admitted&&all_complete&&!host_fault),
  .write_enable(raw_we),.write_addr(write_addr),.write_data(write_data),
  .game_reset(),.loaded(loaded),.failed(stream_failed));
 assign write_enable=raw_we&&!fault_sync[1]&&!sys_reset;
 // Config reset is the asynchronous reset source. A registered vote governs
 // ordinary reset assertion and release in the system domain.
 reg [2:0] release_pipe=0;
 wire hold_async;
 arcade_reset_release hold_guard(sys_clk,config_reset||!clock_ok||clock_lost,1'b1,hold_async);
 always @(posedge sys_clk or posedge hold_async) if(hold_async)release_pipe<=0;
  else if(!(grant_sync[1]&&loaded&&!stream_failed&&!fault_sync[1]&&clk_sync[1]))release_pipe<=0;
  else release_pipe<={release_pipe[1:0],1'b1};
 assign run_reset=!release_pipe[2];
 wire [15:0] events={7'b0,!run_reset,exit_sync[1],(loaded&&clk_sync[1]),1'b0,loaded,raw_we,admitted_sync[1],1'b0,clk_sync[1]};
 bazset_pocket_diag_v1 diag(
  .sys_clk(sys_clk),.sys_reset(sys_reset),.host_clk(host_clk),.host_reset(config_reset),
  .status_event(events),.progress_event({6'b0,host_completed_sync[1],raw_we}),
  .completion(write_enable),.fault_valid(fault_stable||stream_failed),
  .fault_detail(fault_stable?detail_sync:16'h0201),.alt_page(alt_page),
  .diagnostic_word(diagnostic_word));
endmodule


