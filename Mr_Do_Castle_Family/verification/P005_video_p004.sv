// Pocket video bus: inactive RGB is protocol data, never stale game pixels.
// APF endline slot selection takes effect on the next frame. No raster padding.
module family_video_p004(
 input wire clk, enable, ce_pix, hs,vs,hblank,vblank,
 input wire [2:0] scaler_slot,
 input wire [23:0] rgb,
 output reg [23:0] video_rgb=0,
 output reg video_de=0, video_skip=0, video_hs=0, video_vs=0
);
 reg hs_prev=0,vs_prev=0;
 wire active=!(hblank||vblank);
 always @(posedge clk) begin
   video_hs<=0; video_vs<=0; video_skip<=video_de;
   if(!video_de) video_rgb<=0;
   if(!enable) begin video_rgb<=0;video_de<=0;video_skip<=0;hs_prev<=0;vs_prev<=0;end
   else if(ce_pix) begin
     video_de<=active; video_skip<=0;
     video_hs<=hs&&!hs_prev; video_vs<=vs&&!vs_prev;
     hs_prev<=hs; vs_prev<=vs;
     if(vs&&!vs_prev) video_rgb<=0;
     else if(active) video_rgb<=rgb;
     else if(video_de) video_rgb<={8'b0,scaler_slot,13'b0};
     else video_rgb<=0;
   end
 end
endmodule

