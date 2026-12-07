// Copyright (c) 2026 BAZSET. Independently authored Toki 8x8 text fetch.
// MAME original 8x8 char layout: two 64K halves, each 2 bitplanes,
// 16 bytes per tile in each half. Big/flexible video arbiter NOT included.
module toki_text_rom_fetch #(
    parameter integer SWAP_PLANE_PAIRS=0,
    parameter integer REVERSE_NIBBLE_BITS=0
)(
    input  wire [11:0] tile,
    input  wire [2:0] x,
    input  wire [2:0] y,
    input  wire [7:0] lower_half_byte, // 1.c5: planes 2 & 3
    input  wire [7:0] upper_half_byte, // 2.c3: planes 0 & 1
    output wire [15:0] rom_byte_addr_in_half,
    output wire [3:0] pixel
);
    assign rom_byte_addr_in_half = ({4'b0,tile} << 4)
                                + ({13'b0,y} << 1)
                                + {15'b0,x[2]};
    wire [2:0] b = (REVERSE_NIBBLE_BITS!=0) ?
        {1'b0,x[1:0]} : (3'd3-{1'b0,x[1:0]});
    wire [3:0] legacy_pen;
    assign legacy_pen[0] = upper_half_byte[b];
    assign legacy_pen[1] = upper_half_byte[4+b];
    assign legacy_pen[2] = lower_half_byte[b];
    assign legacy_pen[3] = lower_half_byte[4+b];
    assign pixel = (SWAP_PLANE_PAIRS!=0) ?
        {legacy_pen[1:0],legacy_pen[3:2]} : legacy_pen;
endmodule
