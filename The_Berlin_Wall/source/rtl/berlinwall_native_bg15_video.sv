// SPDX-License-Identifier: GPL-3.0-only
// Provisional native raster + real BW-002 15-bit ROM background stream.
// Composes the tested MAME 256x256/256x224 coordinate CE and the real
// ROM0 bitmap pixel stage into a single synchronous signal path.
// No MiSTer SDRAM fetch scheduling, VIEW2, VU-002 sprite compositor,
// HD/CRT/V3.3 transport, OSD or validated original crystal yet.
module berlinwall_native_bg15_video #(
 parameter integer PIX_DIV=12,
 parameter integer H_TOTAL=256
)(
 input wire clk_sys,reset,
 input wire [7:0] bg_select,bg_bright,
 input wire [15:0] bg_scroll,
 output wire rom_req,
 output wire [20:0] bitmap_word_addr,
 output wire [24:0] rom0_byte_addr,
 input wire [15:0] rom_word,
 output wire native_ce_pixel,
 output wire native_line_start,
 output wire native_frame_end,
 output wire [7:0] raster_x,raster_y,
 output wire pix_valid,pix_de,
 output wire [7:0] pix_x,pix_y,
 output wire [23:0] pix_rgb
);
 wire native_de;
 berlinwall_raster_timing #(.VIDEO_PIXEL_DIV(PIX_DIV),.H_TOTAL(H_TOTAL))
   u_native_mame_raster(
      .clk_sys(clk_sys),.reset(reset),.pixel_ce(native_ce_pixel),
      .active_video(native_de),.line_end(),.line_start(native_line_start),.frame_end(native_frame_end),
      .x_total(raster_x),.y_total(raster_y),
      .x_visible(),.y_visible());
 berlinwall_bg15_pixel_stage u_original_bitmap(
      .clk_sys(clk_sys),.reset(reset),.pixel_ce(native_ce_pixel),
      .visible(native_de),.x(raster_x),.y(raster_y),
      .bg_select(bg_select),.bg_bright(bg_bright),.bg_scroll(bg_scroll),
      .rom_req(rom_req),.bitmap_word_addr(bitmap_word_addr),
      .rom0_byte_addr(rom0_byte_addr),.rom_word(rom_word),
      .pixel_valid(pix_valid),.pixel_de(pix_de),
      .pixel_x(pix_x),.pixel_y(pix_y),.pixel_rgb(pix_rgb));
endmodule
