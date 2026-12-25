//============================================================================
//  snowbros_board - Snow Bros. (14), Come Back Toto (15: same board, data bits 3 / 4 swapped on every ROM) and SemiCom's
//  copies of the board (16-24)
//  Copyright (C) 2026 Rodimus
//
//  Based on MAME kaneko/snowbros.cpp (David Haywood, Mike Coates, BSD-3-Clause)
//
//  SemiCom variants: 16 no protection, 17 hyperpac / 18 cookbib2 (8052 program), 19 protection data only (no 8052 dump),
//  20 cookbib3, 21 3in1semi family, 22 pzlbreak, 23 finalttr (16 KB RAM, 3.579545 MHz sound), 24 4in1boot (scrambled ROMs)
//  Raster 384 x 272 at 6 MHz: 15.63 kHz, 57.4 Hz; 256 x 224 shown
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
//  documentation files (the "Software"), to deal in the Software without restriction, including without limitation the
//  rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit
//  persons to whom the Software is furnished to do so, subject to the following conditions:
//  The above copyright notice and this permission notice shall be included in all copies or substantial portions of the
//  Software. THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED.
//============================================================================
//============================================================================
module snowbros_board
(
    input  logic        clk,                        // 48 MHz
    input  logic        reset,
    input  logic        pause,
    input  logic  [7:0] variant,
    input  logic  [7:0] flags2,                     // 7-4 = sprite ROM size in 256 KB (SemiCom), 2 = interrupt 4 at vblank
    output logic        ce_pix,
    input  logic [47:0] in_ports,                   // P1, P2, SYSTEM, DSW1, DSW2

    output chip_pool_pkg::m68k_i_t   m68k_0_i,
    output logic                     m68k_0_cen_p,
    output logic                     m68k_0_cen_n,
    input  chip_pool_pkg::m68k_o_t   m68k_0_o,
    output chip_pool_pkg::z80r_i_t   z80_0_i,
    input  chip_pool_pkg::z80r_o_t   z80_0_o,
    output chip_pool_pkg::ym3526_i_t ym3526_0_i,
    input  chip_pool_pkg::ym3526_o_t ym3526_0_o,
    output chip_pool_pkg::ym2151_i_t   ym2151_0_i,
    input  chip_pool_pkg::ym2151_o_t   ym2151_0_o,
    output chip_pool_pkg::okim6295_i_t okim6295_0_i,
    input  chip_pool_pkg::okim6295_o_t okim6295_0_o,
    output chip_pool_pkg::mcs51_i_t    mcs51_0_i,
    input  chip_pool_pkg::mcs51_o_t    mcs51_0_o,

    output logic        byte_en,                    // DDR3 byte port: OKI samples
    output logic [24:0] byte_addr,
    input  logic  [7:0] byte_q,
    input  logic        byte_rdy,

    output logic [11:0] pan_h_a,                    // pandora_0: sprite RAM host port, vblank copy, line start
    output logic        pan_h_we,
    output logic  [7:0] pan_h_d,
    input  logic  [7:0] pan_h_q,
    output logic        pan_copy,
    output logic        pan_flip,
    output logic        pan_ls,
    output logic  [7:0] pan_ly,
    output logic  [3:0] pan_banks,
    output logic        pan_fmt,
    output logic [24:0] pan_base,
    output logic [63:0] pan_rr_q,
    input  logic        pan_rr_req,
    input  logic [24:0] pan_rr_addr,
    input  logic [11:0] pan_va_a, pan_vb_a,
    input  logic        pan_va_we,
    input  logic  [7:0] pan_va_d,
    input  logic  [9:0] pan_lw_a, pan_lr_a,
    input  logic        pan_lw_we, pan_lx_we,
    input  logic [15:0] pan_lw_d,
    input  logic  [7:0] pan_lx_d,
    input  logic  [7:0] pan_lb_a, pan_lb_d,
    input  logic        pan_lb_we,

    output logic [14:0] snd_a,
    input  logic  [7:0] snd_d,

    output logic [2:0]        row_req,              // 0 = 68000 program, 1 = boot copy, 2 = sprites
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

localparam logic [24:0] B_SND = 25'h000000, B_MAIN = 25'h010000, B_OKI = 25'h110000, B_MCU = 25'h150000, B_PROT = 25'h152000,
                        B_SPR = 25'h200000;

wire toto  = variant == 8'd15;
wire semi  = variant >= 8'd16;
wire v_mcu = variant == 8'd17 || variant == 8'd18;
wire v_hyp = variant == 8'd17;
wire v_cb3 = variant == 8'd20;
wire v_3in = variant == 8'd21;
wire v_pzl = variant == 8'd22;
wire v_ftt = variant == 8'd23;
wire v_4in = variant == 8'd24;
wire v_dat = variant >= 8'd19 && variant <= 8'd23;  // protection data copied at reset
function automatic logic [7:0] sw34(input logic s, input logic [7:0] d);
    sw34 = s ? {d[7:5], d[3], d[4], d[2:0]} : d;
endfunction

//--------------------------------------------------------------------------- clocks
wire        run = !pause;
logic [2:0] c6;
logic [3:0] c16;
always_ff @(posedge clk) begin
    c6  <= (reset || c6 == (semi ? 3'd3 : 3'd5)) ? 3'd0 : c6 + 3'd1;
    c16 <= reset ? 4'd0 : c16 + 4'd1;
end
assign m68k_0_cen_p = run && c6 == 3'd0;            // 8 MHz, SemiCom 12 MHz
assign m68k_0_cen_n = run && c6 == (semi ? 3'd2 : 3'd3);
// SemiCom: Z80 / YM2151 4 MHz (1 / 12) or 3.579545 MHz (105 / 1408), MCU 16 MHz (/ 3), OKI 1 MHz (/ 48)
logic [10:0] sac;
logic        s4ce;
logic  [1:0] c3;
logic  [5:0] c48;
wire  [11:0] sas = {1'b0, sac} + (v_ftt ? 12'd105 : 12'd1);
wire  [11:0] sam = v_ftt ? 12'd1408 : 12'd12;
always_ff @(posedge clk) begin
    s4ce <= sas >= sam;
    sac  <= sas >= sam ? 11'(sas - sam) : sas[10:0];
    c3   <= (reset || c3 == 2'd2) ? 2'd0 : c3 + 2'd1;
    c48  <= (reset || c48 == 6'd47) ? 6'd0 : c48 + 6'd1;
    if (reset) begin sac <= 11'd0; s4ce <= 1'b0; end
end
wire   zce = run && (semi ? s4ce : c16[2:0] == 3'd0);   // 6 MHz, SemiCom 4 MHz
wire   yce = run && c16 == 4'd0;                    // 3 MHz

//--------------------------------------------------------------------------- raster
logic [2:0] dv;
logic [8:0] h, v;                                   // v = the game's line number, 16-239 shown
logic       lb_bank, ln, vbl_start;
wire        h_end = h == 9'd383;
wire  [8:0] vn    = v == 9'd271 ? 9'd0 : v + 9'd1;
wire  [8:0] vn2   = vn + 9'd1;
wire        show  = !h[8] && v >= 9'd16 && v < 9'd240;
always_ff @(posedge clk) begin
    pan_ls    <= 1'b0;
    vbl_start <= 1'b0;
    ln        <= 1'b0;
    dv        <= dv + 3'd1;
    if (dv == 3'd7) begin
        h <= h_end ? 9'd0 : h + 9'd1;
        if (h_end) begin
            v       <= vn;
            ln      <= 1'b1;
            lb_bank <= !lb_bank;
            vbl_start <= vn == 9'd240;
            if (vn2 >= 9'd16 && vn2 < 9'd240) begin pan_ls <= 1'b1; pan_ly <= vn2[7:0]; end
        end
    end
    if (reset) begin h <= 9'd0; v <= 9'd0; dv <= 3'd0; lb_bank <= 1'b0; end
end

logic [7:0] pb_a;
logic       show_q;
always_ff @(posedge clk) begin
    ce_pix <= 1'b0;
    if (dv == 3'd2) begin
        pb_a   <= pr_o[9].b_q[3:0] == 4'd0 ? (v_pzl ? 8'hC0 : 8'hF0) : pr_o[9].b_q;
        show_q <= show;
    end
    if (dv == 3'd5) begin
        ce_pix       <= 1'b1;
        video_r      <= show_q ? {pr_o[6].b_q[4:0], pr_o[6].b_q[4:2]} : 8'd0;
        video_g      <= show_q ? {pr_o[5].b_q[1:0], pr_o[6].b_q[7:5], pr_o[5].b_q[1:0], pr_o[6].b_q[7]} : 8'd0;
        video_b      <= show_q ? {pr_o[5].b_q[6:2], pr_o[5].b_q[6:4]} : 8'd0;
        video_hblank <= h[8];
        video_vblank <= v < 9'd16 || v >= 9'd240;
        video_hs     <= h >= 9'd306 + {{5{h_adj[3]}}, h_adj} && h < 9'd334 + {{5{h_adj[3]}}, h_adj};
        video_vs     <= v >= 9'd254 + {{5{v_adj[3]}}, v_adj} && v < 9'd257 + {{5{v_adj[3]}}, v_adj};
    end
end

//--------------------------------------------------------------------------- watchdog: 3 s, armed by the first write to 200000
logic [7:0] wd;
logic [7:0] wr;
wire        wd_hit = !(&wr);
logic       ld_busy;
wire        rst_g  = reset || wd_hit || ld_busy;    // game reset
logic       wd_w, wd_on;
always_ff @(posedge clk) begin
    if (wd_hit) wr <= wr + 8'd1;
    if (vbl_start && run && wd_on) begin
        wd <= wd + 8'd1;
        if (wd == 8'd172) begin wd <= 8'd0; wr <= 8'd0; wd_on <= 1'b0; end
    end
    if (wd_w) begin wd <= 8'd0; wd_on <= 1'b1; end
    if (reset) begin wd_on <= 1'b0; wd <= 8'd0; wr <= 8'hFF; end
end

//--------------------------------------------------------------------------- 68000 bus
wire        c_as   = !m68k_0_o.as_n;
wire        c_ds   = !m68k_0_o.uds_n || !m68k_0_o.lds_n;
wire        c_iack = m68k_0_o.fc == 3'b111;

localparam logic [1:0] A_IDLE = 2'd0, A_ROM = 2'd1, A_RD = 2'd2, A_DONE = 2'd3;
logic  [1:0] ast;
logic [23:1] xa;
logic  [1:0] xbe;
logic        xrw, go;
logic [15:0] xw, mrd;
logic        pcq, pcd;
logic [15:0] pcqd;
wire         a_rom = m68k_0_o.a[23:20] == 4'd0 && (semi || m68k_0_o.a[19:18] == 2'd0) && m68k_0_o.rw;

t68k_pcache pcache
(
    .clk(clk), .reset(reset), .base(B_MAIN), .req(pcq), .wa(xa[19:1]), .done(pcd), .q(pcqd),
    .dr_req(row_req[0]), .dr_addr(row_addr[0]), .dr_gnt(row_gnt[0]), .dr_rdy(row_rdy[0]), .dr_q(row_q),
    .pr_i(pr_i[14:13]), .pr_o(pr_o[14:13])
);

wire s_ram = xa[23:16] == 8'h10 && (xa[15:14] == 2'd0 || (semi && !v_ftt));   // 100000-103FFF, SemiCom -10FFFF
wire s_wd  = xa[23:1]  == 23'h100000;               // 200000
wire s_lat = xa[23:1]  == 23'h180000;               // 300000
wire s_flp = xa[23:1]  == 23'h200000;               // 400000
wire s_in  = xa[23:3]  == 21'h0A0000;               // 500000-500007
wire s_pal = xa[23:9]  == 15'h3000;                 // 600000-6001FF
wire s_spr = xa[23:13] == 11'h380;                  // 700000-701FFF
wire s_ak  = xa[23:22] == 2'b10 && xa[19:1] == 19'd0;   // 800000 / 900000 / A00000

logic [7:0] lat0, lat1;                             // to the Z80, back to the 68000
logic       nmi, flip;
always_ff @(posedge clk) begin
    pcq <= 1'b0;
    go  <= 1'b0;                                    // one clock: xa / xw / xbe are new
    case (ast)
        A_IDLE: if (c_as && c_ds && !c_iack) begin
            xa  <= m68k_0_o.a[23:1];
            xbe <= {!m68k_0_o.uds_n, !m68k_0_o.lds_n};
            xrw <= m68k_0_o.rw;
            xw  <= m68k_0_o.d[15:0];
            pcq <= a_rom;
            go  <= !a_rom;
            ast <= a_rom ? A_ROM : A_RD;
        end
        A_ROM: if (pcd) begin mrd <= {v_4in ? {pcqd[14], pcqd[15], pcqd[13:8]} : sw34(toto, pcqd[15:8]), sw34(toto, pcqd[7:0])}; ast <= A_DONE; end
        A_RD: if (!go) begin
            mrd <= 16'h0000;
            if (s_ram) mrd <= semi ? {pr_o[3].a_q, pr_o[4].a_q} : {pr_o[0].a_q, pr_o[1].a_q};
            if (s_wd)  mrd <= v_cb3 ? 16'h2A2A : v_3in ? 16'h000A : v_4in ? 16'h0202 : 16'h0000;   // protection
            if (s_lat) mrd <= {8'h00, lat1};
            if (s_pal) mrd <= {pr_o[5].a_q, pr_o[6].a_q};
            if (s_spr) mrd <= {pan_h_q, pan_h_q};
            if (s_in) case (xa[2:1])
                2'd0:    mrd <= {in_ports[7:0],   in_ports[31:24]};
                2'd1:    mrd <= {in_ports[15:8],  in_ports[39:32]};
                2'd2:    mrd <= {in_ports[23:16], 8'h00};
                default: mrd <= toto ? 16'h0700 : 16'h0000;   // Toto's protection
            endcase
            ast <= A_DONE;
        end
        default: if (!c_as || !c_ds) ast <= A_IDLE;
    endcase
    if (rst_g) begin ast <= A_IDLE; go <= 1'b0; pcq <= 1'b0; end
end

wire w_go = go && !xrw;
assign wd_w = w_go && s_wd && !semi;
// Interrupt 4 copies the sprite list. toppyrap, 3in1semi: in vblank (flags2 bit 2), before the program starts the next list;
// any later and half of the new list is copied (a slice through moving pictures)
wire  [8:0] irq4_v = flags2[2] ? 9'd241 : 9'd32;
logic irq2, irq3, irq4;
always_ff @(posedge clk) begin
    if (ln && v == 9'd240) irq2 <= 1'b1;
    if (ln && v == 9'd128) irq3 <= 1'b1;
    if (ln && v == irq4_v) irq4 <= 1'b1;
    if (w_go && s_ak) case (xa[21:20])
        2'd0:    irq4 <= 1'b0;
        2'd1:    irq3 <= 1'b0;
        2'd2:    irq2 <= 1'b0;
        default: ;
    endcase
    if (w_go && s_flp && xbe[1] && !semi) flip <= !xw[15];
    if (rst_g) begin irq2 <= 1'b0; irq3 <= 1'b0; irq4 <= 1'b0; flip <= 1'b0; end
end

always_comb begin
    m68k_0_i         = '0;
    m68k_0_i.d       = {16'd0, mrd};
    m68k_0_i.dtack_n = ast != A_DONE;
    m68k_0_i.dsack_n = 2'b11;
    m68k_0_i.sterm_n = 1'b1;
    m68k_0_i.berr_n  = 1'b1;
    m68k_0_i.halt_n  = !rst_g;
    m68k_0_i.reset_n = !rst_g;
    m68k_0_i.vpa_n   = !(c_iack && c_as);
    m68k_0_i.avec_n  = 1'b1;
    m68k_0_i.cdis_n  = 1'b1;
    m68k_0_i.ipl_n   = irq4 ? 3'b011 : irq3 ? 3'b100 : irq2 ? 3'b101 : 3'b111;
    m68k_0_i.br_n    = 1'b1;
    m68k_0_i.bgack_n = 1'b1;
end

//--------------------------------------------------------------------------- sprites
assign pan_h_a      = xa[12:1];                     // one byte per word, on both data bytes
assign pan_h_we     = w_go && s_spr;
assign pan_h_d      = xbe[0] ? xw[7:0] : xw[15:8];
assign pan_copy     = vbl_start;
assign pan_flip     = flip ^ crt_flip;
assign pan_banks    = semi ? flags2[7:4] : 4'd2;     // 256 KB units
assign pan_fmt      = semi && !v_4in;
assign pan_base     = B_SPR;
assign row_req[2]    = pan_rr_req;
assign row_addr[2]   = pan_rr_addr;
genvar bi;
generate
    for (bi = 0; bi < 8; bi = bi + 1) begin : g_swap
        assign pan_rr_q[bi*8 +: 8] = sw34(toto, row_q[bi*8 +: 8]);
    end
endgenerate

//--------------------------------------------------------------------------- SemiCom: boot copy, protection MCU
// steps: 0 clear work RAM, 1 Z80 program 8000-BFFF -> block 0, 2 C000-CFFF -> block 1, 3 MCU program -> block 1 at 2000,
//        4 protection data -> work RAM F000 (finalttr 2000)
localparam logic [2:0] L_CLR = 3'd0, L_REQ = 3'd1, L_GNT = 3'd2, L_ROW = 3'd3, L_FILL = 3'd4, L_END = 3'd5;
logic  [2:0] lst, lsg, lk;
logic [10:0] lr;                                    // row in the step
logic [14:0] lc;
logic [63:0] lrow;
wire  [13:0] l_a = {lr, lk};
wire   [7:0] l_d = lrow[{lk, 3'b000} +: 8];
wire         l_w = ld_busy && lst == L_FILL;
wire  [10:0] l_last = lsg == 3'd1 ? 11'd2047 : lsg == 3'd2 ? 11'd511 : lsg == 3'd3 ? 11'd1023 : 11'd63;
assign ld_busy    = semi && lst != L_END;
assign row_req[1] = ld_busy && lst == L_REQ;
always_comb begin
    case (lsg)
        3'd1:    row_addr[1] = B_SND + {9'd0, 1'b1, v_4in, lr, 3'd0};        // 4in1boot: A14 inverted
        3'd2:    row_addr[1] = B_SND + {9'd0, 1'b1, !v_4in, lr, 3'd0};
        3'd3:    row_addr[1] = B_MCU + {11'd0, lr, 3'd0};
        default: row_addr[1] = B_PROT + {11'd0, lr, 3'd0};
    endcase
end
always_ff @(posedge clk) begin
    case (lst)
        L_CLR: begin
            lc <= lc + 15'd1;
            if (&lc) begin lst <= L_REQ; lsg <= 3'd1; lr <= 11'd0; end
        end
        L_REQ: lst <= L_GNT;
        L_GNT: if (row_gnt[1]) lst <= L_ROW;
        L_ROW: if (row_rdy[1]) begin lrow <= row_q; lk <= 3'd0; lst <= L_FILL; end
        L_FILL: begin
            lk <= lk + 3'd1;
            if (&lk) begin
                lr  <= lr + 11'd1;
                lst <= L_REQ;
                if (lr == l_last) begin
                    lr  <= 11'd0;
                    lsg <= lsg + 3'd1;
                    if (lsg == 3'd4 || (lsg == 3'd3 && !v_dat)) lst <= L_END;
                end
            end
        end
        default: ;
    endcase
    if (reset) begin lst <= L_CLR; lsg <= 3'd0; lc <= 15'd0; lr <= 11'd0; lk <= 3'd0; end
end

// MCU ports write the 68000's RAM: P2 = word 0-FF, P1 = high byte, P0 = low byte
wire         mw_h = v_mcu && !rst_g && mcs51_0_o.p_wr[1];
wire         mw_l = v_mcu && !rst_g && mcs51_0_o.p_wr[0];
wire  [14:0] mw_a = {3'b111, !v_hyp, 3'd0, mcs51_0_o.p2};                   // hyperpac E000, cookbib2 F000
always_comb begin
    mcs51_0_i        = '0;
    mcs51_0_i.rst    = rst_g || !v_mcu;
    mcs51_0_i.por    = rst_g || !v_mcu;
    mcs51_0_i.osc_ce = run && c3 == 2'd0;
    mcs51_0_i.rom_d  = pr_o[1].b_q;
    mcs51_0_i.x_di   = 8'hFF;
    mcs51_0_i.x_ack  = 1'b1;
    mcs51_0_i.p0_in  = 8'hFF;
    mcs51_0_i.p1_in  = 8'hFF;
    mcs51_0_i.p2_in  = 8'hFF;
    mcs51_0_i.p3_in  = 8'hFF;
end

//--------------------------------------------------------------------------- sound: Z80 + YM3812 (SemiCom YM2151 + OKI)
wire [15:0] sa   = z80_0_o.a;
wire        s_mr = !z80_0_o.mreq_n && z80_0_o.rfsh_n;
wire        s_wr = !z80_0_o.wr_n;
wire        s_rd = !z80_0_o.rd_n;
wire        s_io = !z80_0_o.iorq_n && z80_0_o.m1_n;
wire        s_ym = !semi && s_io && sa[7:1] == 7'd1;
wire        s_lt = !semi && s_io && sa[7:0] == 8'h04;
wire        s_mf = semi && s_mr && sa[15:4] == 12'hF00;     // F000-1 YM2151, F002 OKI, F008 latch
wire        s_opm = s_mf && sa[3:1] == 3'd0;
wire        s_oki = s_mf && sa[3:0] == 4'd2;
logic       lt_rd;
always_ff @(posedge clk) begin
    lt_rd <= s_lt && s_rd;
    if (lt_rd && !(s_lt && s_rd)) nmi <= 1'b0;      // cleared when the read ends
    if (s_lt && s_wr) lat1 <= z80_0_o.dout;
    if (w_go && s_lat && xbe[0]) begin lat0 <= xw[7:0]; nmi <= !semi; end
    if (rst_g) begin nmi <= 1'b0; lt_rd <= 1'b0; lat0 <= 8'd0; lat1 <= 8'd0; end
end
logic [7:0] s_di;
always_comb begin
    s_di = 8'hFF;
    if (semi) begin
        s_di = 8'h00;
        if (s_mr) case (sa[15:12])
            4'h8, 4'h9, 4'hA, 4'hB: s_di = pr_o[0].a_q;
            4'hC:    s_di = pr_o[1].a_q;
            4'hD:    s_di = !sa[11] ? pr_o[2].b_q : 8'h00;
            4'hF:    s_di = s_opm ? ym2151_0_o.dout : s_oki ? okim6295_0_o.dout : (s_mf && sa[3:0] == 4'd8) ? lat0 : 8'h00;
            default: s_di = !sa[15] ? snd_d : 8'h00;
        endcase
    end
    else if (s_mr) s_di = !sa[15] ? sw34(toto, snd_d) : sa[14:11] == 4'd0 ? pr_o[2].b_q : 8'h00;
    else if (s_ym) s_di = ym3526_0_o.dout;
    else if (s_lt) s_di = lat0;
    else if (s_io) s_di = 8'h00;
end
assign snd_a = {sa[14] ^ v_4in, sa[13:0]};

always_comb begin
    z80_0_i         = '0;
    z80_0_i.reset_n = !rst_g;
    z80_0_i.ce      = zce;
    z80_0_i.wait_n  = 1'b1;
    z80_0_i.int_n   = semi ? ym2151_0_o.irq_n : ym3526_0_o.irq_n;
    z80_0_i.nmi_n   = !nmi;
    z80_0_i.busrq_n = 1'b1;
    z80_0_i.di      = s_di;

    ym3526_0_i      = '0;
    ym3526_0_i.rst  = rst_g || semi;
    ym3526_0_i.ce   = yce;
    ym3526_0_i.cs_n = !(s_ym && s_wr);
    ym3526_0_i.we_n = !(s_ym && s_wr);
    ym3526_0_i.rd_n = 1'b1;
    ym3526_0_i.a0   = sa[0];
    ym3526_0_i.din  = z80_0_o.dout;
    ym3526_0_i.ic_n = !rst_g;
    ym3526_0_i.opl2 = 1'b1;
end

logic oki_wd;
always_ff @(posedge clk) oki_wd <= s_oki && s_wr;
assign byte_en   = semi && !rst_g && okim6295_0_o.rom_rd;
assign byte_addr = B_OKI + {7'd0, okim6295_0_o.rom_addr};
always_comb begin
    ym2151_0_i      = '0;
    ym2151_0_i.rst  = rst_g || !semi;
    ym2151_0_i.ce   = zce;
    ym2151_0_i.cs_n = !(s_opm && s_wr);
    ym2151_0_i.we_n = !(s_opm && s_wr);
    ym2151_0_i.rd_n = 1'b1;
    ym2151_0_i.a0   = sa[0];
    ym2151_0_i.din  = z80_0_o.dout;
    ym2151_0_i.ic_n = !rst_g;

    okim6295_0_i          = '0;
    okim6295_0_i.reset    = rst_g || !semi;
    okim6295_0_i.cen      = run && c48 == 6'd0;
    okim6295_0_i.pin7     = 1'b1;
    okim6295_0_i.wr       = s_oki && s_wr && !oki_wd;
    okim6295_0_i.din      = z80_0_o.dout;
    okim6295_0_i.rom_data = byte_q;
    okim6295_0_i.rom_ok   = byte_rdy;
end

// Mix: YM2151 both channels x 0.10 + OKI x 1.0 (finalttr 0.08 / 0.4); OKI full scale = sample / 2
logic signed [27:0] m_ym, m_ok;
logic signed [19:0] m_sum;
logic signed [15:0] m_out;
wire  signed [27:0] ym_x = 28'(ym2151_0_o.left) + 28'(ym2151_0_o.right);
wire  signed [27:0] ok_x = 28'($signed(okim6295_0_o.sample[19:1]));
always_ff @(posedge clk) begin
    m_ym  <= v_ftt ? (ym_x <<< 6) + (ym_x <<< 4) + (ym_x <<< 1) : (ym_x <<< 6) + (ym_x <<< 5) + (ym_x <<< 2) + (ym_x <<< 1);
    m_ok  <= v_ftt ? (ok_x <<< 8) + (ok_x <<< 7) + (ok_x <<< 4) + (ok_x <<< 3) + (ok_x <<< 1) : ok_x;
    m_sum <= 20'(m_ym >>> 10) + (v_ftt ? 20'(m_ok >>> 10) : 20'(m_ok));
    m_out <= m_sum > 20'sd32767 ? 16'sh7FFF : m_sum < -20'sd32768 ? 16'sh8000 : m_sum[15:0];
end
assign audio = semi ? m_out : ym3526_0_o.snd;

//--------------------------------------------------------------------------- RAM pool (blocks 13 / 14: program cache)
always_comb begin
    pr_i[12:0]      = '0;
    pr_i[16:15]     = '0;
    pr_i[0].a_addr  = {3'd0, xa[13:1]};          pr_i[0].a_d  = xw[15:8];        pr_i[0].a_we  = w_go && s_ram && xbe[1];
    pr_i[1].a_addr  = {3'd0, xa[13:1]};          pr_i[1].a_d  = xw[7:0];         pr_i[1].a_we  = w_go && s_ram && xbe[0];
    pr_i[0].b_addr  = {3'd0, hs_address[13:1]};  pr_i[0].b_d  = hs_data_in;      pr_i[0].b_we  = hs_write && !hs_address[0];
    pr_i[1].b_addr  = {3'd0, hs_address[13:1]};  pr_i[1].b_d  = hs_data_in;      pr_i[1].b_we  = hs_write &&  hs_address[0];
    pr_i[2].b_addr  = {5'd0, sa[10:0]};          pr_i[2].b_d  = z80_0_o.dout;    pr_i[2].b_we  = s_mr && s_wr && sa[15:11] == (semi ? 5'b11010 : 5'b10000);
    pr_i[5].a_addr  = {8'd0, xa[8:1]};           pr_i[5].a_d  = xw[15:8];        pr_i[5].a_we  = w_go && s_pal && xbe[1];
    pr_i[6].a_addr  = {8'd0, xa[8:1]};           pr_i[6].a_d  = xw[7:0];         pr_i[6].a_we  = w_go && s_pal && xbe[0];
    pr_i[5].b_addr  = {8'd0, pb_a};
    pr_i[6].b_addr  = {8'd0, pb_a};
    pr_i[7].a_addr  = {4'd0, pan_va_a};          pr_i[7].a_d  = pan_va_d;        pr_i[7].a_we  = pan_va_we;
    pr_i[7].b_addr  = {4'd0, pan_vb_a};
    pr_i[8].a_addr  = {7'd0, pan_lw_a[8:0]};     pr_i[8].a_d  = pan_lx_d;        pr_i[8].a_we  = pan_lx_we;
    pr_i[8].b_addr  = {7'd0, pan_lr_a[8:0]};
    pr_i[9].a_addr  = {7'd0, !lb_bank, pan_lb_a};  pr_i[9].a_d = pan_lb_d;       pr_i[9].a_we  = pan_lb_we;
    pr_i[9].b_addr  = {7'd0, lb_bank, h[7:0]};   pr_i[9].b_we = dv == 3'd3 && show;
    pr_i[11].a_addr = {6'd0, pan_lw_a};          pr_i[11].a_d = pan_lw_d[15:8];  pr_i[11].a_we = pan_lw_we;
    pr_i[12].a_addr = {6'd0, pan_lw_a};          pr_i[12].a_d = pan_lw_d[7:0];   pr_i[12].a_we = pan_lw_we;
    pr_i[11].b_addr = {6'd0, pan_lr_a};
    pr_i[12].b_addr = {6'd0, pan_lr_a};
    if (semi) begin                                 // 0 / 1 = programs, 3 / 4 = work RAM
        pr_i[0]        = '0;
        pr_i[1]        = '0;
        pr_i[0].a_addr = {2'd0, l_w ? l_a : sa[13:0]};
        pr_i[0].a_d    = l_d;
        pr_i[0].a_we   = l_w && lsg == 3'd1;
        pr_i[1].a_addr = {2'd0, l_w ? {lsg == 3'd3, l_a[12:0]} : {2'b00, sa[11:0]}};
        pr_i[1].a_d    = l_d;
        pr_i[1].a_we   = l_w && (lsg == 3'd2 || lsg == 3'd3);
        pr_i[1].b_addr = {3'b001, mcs51_0_o.rom_a[12:0]};
        pr_i[3].a_addr = {1'b0, xa[15:1]};  pr_i[3].a_d = xw[15:8];  pr_i[3].a_we = w_go && s_ram && xbe[1];
        pr_i[4].a_addr = {1'b0, xa[15:1]};  pr_i[4].a_d = xw[7:0];   pr_i[4].a_we = w_go && s_ram && xbe[0];
        if (ld_busy) begin
            pr_i[3].a_addr = lst == L_CLR ? {1'b0, lc} : {1'b0, v_ftt ? 7'b0010000 : 7'b1111000, l_a[8:1]};
            pr_i[4].a_addr = pr_i[3].a_addr;
            pr_i[3].a_d    = lst == L_CLR ? 8'd0 : l_d;
            pr_i[4].a_d    = lst == L_CLR ? 8'd0 : l_d;
            pr_i[3].a_we   = lst == L_CLR || (l_w && lsg == 3'd4 && !l_a[0]);
            pr_i[4].a_we   = lst == L_CLR || (l_w && lsg == 3'd4 &&  l_a[0]);
        end
        pr_i[3].b_addr = {1'b0, mw_h || mw_l ? mw_a : hs_address[15:1]};
        pr_i[4].b_addr = pr_i[3].b_addr;
        pr_i[3].b_d    = mw_h ? mcs51_0_o.p1 : hs_data_in;
        pr_i[4].b_d    = mw_l ? mcs51_0_o.p0 : hs_data_in;
        pr_i[3].b_we   = mw_h || (!mw_l && hs_write && !hs_address[0]);
        pr_i[4].b_we   = mw_l || (!mw_h && hs_write &&  hs_address[0]);
    end
end
logic hs_lo;
always_ff @(posedge clk) hs_lo <= hs_address[0];
assign hs_data_out = semi ? (hs_lo ? pr_o[4].b_q : pr_o[3].b_q) : (hs_lo ? pr_o[1].b_q : pr_o[0].b_q);

endmodule
