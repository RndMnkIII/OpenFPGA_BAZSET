//============================================================================
//  toaplan1_board - Toaplan boards with the BCU tile chip: truxton (0), hellfire (1), zerowing (2), demonwld (3),
//  outzone (4), outzonecv (5), vimana (6), fireshrk (7), rallybik (8). Copyright (C) 2026 Rodimus
//
//  Based on MAME toaplan/toaplan1.cpp (Darren Olafson, Quench, Stephane Humbert, BSD-3-Clause)
//  Based on MAME toaplan/fireshrk.cpp (Darren Olafson, Quench, Stephane Humbert, BSD-3-Clause)
//  Based on MAME toaplan/rallybik.cpp (Darren Olafson, Quench, Stephane Humbert, BSD-3-Clause)
//
//  vimana, fireshrk: the HD647180X is the pooled Z80 at 70 / 12 MHz (Z180 at 5 MHz, fewer clocks per instruction) with the
//  chip's ROM, 512 bytes of RAM and port pins here. Its timers, DMA and serial ports are not there: the programs use none.
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
//  documentation files (the "Software"), to deal in the Software without restriction, including without limitation the
//  rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit
//  persons to whom the Software is furnished to do so, subject to the following conditions:
//  The above copyright notice and this permission notice shall be included in all copies or substantial portions of the
//  Software. THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED.
//============================================================================
module toaplan1_board
(
    input  logic        clk,                        // 70 MHz
    input  logic        reset,
    input  logic        pause,
    input  logic  [7:0] variant,
    output logic        ce_pix,
    input  logic [47:0] in_ports,                   // P1, P2, SYSTEM, DSWA, DSWB, TJUMP (active high)

    output chip_pool_pkg::m68k_i_t   m68k_0_i,
    output logic                     m68k_0_cen_p,
    output logic                     m68k_0_cen_n,
    input  chip_pool_pkg::m68k_o_t   m68k_0_o,
    output chip_pool_pkg::z80r_i_t   z80_0_i,
    input  chip_pool_pkg::z80r_o_t   z80_0_o,
    output chip_pool_pkg::ym3526_i_t ym3526_0_i,
    input  chip_pool_pkg::ym3526_o_t ym3526_0_o,
    output chip_pool_pkg::toaplan_bcu_i_t   bcu_0_i,
    input  chip_pool_pkg::toaplan_bcu_o_t   bcu_0_o,
    output chip_pool_pkg::toaplan_fcu_i_t   fcu_0_i,
    input  chip_pool_pkg::toaplan_fcu_o_t   fcu_0_o,
    output chip_pool_pkg::toaplan_scu_i_t   scu_0_i,
    input  chip_pool_pkg::toaplan_scu_o_t   scu_0_o,
    output chip_pool_pkg::toaplan_dsp_i_t   dsp_0_i,
    input  chip_pool_pkg::toaplan_dsp_o_t   dsp_0_o,
    output chip_pool_pkg::toaplan_vctrl_i_t vctrl_0_i,
    input  chip_pool_pkg::toaplan_vctrl_o_t vctrl_0_o,

    output logic [14:0] snd_a,
    input  logic  [7:0] snd_d,

    output logic [2:0]        row_req,              // 0 = 68000 program, 1 = tiles, 2 = sprites
    output logic [2:0][24:0]  row_addr,
    input  logic [2:0]        row_gnt,
    input  logic [2:0]        row_rdy,
    input  logic [63:0]       row_q,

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

    output ram_pool_pkg::pram_i_t [16:0] pr_i,
    input  ram_pool_pkg::pram_o_t [16:0] pr_o
);

localparam logic [24:0] B_MAIN = 25'h010000, B_TILE = 25'h100000, B_SPR = 25'h200000;   // tools/gen_mra.py REGIONS

wire v_tr = variant == 8'd0;
wire v_hf = variant == 8'd1;
wire v_zw = variant == 8'd2;
wire v_dw = variant == 8'd3;
wire v_oz = variant == 8'd4;
wire v_oc = variant == 8'd5;
wire v_vi = variant == 8'd6;
wire v_fs = variant == 8'd7;
wire v_rb = variant == 8'd8;
wire v_hd = v_vi || v_fs;                           // HD647180X sound CPU

