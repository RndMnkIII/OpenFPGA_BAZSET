// SPDX-License-Identifier: GPL-3.0-only
// Shared BW002 sprite-word addressing exactly as MAME kaneko16.cpp.
// Both The Berlin Wall and Pack'n Bang Bang use scrambled VU-002 sprite RAM
// and register offsets. This does not replace the sprite renderer.
module kaneko_bw002_sprite_address(
    input wire [15:0] ram_word_offset,
    input wire [7:0]  reg_word_offset,
    output wire [15:0] physical_ram_word,
    output wire [7:0]  physical_reg_word,
    output wire        reg_enable
);
    // MAME bitswap<16>(offset,15,14,13,12,2,11,10,9,8,7,6,5,4,3,1,0)
    // followed by XOR 0x0800.
    assign physical_ram_word =
       {ram_word_offset[15:12], ram_word_offset[2],
        ram_word_offset[11:3], ram_word_offset[1:0]} ^ 16'h0800;

    // MAME: if (offset & 4) return zero/ignore write.
    // Otherwise bitswap<8>(offset,7,6,5,2,4,3,1,0).
    assign physical_reg_word =
       {reg_word_offset[7:5],reg_word_offset[2],reg_word_offset[4:3],
        reg_word_offset[1:0]};
    assign reg_enable = ~reg_word_offset[2];
endmodule
