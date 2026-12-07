// SPDX-License-Identifier: GPL-3.0-or-later
// Chack'n Pop sync-only PROVISIONAL raw raster: 6MHz pixel, 396x256.
// MAME 0.289 establishes 59.1828Hz and 256x224 visible but does NOT
// certify H total/HS/VS pulse widths on original Taito A04 hardware.
// Keep continuously running during HPS ROM downloads and CPU reset.
module chack_native_timing (
 input logic clk_sys,
 input logic reset,
 output logic ce_pixel,
 output logic [8:0] hpos,
 output logic [7:0] vpos,
 output logic de,
 output logic hs,
 output logic vs,
 output logic vblank_irq
);
 logic [2:0] pixel_div=0;
 // All counters have one synchronous reset writer; no second init driver.
 always_ff @(posedge clk_sys) begin
   if(reset) begin
      pixel_div<=0;hpos<=0;vpos<=0;
   end else begin
      pixel_div<=pixel_div+3'd1;
      if(ce_pixel) begin
        if(hpos==9'd395)begin
           hpos<=0;
           if(vpos==8'd255) vpos<=0;
           else vpos<=vpos+8'd1;
        end else hpos<=hpos+9'd1;
      end
   end
 end
 assign ce_pixel = (pixel_div==3'd7);
 assign de=(hpos<9'd256 && vpos>=8'd16 && vpos<8'd240);
 // Timing below is bounded candidate only, NOT verified arcade H/V pulses.
 assign hs=(hpos>=9'd272 && hpos<9'd304);
 assign vs=(vpos>=8'd248 && vpos<8'd252);
 assign vblank_irq=ce_pixel && hpos==9'd395 && vpos==8'd240;
endmodule
