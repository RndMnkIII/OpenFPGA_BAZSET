// SPDX-License-Identifier: GPL-3.0-only
// BW-039: Berlin Wall MAME 0.289 scanline interrupts must follow ACTUAL
// 320x256 live video raster. Source: kaneko16.cpp's
// TIMER(... "scantimer").configure_scanline(... "screen", 0, 1):
// y=64 IRQ4, y=144 IRQ3, y=224 IRQ5. In MAME this is the SAME screen
// as BG15/VIEW2/VU002, not an independent 60Hz oscillator.
// OLD broken design used nominal VIDEO_HZ*256 fractional line ticks
// while real transport runs 49.21875MHz / 10 / 320 / 256 = 60.08148Hz.
// It measurably fired IRQ4 27 VIDEO PIXELS late at y64 after startup.
// This module now uses real native_line_start and native raster_y from
// berlinwall_raster_timing; CPU/ROM/audio clocks and raster stay intact.
module berlinwall_scanline_irq #(
 parameter integer CLK_SYS_HZ=47185920,
 parameter integer VIDEO_HZ=60,
 parameter integer V_TOTAL=256
)(
 input wire clk_sys,reset,
 input wire as_n,
 input wire [2:0] function_code,
 input wire [2:0] iack_level,
 input wire raster_line_tick,
 input wire [7:0] raster_line_y,
 output wire [2:0] ipl_n,
 output wire vpa_n,
 output wire irq_ack,
 output reg [8:0] scanline,
 output reg [31:0] frame_count,
 output reg line_tick
);
 reg [2:0] pending=3'b000; // [0] level3, [1] level4, [2] level5
 reg iack_held=0;
 reg seen_raster_frame_start=0;
 wire [2:0] irq_level=pending[2]?3'd5:(pending[1]?3'd4:(pending[0]?3'd3:3'd0));
 wire iack_active=!as_n && function_code==3'b111;
 assign vpa_n=!iack_active;
 assign irq_ack=iack_active && !iack_held && ((iack_level==3 && pending[0]) || (iack_level==4 && pending[1]) || (iack_level==5 && pending[2]));
 assign ipl_n=~irq_level;
 always @(posedge clk_sys) begin
   line_tick<=1'b0;
   if(reset)begin
      scanline<=0;
      frame_count<=0;
      seen_raster_frame_start<=0;
      pending<=0;
      iack_held<=0;
   end else begin
      if(!iack_active)iack_held<=0;
      else iack_held<=1;
      if(raster_line_tick)begin
         scanline<={1'b0,raster_line_y};
         line_tick<=1'b1;
         // Reset of the CPU may occur mid-raster after HPS download.
         // Don't falsely count the first frame-zero as a completed frame.
         if(raster_line_y==8'd0)begin
            if(seen_raster_frame_start)frame_count<=frame_count+32'd1;
            seen_raster_frame_start<=1'b1;
         end
      end
      if(irq_ack)begin
        if(iack_level==5)pending[2]<=0;
        else if(iack_level==4)pending[1]<=0;
        else if(iack_level==3)pending[0]<=0;
      end
      // A fresh raster assertion after the sampled acknowledge is not lost.
      if(raster_line_tick && raster_line_y==8'd64) pending[1]<=1'b1;
      if(raster_line_tick && raster_line_y==8'd144)pending[0]<=1'b1;
      if(raster_line_tick && raster_line_y==8'd224)pending[2]<=1'b1;
   end
 end
endmodule
