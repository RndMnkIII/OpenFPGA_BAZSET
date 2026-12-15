// U121 isolated BW002 RGB-stage candidate for Berlin Wall/Pack'n Bang Bang.
// Compose original address/decryption primitive and exact MAME contrast,
// without touching U104 fitted source, top-level mux or existing release.
`timescale 1ns/1ps
`default_nettype none
module kaneko_bw002_bg15_rgb_pipeline_candidate(
 input wire [7:0] bg_select,bg_bright,
 input wire [15:0] bg_scroll,
 input wire [7:0] x,y,
 input wire [15:0] rom_word,
 output wire [20:0] rom_word_addr,
 output wire [14:0] grb555,
 output wire [23:0] rgb888
);
 wire[7:0] applied_bright;
 kaneko_bw002_bg15 u_decrypt_and_address(
  .bg_select(bg_select),.bg_bright(bg_bright),
  .bg_scroll(bg_scroll),.x(x),.y(y),.rom_word(rom_word),
  .rom_word_addr(rom_word_addr),.grb555(grb555),.brightness(applied_bright));
 kaneko_bw002_bg15_contrast_candidate u_bw002_contrast(
  .grb555(grb555),.bg_bright(applied_bright),.rgb888(rgb888));
endmodule
`default_nettype wire
