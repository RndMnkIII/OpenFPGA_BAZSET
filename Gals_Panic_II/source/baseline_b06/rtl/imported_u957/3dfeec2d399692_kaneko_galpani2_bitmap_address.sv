// SPDX-License-Identifier: GPL-3.0-only
// BAZSET Kaneko16 Unified — Gals Panic II MAME video address oracle.
// Matches src/mame/kaneko/galpani2_v.cpp copybg8/copybg15 only.
// Does not invent the still-unemulated MCU, protection, or sprite pipeline.
// Native game image 320x240 60Hz ROT90, V3 output processing remains separate.
module kaneko_galpani2_bitmap_address(
    input  wire [8:0] x,
    input  wire [7:0] y,
    input  wire [15:0] bg8_scrollx0,
    input  wire [15:0] bg8_scrolly0,
    input  wire [15:0] bg8_scrollx1,
    input  wire [15:0] bg8_scrolly1,
    output wire [19:0] bg15_word_addr,
    output wire [16:0] bg8_0_word_addr,
    output wire [16:0] bg8_1_word_addr
);
    // m_bg15 is 0x200000 bytes, word-addressed; source starts +0x40000/2.
    // MAME: ram[(xx * 0x800) + yy] — column-major 2Kiword stride.
    assign bg15_word_addr = 20'h20000 + ({11'd0,x} << 11) + {12'd0,y};
    // MAME: scrollx + 0x200 - 0x1be = scrollx + 0x42,
    //       scrolly + 0x200 - 0x0f5 = scrolly + 0x10b.
    wire [8:0] x0 = x + bg8_scrollx0[8:0] + 9'h042;
    wire [7:0] y0 = y + bg8_scrolly0[7:0] + 8'h0b;
    wire [8:0] x1 = x + bg8_scrollx1[8:0] + 9'h042;
    wire [7:0] y1 = y + bg8_scrolly1[7:0] + 8'h0b;
    // 0x10b wraps to 0x0b in the final 8-bit address.
    assign bg8_0_word_addr={y0,x0};
    assign bg8_1_word_addr={y1,x1};
endmodule

module kaneko_galpani2_layer_selector(
    input wire [15:0] bg15_word,
    input wire [15:0] bg8_0_word,
    input wire [15:0] bg8_1_word,
    output reg [14:0] bg15_palette_index,
    output reg [7:0]  bg8_palette_index,
    output reg        use_bg8
);
    // MAME: bg15 paints opaque, bg8_0 overpaints when pen!=0,
    // followed by bg8_1 when pen!=0; sprites are a separate final layer.
    always @* begin
        bg15_palette_index=bg15_word[14:0];
        bg8_palette_index=8'd0;
        use_bg8=1'b0;
        if(bg8_0_word!=16'd0) begin
           use_bg8=1'b1;
           bg8_palette_index=bg8_0_word[7:0];
        end
        if(bg8_1_word!=16'd0) begin
           use_bg8=1'b1;
           bg8_palette_index=bg8_1_word[7:0];
        end
    end
endmodule
