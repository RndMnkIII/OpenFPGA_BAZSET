// Single-clock generic native video adapter, no game raster generation.
// Input levels active high and normalized. Input RGB/DE/sync sampled on CE.
// The physical video clock and 90-degree phase are generated outside this block.
module arcade_video_native(
 input wire clk,reset,pixel_ce,
 input wire native_hs,native_vs,native_de,
 input wire [23:0] native_rgb,
 output reg video_hs=0,output reg video_vs=0,output reg video_de=0,output reg video_skip=0,
 output reg [23:0] video_rgb=0,
 output reg contract_fault=0
);
 reg prev_hs=0,prev_vs=0,frame_seen=0,hs_low_seen=0,vs_low_seen=0;
 reg pending_hs=0;
 reg [1:0] vs_gap=0;
 reg [1:0] de_gap=0;
 wire hs_edge=pixel_ce&&native_hs&&!prev_hs&&hs_low_seen;
 wire vs_edge=pixel_ce&&native_vs&&!prev_vs&&vs_low_seen;
 always @(posedge clk or posedge reset)begin
  if(reset)begin
   prev_hs<=0;prev_vs<=0;frame_seen<=0;pending_hs<=0;hs_low_seen<=0;vs_low_seen<=0;
   vs_gap<=0;de_gap<=0;video_hs<=0;video_vs<=0;video_de<=0;video_skip<=0;
   video_rgb<=0;contract_fault<=0;
  end else begin
   video_hs<=0;video_vs<=0;
   video_skip<=video_de;
   if(!video_de)video_rgb<=0;
   if(vs_gap!=0)vs_gap<=vs_gap-1'b1;
   if(de_gap!=0)de_gap<=de_gap-1'b1;
   if(pixel_ce)begin
    prev_hs<=native_hs;prev_vs<=native_vs; if(!native_hs)hs_low_seen<=1; if(!native_vs)vs_low_seen<=1;
    video_de<=(frame_seen&&!vs_edge)&&native_de;
    video_skip<=0;
    video_rgb<=((frame_seen&&!vs_edge)&&native_de)?native_rgb:(video_de&&!native_de?native_rgb:24'd0);
    if(vs_edge)begin
     if(native_de||video_de||pending_hs)contract_fault<=1;
     video_vs<=1;frame_seen<=1;vs_gap<=2;
    end
    if(hs_edge&&(frame_seen||vs_edge))begin
     if(video_de||native_de||pending_hs)contract_fault<=1;
     if(vs_edge||vs_gap!=0)pending_hs<=1;
     else begin video_hs<=1;de_gap<=1;end
    end
    if(frame_seen&&native_de&&!video_de&&
       (hs_edge||pending_hs||de_gap!=0||vs_edge||vs_gap!=0||video_hs))
     contract_fault<=1;
   end
   // Delay a line strobe that coincides with the frame strobe, never pixels.
   // Under the source contract this occurs entirely in blanking.
   if(pending_hs&&vs_gap==0&&!vs_edge)begin
    if(video_de||(pixel_ce&&native_de))contract_fault<=1;
    video_hs<=1;de_gap<=1;pending_hs<=0;
   end
  end
 end
endmodule


