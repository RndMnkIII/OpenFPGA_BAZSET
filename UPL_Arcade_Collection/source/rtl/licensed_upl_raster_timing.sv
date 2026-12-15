// SPDX-License-Identifier: BSD-3-Clause
// Provisional digital raster timing for the MAME logical 256x256 framebuffer
// with visible Y=32..223. Total 320x262 is an implementation choice, not a
// claimed PCB measurement. Pixel enable approximates verified 59.61 Hz.
module licensed_upl_raster_timing(
 input wire clk,reset,
 output wire pixel_ce,
 output reg [8:0] x,y,
 output wire hblank,vblank,hsync,vsync,visible,
 output wire line_end,frame_end,
 output wire [8:0] next_line_y
);
 licensed_upl_clock_ce #(.SYS_HZ(24000000),.TARGET_HZ(4997702)) pixel_clock(clk,reset,pixel_ce);
 assign hblank=x>=256;
 assign vblank=y<32||y>=224;
 assign visible=!hblank&&!vblank;
 assign hsync=x>=272&&x<304;
 assign vsync=y>=248&&y<252;
 assign line_end=pixel_ce&&x==319;
 assign frame_end=line_end&&y==261;
 assign next_line_y=y==261?9'd0:y+1;
 always @(posedge clk)begin
  if(reset)begin x<=0;y<=0;end
  else if(pixel_ce)begin
   if(x==319)begin x<=0;y<=next_line_y;end
   else x<=x+1;
  end
 end
endmodule

