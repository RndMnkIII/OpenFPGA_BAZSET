// Stereo adaptation of BAZSET's tested mono I2S serializer.
// Actual MCLK target 12.288 MHz; no sample-rate alteration.
// Snapshot both channels together at frame start.
module arcade_stereo_i2s(
 input wire mclk,reset,input wire [15:0] pcm_l,pcm_r,
 output reg lrck=1, output reg dac=0
);
 reg [7:0] count=0;
 reg [15:0] left=0,right=0;
 wire [4:0] bitnum=count[6:2];
 always @(negedge mclk or posedge reset)begin
  if(reset)begin count<=0;left<=0;right<=0;lrck<=1;dac<=0;end
  else begin
   count<=count+1'b1;
   if(count[1:0]==2'b11)begin
    lrck<=count[7];
    if(count==8'd3)begin left<=pcm_l;right<=pcm_r;end
    if(bitnum>=1&&bitnum<=16)
     dac<=count[7]?right[16-bitnum]:left[16-bitnum];
    else dac<=0;
   end
  end
 end
endmodule
