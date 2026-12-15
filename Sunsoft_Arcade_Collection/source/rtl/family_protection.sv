// BAZSET hardware compatibility implementation of the packet behaviour documented
// in MAME markham.cpp (Uki, BSD-3-Clause). This is HLE, not MB8841 execution.
// Command 0x60 is an approximate deterministic RNG, as MAME also approximates it.
module family_protection(input clk,reset,wr,rd,input [7:0] data,
 output [12:0] table_addr,input [7:0] table_data,output reg [7:0] response);
 reg phase=0; reg [7:0] first=0,second=0;
 reg [15:0] rng=16'hace1;
 wire [3:0] arg=second[3:0]; wire [3:0] cmd=second[7:4];
 assign table_addr=(cmd==3?13'h799:13'h7c5)+{7'd0,arg,2'b00};
 always @(posedge clk)begin
 if(reset)begin phase<=0;first<=0;second<=0;rng<=16'hace1;end
 else begin
 if(wr)begin if(!phase)first<=data;else second<=data;phase<=~phase;end
 if(rd)rng<={rng[14:0],rng[15]^rng[13]^rng[12]^rng[10]};
 end
 end
 reg complete=0;
 always @(posedge clk)if(reset)complete<=0;else if(wr)complete<=phase;
 always @* begin
 if(!complete)response=8'ha5;
 else if(first[3:0]!=8&&first[3:0]!=5)response=8'hff;
 else case(cmd)
 3,4:response={cmd,table_data[3:0]};
 6:response={cmd,rng[3:0]};
 7:response={cmd,arg+4'd1};
 11:response={cmd,arg+4'd3};
 default:response={cmd,4'd0};
 endcase
 end
endmodule
