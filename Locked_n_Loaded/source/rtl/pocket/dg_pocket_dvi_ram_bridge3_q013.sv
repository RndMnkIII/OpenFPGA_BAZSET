// Three-client shared DVI memory arbiter candidate.
// Client 0 ARM, 1 i750 PB, 2 i750 DB. Same clock domain.
// Valid held until ready, completion per accepted transaction.
// Round-robin; one outstanding backend operation, no physical SDRAM timing claim.
// Q013 Pocket-only: consumers qualify rdata with the corresponding done bit,
// so one shared response word broadcasts to all clients (inactive rdata unspecified).
module deco32_dvi_ram_bridge3_v2(
 input wire clk,reset,
 input wire [2:0] valid,write_req,
 input wire [53:0] addr,
 input wire [95:0] wdata,
 input wire [11:0] mask,
 output reg [2:0] ready,done,fault,
 output wire [95:0] rdata,
 output reg mem_req,mem_write,
 output reg [17:0] mem_addr,
 output reg [31:0] mem_wdata,
 output reg [3:0] mem_mask,
 input wire mem_done,mem_fault,
 input wire [31:0] mem_rdata
);
 reg [1:0] owner,next_client;
 reg [31:0] response;
 assign rdata={response,response,response};
 reg [1:0] chosen;
 reg found;
 always @* begin
 chosen=next_client;found=0;
 case(next_client)
 0:if(valid[0])begin chosen=0;found=1;end else if(valid[1])begin chosen=1;found=1;end else if(valid[2])begin chosen=2;found=1;end
 1:if(valid[1])begin chosen=1;found=1;end else if(valid[2])begin chosen=2;found=1;end else if(valid[0])begin chosen=0;found=1;end
 default:if(valid[2])begin chosen=2;found=1;end else if(valid[0])begin chosen=0;found=1;end else if(valid[1])begin chosen=1;found=1;end
 endcase
 ready=0;if(!reset&&!mem_req&&found)ready[chosen]=1;
 end
 always @(posedge clk)begin
 done<=0;fault<=0;
 if(reset)begin owner<=0;next_client<=0;mem_req<=0;mem_write<=0;mem_addr<=0;mem_wdata<=0;mem_mask<=0;response<=0;done<=0;fault<=0;end
 else if(mem_req)begin
 if(mem_done)begin
 mem_req<=0;done[owner]<=1;fault[owner]<=mem_fault;response<=mem_fault?32'b0:mem_rdata;
 next_client<=owner==2?0:owner+1'b1;
 end
 end else if(|ready)begin
 owner<=chosen;mem_req<=1;mem_write<=|(ready&write_req);
 mem_addr<=({18{ready[0]}}&addr[17:0])|({18{ready[1]}}&addr[35:18])|({18{ready[2]}}&addr[53:36]);
 mem_wdata<=({32{ready[0]}}&wdata[31:0])|({32{ready[1]}}&wdata[63:32])|({32{ready[2]}}&wdata[95:64]);
 mem_mask<=({4{ready[0]}}&mask[3:0])|({4{ready[1]}}&mask[7:4])|({4{ready[2]}}&mask[11:8]);
 end
 end
endmodule
