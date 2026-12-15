// Original passive same-clock bus/control observation. No functional outputs.
// Trace retains the 4 most recent accepted events before the first idle gap.
module diag_native_cpu_page #(
 parameter integer IDLE_LIMIT=1048576,
 parameter integer COUNT_WIDTH=32
)(
 input wire clk,rst,phi1,phi2,halted,cpu_reset_out,
 input wire req,commit,ext_req,as_n,uds_n,lds_n,rw,iack,dtack_n,
 input wire [2:0] ipl_n,fc,
 input wire [23:0] addr,
 input wire [15:0] wdata,accepted_rdata,
 output wire [815:0] page_rows
);
 initial begin
  if(COUNT_WIDTH<1 || COUNT_WIDTH>32 || IDLE_LIMIT<1) $fatal(1,"invalid probe parameters");
  if(COUNT_WIDTH<31 && IDLE_LIMIT>((1<<COUNT_WIDTH)-1)) $fatal(1,"idle threshold cannot be represented");
 end
 reg [COUNT_WIDTH-1:0] phi1_count,phi2_count,starts,commits,local_commits,ext_commits;
 reg [COUNT_WIDTH-1:0] irq_commits,local_writes,ext_writes,wait_count,max_wait,idle_count,aborts;
 reg [23:0] last_addr;
 reg req_old,req_open,last_addr_valid,trace_frozen,protocol_fault;
 reg [2:0] trace_count;
 reg [23:0] trace_addr[0:3];
 reg [31:0] trace_data[0:3];
 wire begin_event=req&&!req_old;
 wire live_request=req&&(begin_event||req_open);
 wire accepted=live_request&&commit;
 wire wait_tick=live_request&&!commit;
 wire [31:0] flags={12'd0,fc,ipl_n,dtack_n,iack,rw,lds_n,uds_n,as_n,ext_req,commit,req,phi2,phi1,cpu_reset_out,halted,rst};
 // Trace carries data at the actual acceptance edge; raw pin states preserved.
 wire [31:0] trace_word={4'd0,dtack_n,ipl_n,fc,lds_n,uds_n,iack,ext_req,rw,(rw?accepted_rdata:wdata)};
 function automatic [COUNT_WIDTH-1:0] inc(input [COUNT_WIDTH-1:0] v);
  inc=(&v)?v:v+1'b1;
 endfunction
 function automatic [33:0] row(input [31:0] value,input valid,input fault);
  row=valid?{fault,1'b1,value}:34'b0;
 endfunction
 integer i;
 always @(posedge clk) begin
  if(rst) begin
   phi1_count<=0;phi2_count<=0;starts<=0;commits<=0;local_commits<=0;ext_commits<=0;
   irq_commits<=0;local_writes<=0;ext_writes<=0;wait_count<=0;max_wait<=0;idle_count<=0;aborts<=0;
   last_addr<=0;req_old<=0;req_open<=0;last_addr_valid<=0;trace_frozen<=0;protocol_fault<=0;trace_count<=0;
   for(i=0;i<4;i=i+1)begin trace_addr[i]<=0;trace_data[i]<=0;end
  end else begin
   req_old<=req;
   if(phi1)phi1_count<=inc(phi1_count);
   if(phi2)phi2_count<=inc(phi2_count);
   if(begin_event)begin
    starts<=inc(starts);last_addr<=addr;last_addr_valid<=1;
   end
   if(commit&&!accepted)protocol_fault<=1;
   // Canonical request acceptance may occur on its very first sampled edge.
   if(accepted)req_open<=0;
   else if(begin_event)req_open<=1;
   else if(!req)req_open<=0;
   if(req_open&&!req)aborts<=inc(aborts);
   if(wait_tick)begin
    wait_count<=inc(wait_count);
    if(inc(wait_count)>max_wait)max_wait<=inc(wait_count);
   end else wait_count<=0;
   if(accepted) begin
    commits<=inc(commits);
    if(ext_req)ext_commits<=inc(ext_commits);else local_commits<=inc(local_commits);
    if(iack)irq_commits<=inc(irq_commits);
    if(!rw)begin
     if(ext_req)ext_writes<=inc(ext_writes);else local_writes<=inc(local_writes);
    end
    idle_count<=0;
    if(!trace_frozen)begin
     if(trace_count<4)begin
      trace_addr[trace_count[1:0]]<=addr;trace_data[trace_count[1:0]]<=trace_word;
      trace_count<=trace_count+1'b1;
     end else begin
      for(i=0;i<3;i=i+1)begin trace_addr[i]<=trace_addr[i+1];trace_data[i]<=trace_data[i+1];end
      trace_addr[3]<=addr;trace_data[3]<=trace_word;
     end
    end
   end else begin
    idle_count<=inc(idle_count);
    if(inc(idle_count)>=IDLE_LIMIT)trace_frozen<=1;
   end
  end
 end
 assign page_rows[0*34+:34]=row(flags,1'b1,1'b0);
 assign page_rows[1*34+:34]=row(phi1_count,!rst,1'b0);
 assign page_rows[2*34+:34]=row(phi2_count,!rst,1'b0);
 assign page_rows[3*34+:34]=row(starts,!rst,1'b0);
 assign page_rows[4*34+:34]=row(commits,!rst,1'b0);
 assign page_rows[5*34+:34]=row(local_commits,!rst,1'b0);
 assign page_rows[6*34+:34]=row(ext_commits,!rst,1'b0);
 assign page_rows[7*34+:34]=row(irq_commits,!rst,1'b0);
 assign page_rows[8*34+:34]=row(local_writes,!rst,1'b0);
 assign page_rows[9*34+:34]=row(ext_writes,!rst,1'b0);
 assign page_rows[10*34+:34]=row(wait_count,!rst,1'b0);
 assign page_rows[11*34+:34]=row(max_wait,!rst,1'b0);
 assign page_rows[12*34+:34]=row(idle_count,!rst,1'b0);
 assign page_rows[13*34+:34]=row({8'd0,last_addr},!rst&&last_addr_valid,1'b0);
 assign page_rows[14*34+:34]=row(aborts,!rst,1'b0);
 assign page_rows[15*34+:34]=row({27'd0,protocol_fault,trace_frozen,trace_count},!rst,protocol_fault);
 genvar t;
 generate for(t=0;t<4;t=t+1)begin:trace_rows
  assign page_rows[(16+t*2)*34+:34]=row({8'd0,trace_addr[t]},!rst&&trace_count>t,1'b0);
  assign page_rows[(17+t*2)*34+:34]=row(trace_data[t],!rst&&trace_count>t,1'b0);
 end endgenerate
endmodule
