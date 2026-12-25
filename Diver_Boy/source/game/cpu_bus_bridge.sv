// Single outstanding synchronous CPU bus transaction.
// Backend accept and reply may coincide; reply valid only for accepted request.
// CPU holds cycle and bus payload until reply; hold ack until cycle release.
// Reset requires the backend to discard its outstanding transaction as well.
module cpu_bus_bridge #(parameter AW=24,DW=16,BW=DW/8)(
 input wire clk,reset,cpu_cycle,cpu_write,
 input wire [AW-1:0] cpu_addr,
 input wire [DW-1:0] cpu_wdata,
 input wire [BW-1:0] cpu_be,
 output wire cpu_ack,
 output reg [DW-1:0] cpu_rdata,
 output wire req_valid,
 output reg [AW-1:0] req_addr,
 output reg req_write,
 output reg [DW-1:0] req_wdata,
 output reg [BW-1:0] req_be,
 input wire req_ready,reply_valid,
 input wire [DW-1:0] reply_rdata
);
 localparam IDLE=2'd0, REQUEST=2'd1, WAIT_REPLY=2'd3, ACK=2'd2;
 reg [1:0] state;
 // Gray ring for normal transitions; req_valid decodes REQUEST.
 assign req_valid=state==REQUEST;
 assign cpu_ack=state==ACK && cpu_cycle;
 always @(posedge clk) begin
  if(reset)begin state<=IDLE;req_addr<=0;req_write<=0;req_wdata<=0;req_be<=0;cpu_rdata<=0;end
  else case(state)
   IDLE:if(cpu_cycle)begin
    req_addr<=cpu_addr;req_write<=cpu_write;req_wdata<=cpu_wdata;req_be<=cpu_be;
    state<=REQUEST;
   end
   REQUEST:if(req_ready)begin
    
    if(reply_valid)begin cpu_rdata<=reply_rdata;state<=ACK;end
    else state<=WAIT_REPLY;
   end
   WAIT_REPLY:if(reply_valid)begin cpu_rdata<=reply_rdata;state<=ACK;end
   ACK:if(!cpu_cycle)state<=IDLE;
   default:state<=IDLE;
  endcase
 end
endmodule
