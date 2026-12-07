// SPDX-License-Identifier: GPL-3.0-or-later
// Chack'n Pop source-level pixel COMPOSITING STAGE.
// Per MAME 0.289: character (opaque pen) -> nontransparent sprite -> OR 4-plane bitmap.
// This combinational block takes already scheduled tile/sprite/bitmap pixels.
// Production scan/ROM fetch and video V3.3 pipeline remain open.
module chack_video_pen_compositor (
    input  logic [1:0] tile_pen,
    input  logic [2:0] tile_color,
    input  logic [1:0] sprite_pen,
    input  logic [2:0] sprite_color,
    input  logic       sprite_valid,
    input  logic [3:0] bitmap_bits,
    output logic [9:0] palette_index
);
    logic [9:0] base_pen;
    always_comb begin
        base_pen = 10'd32 + {5'b0,tile_color,2'b0} + {8'd0,tile_pen};
        if(sprite_valid && (sprite_pen!=2'b00))
            base_pen = {5'd0,sprite_color,sprite_pen};
        palette_index = base_pen |
            (bitmap_bits[0] ? 10'h200 : 10'd0) |
            (bitmap_bits[1] ? 10'h080 : 10'd0) |
            (bitmap_bits[2] ? 10'h100 : 10'd0) |
            (bitmap_bits[3] ? 10'h040 : 10'd0);
    end
endmodule
