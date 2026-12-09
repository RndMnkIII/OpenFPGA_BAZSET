// SPDX-License-Identifier: GPL-3.0-only
// BAZSET Kaneko16 Unified — BW002 shared 15-bit high-colour bitmap primitive.
// Source: MAME kaneko16_v.cpp (kaneko16_berlwall_state::video_start / render_15bpp_bitmap).
// Shared by The Berlin Wall (ROT0) and Pack'n Bang Bang (ROT90).
// IMPORTANT: Bitmap address and original GRB555 decryption only. Brightness
// application, palette mixing, VIEW2 priority, SDRAM arbitration, sprite
// buffering and V3 output timing belong to the eventual board integration.
// Standalone synthesizable/verified RTL; NOT connected to a compiled unified RBF.
module kaneko_bw002_bg15(
    input  wire [7:0]  bg_select,
    input  wire [7:0]  bg_bright,
    input  wire [15:0] bg_scroll,
    input  wire [7:0]  x,
    input  wire [7:0]  y,
    // ROM word is RAM[addr*2] << 8 | RAM[addr*2 + 1] (MAME byte order).
    input  wire [15:0] rom_word,
    // Exactly 32 images * 256 * 256 words -> 21-bit native ROM word index.
    output wire [20:0] rom_word_addr,
    output wire [14:0] grb555,
    output wire [7:0]  brightness
);
    wire flip = bg_select[5];
    wire [7:0] scroll_x = bg_scroll[7:0];
    wire [7:0] scroll_y = bg_scroll[15:8];

    // MAME scrollx = raw_scroll_x - (flip ? 127 : 128)
    // MAME scrolly = raw_scroll_y - (flip ? 247 : 8)
    wire [7:0] xr = x - scroll_x + (flip ? 8'd127 : 8'd128);
    wire [7:0] yr = y - scroll_y + (flip ? 8'd247 : 8'd8);
    wire [7:0] px = flip ? ~xr : xr;
    wire [7:0] py = flip ? ~yr : yr;
    assign rom_word_addr = {bg_select[4:0], py, px};
    assign brightness = bg_bright;

    wire [4:0] r = rom_word[10:6] ^ 5'h09;
    wire [4:0] gin = rom_word[15:11];
    wire [4:0] gflip = gin[3] ? gin : (gin ^ 5'h10);
    wire [4:0] gbase = gflip - 5'd1;

    wire [4:0] bx = rom_word[5:1] ^ 5'h03;
    wire [4:0] bflip = bx[3] ? bx : (bx ^ 5'h10);
    wire [4:0] b = bflip + 5'd2;
    // Exact MAME roller-coaster workaround when both R/B high bits set.
    wire [4:0] g = (r[4] && b[4]) ? (gbase - 5'd1) : gbase;
    assign grb555 = {g,r,b};
endmodule
