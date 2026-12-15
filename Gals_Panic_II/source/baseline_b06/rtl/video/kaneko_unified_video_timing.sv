// SPDX-License-Identifier: GPL-3.0-only
// One configurable native 6MHz Kaneko16 raster generator for shared RBF.
// FAMILY: 384x260 (original F07/F12), visible 320x240 origin (0,0).
// TIER1: 384x264 (PCB-derived), title-specific visible area and x origin.
// V3 output retiming must NEVER alter these gameplay scanline/IRQ cadences.
// Changing board mode must assert reset; this module contains only ONE
// counter pair and ONE HS/VS/DE generator, no duplicated raster instances.
module kaneko_unified_video_timing(
 input wire clk,
 input wire reset,
 input wire ce_pix,
 input wire tier_mode,
 input wire bw_mode,
 input wire [9:0] tier_h_vis,tier_v_vis,tier_v_start,tier_hsync_start,
 input wire [8:0] tier_h_start,
 output reg [9:0] hcnt,vcnt,
 output wire [8:0] screen_x,screen_y,
 output wire hsync,vsync,hblank,vblank,de,
 output reg vblank_rise
);
 wire [9:0] active_vtotal=bw_mode?10'd260:(tier_mode?10'd264:10'd260);
 wire [9:0] active_hvis=tier_mode?tier_h_vis:10'd320;
 wire [9:0] active_vvis=tier_mode?tier_v_vis:10'd240;
 wire [9:0] active_vstart=tier_mode?tier_v_start:10'd0;
 wire [9:0] active_hsync=tier_mode?tier_hsync_start:10'd336;
 wire [8:0] active_hstart=tier_mode?tier_h_start:9'd0;
 wire last_h=(hcnt==10'd383);
 wire last_v=(vcnt==active_vtotal-10'd1);
 always @(posedge clk)begin
   vblank_rise<=1'b0;
   if(reset)begin hcnt<=0;vcnt<=0;end
   else if(ce_pix) begin
     if(last_h)begin
       hcnt<=0;
       vcnt<=last_v?10'd0:vcnt+10'd1;
       if(vcnt==(active_vstart+active_vvis-10'd1))
         vblank_rise<=1'b1;
     end else hcnt<=hcnt+10'd1;
   end
 end
 assign hblank=hcnt>=active_hvis;
 assign vblank=(vcnt<active_vstart)||(vcnt>=active_vstart+active_vvis);
 assign de=!hblank&&!vblank;
 assign hsync=(hcnt>=active_hsync)&&(hcnt<active_hsync+10'd32);
 assign vsync=(vcnt>=10'd248)&&(vcnt<10'd256);
 assign screen_x=hcnt[8:0]+active_hstart;
 assign screen_y=vcnt[8:0];
endmodule
