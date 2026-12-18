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
 entry_t command_head;tag_t head_tag,spare_tag;
 wire fifo_fault;
 sample_t samples[DN],prefetched;
 (* ramstyle="M10K, no_rw_check" *) logic [15:0] replies[0:DN-1];
 logic [15:0] reply_raw,reply_forward_data;
 logic reply_forward;
 wire [15:0] prefetched_reply=reply_forward?reply_forward_data:reply_raw;
 logic [QAW:0] count;
 logic [1:0] tc;
 logic cpu_pending;
 logic [DAW-1:0] pos;logic filled;
 // P793 A26: filled is an output-valid epoch marker only. A terminal
 // failing wrap may speculatively set this bit; the terminal fault
 // prevents any output, retirement, or admission until reset clears it.
 // Keep the actual position and all fault/admission gates unchanged.
 always_ff @(posedge clk)begin
  if(rst)filled<=0;
  else if(!terminal_fault&&(&pos))filled<=1;
 end

 // Ordered miss retirement makes readiness a prefix, not an arbitrary bitmap.
 // outstanding = enqueued misses not retired; completed = retired misses not emitted.
 logic [DAW:0] outstanding,completed;
 wire [DAW-1:0] lookahead=pos+1'b1;
 wire retire=mem_done&&tc!=0;
 wire miss_retire=retire&&head_tag.kind==MISS;
 wire [DAW-1:0] reply_slot=head_tag.slot;
 // P737: compare the next head with next position on its admission/retirement
 // edge. A full-width slot comparison no longer feeds current queue fault,
 // handshake and payload select. Empty tag contents remain unobservable.
 logic head_match_q;
 wire head_from_spare=retire&&tc==2;
 wire head_from_command=issue&&(tc==0||(retire&&tc!=2));
 wire head_match_next=(head_from_spare&&(spare_tag.slot==lookahead))||
                      (head_from_command&&(command_head.slot==lookahead))||
                      (!head_from_spare&&!head_from_command&&(reply_slot==lookahead));
 always_ff @(posedge clk)begin
   if(rst)head_match_q<=0;
   else if(run)head_match_q<=head_match_next;
 end
 `ifdef SIMULATION
 always @(posedge clk) if(!rst&&tc!=0)
   if(head_match_q!==(reply_slot==pos))$fatal(1,"P737 palette head match mismatch");
 `endif
 wire reply_here=miss_retire&&head_match_q;

 wire due=filled&&prefetched.valid;
 wire due_miss=due&&prefetched.miss;
 wire bad_reply=miss_retire&&(outstanding==0||
                 (head_match_q&&(!due_miss||completed!=0)));
 wire bypass=reply_here&&!bad_reply;
 wire overdue=due_miss&&completed==0&&!(reply_here&&outstanding!=0);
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
 // P1073: when a bypass is valid this queue is empty or the sole entry
 // is being popped, so both room checks are true and run has passed
 // every fault/reset gate. Raw offer/CPU-pending is the exact selector
 // then. Outside the valid bypass epoch the captured data is private.
 wire bypass_pick0=src_valid&&!cpu_pending;
 p014_queue_ram #(.AW(QAW),.DW($bits(entry_t)),.EARLY_BYPASS_SELECT(QAW>=2)) commands(
  .clk,.cold_reset(rst),.push0(run&&accept),.push1(run&&miss_push),.pop(run&&issue),
  .data0(cpu_entry),.data1(miss_entry),.bypass_pick0,.count,.head_data(command_head),.protocol_fault(fifo_fault));
 // No added cycle: admission and bypass_valid remain unchanged.
 `ifdef SIMULATION
 always @(posedge clk) if(!rst&&QAW>=2&&run&&(accept||miss_push)&&
       (count==0||(count==1&&issue)))
   if(accept!==bypass_pick0)$fatal(1,"P1073 early selector invariant");
 `endif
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
   if(miss_retire)reply_forward_data<=mem_rdata;
  end
 end
 always_ff @(posedge clk)begin
  if(rst)begin
   tc<=0;cpu_pending<=0;
   pos<=0;outstanding<=0;completed<=0;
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
     // Head is always the oldest admitted command. Retiring a tag no
     // longer traverses a pointer-controlled mux on the fault/queue path.
     if(issue&&retire)begin
      if(tc==2)begin head_tag<=spare_tag;spare_tag<='{command_head.kind,command_head.slot};end
      else head_tag<='{command_head.kind,command_head.slot};
     end else if(issue)begin
      if(tc==0)head_tag<='{command_head.kind,command_head.slot};
      else spare_tag<='{command_head.kind,command_head.slot};
     end else if(retire&&tc==2)head_tag<=spare_tag;
     tc<=tc+2'(issue)-2'(retire);
     if(retire&&head_tag.kind==CPU)begin src_rvalid<=1;src_rdata<=mem_rdata;cpu_pending<=0;end
     if(retire&&head_tag.kind==WRITE)src_wretire<=1;
     outstanding<=outstanding+(DAW+1)'(miss_push)-(DAW+1)'(miss_retire);
     completed<=completed+(DAW+1)'(miss_retire)-(DAW+1)'(due_miss);
     if(filled)delayed_ctrl<=prefetched.ctrl;
     if(due)begin
      video_valid<=1;
      video_data<=!due_miss?prefetched.data:(reply_here?mem_rdata:prefetched_reply);
     end
     pos<=pos+1'b1;
    end
   end
  end
 end
endmodule
