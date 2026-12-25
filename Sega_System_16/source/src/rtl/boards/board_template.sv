//============================================================================
//  board_template.sv - SegaSystem16 board template (NOT in files.qip, never compiled).
//  Copyright (C) 2026 Rodimus
//
//  Boards never instantiate a CPU, sound chip, ROM store or board RAM. Drive the pool ports. Copy this file to start a board.
//  Pools: rtl/segasystem16_dispatcher.sv (chip_pool_pkg slots, Shared ROM blocks, Shared RAM pool rpool).
//  Boards go in rtl/boards/<board>/ (s16a = rtl/boards/s16a/); replace the board's tie-off in the dispatcher.
//  Ports below = every pool slot of the dispatcher: m68k_0 (+ its decrypt stage sega68k_decrypt_0 and clock enables),
//  z80_0, sega_decrypt_0, ym2151_0, mcs48_0, t8243_0 (PROG comes from mcs48_0 in the dispatcher), i8255_0, mcs51_0 (its
//  program comes from ROM block rom2 in the dispatcher), ROM blocks rom0 (soundcpu) / rom1 (upd7751), the ROM cache
//  (rc_*: 68000 program bytes from DDR3, banks 0 / 1 = maincpu_hi / maincpu_lo), the DDR3 region ports til / spr (row
//  reads, drom_q) and smp (bytes), RAM pool blocks 0-27 (pr_i / pr_o; blocks 0 / 1 port B belong to the dispatcher's
//  NVRAM path). in_ports = 8 port bytes (gen_mra.py PORTS order).
//  game_cfg = the game-ID core bytes (84-90, tools/gen_mra.py): [7:0] main CPU decrypt (dec_mode), [15:8] sound flags,
//  [23:16] sound Z80 decrypt chip, [31:24] MCU, [39:32] I/O variant, [47:40] sprite banks, [55:48] tile code mask
//  bits 12-8.
//  CRT Flip is mandatory: crt_flip mirrors the picture 180 degrees inside the board (HDMI follows).
//============================================================================

module board_template
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    input  logic [55:0] game_cfg,
    output logic        ce_pix,

    input  logic [63:0] in_ports,
    input  logic [63:0] analog,             // {ACCEL, STEER, Z2, Z1, P2 Y, P2 X, P1 Y, P1 X} (top level, controllers.sv)
    input  logic [28:0] mahjong,            // mahjong panel keys, 1 = held (top level, controllers.sv ctl_mahjong)

    output chip_pool_pkg::m68k_i_t         m68k_0_i,
    input  chip_pool_pkg::m68k_o_t         m68k_0_o,
    output logic                           m68k_0_cen_p,
    output logic                           m68k_0_cen_n,
    output logic [22:0]                    m68k_0_dec_a,
    output logic                           m68k_0_dec_op,
    output logic [15:0]                    m68k_0_dec_din,
    output logic  [1:0]                    m68k_0_dec_mode,
    input  logic [15:0]                    m68k_0_dec_dout,
    input  logic                           m68k_0_dec_ready,

    output chip_pool_pkg::z80r_i_t         z80_0_i,
    input  chip_pool_pkg::z80r_o_t         z80_0_o,
    output chip_pool_pkg::sega_decrypt_i_t sega_decrypt_0_i,
    input  chip_pool_pkg::sega_decrypt_o_t sega_decrypt_0_o,
    output chip_pool_pkg::ym2151_i_t         ym2151_0_i,
    input  chip_pool_pkg::ym2151_o_t         ym2151_0_o,
    output chip_pool_pkg::mcs48_i_t        mcs48_0_i,
    input  chip_pool_pkg::mcs48_o_t        mcs48_0_o,
    output chip_pool_pkg::t8243_i_t        t8243_0_i,
    input  chip_pool_pkg::t8243_o_t        t8243_0_o,
    output chip_pool_pkg::i8255_i_t        i8255_0_i,
    input  chip_pool_pkg::i8255_o_t        i8255_0_o,
    output chip_pool_pkg::mcs51_i_t        mcs51_0_i,       // rom_d: driven by the dispatcher (rom2)
    input  chip_pool_pkg::mcs51_o_t        mcs51_0_o,

    output logic [14:0] rom0_a,
    input  logic  [7:0] rom0_d,
    output logic  [9:0] rom1_a,
    input  logic  [7:0] rom1_d,

    output logic        rc_req,
    output logic  [2:0] rc_bank,
    output logic [17:0] rc_a,
    input  logic  [7:0] rc_d,
    input  logic        rc_ack,
    output logic        til_req,
    output logic [17:0] til_a,
    input  logic        til_take,
    input  logic        til_rdy,
    output logic        spr_req,
    output logic [18:0] spr_a,
    input  logic        spr_take,
    input  logic        spr_rdy,
    input  logic [63:0] drom_q,
    output logic        smp_en,
    output logic [16:0] smp_a,
    input  logic  [7:0] smp_q,
    input  logic        smp_rdy,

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

    output ram_pool_pkg::pram_i_t [27:0] pr_i,
    input  ram_pool_pkg::pram_o_t [27:0] pr_o
);

endmodule
