// Generic 16-bit held-request to edge-request 4-word read backend bridge.
// No physical controller, geometry or clock assumptions. Backend word order
// low-address word at bits [15:0]. Single-word writes use positive byte mask.
module baz_burst16_bridge(
 input logic clk,rst,
 input logic mem_req,mem_write,
 input logic [23:0] mem_addr,
 input logic [1:0] mem_we,
 input logic [15:0] mem_wdata,
 output logic mem_ack,
 output logic [15:0] mem_rdata,
 output logic protocol_error,
 input logic b_ready,
 output logic b_req,b_write,
 output logic [22:0] b_word_addr,
 output logic [1:0] b_we,
 output logic [15:0] b_wdata,
 input logic b_ack,
 input logic [63:0] b_rdata
);
 typedef enum logic [1:0] {IDLE,ISSUE,WAIT_ACK,HOLD} state_t;
 state_t state;
 logic [1:0] lane;
 assign b_req=state==ISSUE&&b_ready&&!b_ack;
 assign mem_ack=state==HOLD;
 always_ff @(posedge clk) begin
  if(rst) begin
   state<=IDLE;lane<=0;mem_rdata<=0;protocol_error<=0;
   b_write<=0;b_word_addr<=0;b_we<=0;b_wdata<=0;
  end else case(state)
   IDLE:if(mem_req&&b_ready&&!b_ack) begin
    if(mem_addr[0]||(mem_write&&mem_we==0)) begin
     protocol_error<=1;mem_rdata<=16'hffff;state<=HOLD;
    end else begin
     lane<=mem_addr[2:1];b_write<=mem_write;b_we<=mem_write?mem_we:0;
     b_word_addr<=mem_write?mem_addr[23:1]:{mem_addr[23:3],2'b00};
     b_wdata<=mem_wdata;state<=ISSUE;
    end
   end
   ISSUE:if(b_req) state<=WAIT_ACK;
   WAIT_ACK:if(b_ack) begin
    mem_rdata<=b_write?16'h0000:b_rdata[lane*16+:16];state<=HOLD;
   end
   HOLD:if(!mem_req&&!b_ack) state<=IDLE;
   default:state<=IDLE;
  endcase
 end
endmodule
