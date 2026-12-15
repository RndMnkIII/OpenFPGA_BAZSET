// Isolated common-clock read stage, one accepted transaction until response.
// Request and response data remain direct; only durable outstanding state registered.
module pocket_memory_transaction_sameclock #(parameter REQ_W=15,RSP_W=32)(
 input wire clk,reset,src_req,input wire [REQ_W-1:0] src_arg,
 output wire src_ready,src_valid,output wire [RSP_W-1:0] src_data,
 output wire dst_req,output wire [REQ_W-1:0] dst_arg,
 input wire dst_ready,dst_valid,input wire [RSP_W-1:0] dst_data,
 output reg src_busy,output reg fault
);
 assign dst_req=src_req&&!src_busy&&!reset&&!fault;
 assign dst_arg=src_arg;
 assign src_ready=dst_ready&&!src_busy&&!reset&&!fault;
 assign src_valid=dst_valid&&src_busy&&!reset;
 assign src_data=dst_data;
 wire take=dst_req&&dst_ready;
 always @(posedge clk or posedge reset) begin
  if(reset)begin src_busy<=0;fault<=0;end
  else begin
   if(take)src_busy<=1;
   else if(dst_valid&&src_busy)src_busy<=0;
   if(dst_valid&&!src_busy)fault<=1;
  end
 end
endmodule
