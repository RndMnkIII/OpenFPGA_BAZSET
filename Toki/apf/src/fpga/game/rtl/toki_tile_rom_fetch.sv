// Copyright (c) 2026 BAZSET. Independently authored Toki gfx ROM fetch.
// Format independently translated from MAME's documented toki_tilelayout.
// 16x16 tile, four bit planes interleaved within 16-bit ROM words.
// This module does NOT implement an actual graphics memory arbiter or renderer.
module toki_tile_rom_fetch #(
    // T014 actual MAME runtime RGB indicates original model's bitplane
    // pair order is reversed. Use 1 for candidate corrected graphics;
    // keep legacy=0 as rollback until exact emulator scene accepted.
    parameter integer SWAP_PLANE_PAIRS=0,
    // Actual MAME0.289 16x16 gfx pixels require low-to-high
    // bit order within each 4-pixel group (the legacy source reversed it).
    parameter integer REVERSE_NIBBLE_BITS=0
)(
    input wire [12:0] tile,
    input wire [3:0] x,
    input wire [3:0] y,
    input wire [15:0] rom16,
    output wire [19:0] rom_byte_addr,
    output wire [3:0] pixel
);
    // Each graphic tile is 128 bytes. 0..7 X pixels use its first 64B,
    // 8..15 use its second 64B; each scanline advances four bytes.
    assign rom_byte_addr = ({7'b0,tile} << 7)
                         + ({16'b0,y} << 2)
                         + (x[3] ? 20'd64 : 20'd0)
                         + (x[2] ? 20'd2 : 20'd0);
    wire [3:0] b = (REVERSE_NIBBLE_BITS!=0) ?
        {2'b0,x[1:0]} : (4'd3-{2'b0,x[1:0]});
    // Physical bit sources: gfx_layout planeoffset={8,12,0,4}.
    // Legacy source placed listed plane0 in output bit0. Real MAME
    // snapshot comparisons instead strongly support pair-swapped order.
    wire [3:0] legacy_pen;
    assign legacy_pen[0] = rom16[8+b];
    assign legacy_pen[1] = rom16[12+b];
    assign legacy_pen[2] = rom16[0+b];
    assign legacy_pen[3] = rom16[4+b];
    assign pixel = (SWAP_PLANE_PAIRS!=0) ?
        {legacy_pen[1:0],legacy_pen[3:2]} : legacy_pen;
endmodule