//--------------------------------------------------------------------------- clocks
wire        run = !pause;
logic [2:0] c7;
logic [4:0] c20;
always_ff @(posedge clk) begin
    c7  <= (reset || c7 == 3'd6) ? 3'd0 : c7 + 3'd1;
    c20 <= (reset || c20 == 5'd19) ? 5'd0 : c20 + 5'd1;
end
assign m68k_0_cen_p = run && c7 == 3'd0;            // 10 MHz
assign m68k_0_cen_n = run && c7 == 3'd4;
wire   sce = run && c20 == 5'd0;                    // Z80, YM3812 3.5 MHz; DSP machine cycle (14 MHz / 4)
logic [3:0] c12;
always_ff @(posedge clk) c12 <= (reset || c12 == 4'd11) ? 4'd0 : c12 + 4'd1;
wire   zce = v_hd ? (run && c12 == 4'd0) : sce;

//--------------------------------------------------------------------------- 68000 bus
wire [23:1] ca     = m68k_0_o.a[23:1];
wire        c_as   = !m68k_0_o.as_n;
wire        c_ds   = !m68k_0_o.uds_n || !m68k_0_o.lds_n;
wire        c_iack = m68k_0_o.fc == 3'b111;

localparam logic [3:0] R_NONE = 4'd0, R_ROM = 4'd1, R_RAM = 4'd2, R_FCU = 4'd3, R_BCU = 4'd4, R_VC = 4'd5, R_SH = 4'd6,
                       R_OFS = 4'd7, R_SPR = 4'd8, R_IO = 4'd9;
function automatic logic [3:0] region(input logic [23:18] a, input logic [3:0] v);
    region = R_NONE;
    case (v)
        4'd0, 4'd8: case (a)                        // truxton, rallybik
            6'h00: region = R_ROM;  6'h01: region = v[3] ? R_ROM : R_NONE;      6'h02: region = R_RAM;
            6'h03: region = v[3] ? R_SPR : R_FCU;   6'h04: region = R_BCU;      6'h05: region = R_VC;
            6'h06: region = R_SH;   6'h07: region = R_OFS;  default: ;
        endcase
        4'd1: case (a)                              // hellfire
            6'h00: region = R_ROM;  6'h01: region = R_RAM;  6'h02: region = R_VC;   6'h03: region = R_SH;
            6'h04: region = R_BCU;  6'h05: region = R_FCU;  6'h06: region = R_OFS;  default: ;
        endcase
        4'd3: case (a)                              // demonwld
            6'h00: region = R_ROM;  6'h10: region = R_VC;   6'h18: region = R_SH;   6'h20: region = R_BCU;
            6'h28: region = R_FCU;  6'h30: region = R_RAM;  6'h38: region = R_OFS;  default: ;
        endcase
        4'd4: case (a)                              // outzone
            6'h00: region = R_ROM;  6'h04: region = R_FCU;  6'h05: region = R_SH;   6'h08: region = R_BCU;
            6'h09: region = R_RAM;  6'h0C: region = R_VC;   6'h0D: region = R_OFS;  default: ;
        endcase
        4'd6: case (a)                              // vimana
            6'h00: region = R_ROM;  6'h02: region = R_OFS;  6'h03: region = R_FCU;  6'h10: region = R_VC;
            6'h11: region = R_SH;   6'h12: region = R_RAM;  6'h13: region = R_BCU;  default: ;
        endcase
        4'd7: case (a)                              // fireshrk
            6'h00: region = R_ROM;  6'h01: region = R_ROM;  6'h02: region = R_OFS;  6'h03: region = R_RAM;
            6'h04: region = R_VC;   6'h05: region = R_IO;   6'h06: region = R_BCU;  6'h07: region = R_FCU;  default: ;
        endcase
        default: case (a)                           // zerowing, outzonecv
            6'h00: region = R_ROM;  6'h01: region = v[0] ? R_NONE : R_ROM;      6'h02: region = R_RAM;
            6'h03: region = R_OFS;  6'h10: region = R_VC;   6'h11: region = R_SH;   6'h12: region = R_BCU;
            6'h13: region = R_FCU;  default: ;
        endcase
    endcase
endfunction

localparam logic [2:0] A_IDLE = 3'd0, A_ROM = 3'd1, A_GO = 3'd2, A_RD = 3'd3, A_DONE = 3'd4;
logic  [2:0] ast;
logic  [3:0] xr;
logic        xdsp;                                  // the access is the DSP's
logic        dack;
logic [23:1] xa;
logic  [1:0] xbe;
logic        xrw;
logic [15:0] xw, mrd;
logic        pcq, pcd;
logic [15:0] pcqd;
wire   [3:0] cr   = region(ca[23:18], variant[3:0]);
wire         go   = ast == A_GO && !(xr == R_FCU && fcu_0_o.busy) && !(xr == R_SPR && scu_0_o.busy);     // one clock per access
wire  [15:0] ram_q = {pr_o[0].a_q, pr_o[1].a_q};
// zerowing, fireshrk, rallybik: 040000-07FFFF follows 000000-00FFFF in the image
wire  [18:1] rom_wa = ((v_zw || v_fs || v_rb) && xa[18]) ? {1'b0, xa[17:1]} + 18'h08000 : xa[18:1];

t68k_pcache pcache
(
    .clk(clk), .reset(reset), .base(B_MAIN), .req(pcq), .wa({1'b0, rom_wa}), .done(pcd), .q(pcqd),
    .dr_req(row_req[0]), .dr_addr(row_addr[0]), .dr_gnt(row_gnt[0]), .dr_rdy(row_rdy[0]), .dr_q(row_q),
    .pr_i(pr_i[14:13]), .pr_o(pr_o[14:13])
);

// fireshrk I/O (140000-14000F): inputs, sound command latch
logic [7:0] slat;
logic       spend, sack;                            // command waiting, acknowledged by the sound CPU
wire  [7:0] in_p1 = in_ports[7:0], in_p2 = in_ports[15:8], in_sys = in_ports[23:16];
wire  [7:0] in_da = in_ports[31:24], in_db = in_ports[39:32], in_tj = in_ports[47:40];
wire  [7:0] io_q = xa[3:1] == 3'd0 ? in_p1 : xa[3:1] == 3'd1 ? in_p2 : xa[3:1] == 3'd2 ? in_da : xa[3:1] == 3'd3 ? in_db :
                   xa[3:1] == 3'd4 ? in_sys : xa[3:1] == 3'd5 ? {!spend | in_tj[7], in_tj[6:0]} : 8'h00;

always_ff @(posedge clk) begin
    pcq  <= 1'b0;
    dack <= 1'b0;
    case (ast)
        A_IDLE: if (c_as && c_ds && !c_iack) begin
            xa  <= ca;
            xbe <= {!m68k_0_o.uds_n, !m68k_0_o.lds_n};
            xrw <= m68k_0_o.rw;
            xw  <= m68k_0_o.d[15:0];
            xr  <= cr;
            pcq <= cr == R_ROM && m68k_0_o.rw;
            ast <= (cr == R_ROM && m68k_0_o.rw) ? A_ROM : A_GO;
            xdsp <= 1'b0;
        end else if (dsp_0_o.hb_req && !dack) begin  // demonwld: segment 3 = work RAM, the others read 0
            xa   <= {8'd0, 2'd0, dsp_0_o.hb_a};
            xbe  <= 2'b11;
            xrw  <= !dsp_0_o.hb_we;
            xw   <= dsp_0_o.hb_d;
            xr   <= dsp_0_o.hb_seg == 3'd3 ? R_RAM : R_NONE;
            xdsp <= 1'b1;
            ast  <= A_GO;
        end
        A_ROM: if (pcd) begin mrd <= pcqd; ast <= A_DONE; end
        A_GO:  if (go) ast <= A_RD;
        A_RD: begin
            case (xr)
                R_RAM:   mrd <= ram_q;
                R_FCU:   mrd <= xa[2:1] == 2'd0 ? {15'd0, vctrl_0_o.vblank} : fcu_0_o.h_q;
                R_BCU:   mrd <= bcu_0_o.h_q | ((v_rb && xa[4:1] == 4'd2) ?   // rallybik: data lines tied together
                                {4'd0, bcu_0_o.h_q[15:12], 8'd0} | {8'd0, bcu_0_o.h_q[5:4], 6'd0} : 16'd0);
                R_SPR:   mrd <= scu_0_o.h_q;
                R_IO:    mrd <= {8'h00, io_q};
                R_VC:    mrd <= vctrl_0_o.h_q;
                R_SH:    mrd <= {8'h00, pr_o[2].a_q};
                default: mrd <= 16'h0000;
            endcase
            dack <= xdsp;
            ast  <= xdsp ? A_IDLE : A_DONE;
        end
        default: if (!c_as || !c_ds) ast <= A_IDLE;
    endcase
    if (reset) ast <= A_IDLE;
end

always_ff @(posedge clk) begin
    if (sack || !m68k_0_o.reset_n) spend <= 1'b0;
    if (go && xr == R_IO && !xrw && xbe[0] && xa[3:1] == 3'd7) begin slat <= xw[7:0]; spend <= 1'b1; end
    if (reset) begin spend <= 1'b0; slat <= 8'd0; end
end

// demonwld DSP control (E0000B): 1 starts nothing, 0 = run
always_comb begin
    dsp_0_i          = '0;
    dsp_0_i.rst      = reset || !v_dw;
    dsp_0_i.ce       = sce;
    dsp_0_i.on_we    = go && xr == R_OFS && !xrw && xbe[0] && v_dw && xa[3:1] == 3'd5 && xw[7:1] == 7'd0;
    dsp_0_i.on       = !xw[0];
    dsp_0_i.exec_seg = 3'd3;
    dsp_0_i.hb_q     = mrd;
    dsp_0_i.hb_ack   = dack;
    dsp_0_i.ram_q    = {pr_o[15].a_q, pr_o[16].a_q};
end

// interrupt 4 at the start of vblank, held until acknowledged; fireshrk also 2 (frame done), not maskable
logic irq4, irq2;
wire  iack = c_iack && c_as;
always_ff @(posedge clk) begin
    if (iack && ca[3:1] == 3'd4) irq4 <= 1'b0;
    if (iack && ca[3:1] == 3'd2) irq2 <= 1'b0;
    if (vctrl_0_o.vbl_start) begin
        if (vctrl_0_o.inten) irq4 <= 1'b1;
        irq2 <= v_fs;
    end
    if (reset) begin irq4 <= 1'b0; irq2 <= 1'b0; end
end

always_comb begin
    m68k_0_i         = '0;
    m68k_0_i.d       = {16'd0, mrd};
    m68k_0_i.dtack_n = ast != A_DONE;
    m68k_0_i.dsack_n = 2'b11;
    m68k_0_i.sterm_n = 1'b1;
    m68k_0_i.berr_n  = 1'b1;
    m68k_0_i.halt_n  = !reset && !dsp_0_o.host_halt;
    m68k_0_i.reset_n = !reset;
    m68k_0_i.vpa_n   = !(c_iack && c_as);
    m68k_0_i.avec_n  = 1'b1;
    m68k_0_i.cdis_n  = 1'b1;
    m68k_0_i.ipl_n   = irq4 ? 3'b011 : irq2 ? 3'b101 : 3'b111;
    m68k_0_i.br_n    = 1'b1;
    m68k_0_i.bgack_n = 1'b1;
end

//--------------------------------------------------------------------------- video chips
always_comb begin
    bcu_0_i         = '0;
    bcu_0_i.rst     = reset;
    bcu_0_i.h_stb   = go && xr == R_BCU;
    bcu_0_i.h_we    = !xrw;
    bcu_0_i.h_a     = xa[4:1];
    bcu_0_i.h_be    = xbe;
    bcu_0_i.h_d     = xw;
    bcu_0_i.ofs_stb = go && xr == R_OFS && !xrw && xa[16:15] == 2'd0 && xa[3:2] == 2'd0;
    bcu_0_i.ofs_a   = xa[1];
    bcu_0_i.ha_q    = {pr_o[3].a_q, pr_o[4].a_q};
    bcu_0_i.ra_q    = {pr_o[3].b_q, pr_o[4].b_q};
    bcu_0_i.kx      = v_rb ? 9'h00D : 9'h1EF;        // layer position constants of the board
    bcu_0_i.ky      = v_rb ? 9'h111 : 9'h101;
    bcu_0_i.kxf     = v_rb ? 9'h080 : 9'h011;
    bcu_0_i.kyf     = v_rb ? 9'h1F8 : 9'h0FF;
    bcu_0_i.big     = v_oz || v_oc;
    bcu_0_i.base    = B_TILE;
    bcu_0_i.ls      = vctrl_0_o.ls;
    bcu_0_i.ly      = vctrl_0_o.ly;
    bcu_0_i.rr_gnt  = row_gnt[1];
    bcu_0_i.rr_rdy  = row_rdy[1];
    bcu_0_i.rr_q    = row_q;
    bcu_0_i.lb_q    = pr_o[11].a_q[5:2];

    fcu_0_i         = '0;
    fcu_0_i.rst     = reset || v_rb;
    fcu_0_i.h_stb   = go && xr == R_FCU;
    fcu_0_i.h_we    = !xrw;
    fcu_0_i.h_a     = xa[2:1];
    fcu_0_i.h_be    = xbe;
    fcu_0_i.h_d     = xw;
    fcu_0_i.copy    = vctrl_0_o.vbl_start;
    fcu_0_i.ha_q    = {pr_o[7].a_q, pr_o[8].a_q};
    fcu_0_i.ra_q    = {pr_o[7].b_q, pr_o[8].b_q};
    fcu_0_i.big     = v_vi;
    fcu_0_i.base    = B_SPR;
    fcu_0_i.ls      = vctrl_0_o.ls;
    fcu_0_i.ly      = vctrl_0_o.ly;
    fcu_0_i.rr_gnt  = row_gnt[2];
    fcu_0_i.rr_rdy  = row_rdy[2];
    fcu_0_i.rr_q    = row_q;
    fcu_0_i.lb_q    = pr_o[9].a_q[6];

    scu_0_i         = '0;
    scu_0_i.rst     = reset || !v_rb;
    scu_0_i.h_a     = xa[11:1];
    scu_0_i.h_we    = (go && xr == R_SPR && !xrw) ? xbe : 2'b00;
    scu_0_i.h_d     = xw;
    scu_0_i.copy    = vctrl_0_o.vbl_start;
    scu_0_i.ha_q    = {pr_o[7].a_q, pr_o[8].a_q};
    scu_0_i.ra_q    = {pr_o[7].b_q, pr_o[8].b_q};
    scu_0_i.xofs    = 6'd31;
    scu_0_i.xofs_f  = 6'd15;
    scu_0_i.mirror  = bcu_0_o.flip;
    scu_0_i.base    = B_SPR;
    scu_0_i.ls      = vctrl_0_o.ls;
    scu_0_i.ly      = vctrl_0_o.ly;
    scu_0_i.rr_gnt  = row_gnt[2];
    scu_0_i.rr_rdy  = row_rdy[2];
    scu_0_i.rr_q    = row_q;
    scu_0_i.lb_q    = pr_o[9].a_q[6];

    vctrl_0_i       = '0;
    vctrl_0_i.rst   = reset;
    vctrl_0_i.h_stb = go && xr == R_VC;
    vctrl_0_i.h_we  = !xrw;
    vctrl_0_i.h_a   = xa[14:1];
    vctrl_0_i.h_be  = xbe;
    vctrl_0_i.h_d   = xw;
    vctrl_0_i.pa_q  = {pr_o[5].a_q, pr_o[6].a_q};
    vctrl_0_i.pb_q  = {pr_o[5].b_q[6:0], pr_o[6].b_q};
    vctrl_0_i.htot  = 9'd450;
    vctrl_0_i.vtot  = (v_oz || v_oc || v_dw || v_rb) ? 9'd282 : 9'd270;
    vctrl_0_i.vtop  = (v_hf || v_zw || v_dw) ? 9'd16 : 9'd0;
    vctrl_0_i.flip  = bcu_0_o.flip ^ crt_flip;
    vctrl_0_i.h_adj = h_adj;
    vctrl_0_i.v_adj = v_adj;
    vctrl_0_i.lt_q  = {pr_o[11].b_q[5:0], pr_o[12].b_q};
    vctrl_0_i.ls_q  = {pr_o[9].b_q[6:0], pr_o[10].b_q};
end
assign row_req[1]  = bcu_0_o.rr_req;
assign row_addr[1] = bcu_0_o.rr_addr;
assign row_req[2]  = v_rb ? scu_0_o.rr_req  : fcu_0_o.rr_req;
assign row_addr[2] = v_rb ? scu_0_o.rr_addr : fcu_0_o.rr_addr;

assign ce_pix       = vctrl_0_o.ce_pix;
assign video_r      = vctrl_0_o.r;
assign video_g      = vctrl_0_o.g;
assign video_b      = vctrl_0_o.b;
assign video_hs     = vctrl_0_o.hs;
assign video_vs     = vctrl_0_o.vs;
assign video_hblank = vctrl_0_o.hbl;
assign video_vblank = vctrl_0_o.vbl;

//--------------------------------------------------------------------------- sound: Z80 + YM3812
// sound reset: a write of 0 (truxton 1D0001, hellfire 180009, demonwld E00009, rallybik 1C8001), else the 68000 RESET instruction
logic [9:0] srs;
wire        v_srw = v_tr || v_hf || v_dw || v_rb;
wire        srw = go && xr == R_OFS && !xrw && xbe[0] && xw[7:0] == 8'd0 &&
                  ((v_tr && xa[16]) || ((v_hf || v_dw) && xa[3:1] == 3'd4) || (v_rb && xa[15]));
always_ff @(posedge clk) begin
    if (reset || srw || (!v_srw && !m68k_0_o.reset_n)) srs <= 10'h3FF;
    else if (srs != 10'd0) srs <= srs - 10'd1;
end
wire s_rst = srs != 10'd0;

wire [15:0] sa   = z80_0_o.a;
wire        s_mr = !z80_0_o.mreq_n && z80_0_o.rfsh_n;
wire        s_wr = !z80_0_o.wr_n;
wire        s_ii = v_hd && sa[15:7] == 9'd0;         // HD647180X on-chip register
wire        s_io = !z80_0_o.iorq_n && z80_0_o.m1_n && !s_ii;
localparam logic [3:0] I_YM = 4'd6, I_NONE = 4'd7, I_LAT = 4'd8, I_ACK = 4'd9, I_HI = 4'd10;   // 0-5 = in_ports byte
function automatic logic [3:0] iosel(input logic [7:0] a, input logic [3:0] v);
    iosel = I_NONE;
    case (v)
        4'd0, 4'd8: case (a)                        // truxton, rallybik
            8'h00: iosel = 4'd0;  8'h10: iosel = 4'd1;  8'h20: iosel = 4'd2;  8'h40: iosel = 4'd3;  8'h50: iosel = 4'd4;
            8'h70: iosel = v[3] ? I_NONE : 4'd5;        8'h60, 8'h61: iosel = I_YM;  default: ;
        endcase
        4'd1: case (a)                              // hellfire
            8'h40: iosel = 4'd0;  8'h50: iosel = 4'd1;  8'h60: iosel = 4'd2;  8'h00: iosel = 4'd3;  8'h10: iosel = 4'd4;
            8'h20: iosel = 4'd5;  8'h70, 8'h71: iosel = I_YM;  default: ;
        endcase
        4'd3: case (a)                              // demonwld
            8'h80: iosel = 4'd0;  8'hC0: iosel = 4'd1;  8'h60: iosel = 4'd2;  8'hE0: iosel = 4'd3;  8'hA0: iosel = 4'd4;
            8'h20: iosel = 4'd5;  8'h00, 8'h01: iosel = I_YM;  default: ;
        endcase
        4'd4: case (a)                              // outzone
            8'h14: iosel = 4'd0;  8'h18: iosel = 4'd1;  8'h10: iosel = 4'd2;  8'h08: iosel = 4'd3;  8'h0C: iosel = 4'd4;
            8'h1C: iosel = 4'd5;  8'h00, 8'h01: iosel = I_YM;  default: ;
        endcase
        4'd6: case (a)                              // vimana
            8'h80: iosel = 4'd0;  8'h81: iosel = 4'd1;  8'h83: iosel = 4'd2;  8'h82: iosel = 4'd3;
            8'h87, 8'h8F: iosel = I_YM;  default: ;
        endcase
        4'd7: case (a)                              // fireshrk
            8'h80, 8'h81: iosel = I_YM;  8'hA0: iosel = I_LAT;  8'hB0: iosel = I_ACK;  default: iosel = I_HI;
        endcase
        default: case (a)                           // zerowing, outzonecv
            8'h00: iosel = 4'd0;  8'h08: iosel = 4'd1;  8'h80: iosel = 4'd2;  8'h20: iosel = 4'd3;  8'h28: iosel = 4'd4;
            8'h88: iosel = 4'd5;  8'hA8, 8'hA9: iosel = I_YM;  default: ;
        endcase
    endcase
endfunction
wire  [3:0] isel = iosel(sa[7:0], variant[3:0]);
wire        s_ym = s_io && isel == I_YM;
always_ff @(posedge clk) sack <= s_io && isel == I_ACK && s_wr;

// HD647180X ports: A (60), G (66) = vimana switches inverted, D0 (63) = fireshrk command waiting; 70-75 = directions
logic [7:0] ddr_a, odr_a, ddr_d;
always_ff @(posedge clk) begin
    if (!z80_0_o.iorq_n && z80_0_o.m1_n && s_ii && s_wr) case (sa[6:0])
        7'h60: odr_a <= z80_0_o.dout;
        7'h70: ddr_a <= z80_0_o.dout;
        7'h73: ddr_d <= z80_0_o.dout;
        default: ;
    endcase
    if (s_rst) begin ddr_a <= 8'd0; ddr_d <= 8'd0; end
end
wire [7:0] ii_q = sa[6:0] == 7'h60 ? (odr_a & ddr_a) | (~in_db & ~ddr_a) :
                  sa[6:0] == 7'h63 ? ddr_d | {7'd0, spend && v_fs} :
                  sa[6:0] == 7'h66 ? {2'b11, ~in_tj[5:0]} : 8'hFF;

wire        s_hram = v_hd && sa[15:9] == 7'h7F;      // FE00-FFFF
logic [7:0] s_di;
always_comb begin
    s_di = 8'hFF;
    if (s_mr) begin
        if (s_hram)          s_di = pr_o[15].b_q;
        else if (v_hd && !sa[15]) s_di = sa[14] ? 8'hFF : snd_d;
        else if (v_fs)       s_di = 8'hFF;
        else                 s_di = sa[15] ? pr_o[2].b_q : snd_d;
    end
    else if (!z80_0_o.iorq_n && z80_0_o.m1_n) begin
        if (s_ii)               s_di = ii_q;
        else if (isel == I_YM)  s_di = ym3526_0_o.dout;
        else if (isel == I_LAT) s_di = slat;
        else if (isel < 4'd6)   s_di = in_ports[{isel[2:0], 3'b000} +: 8];
        else                    s_di = isel == I_HI ? 8'hFF : 8'h00;
    end
end
assign snd_a = sa[14:0];

always_comb begin
    z80_0_i         = '0;
    z80_0_i.reset_n = !s_rst;
    z80_0_i.ce      = zce;
    z80_0_i.wait_n  = 1'b1;
    z80_0_i.int_n   = ym3526_0_o.irq_n;
    z80_0_i.nmi_n   = 1'b1;
    z80_0_i.busrq_n = 1'b1;
    z80_0_i.di      = s_di;

    ym3526_0_i      = '0;
    ym3526_0_i.rst  = reset;
    ym3526_0_i.ce   = sce;
    ym3526_0_i.cs_n = !(s_ym && s_wr);
    ym3526_0_i.we_n = !(s_ym && s_wr);
    ym3526_0_i.rd_n = 1'b1;
    ym3526_0_i.a0   = v_vi ? sa[3] : sa[0];
    ym3526_0_i.din  = z80_0_o.dout;
    ym3526_0_i.ic_n = !s_rst;
    ym3526_0_i.opl2 = 1'b1;
end
assign audio = ym3526_0_o.snd;

//--------------------------------------------------------------------------- RAM pool (blocks 13 / 14: program cache)
wire ram_we = go && xr == R_RAM && !xrw;
wire bdr    = !vctrl_0_o.lb_bank;                    // buffer being drawn
wire [11:0] sp_ha = v_rb ? scu_0_o.ha_a  : fcu_0_o.ha_a;
wire [15:0] sp_hd = v_rb ? scu_0_o.ha_d  : fcu_0_o.ha_d;
wire  [1:0] sp_hw = v_rb ? scu_0_o.ha_we : fcu_0_o.ha_we;
wire  [8:0] sl_a  = v_rb ? scu_0_o.lb_a  : fcu_0_o.lb_a;
wire [14:0] sl_d  = v_rb ? scu_0_o.lb_d  : fcu_0_o.lb_d;
wire        sl_we = v_rb ? scu_0_o.lb_we : fcu_0_o.lb_we;
always_comb begin
    pr_i[12:0]     = '0;
    pr_i[16:15]    = '0;
    pr_i[0].a_addr = {2'd0, xa[14:1]};       pr_i[0].a_d = xw[15:8];        pr_i[0].a_we = ram_we && xbe[1];
    pr_i[1].a_addr = {2'd0, xa[14:1]};       pr_i[1].a_d = xw[7:0];         pr_i[1].a_we = ram_we && xbe[0];
    pr_i[0].b_addr = {2'd0, hs_address[14:1]};  pr_i[0].b_d = hs_data_in;   pr_i[0].b_we = hs_write && !hs_address[0];
    pr_i[1].b_addr = {2'd0, hs_address[14:1]};  pr_i[1].b_d = hs_data_in;   pr_i[1].b_we = hs_write &&  hs_address[0];
    pr_i[2].a_addr = {5'd0, xa[11] & !v_vi, xa[10:1]};       pr_i[2].a_d = xw[7:0];
    pr_i[2].a_we   = go && xr == R_SH && !xrw && xbe[0];
    pr_i[2].b_addr = {5'd0, sa[10:0]};       pr_i[2].b_d = z80_0_o.dout;
    pr_i[2].b_we   = s_mr && s_wr && sa[15:11] == 5'b10000 && !v_fs;
    pr_i[3].a_addr = {1'b0, bcu_0_o.ha_a};   pr_i[3].a_d = bcu_0_o.ha_d[15:8];  pr_i[3].a_we = bcu_0_o.ha_we[1];
    pr_i[4].a_addr = {1'b0, bcu_0_o.ha_a};   pr_i[4].a_d = bcu_0_o.ha_d[7:0];   pr_i[4].a_we = bcu_0_o.ha_we[0];
    pr_i[3].b_addr = {1'b0, bcu_0_o.ra_a};
    pr_i[4].b_addr = {1'b0, bcu_0_o.ra_a};
    pr_i[5].a_addr = {5'd0, vctrl_0_o.pa_a}; pr_i[5].a_d = vctrl_0_o.pa_d[15:8]; pr_i[5].a_we = vctrl_0_o.pa_we[1];
    pr_i[6].a_addr = {5'd0, vctrl_0_o.pa_a}; pr_i[6].a_d = vctrl_0_o.pa_d[7:0];  pr_i[6].a_we = vctrl_0_o.pa_we[0];
    pr_i[5].b_addr = {5'd0, vctrl_0_o.pb_a};
    pr_i[6].b_addr = {5'd0, vctrl_0_o.pb_a};
    pr_i[7].a_addr = {4'd0, sp_ha};          pr_i[7].a_d = sp_hd[15:8];     pr_i[7].a_we = sp_hw[1];
    pr_i[8].a_addr = {4'd0, sp_ha};          pr_i[8].a_d = sp_hd[7:0];      pr_i[8].a_we = sp_hw[0];
    pr_i[7].b_addr = {4'd0, v_rb ? scu_0_o.ra_a : fcu_0_o.ra_a};
    pr_i[8].b_addr = {4'd0, v_rb ? scu_0_o.ra_a : fcu_0_o.ra_a};
    pr_i[9].a_addr = {6'd0, bdr, sl_a};  pr_i[9].a_d = {1'b0, sl_d[14:8]};  pr_i[9].a_we = sl_we;
    pr_i[10].a_addr = {6'd0, bdr, sl_a};  pr_i[10].a_d = sl_d[7:0];  pr_i[10].a_we = sl_we;
    pr_i[9].b_addr  = {6'd0, !bdr, vctrl_0_o.lb_a};  pr_i[9].b_we  = vctrl_0_o.lb_clr;
    pr_i[10].b_addr = {6'd0, !bdr, vctrl_0_o.lb_a};  pr_i[10].b_we = vctrl_0_o.lb_clr;
    pr_i[11].a_addr = {6'd0, bdr, bcu_0_o.lb_a};  pr_i[11].a_d = {2'd0, bcu_0_o.lb_d[13:8]};  pr_i[11].a_we = bcu_0_o.lb_we;
    pr_i[12].a_addr = {6'd0, bdr, bcu_0_o.lb_a};  pr_i[12].a_d = bcu_0_o.lb_d[7:0];           pr_i[12].a_we = bcu_0_o.lb_we;
    pr_i[11].b_addr = {6'd0, !bdr, vctrl_0_o.lb_a};
    pr_i[12].b_addr = {6'd0, !bdr, vctrl_0_o.lb_a};
    // 15 / 16: DSP data RAM (port A), 15: HD647180X on-chip RAM (port B)
    pr_i[15].a_addr = {8'd0, dsp_0_o.ram_a};  pr_i[15].a_d = dsp_0_o.ram_d[15:8];  pr_i[15].a_we = v_dw && dsp_0_o.ram_we;
    pr_i[16].a_addr = {8'd0, dsp_0_o.ram_a};  pr_i[16].a_d = dsp_0_o.ram_d[7:0];   pr_i[16].a_we = v_dw && dsp_0_o.ram_we;
    pr_i[15].b_addr = {7'd0, sa[8:0]};        pr_i[15].b_d = z80_0_o.dout;         pr_i[15].b_we = s_mr && s_wr && s_hram;
end
logic hs_lo;
always_ff @(posedge clk) hs_lo <= hs_address[0];
assign hs_data_out = hs_lo ? pr_o[1].b_q : pr_o[0].b_q;

endmodule
