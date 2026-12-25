// Read-only 16B native cache fill. No duplicate line payload register:
// physical side controller must retain the line until req falls.
module p099_read_stream(
 input logic clk,rst,rd,input logic [26:0] addr,
 output wire [15:0] dout,output wire ack,dok,rdy,req,
 output logic error,output wire [26:0] req_addr,
 input logic done,input logic [127:0] data
);
typedef enum logic[2:0]{IDLE,WAIT_DATA,ACK,GAP1,GAP2,STREAM,FAULT} state_t;
state_t st;
logic [2:0] beat;
assign req=(st==WAIT_DATA||st==ACK||st==GAP1||st==GAP2||st==STREAM);
// Native cache holds ext_addr until ACK; transport owns the single address mailbox.
assign req_addr={addr[26:4],4'b0};
assign ack=st==ACK;
assign dok=st==STREAM;
assign rdy=dok&&beat==3'd7;
(* preserve *) logic [15:0] word_hold;
assign dout=word_hold;
// Capture on GAP2 then look ahead by one beat; no stream bubbles.
always_ff @(posedge clk)begin
 if(rst)word_hold<=0;
 else if(st==GAP2)word_hold<=data[15:0];
 else if(st==STREAM&&beat!=7)word_hold<=data[16*(beat+3'd1)+:16];
end
always_ff @(posedge clk)begin
 if(rst)begin st<=IDLE;beat<=0;error<=0;end
 else if(done&&st!=WAIT_DATA)begin st<=FAULT;error<=1;end
 else case(st)
  IDLE:if(rd)begin
   if(addr[3:0]!=0)begin st<=FAULT;error<=1;end
   else begin st<=WAIT_DATA;end
  end
  WAIT_DATA:if(done)st<=ACK;
  ACK:begin beat<=0;st<=GAP1;end
  GAP1:st<=GAP2;
  GAP2:st<=STREAM;
  STREAM:if(beat==7)st<=IDLE;else beat<=beat+1'b1;
  FAULT:st<=FAULT;
  default:begin st<=FAULT;error<=1;end
 endcase
end
endmodule
