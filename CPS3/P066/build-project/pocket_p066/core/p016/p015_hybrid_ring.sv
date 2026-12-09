// P015 isolated hybrid egress: 1R1W ring stores and ordered completion-prefix counts.
// Source epoch convention identical to P014. Quiescent reset only.
module p015_hybrid_ring #(
 parameter integer DAW=11,QAW=8,CTRL_W=6
)(
 input logic clk,rst,
 input logic src_valid,src_write,input logic [16:0] src_addr,
 input logic [15:0] src_data,input logic [1:0] src_be,
 output logic src_ready,src_rvalid,src_wretire,output logic [15:0] src_rdata,
 input logic video_sample,video_local,input logic [16:0] video_addr,
 input logic [15:0] video_local_data,input logic [CTRL_W-1:0] video_ctrl,
 output logic video_valid,output logic [15:0] video_data,
 output logic [CTRL_W-1:0] delayed_ctrl,
 output logic terminal_fault,mem_idle,
 output logic req_valid,req_write,input logic req_ready,
 output logic [16:0] req_addr,output logic [15:0] req_data,
 output logic [1:0] req_be,
 input logic mem_done,mem_fault,input logic [15:0] mem_rdata
);
 localparam integer DN=1<<DAW,QN=1<<QAW;
 localparam logic [1:0] WRITE=0,CPU=1,MISS=2;
 typedef struct packed {logic [1:0] kind;logic [16:0] addr;logic [15:0] data;logic [1:0] be;logic [DAW-1:0] slot;} entry_t;
 typedef struct packed {logic [1:0] kind;logic [DAW-1:0] slot;} tag_t;
 typedef struct packed {logic valid,miss;logic [CTRL_W-1:0] ctrl;logic [15:0] data;} sample_t;
 entry_t command_head;tag_t tags[2];
 wire fifo_fault;
 sample_t samples[DN],prefetched;
 (* ramstyle="M10K, no_rw_check" *) logic [15:0] replies[0:DN-1];
 logic [15:0] reply_raw,reply_forward_data;
 logic reply_forward;
 wire [15:0] prefetched_reply=reply_forward?reply_forward_data:reply_raw;
 logic [QAW:0] count;
 logic th,tt;logic [1:0] tc;
 logic cpu_pending;
 logic [DAW-1:0] pos;logic filled;
 // Ordered miss retirement makes readiness a prefix, not an arbitrary bitmap.
 // outstanding = enqueued misses not retired; completed = retired misses not emitted.
 logic [DAW:0] outstanding,completed;
 wire [DAW-1:0] lookahead=pos+1'b1;
 wire retire=mem_done&&tc!=0;
 wire miss_retire=retire&&tags[th].kind==MISS;
 wire [DAW-1:0] reply_slot=tags[th].slot;
 wire due=filled&&prefetched.valid;
 wire due_miss=due&&prefetched.miss;
 wire bad_reply=miss_retire&&(outstanding==0||
                 (reply_slot==pos&&(!due_miss||completed!=0)));
 wire bypass=miss_retire&&!bad_reply&&reply_slot==pos;
 wire overdue=due_miss&&completed==0&&!bypass;
 wire issue=req_valid&&req_ready;
 wire room_one=count<(QAW+1)'(QN)||issue;
 wire room_two=count<(QAW+1)'(QN-1)||(count==(QAW+1)'(QN-1)&&issue);
 wire need_miss=video_sample&&!video_local;
 wire accept=src_valid&&src_ready;
 wire miss_push=need_miss&&room_one;
 wire hard_fault=fifo_fault||mem_fault||(mem_done&&tc==0)||bad_reply||overdue;
 wire fail=hard_fault||(need_miss&&!miss_push);
 assign src_ready=!rst&&!terminal_fault&&!hard_fault&&!cpu_pending&&(need_miss?room_two:room_one);
 assign req_valid=!rst&&!terminal_fault&&!hard_fault&&count!=0&&(tc<2||retire);
 assign req_write=command_head.kind==WRITE;
 assign req_addr=command_head.addr;assign req_data=command_head.data;assign req_be=command_head.be;
 assign mem_idle=count==0&&tc==0;
 wire run=!rst&&!terminal_fault&&!fail;
 entry_t cpu_entry,miss_entry;
 assign cpu_entry='{kind:src_write?WRITE:CPU,addr:src_addr,data:src_data,be:src_be,slot:'0};
 assign miss_entry='{kind:MISS,addr:video_addr,data:16'b0,be:2'b11,slot:pos};
 p014_queue_ram #(.AW(QAW),.DW($bits(entry_t))) commands(
  .clk,.cold_reset(rst),.push0(run&&accept),.push1(run&&miss_push),.pop(run&&issue),
  .data0(cpu_entry),.data1(miss_entry),.count,.head_data(command_head),.protocol_fault(fifo_fault));
 // All arrays unreset with one read address, one write address, and explicit same-edge forwarding.
 // DAW >= 1. lookahead cannot alias the sample write address pos.
 // Keep the registered RAM read a plain array reference; forwarding is separate.
 always_ff @(posedge clk)begin
  if(run&&miss_retire)replies[reply_slot]<=mem_rdata;
  if(run)reply_raw<=replies[lookahead];
 end
 always_ff @(posedge clk)begin
  if(run)begin
   samples[pos]<='{valid:video_sample,miss:need_miss,ctrl:video_ctrl,data:video_local_data};
   prefetched<=samples[lookahead];
   // Capture same-address forwarding outside the RAM data path.
   reply_forward<=miss_retire&&reply_slot==lookahead;
   if(miss_retire&&reply_slot==lookahead)reply_forward_data<=mem_rdata;
  end
 end
 always_ff @(posedge clk)begin
  if(rst)begin
   th<=0;tt<=0;tc<=0;cpu_pending<=0;
   pos<=0;filled<=0;outstanding<=0;completed<=0;
   terminal_fault<=0;src_rvalid<=0;src_wretire<=0;src_rdata<=0;
   video_valid<=0;video_data<=0;delayed_ctrl<=0;
  end else begin
   src_rvalid<=0;src_wretire<=0;video_valid<=0;
   if(!terminal_fault)begin
    if(fail)terminal_fault<=1;
    else begin
     if(accept)begin
      if(!src_write)cpu_pending<=1;
     end
     if(issue)begin tags[tt]<='{command_head.kind,command_head.slot};tt<=~tt;end
     if(retire)th<=~th;
     tc<=tc+2'(issue)-2'(retire);
     if(retire&&tags[th].kind==CPU)begin src_rvalid<=1;src_rdata<=mem_rdata;cpu_pending<=0;end
     if(retire&&tags[th].kind==WRITE)src_wretire<=1;
     outstanding<=outstanding+(DAW+1)'(miss_push)-(DAW+1)'(miss_retire);
     completed<=completed+(DAW+1)'(miss_retire)-(DAW+1)'(due_miss);
     if(filled)delayed_ctrl<=prefetched.ctrl;
     if(due)begin
      video_valid<=1;
      video_data<=!due_miss?prefetched.data:(bypass?mem_rdata:prefetched_reply);
     end
     if(&pos)filled<=1;pos<=pos+1'b1;
    end
   end
  end
 end
endmodule
