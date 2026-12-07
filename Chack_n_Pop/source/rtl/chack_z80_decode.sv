// SPDX-License-Identifier: GPL-2.0-or-later
// Source: MAME 0.289 src/mame/taito/chaknpop.cpp::prg_map.
// Standalone address decoder for a future Z80 bus. No full CPU attached yet.
module chack_z80_decode (
    input  logic [15:0] cpu_addr,
    input  logic [7:0]  gfxmode,
    output logic        sel_rom,
    output logic [16:0] rom_packed_addr,
    output logic        sel_workram,
    output logic        sel_mcu_data,
    output logic        sel_mcu_status,
    output logic        sel_ay1,
    output logic        sel_ay2,
    output logic        sel_dswc,
    output logic        sel_p1,
    output logic        sel_system,
    output logic        sel_p2,
    output logic        sel_gfxmode,
    output logic        sel_coinlock,
    output logic        sel_txram,
    output logic        sel_attrram,
    output logic        sel_sprram,
    output logic        sel_bitmap,
    output logic [14:0] bitmap_addr
);
    // MRA ROM0 is packed: program A000-BFFF at physical packed 08000.
    assign sel_rom = cpu_addr <= 16'h7fff ||
                     (cpu_addr >= 16'ha000 && cpu_addr <= 16'hbfff);
    assign rom_packed_addr = (cpu_addr <= 16'h7fff)
                       ? {1'b0,cpu_addr} : {1'b0,(cpu_addr - 16'h2000)};
    assign sel_workram    = cpu_addr >= 16'h8000 && cpu_addr <= 16'h87ff;
    assign sel_mcu_data   = cpu_addr == 16'h8800;
    assign sel_mcu_status = cpu_addr == 16'h8801;
    assign sel_ay1        = cpu_addr >= 16'h8804 && cpu_addr <= 16'h8805;
    assign sel_ay2        = cpu_addr >= 16'h8806 && cpu_addr <= 16'h8807;
    assign sel_dswc       = cpu_addr == 16'h8808;
    assign sel_p1         = cpu_addr == 16'h8809;
    assign sel_system     = cpu_addr == 16'h880a;
    assign sel_p2         = cpu_addr == 16'h880b;
    assign sel_gfxmode    = cpu_addr == 16'h880c;
    assign sel_coinlock   = cpu_addr == 16'h880d;
    assign sel_txram      = cpu_addr >= 16'h9000 && cpu_addr <= 16'h93ff;
    assign sel_attrram    = cpu_addr >= 16'h9800 && cpu_addr <= 16'h983f;
    assign sel_sprram     = cpu_addr >= 16'h9840 && cpu_addr <= 16'h98ff;
    assign sel_bitmap     = cpu_addr >= 16'hc000;
    // bit 2 of MAME gfxmode selects a 16 KiB bank of 32 KiB VRAM.
    assign bitmap_addr    = {gfxmode[2],cpu_addr[13:0]};
endmodule
