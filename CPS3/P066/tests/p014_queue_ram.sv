// P014 exact two-enqueue, one-dequeue synchronous-head FIFO.
// Enqueue order is push0 then push1; either may be asserted alone.
// Callers admit only legal push/pop counts; protocol_fault is sticky.
module p014_queue_ram #(
 parameter integer AW=8, DW=37
)(
 input logic clk,cold_reset,push0,push1,pop,
 input logic [DW-1:0] data0,data1,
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
 wire [AW:0] available=(AW+1)'(N)-count+(AW+1)'(legal_pop);
 wire legal_push=available>=((AW+1)'(push0)+(AW+1)'(push1));
 wire in0=push0&&legal_push&&!cold_reset&&!protocol_fault;
 wire in1=push1&&legal_push&&!cold_reset&&!protocol_fault;
 wire [AW-1:0] addr0=tail,addr1=tail+AW'(in0);
 wire [AW-1:0] read_addr=head+AW'(legal_pop);
 wire ev0=in0&&!addr0[0], ev1=in1&&!addr1[0];
 wire od0=in0&&addr0[0], od1=in1&&addr1[0];
 wire [AW-2:0] ev_addr=ev0?addr0[AW-1:1]:addr1[AW-1:1];
 wire [AW-2:0] od_addr=od0?addr0[AW-1:1]:addr1[AW-1:1];
 wire [DW-1:0] ev_data=ev0?data0:data1,od_data=od0?data0:data1;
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
   bypass_valid<=0;bypass_data<=0;head_parity<=0;
  end else begin
   if(!protocol_fault)begin
    if((pop&&!legal_pop)||!legal_push)protocol_fault<=1;
    head<=read_addr;
    tail<=tail+AW'(in0)+AW'(in1);
    count<=count+(AW+1)'(in0)+(AW+1)'(in1)-(AW+1)'(legal_pop);
    head_parity<=read_addr[0];
    bypass_valid<=in0&&addr0==read_addr||in1&&addr1==read_addr;
    if(in0&&addr0==read_addr)bypass_data<=data0;
    else if(in1&&addr1==read_addr)bypass_data<=data1;
   end
  end
 end
 assign head_data=bypass_valid?bypass_data:(head_parity?odd_q:even_q);
endmodule
