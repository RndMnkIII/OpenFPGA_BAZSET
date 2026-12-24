// Pocket build: ordered 16-bit stream of the already-compact ROM image.
// The image is in SDRAM word order, so every host word is one SDRAM write.
// Even byte is the high half. Backend acceptance and completion are separate.
module rom_linear_ingress(
 input wire clk,reset,start,finish,
 input wire in_valid,input wire [21:0] in_addr,input wire [15:0] in_data,
 output wire in_ready,
 output wire mem_valid,output reg [20:0] mem_word_addr,
 output reg [15:0] mem_data,output wire [1:0] mem_be,
 input wire mem_ready,mem_reply,
 output reg active,loaded,error
);
 localparam [21:0] TOTAL=22'h268000;
 localparam EMPTY=2'd0,SEND=2'd1,WAIT_REPLY=2'd2;
 reg [1:0] state;reg [21:0] expected;reg finishing;
 assign in_ready=active&&!error&&!finishing&&state==EMPTY&&expected<TOTAL&&!start;
 assign mem_valid=state==SEND;assign mem_be=2'b11;
 wire accept=in_valid&&in_ready;
 always @(posedge clk)begin
  if(reset)begin state<=EMPTY;expected<=0;finishing<=0;active<=0;loaded<=0;error<=0;mem_word_addr<=0;mem_data<=0;end
  else begin
   case(state)
    SEND:if(mem_ready)state<=mem_reply?EMPTY:WAIT_REPLY;
    WAIT_REPLY:if(mem_reply)state<=EMPTY;
    default:;
   endcase
   if(start)begin
    if(active||state!=EMPTY)begin active<=0;loaded<=0;error<=1;finishing<=0;end
    else begin active<=1;loaded<=0;error<=0;expected<=0;finishing<=0;end
   end else if(active)begin
    if((accept&&in_addr!=expected)||(finish&&expected!=TOTAL))begin active<=0;error<=1;finishing<=0;end
    else begin
     if(accept)begin expected<=expected+22'd2;mem_word_addr<=in_addr[21:1];mem_data<=in_data;state<=SEND;end
     if(finish)finishing<=1;
     if(finishing&&state==EMPTY)begin active<=0;loaded<=1;finishing<=0;end
    end
   end
  end
 end
endmodule
