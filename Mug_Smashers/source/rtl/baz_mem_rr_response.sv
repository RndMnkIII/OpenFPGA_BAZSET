// Generic round-robin single-backend arbiter with per-client held responses.
// A client holds request until ACK, then drops for at least one sampled cycle.
// Completed owners no longer monopolize the backend while waiting for release.
module baz_mem_rr_response #(
 parameter integer ADDR_W=24,
 parameter integer CLIENTS=4
)(
 input logic clk,rst,
 input logic [CLIENTS-1:0] c_req,c_write,
 input logic [CLIENTS*ADDR_W-1:0] c_addr,
 input logic [CLIENTS*2-1:0] c_we,
 input logic [CLIENTS*16-1:0] c_wdata,
 output logic [CLIENTS-1:0] c_ack,
 output logic [CLIENTS*16-1:0] c_rdata,
 output logic mem_req,mem_write,
 output logic [ADDR_W-1:0] mem_addr,
 output logic [1:0] mem_we,
 output logic [15:0] mem_wdata,
 input logic mem_ack,
 input logic [15:0] mem_rdata
);
 localparam integer IW=CLIENTS>1?$clog2(CLIENTS):1;
 logic busy;
 logic [IW-1:0] rr,owner,choice;
 integer candidate,i;
 logic found;
 always_comb begin
  choice=rr;found=0;candidate=0;
  for(i=0;i<CLIENTS;i=i+1) begin
   candidate=int'(rr)+i;
   if(candidate>=CLIENTS) candidate=candidate-CLIENTS;
   if(!found&&c_req[candidate]&&!c_ack[candidate]) begin
    choice=IW'(candidate);found=1;
   end
  end
 end
 assign mem_req=busy;
 always_ff @(posedge clk) begin
  if(rst) begin
   busy<=0;rr<=0;owner<=0;c_ack<=0;c_rdata<=0;
   mem_write<=0;mem_addr<=0;mem_we<=0;mem_wdata<=0;
  end else begin
   // Release only the completed clients that have dropped their requests.
   c_ack<=c_ack&c_req;
   if(busy) begin
    if(mem_ack) begin
     c_ack[owner]<=1;
     c_rdata[owner*16+:16]<=mem_rdata;
     rr<=owner==IW'(CLIENTS-1)?'0:owner+1'b1;
     busy<=0;
    end
   end else if(!mem_ack&&found) begin
    owner<=choice;mem_write<=c_write[choice];
    mem_addr<=c_addr[choice*ADDR_W+:ADDR_W];
    mem_we<=c_we[choice*2+:2];
    mem_wdata<=c_wdata[choice*16+:16];
    busy<=1;
   end
  end
 end
endmodule
