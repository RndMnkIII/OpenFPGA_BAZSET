// Native-CE to APF strobe adapter. Physical scaler compatibility of a
// 96MHz output clock and 14/15 clocks per native pixel is NOT qualified.
module chase_pocket_native_video(
 input wire clk_sys,reset,run,
 input wire native_ce,
 input wire [8:0] native_h,native_v,
 input wire native_hblank,native_vblank,
 input wire [4:0] native_r,native_g,native_b,
 output reg [23:0] video_rgb=0,
 output reg video_de=0,video_skip=0,video_hs=0,video_vs=0
);
 wire visible=!native_hblank&&!native_vblank;
 always @(posedge clk_sys)begin
   video_hs<=0;video_vs<=0;
   if(reset||!run)begin
     video_rgb<=0;video_de<=0;video_skip<=0;
   end else if(native_ce)begin
     video_de<=visible;video_skip<=0;
     video_rgb<=visible?{native_r,3'b0,native_g,3'b0,native_b,3'b0}:24'd0;
     // APF one-clock line and frame strobes; use the source's positive
     // sync start in horizontal blank. Frame strobe shares the line edge.
     video_hs<=native_h==9'd336;
     video_vs<=native_h==9'd336&&native_v==9'd256;
   end else video_skip<=video_de;
 end
endmodule
