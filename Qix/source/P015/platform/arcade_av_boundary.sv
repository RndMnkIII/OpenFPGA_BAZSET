// Generic native-raster and unsigned audio interface adapters.
module arcade_reset_release(input wire clk, asynchronous_reset, release_allowed, output wire reset);
 (* async_reg="true" *) reg [2:0] sync=3'b111;
 wire assert_reset=asynchronous_reset||!release_allowed;
 always @(posedge clk or posedge assert_reset)
   if(assert_reset)sync<=3'b111;else sync<={sync[1:0],1'b0};
 assign reset=sync[2];
endmodule

module arcade_av_boundary(input wire [3:0] r,g,b, input wire hblank,vblank,
 input wire [15:0] unsigned_pcm, input wire muted,
 output wire [23:0] rgb, output wire de, output wire [15:0] signed_pcm);
 assign de=!(hblank||vblank);
 assign rgb=de?{r,r,g,g,b,b}:24'b0;
 assign signed_pcm=muted?16'b0:(unsigned_pcm ^ 16'h8000);
endmodule

