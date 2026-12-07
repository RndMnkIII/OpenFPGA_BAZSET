// SPDX-License-Identifier: GPL-2.0-or-later
// Chack'n Pop 4-plane bitmap overlay address/priority logic.
// Reference: MAME 0.289 src/mame/taito/chaknpop.cpp, draw_bitmap().
// Standalone pre-integration RTL: outputs are combinational; an integrating
// renderer must arrange the four VRAM byte fetches with correct latency.
module chack_bitmap_overlay (
    input  logic [7:0] x,
    input  logic [7:0] y,
    input  logic       flip_x,
    input  logic       flip_y,
    input  logic [9:0] base_pen,
    input  logic [7:0] plane0_byte,
    input  logic [7:0] plane1_byte,
    input  logic [7:0] plane2_byte,
    input  logic [7:0] plane3_byte,
    output logic [12:0] vram_byte_addr,
    output logic [2:0]  vram_bit_index,
    output logic [9:0]  final_pen
);
    // MAME unflipped: x=248..255 maps to byte column 0;
    // y=255 maps to byte row 0. Both axes invert independently.
    assign vram_byte_addr = {flip_y ? y : ~y, flip_x ? x[7:3] : ~x[7:3]};
    assign vram_bit_index = flip_x ? x[2:0] : ~x[2:0];

    always_comb begin
        final_pen = base_pen;
        if (plane0_byte[vram_bit_index]) final_pen = final_pen | 10'h200;
        if (plane1_byte[vram_bit_index]) final_pen = final_pen | 10'h080;
        if (plane2_byte[vram_bit_index]) final_pen = final_pen | 10'h100;
        if (plane3_byte[vram_bit_index]) final_pen = final_pen | 10'h040;
    end
endmodule
