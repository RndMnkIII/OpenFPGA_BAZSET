// SPDX-License-Identifier: GPL-3.0-only
// BW-002 standalone BG15 pixel fetch/decrypt/brightness stage.
// Original MAME 0.289 Kaneko sprite-family render_15bpp_bitmap mapping.
// Pixel request at clk edge when pixel_ce && visible.
// The ROM backend MUST return the indexed 16-bit bitmap word at the next
// clk edge, one clk_sys cycle after accepting rom_req. This is a BRINGUP
// interface for a future SDRAM prefetcher/cache, NOT a 1:1 SDRAM design.
// Output pixel_valid / x / y / DE / rgb are one clk after the request.
// A fixed V3.3 video carrier must align its DE and HS/VS to these outputs.
module berlinwall_bg15_pixel_stage (
 input wire clk_sys,
 input wire reset,
 input wire pixel_ce,
 input wire visible,
 input wire [7:0] x,
 input wire [7:0] y,
 input wire [7:0] bg_select,
 input wire [7:0] bg_bright,
 input wire [15:0] bg_scroll,
 output wire rom_req,
 output wire [20:0] bitmap_word_addr,
 output wire [24:0] rom0_byte_addr,
 input wire [15:0] rom_word,
 output reg pixel_valid,
 output reg pixel_de,
 output reg [7:0] pixel_x,
 output reg [7:0] pixel_y,
 output reg [23:0] pixel_rgb
);
  wire [14:0] decoded_grb555;
  wire [7:0] effective_brightness;
  reg [7:0] in_flight_brightness=0;
  reg in_flight_valid=0, in_flight_visible=0;
  reg [7:0] in_flight_x=0, in_flight_y=0;
  assign rom_req=pixel_ce && visible && !reset;
  // 0x1e0000 is the exact bitmap start in original MRA ROM0 stream.
  // Each 15bpp encrypted input word is 2 original ROM bytes.
  assign rom0_byte_addr=25'h01e0000+{3'b000,bitmap_word_addr,1'b0};
  kaneko_bw002_bg15 u_original_mame_decode (
    .bg_select(bg_select),.bg_bright(in_flight_brightness),
    .bg_scroll(bg_scroll),.x(x),.y(y),.rom_word(rom_word),
    .rom_word_addr(bitmap_word_addr),.grb555(decoded_grb555),
    .brightness(effective_brightness)
  );
  wire [23:0] decoded_rgb;
  kaneko_bw002_bg15_contrast_candidate u_exact_integer_contrast (
    .grb555(decoded_grb555),.bg_bright(effective_brightness),
    .rgb888(decoded_rgb)
  );
  always @(posedge clk_sys) begin
    if(reset) begin
      in_flight_valid<=0; in_flight_visible<=0;
      in_flight_brightness<=0;
      in_flight_x<=0;in_flight_y<=0;
      pixel_valid<=0;pixel_de<=0;pixel_x<=0;pixel_y<=0;
      pixel_rgb<=24'h000000;
    end else begin
      // Assumes fixed single-clock memory delivery; future SDRAM must
      // prefetch so the ROM word is valid at the following sys tick.
      in_flight_valid<=pixel_ce;
      in_flight_visible<=visible;
      if(pixel_ce)begin
        in_flight_brightness<=bg_bright;
        in_flight_x<=x;
        in_flight_y<=y;
      end
      pixel_valid<=in_flight_valid;
      if(in_flight_valid)begin
        pixel_de<=in_flight_visible;
        pixel_x<=in_flight_x;
        pixel_y<=in_flight_y;
        pixel_rgb<=in_flight_visible ? decoded_rgb:24'h000000;
      end
    end
  end
endmodule
