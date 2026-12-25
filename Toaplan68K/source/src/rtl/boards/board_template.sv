//============================================================================
//  board_template.sv - Toaplan68K board template (NOT in files.qip, never compiled).
//  Copyright (C) 2026 Rodimus
//
//  Boards never instantiate a CPU, sound chip, ROM store or board RAM. Drive the pool ports. Copy this file to start a board.
//  Pools: rtl/toaplan68k_dispatcher.sv (chip_pool_pkg slots, Shared ROM blocks, Shared RAM pool rpool).
//  Boards go in rtl/boards/<board>/; replace the board's tie-off in the dispatcher.
//  Every pool bus is listed; tie off the slots a board has no use for. A board drops the slots' outputs it doesn't read.
//  CRT Flip is mandatory: crt_flip mirrors the picture 180 degrees inside the board (HDMI follows).
//============================================================================

module board_template
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    output logic        ce_pix,

    input  logic [47:0] in_ports,

    // CPU / sound chip pool
    output chip_pool_pkg::m68k_i_t   m68k_0_i,
    output logic                     m68k_0_cen_p,
    output logic                     m68k_0_cen_n,
    input  chip_pool_pkg::m68k_o_t   m68k_0_o,
    output chip_pool_pkg::z80r_i_t   z80_0_i,
    input  chip_pool_pkg::z80r_o_t   z80_0_o,
    output chip_pool_pkg::ym3526_i_t ym3526_0_i,
    input  chip_pool_pkg::ym3526_o_t ym3526_0_o,

    output chip_pool_pkg::ym2151_i_t   ym2151_0_i,        // snowbros (SemiCom)
    input  chip_pool_pkg::ym2151_o_t   ym2151_0_o,
    output chip_pool_pkg::okim6295_i_t okim6295_0_i,      // snowbros (SemiCom)
    input  chip_pool_pkg::okim6295_o_t okim6295_0_o,
    output chip_pool_pkg::mcs51_i_t    mcs51_0_i,         // snowbros (SemiCom)
    input  chip_pool_pkg::mcs51_o_t    mcs51_0_o,
    output chip_pool_pkg::toaplan_bcu_i_t   bcu_0_i,      // toaplan1, fireshrk, rallybik
    input  chip_pool_pkg::toaplan_bcu_o_t   bcu_0_o,
    output chip_pool_pkg::toaplan_fcu_i_t   fcu_0_i,      // toaplan1, fireshrk
    input  chip_pool_pkg::toaplan_fcu_o_t   fcu_0_o,
    output chip_pool_pkg::toaplan_scu_i_t   scu_0_i,      // rallybik, twincobr
    input  chip_pool_pkg::toaplan_scu_o_t   scu_0_o,
    output chip_pool_pkg::toaplan_dsp_i_t   dsp_0_i,      // demonwld, twincobr
    input  chip_pool_pkg::toaplan_dsp_o_t   dsp_0_o,
    output chip_pool_pkg::toaplan_vctrl_i_t vctrl_0_i,
    input  chip_pool_pkg::toaplan_vctrl_o_t vctrl_0_o,

    // ROM store: sound CPU program (rom_snd), one clock to data
    output logic [14:0] snd_a,
    input  logic  [7:0] snd_d,

    // DDR3 index-0 image through the dispatcher's rom_rows: client 0 = 68000 program, 1 = tiles, 2 = sprites.
    // Pulse row_req[i], hold row_addr[i] until row_gnt[i]; the row is row_q with row_rdy[i].
    output logic [2:0]        row_req,
    output logic [2:0][24:0]  row_addr,
    input  logic [2:0]        row_gnt,
    input  logic [2:0]        row_rdy,
    input  logic [63:0]       row_q,

    // DDR3 byte port (OKI samples)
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

    output ram_pool_pkg::pram_i_t [16:0] pr_i,           // dispatcher RAM_BLOCKS
    input  ram_pool_pkg::pram_o_t [16:0] pr_o
);

assign ce_pix       = 1'b0;
assign m68k_0_i     = '0;                // 68000: RESET + HALT low
assign m68k_0_cen_p = 1'b0;
assign m68k_0_cen_n = 1'b0;
assign z80_0_i      = '0;
always_comb begin
    bcu_0_i = '0;   bcu_0_i.rst = 1'b1;
    fcu_0_i = '0;   fcu_0_i.rst = 1'b1;
    scu_0_i = '0;   scu_0_i.rst = 1'b1;
    dsp_0_i = '0;   dsp_0_i.rst = 1'b1;
    vctrl_0_i = '0; vctrl_0_i.rst = 1'b1;
    ym2151_0_i = '0;   ym2151_0_i.rst = 1'b1;   ym2151_0_i.cs_n = 1'b1;   ym2151_0_i.we_n = 1'b1;
    ym2151_0_i.rd_n = 1'b1;   ym2151_0_i.ic_n = 1'b1;
    okim6295_0_i = '0; okim6295_0_i.reset = 1'b1; okim6295_0_i.pin7 = 1'b1;
    mcs51_0_i = '0;    mcs51_0_i.rst = 1'b1;    mcs51_0_i.por = 1'b1;
end
always_comb begin
    ym3526_0_i      = '0;
    ym3526_0_i.rst  = 1'b1;
    ym3526_0_i.cs_n = 1'b1;
    ym3526_0_i.we_n = 1'b1;
    ym3526_0_i.rd_n = 1'b1;
    ym3526_0_i.ic_n = 1'b1;
end
assign snd_a        = '0;
assign video_r      = 8'd0;
assign video_g      = 8'd0;
assign video_b      = 8'd0;
assign video_hs     = 1'b0;
assign video_vs     = 1'b0;
assign video_hblank = 1'b1;
assign video_vblank = 1'b1;
assign audio        = 16'sd0;
assign hs_data_out  = 8'd0;
assign row_req      = '0;
assign row_addr     = '0;
assign ddr_byte_en  = 1'b0;
assign ddr_byte_addr = 25'd0;
assign pr_i         = '0;

endmodule
