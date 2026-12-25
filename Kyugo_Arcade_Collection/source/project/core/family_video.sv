// Native raster starts in active scan, so do not emit an incomplete frame.
module family_video(
 input wire clk,enable,ce_pix,hs,vs,hblank,vblank,
 input wire [2:0] scaler_slot,input wire [23:0] rgb,
 output reg [23:0] video_rgb=0,output reg video_de=0,output reg video_skip=0,output reg video_hs=0,output reg video_vs=0
);
 reg hs_prev=0,vs_prev=0,frame_seen=0;
 wire active=!(hblank||vblank);
 wire first_vs=vs&&!vs_prev;
 always @(posedge clk) begin
   video_hs<=0;video_vs<=0;video_skip<=video_de;
   if(!video_de)video_rgb<=0;
   if(!enable)begin video_rgb<=0;video_de<=0;video_skip<=0;hs_prev<=0;vs_prev<=0;frame_seen<=0;end
   else if(ce_pix)begin
     hs_prev<=hs;vs_prev<=vs;
     if(first_vs)frame_seen<=1;
     if(frame_seen||first_vs)begin
       video_de<=active&&!first_vs;video_skip<=0;
       video_hs<=hs&&!hs_prev&&!first_vs;video_vs<=first_vs;
       if(first_vs)video_rgb<=0;
       else if(active)video_rgb<=rgb;
       else if(video_de)video_rgb<={8'b0,scaler_slot,13'b0};
       else video_rgb<=0;
     end else begin video_de<=0;video_skip<=0;video_rgb<=0;end
   end
 end
endmodule

// Castle-family power-up PSGs default to maximum volume until CPU init.
// Measured Castle/Unicorns startup transient ends near frame 26. Keep
// original PCM unchanged after the startup-only mute and 32 ms ramp.
module family_audio_guard(
 input wire clk,enable,pause,video_vs,input wire castle_profile,
 input wire signed [15:0] pcm,output wire signed [15:0] audio
);
 reg [5:0] frames=0,gain=0;
 reg [15:0] ramp_tick=0;
 wire [5:0] mute_frames=castle_profile?6'd30:6'd2;
 wire signed [22:0] product=$signed(pcm)*$signed({1'b0,gain});
 wire signed [15:0] ramped=product>>>5;
 always @(posedge clk)begin
   if(!enable)begin frames<=0;gain<=0;ramp_tick<=0;end
   else if(!pause)begin
     if(frames<mute_frames)begin if(video_vs)frames<=frames+1'b1;end
     else if(gain<32)begin
       if(ramp_tick==16'd49151)begin ramp_tick<=0;gain<=gain+1'b1;end
       else ramp_tick<=ramp_tick+1'b1;
     end
   end
 end
 assign audio=(!enable||pause||gain==0)?16'sd0:(gain==32?pcm:ramped);
endmodule
