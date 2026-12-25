//============================================================================
//  board_template.sv - Technos6809 board template (NOT in files.qip, never compiled).
//  Copyright (C) 2026 Rodimus
//
//  Boards never instantiate a CPU, sound chip, ROM store or board RAM. Drive the pool ports. Copy this file to start a board.
//  Pools: rtl/technos6809_dispatcher.sv (chip_pool_pkg slots, Shared ROM blocks, Shared RAM pool rpool).
//  Boards go in rtl/boards/<board>/; replace the board's tie-off in the dispatcher.
//  Delete the slots, readers and rows this board does not use (the dispatcher ties them off). opt = game_flags2.
//  Reads: rom_d[n] = store byte at rom_a[n], at most 6 clk later; subrom_d valid while subrom_ok (d2, cg);
//  rr_* = four 8-byte row clients of the DDR3 index-0 image (rom_rows protocol); ddr_byte_* = samples.
//  CRT Flip is mandatory: crt_flip mirrors the picture 180 degrees inside the board (HDMI follows).
//============================================================================

module board_template
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    input  logic        ce_3m58,
    input  logic        ce_oki,
    input  logic        ce_9m26,
    input  logic  [7:0] opt,
    output logic        ce_pix,

    input  logic [47:0] in_ports,

    output chip_pool_pkg::m6809_i_t m6809_0_i,
    input  chip_pool_pkg::m6809_o_t m6809_0_o,
    output chip_pool_pkg::m6809_i_t m6809_1_i,
    input  chip_pool_pkg::m6809_o_t m6809_1_o,
    output chip_pool_pkg::m6809_i_t m6809_2_i,
    input  chip_pool_pkg::m6809_o_t m6809_2_o,
    output chip_pool_pkg::m680x_i_t m680x_0_i,
    input  chip_pool_pkg::m680x_o_t m680x_0_o,
    output chip_pool_pkg::m680x_i_t m680x_1_i,
    input  chip_pool_pkg::m680x_o_t m680x_1_o,
    output chip_pool_pkg::z80r_i_t z80r_0_i,
    input  chip_pool_pkg::z80r_o_t z80r_0_o,
    output chip_pool_pkg::z80_i_t z80_0_i,
    input  chip_pool_pkg::z80_o_t z80_0_o,
    output chip_pool_pkg::mc68705p3_i_t mc68705p3_0_i,
    input  chip_pool_pkg::mc68705p3_o_t mc68705p3_0_o,
    output chip_pool_pkg::mcs48_i_t mcs48_0_i,
    input  chip_pool_pkg::mcs48_o_t mcs48_0_o,
    output chip_pool_pkg::ym2151_i_t ym2151_0_i,
    input  chip_pool_pkg::ym2151_o_t ym2151_0_o,
    output chip_pool_pkg::ym2203sv_i_t ym2203sv_0_i,
    input  chip_pool_pkg::ym2203sv_o_t ym2203sv_0_o,
    output chip_pool_pkg::ym2203sv_i_t ym2203sv_1_i,
    input  chip_pool_pkg::ym2203sv_o_t ym2203sv_1_o,
    output chip_pool_pkg::ym3526_i_t ym3526_0_i,
    input  chip_pool_pkg::ym3526_o_t ym3526_0_o,
    output chip_pool_pkg::okim6295_i_t okim6295_0_i,
    input  chip_pool_pkg::okim6295_o_t okim6295_0_o,
    output chip_pool_pkg::msm5205_i_t msm5205_0_i,
    input  chip_pool_pkg::msm5205_o_t msm5205_0_o,
    output chip_pool_pkg::msm5205_i_t msm5205_1_i,
    input  chip_pool_pkg::msm5205_o_t msm5205_1_o,

    output logic  [3:0][17:0] rom_a,
    input  logic  [3:0] [7:0] rom_d,
    output logic [16:0] subrom_a,
    output logic        subrom_rd,
    input  logic  [7:0] subrom_d,
    input  logic        subrom_ok,

    output logic  [3:0]       rr_req,
    output logic  [3:0][24:0] rr_addr,
    input  logic  [3:0]       rr_gnt,
    input  logic  [3:0]       rr_rdy,
    input  logic [63:0]       rr_q,
    output logic        ddr_byte_en,
    output logic [24:0] ddr_byte_addr,
    input  logic  [7:0] ddr_byte_q,
    input  logic        ddr_byte_rdy,

    input  logic        crt_flip,
    input  logic  [3:0] h_adj,
    input  logic  [3:0] v_adj,

    output logic  [7:0] video_r,
    output logic  [7:0] video_g,
    output logic  [7:0] video_b,
    output logic        video_hs,
    output logic        video_vs,
    output logic        video_hblank,
    output logic        video_vblank,

    output logic signed [15:0] audio,

    input  logic [15:0] hs_address,
    input  logic  [7:0] hs_data_in,
    output logic  [7:0] hs_data_out,
    input  logic        hs_write,

    output ram_pool_pkg::pram_i_t [9:0] pr_i,
    input  ram_pool_pkg::pram_o_t [9:0] pr_o
);

endmodule
