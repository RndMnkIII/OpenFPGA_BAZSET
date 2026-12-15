// Generic BAZSET Pocket audio serializer.
module arcade_platform_i2s(input wire mclk,reset,input wire [15:0] pcm,
 output reg lrck=1, output reg dac=0);
 reg [7:0] count=0;
 reg [15:0] sample=0;
 wire [4:0] bitnum=count[6:2];
 always @(negedge mclk)begin
  if(reset)begin count<=0;sample<=0;lrck<=1;dac<=0;end
  else begin
   count<=count+1'b1;
   if(count[1:0]==2'b11)begin
    lrck<=count[7];
    if(count==8'd3)sample<=pcm;
    if(bitnum>=1&&bitnum<=16)dac<=sample[16-bitnum];
    else dac<=0;
   end
  end
 end
endmodule
