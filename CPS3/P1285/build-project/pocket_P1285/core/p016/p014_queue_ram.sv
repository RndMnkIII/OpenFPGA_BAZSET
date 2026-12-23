// P014 exact two-enqueue, one-dequeue synchronous-head FIFO.
// Enqueue order is push0 then push1; either may be asserted alone.
// Callers admit only legal push/pop counts; protocol_fault is sticky.
module p014_queue_ram #(
 parameter integer AW=8, DW=37,
 parameter bit EARLY_BYPASS_SELECT=0
)(
 input logic clk,cold_reset,push0,push1,pop,
 input logic [DW-1:0] data0,data1,
 input logic bypass_pick0,
 output logic [AW:0] count,
 output wire [DW-1:0] head_data,
 output logic protocol_fault
);
 localparam integer N=1<<AW;
 // Each RAM performs one synchronous read and at most one write per edge.
 // No reset on array/registered RAM data: count and bypass define validity.
 logic [DW-1:0] even_mem[0:N/2-1],odd_mem[0:N/2-1];
 logic [DW-1:0] even_q,odd_q,bypass_data;
 logic bypass_valid,head_parity;
 logic [AW-1:0] head,tail;
 wire legal_pop=pop&&(count!=0)&&!cold_reset&&!protocol_fault;
 // P630: count is bounded by N. Only 0, 1 or 2 incoming words.
 // Decode full and one-free states directly, not subtract/add/compare.
 wire full=count==(AW+1)'(N);
 wire almost_full=count==(AW+1)'(N-1);
 wire legal_push=full?(!(push0||push1)||(legal_pop&&!(push0&&push1))):
                 almost_full?(!(push0&&push1)||legal_pop):1'b1;
 wire in0=push0&&legal_push&&!cold_reset&&!protocol_fault;
 wire in1=push1&&legal_push&&!cold_reset&&!protocol_fault;
 // Adjacent dual pushes always occupy opposite banks. Bank address
 // selection depends on tail parity, not the late sparse-palette miss.
 wire [AW-1:0] read_addr=head+AW'(legal_pop);
 wire even_tail=~tail[0];
 wire ev0=in0&&even_tail, od0=in0&&!even_tail;
 wire ev1=in1&&(even_tail^in0), od1=in1&&(!even_tail^in0);
 wire [AW-2:0] ev_addr=tail[AW-1:1]+(AW-1)'(tail[0]);
 wire [AW-2:0] od_addr=tail[AW-1:1];
 // On a valid write, raw push0 selection is identical to admitted
 // push0; illegal capacity/reset/fault disables both bank writes.
 wire [DW-1:0] ev_data=(push0&&even_tail)?data0:data1;
 wire [DW-1:0] od_data=(push0&&!even_tail)?data0:data1;
 // Read lookahead after a legal pop; same-edge writes to next head
 // bypass RAM collision semantics (including empty push and one-entry refill).
 always_ff @(posedge clk) begin
  if(ev0||ev1)even_mem[ev_addr]<=ev_data;
  if(od0||od1)odd_mem[od_addr]<=od_data;
  even_q<=even_mem[read_addr[AW-1:1]];
  odd_q<=odd_mem[read_addr[AW-1:1]];
 end
 always_ff @(posedge clk) begin
  if(cold_reset)begin
   head<=0;tail<=0;count<=0;protocol_fault<=0;
   bypass_valid<=0;head_parity<=0;
  end else begin
   if(!protocol_fault)begin
    if((pop&&!legal_pop)||!legal_push)protocol_fault<=1;
    head<=read_addr;
    tail<=tail+AW'(in0)+AW'(in1);
    count<=count+(AW+1)'(in0)+(AW+1)'(in1)-(AW+1)'(legal_pop);
    head_parity<=read_addr[0];
    // A newly enqueued item can be the next head only when
    // empty, or when the sole existing entry is popped.
    bypass_valid<=(in0||in1)&&(count==0||(count==1&&legal_pop));

   end
  end
 end
 // Data is observable only when bypass_valid is set. During a live
 // cycle capture the possible source without the capacity/valid gate.
 // The registered valid bit still checks exact admitted addresses.
 // Freeze payload once protocol_fault is set, matching original behavior.
 always_ff @(posedge clk) if(!protocol_fault)
   // P1073: caller-specialized selector only for unobservable speculative
   // payload while bypass_valid remains the exact admission witness.
   // Generic default preserves original selector and semantics.
   bypass_data <= (EARLY_BYPASS_SELECT ? bypass_pick0 : (push0&&tail==read_addr))?data0:data1;
 assign head_data=bypass_valid?bypass_data:(head_parity?odd_q:even_q);
endmodule
