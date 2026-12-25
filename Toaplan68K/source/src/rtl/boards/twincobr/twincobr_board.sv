//============================================================================
//  twincobr_board - Flying Shark (9), Twin Cobra 10 MHz (10) / 7 MHz (11, Gulf War II), Flying Shark bootleg with 8741 (12),
//  Flyin' Shark bootleg (13). Copyright (C) 2026 Rodimus
//
//  Based on MAME toaplan/twincobr.cpp (Quench, BSD-3-Clause)
//  Based on MAME toaplan/twincobr_m.cpp (Quench, BSD-3-Clause)
//  Based on MAME toaplan/twincobr_v.cpp (Quench, BSD-3-Clause)
//
//  HD6845S not instanced: it only makes the raster (446 x 286, 320 x 240 shown), which the video controller gives.
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
//  documentation files (the "Software"), to deal in the Software without restriction, including without limitation the
//  rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit
//  persons to whom the Software is furnished to do so, subject to the following conditions:
//  The above copyright notice and this permission notice shall be included in all copies or substantial portions of the
//  Software. THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED.
//============================================================================
module twincobr_board
(
    input  logic        clk,                        // 70 MHz
    input  logic        reset,
    input  logic        pause,
    input  logic  [7:0] variant,
    input  logic        vbl_low,                    // vblank status bit active low (Gulf War II)
    output logic        ce_pix,
    input  logic [47:0] in_ports,                   // P1, P2, SYSTEM, DSWA, DSWB, VBLANK (coins / start on fshark)

    output chip_pool_pkg::m68k_i_t   m68k_0_i,
    output logic                     m68k_0_cen_p,
    output logic                     m68k_0_cen_n,
    input  chip_pool_pkg::m68k_o_t   m68k_0_o,
    output chip_pool_pkg::z80r_i_t   z80_0_i,
    input  chip_pool_pkg::z80r_o_t   z80_0_o,
    output chip_pool_pkg::ym3526_i_t ym3526_0_i,
    input  chip_pool_pkg::ym3526_o_t ym3526_0_o,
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

localparam logic [24:0] B_MAIN = 25'h010000, B_FG = 25'h100000, B_BG = 25'h140000, B_TX = 25'h160000, B_SPR = 25'h200000;

wire v_tc = variant == 8'd10 || variant == 8'd11;   // Twin Cobra control latch / 8192 foreground tiles

//--------------------------------------------------------------------------- clocks
wire        run = !pause;
logic [3:0] cm;                                     // 68000: 10 MHz (/7) or 7 MHz (/10)
logic [4:0] c20;
always_ff @(posedge clk) begin
    cm  <= (reset || cm == (variant == 8'd10 ? 4'd6 : 4'd9)) ? 4'd0 : cm + 4'd1;
    c20 <= (reset || c20 == 5'd19) ? 5'd0 : c20 + 5'd1;
end
assign m68k_0_cen_p = run && cm == 4'd0;
assign m68k_0_cen_n = run && cm == (variant == 8'd10 ? 4'd4 : 4'd5);
wire   sce = run && c20 == 5'd0;                    // Z80, YM3812 3.5 MHz; DSP machine cycle (14 MHz / 4)

//--------------------------------------------------------------------------- 68000 bus (shared with the DSP)
wire [23:1] ca     = m68k_0_o.a[23:1];
wire        c_as   = !m68k_0_o.as_n;
wire        c_ds   = !m68k_0_o.uds_n || !m68k_0_o.lds_n;
wire        c_iack = m68k_0_o.fc == 3'b111;

localparam logic [3:0] R_NONE = 4'd0, R_ROM = 4'd1, R_RAM = 4'd2, R_SPR = 4'd3, R_PAL = 4'd4, R_SCR = 4'd5, R_IO = 4'd6,
                       R_SH = 4'd7, R_VD = 4'd8;
function automatic logic [3:0] region(input logic [23:12] a);
    region = R_NONE;
    if (a[23:19] == 5'd0) case (a[18:16])
        3'd0, 3'd1, 3'd2: region = R_ROM;
        3'd3: region = a[15:14] == 2'd0 ? R_RAM : R_NONE;
        3'd4: region = a[15:12] == 4'd0 ? R_SPR : R_NONE;
        3'd5: region = a[15:12] == 4'd0 ? R_PAL : R_NONE;
        3'd7: case (a[15:12])
            4'h0, 4'h2, 4'h4: region = R_SCR;
            4'h8: region = R_IO;
            4'hA: region = R_SH;
            4'hE: region = R_VD;
            default: ;
        endcase
        default: ;
    endcase
endfunction

localparam logic [2:0] A_IDLE = 3'd0, A_ROM = 3'd1, A_GO = 3'd2, A_RD = 3'd3, A_DONE = 3'd4;
logic  [2:0] ast;
logic  [3:0] xr;
logic        xdsp, dack;
logic [23:1] xa;
logic  [1:0] xbe;
logic        xrw;
logic [15:0] xw, mrd;
logic        pcq, pcd;
logic [15:0] pcqd;
wire   [3:0] cr = region(ca[23:12]);
wire         go = ast == A_GO && !(xr == R_SPR && scu_0_o.busy);

t68k_pcache pcache
(
    .clk(clk), .reset(reset), .base(B_MAIN), .req(pcq), .wa({1'b0, xa[18:1]}), .done(pcd), .q(pcqd),
    .dr_req(row_req[0]), .dr_addr(row_addr[0]), .dr_gnt(row_gnt[0]), .dr_rdy(row_rdy[0]), .dr_q(row_q),
    .pr_i(pr_i[14:13]), .pr_o(pr_o[14:13])
);

// 078008 bit 7: 1 in vblank, Gulf War II: 0 in vblank
wire vbl_b = vctrl_0_o.vblank ^ vbl_low;
wire [7:0] io_q = xa[3:1] == 3'd0 ? in_ports[31:24] : xa[3:1] == 3'd1 ? in_ports[39:32] : xa[3:1] == 3'd2 ? in_ports[7:0] :
                  xa[3:1] == 3'd3 ? in_ports[15:8]  : xa[3:1] == 3'd4 ? {vbl_b, in_ports[46:40]} : 8'h00;

always_ff @(posedge clk) begin
    pcq  <= 1'b0;
    dack <= 1'b0;
    case (ast)
        A_IDLE: if (c_as && c_ds && !c_iack) begin
            xa   <= ca;
            xbe  <= {!m68k_0_o.uds_n, !m68k_0_o.lds_n};
            xrw  <= m68k_0_o.rw;
            xw   <= m68k_0_o.d[15:0];
            xr   <= cr;
            xdsp <= 1'b0;
            pcq  <= cr == R_ROM && m68k_0_o.rw;
            ast  <= (cr == R_ROM && m68k_0_o.rw) ? A_ROM : A_GO;
        end else if (dsp_0_o.hb_req && !dack) begin  // segments 3 / 4 / 5 = work RAM, sprites, palette
            xa   <= {5'd0, dsp_0_o.hb_seg, 2'd0, dsp_0_o.hb_a};
            xbe  <= 2'b11;
            xrw  <= !dsp_0_o.hb_we;
            xw   <= dsp_0_o.hb_d;
            xr   <= dsp_0_o.hb_seg == 3'd3 ? R_RAM : (dsp_0_o.hb_seg == 3'd4 && dsp_0_o.hb_a[12:11] == 2'd0) ? R_SPR :
                    (dsp_0_o.hb_seg == 3'd5 && dsp_0_o.hb_a[12:11] == 2'd0) ? R_PAL : R_NONE;
            xdsp <= 1'b1;
            ast  <= A_GO;
        end
        A_ROM: if (pcd) begin mrd <= pcqd; ast <= A_DONE; end
        A_GO:  if (go) ast <= A_RD;
        A_RD: begin
            case (xr)
                R_RAM:   mrd <= {pr_o[0].a_q, pr_o[1].a_q};
                R_SPR:   mrd <= scu_0_o.h_q;
                R_PAL:   mrd <= {pr_o[5].a_q, pr_o[6].a_q};
                R_VD:    mrd <= {pr_o[3].a_q, pr_o[4].a_q};
                R_SH:    mrd <= {8'h00, pr_o[2].a_q};
                R_IO:    mrd <= {8'h00, io_q};
                default: mrd <= 16'h0000;
            endcase
            dack <= xdsp;
            ast  <= xdsp ? A_IDLE : A_DONE;
        end
        default: if (!c_as || !c_ds) ast <= A_IDLE;
    endcase
    if (reset) begin ast <= A_IDLE; xdsp <= 1'b0; end
end

// scroll and video RAM pointers (07x000 x, 07x002 y, 07x004 pointer): text 0, background 2, foreground 4
logic  [2:0][8:0] scx, scy;                         // [0] background, [1] foreground, [2] text
logic [10:0] p_tx;
logic [11:0] p_bg, p_fg;
wire   [1:0] lsel = xa[14:13] == 2'd0 ? 2'd2 : xa[14:13] == 2'd1 ? 2'd0 : 2'd1;
function automatic logic [15:0] wr16(input logic [15:0] o, input logic [15:0] d, input logic [1:0] be);
    wr16 = {be[1] ? d[15:8] : o[15:8], be[0] ? d[7:0] : o[7:0]};
endfunction
// control latches: 07800C (D3-1 = bit, D0 = value) and the coin latch 07800A (bit 0 = DSP on the Flying Shark boards)
logic        inten, flip, bg_bank, fg_bank, disp;
wire         lat_w = go && xr == R_IO && !xrw && xbe[0] && !xdsp;
wire         ml_w  = lat_w && xa[3:1] == 3'd6;
wire         cl_w  = lat_w && xa[3:1] == 3'd5;
always_ff @(posedge clk) begin
    if (go && xr == R_SCR && !xrw) case (xa[2:1])
        2'd0: scx[lsel] <= 9'(wr16({7'd0, scx[lsel]}, xw, xbe));
        2'd1: scy[lsel] <= 9'(wr16({7'd0, scy[lsel]}, xw, xbe));
        2'd2: case (lsel)
            2'd2:    p_tx <= 11'(wr16({5'd0, p_tx}, xw, xbe));
            2'd0:    p_bg <= 12'(wr16({4'd0, p_bg}, xw, xbe));
            default: p_fg <= 12'(wr16({4'd0, p_fg}, xw, xbe));
        endcase
        default: ;
    endcase
    if (ml_w) case (xw[3:1])
        3'd2: inten   <= xw[0];
        3'd3: flip    <= xw[0];
        3'd4: bg_bank <= xw[0];
        3'd5: fg_bank <= xw[0];
        3'd7: disp    <= xw[0];
        default: ;
    endcase
    if (reset || !m68k_0_o.reset_n) begin inten <= 1'b0; flip <= 1'b0; bg_bank <= 1'b0; fg_bank <= 1'b0; disp <= 1'b0; end
    if (reset) begin scx <= '0; scy <= '0; p_tx <= 11'd0; p_bg <= 12'd0; p_fg <= 12'd0; end
end
wire [13:0] vd_a = xa[2:1] == 2'd0 ? {3'b110, p_tx} : xa[2:1] == 2'd1 ? {1'b0, bg_bank, p_bg} : {2'b10, p_fg};

always_comb begin
    dsp_0_i          = '0;
    dsp_0_i.rst      = reset;
    dsp_0_i.ce       = sce;
    dsp_0_i.on_we    = v_tc ? (ml_w && xw[3:1] == 3'd6) : (cl_w && xw[3:1] == 3'd0);
    dsp_0_i.on       = xw[0];
    dsp_0_i.exec_seg = 3'd3;
    dsp_0_i.hb_q     = mrd;
    dsp_0_i.hb_ack   = dack;
    dsp_0_i.ram_q    = {pr_o[15].a_q, pr_o[16].a_q};
end

// interrupt 4: set at vblank while enabled, cleared by disabling it
logic irq4;
always_ff @(posedge clk) begin
    if (vctrl_0_o.vbl_start && inten) irq4 <= 1'b1;
    if (reset || !inten) irq4 <= 1'b0;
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
    m68k_0_i.ipl_n   = irq4 ? 3'b011 : 3'b111;
    m68k_0_i.br_n    = 1'b1;
    m68k_0_i.bgack_n = 1'b1;
end

//--------------------------------------------------------------------------- video
logic [13:0] tr_a, tl_d;
logic  [8:0] tl_a;
logic        tl_we;
tc_tiles tiles
(
    .clk(clk), .reset(reset), .scx(scx), .scy(scy), .flip(flip), .bg_bank(bg_bank), .fg_bank(fg_bank && v_tc),
    .b_bg(B_BG), .b_fg(B_FG), .b_tx(B_TX), .ra_a(tr_a), .ra_q({pr_o[3].b_q, pr_o[4].b_q}),
    .ls(vctrl_0_o.ls), .ly(vctrl_0_o.ly), .rr_req(row_req[1]), .rr_addr(row_addr[1]), .rr_gnt(row_gnt[1]),
    .rr_rdy(row_rdy[1]), .rr_q(row_q), .lb_a(tl_a), .lb_we(tl_we), .lb_d(tl_d), .late()
);

always_comb begin
    scu_0_i        = '0;
    scu_0_i.rst    = reset;
    scu_0_i.h_a    = xa[11:1];
    scu_0_i.h_we   = (go && xr == R_SPR && !xrw) ? xbe : 2'b00;
    scu_0_i.h_d    = xw;
    scu_0_i.copy   = vctrl_0_o.vbl_start;
    scu_0_i.ha_q   = {pr_o[7].a_q, pr_o[8].a_q};
    scu_0_i.ra_q   = {pr_o[7].b_q, pr_o[8].b_q};
    scu_0_i.xofs   = v_tc ? 6'd31 : 6'd32;
    scu_0_i.xofs_f = v_tc ? 6'd15 : 6'd14;
    scu_0_i.mirror = flip;
    scu_0_i.base   = B_SPR;
    scu_0_i.ls     = vctrl_0_o.ls;
    scu_0_i.ly     = vctrl_0_o.ly;
    scu_0_i.rr_gnt = row_gnt[2];
    scu_0_i.rr_rdy = row_rdy[2];
    scu_0_i.rr_q   = row_q;
    scu_0_i.lb_q   = pr_o[9].a_q[6];

    vctrl_0_i       = '0;
    vctrl_0_i.rst   = reset;
    vctrl_0_i.pb_q  = {pr_o[5].b_q[6:0], pr_o[6].b_q};
    vctrl_0_i.htot  = 9'd446;
    vctrl_0_i.vtot  = 9'd286;
    vctrl_0_i.flip  = flip ^ crt_flip;
    vctrl_0_i.h_adj = h_adj;
    vctrl_0_i.v_adj = v_adj;
    vctrl_0_i.lt_q  = {pr_o[11].b_q[5:0], pr_o[12].b_q};
    vctrl_0_i.ls_q  = {pr_o[9].b_q[6:0], pr_o[10].b_q};
end
assign row_req[2]  = scu_0_o.rr_req;
assign row_addr[2] = scu_0_o.rr_addr;

assign ce_pix       = vctrl_0_o.ce_pix;
assign video_r      = disp ? vctrl_0_o.r : 8'd0;
assign video_g      = disp ? vctrl_0_o.g : 8'd0;
assign video_b      = disp ? vctrl_0_o.b : 8'd0;
assign video_hs     = vctrl_0_o.hs;
assign video_vs     = vctrl_0_o.vs;
assign video_hblank = vctrl_0_o.hbl;
assign video_vblank = vctrl_0_o.vbl;

//--------------------------------------------------------------------------- sound: Z80 + YM3812 (fnshark YM3526)
wire [15:0] sa   = z80_0_o.a;
wire        s_mr = !z80_0_o.mreq_n && z80_0_o.rfsh_n;
wire        s_wr = !z80_0_o.wr_n;
wire        s_io = !z80_0_o.iorq_n && z80_0_o.m1_n;
wire        s_ym = s_io && sa[7:1] == 7'd0;
logic [7:0] s_di;
always_comb begin
    s_di = 8'hFF;
    if (s_mr) s_di = !sa[15] ? snd_d : sa[14:11] == 4'd0 ? pr_o[2].b_q : 8'h00;
    else if (s_io) case (sa[7:0])
        8'h00, 8'h01: s_di = ym3526_0_o.dout;
        8'h10:   s_di = in_ports[23:16];
        8'h40:   s_di = in_ports[31:24];
        8'h50:   s_di = in_ports[39:32];
        default: s_di = 8'h00;
    endcase
end
assign snd_a = sa[14:0];

always_comb begin
    z80_0_i         = '0;
    z80_0_i.reset_n = !reset;
    z80_0_i.ce      = sce;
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
    ym3526_0_i.a0   = sa[0];
    ym3526_0_i.din  = z80_0_o.dout;
    ym3526_0_i.ic_n = !reset;
    ym3526_0_i.opl2 = variant != 8'd13;
end
assign audio = ym3526_0_o.snd;

//--------------------------------------------------------------------------- RAM pool (blocks 13 / 14: program cache)
wire ram_we = go && xr == R_RAM && !xrw;
wire vd_we  = go && xr == R_VD  && !xrw && xa[2:1] != 2'd3;
wire pal_we = go && xr == R_PAL && !xrw;
wire bdr    = !vctrl_0_o.lb_bank;                    // buffer being drawn
always_comb begin
    pr_i[12:0]     = '0;
    pr_i[16:15]    = '0;
    pr_i[0].a_addr = {3'd0, xa[13:1]};       pr_i[0].a_d = xw[15:8];        pr_i[0].a_we = ram_we && xbe[1];
    pr_i[1].a_addr = {3'd0, xa[13:1]};       pr_i[1].a_d = xw[7:0];         pr_i[1].a_we = ram_we && xbe[0];
    pr_i[0].b_addr = {3'd0, hs_address[13:1]};  pr_i[0].b_d = hs_data_in;   pr_i[0].b_we = hs_write && !hs_address[0];
    pr_i[1].b_addr = {3'd0, hs_address[13:1]};  pr_i[1].b_d = hs_data_in;   pr_i[1].b_we = hs_write &&  hs_address[0];
    pr_i[2].a_addr = {5'd0, xa[11:1]};       pr_i[2].a_d = xw[7:0];         pr_i[2].a_we = go && xr == R_SH && !xrw && xbe[0];
    pr_i[2].b_addr = {5'd0, sa[10:0]};       pr_i[2].b_d = z80_0_o.dout;    pr_i[2].b_we = s_mr && s_wr && sa[15:11] == 5'b10000;
    pr_i[3].a_addr = {2'd0, vd_a};           pr_i[3].a_d = xw[15:8];        pr_i[3].a_we = vd_we && xbe[1];
    pr_i[4].a_addr = {2'd0, vd_a};           pr_i[4].a_d = xw[7:0];         pr_i[4].a_we = vd_we && xbe[0];
    pr_i[3].b_addr = {2'd0, tr_a};
    pr_i[4].b_addr = {2'd0, tr_a};
    pr_i[5].a_addr = {5'd0, xa[11:1]};       pr_i[5].a_d = xw[15:8];        pr_i[5].a_we = pal_we && xbe[1];
    pr_i[6].a_addr = {5'd0, xa[11:1]};       pr_i[6].a_d = xw[7:0];         pr_i[6].a_we = pal_we && xbe[0];
    pr_i[5].b_addr = {5'd0, !vctrl_0_o.pb_a[10], vctrl_0_o.pb_a[9:0]};       // sprites 000-3FF, tiles 400-6FF
    pr_i[6].b_addr = {5'd0, !vctrl_0_o.pb_a[10], vctrl_0_o.pb_a[9:0]};
    pr_i[7].a_addr = {4'd0, scu_0_o.ha_a};   pr_i[7].a_d = scu_0_o.ha_d[15:8];  pr_i[7].a_we = scu_0_o.ha_we[1];
    pr_i[8].a_addr = {4'd0, scu_0_o.ha_a};   pr_i[8].a_d = scu_0_o.ha_d[7:0];   pr_i[8].a_we = scu_0_o.ha_we[0];
    pr_i[7].b_addr = {4'd0, scu_0_o.ra_a};
    pr_i[8].b_addr = {4'd0, scu_0_o.ra_a};
    pr_i[9].a_addr  = {6'd0, bdr, scu_0_o.lb_a};  pr_i[9].a_d  = {1'b0, scu_0_o.lb_d[14:8]};  pr_i[9].a_we  = scu_0_o.lb_we;
    pr_i[10].a_addr = {6'd0, bdr, scu_0_o.lb_a};  pr_i[10].a_d = scu_0_o.lb_d[7:0];           pr_i[10].a_we = scu_0_o.lb_we;
    pr_i[9].b_addr  = {6'd0, !bdr, vctrl_0_o.lb_a};  pr_i[9].b_we  = vctrl_0_o.lb_clr;
    pr_i[10].b_addr = {6'd0, !bdr, vctrl_0_o.lb_a};  pr_i[10].b_we = vctrl_0_o.lb_clr;
    pr_i[11].a_addr = {6'd0, bdr, tl_a};     pr_i[11].a_d = {2'd0, tl_d[13:8]};  pr_i[11].a_we = tl_we;
    pr_i[12].a_addr = {6'd0, bdr, tl_a};     pr_i[12].a_d = tl_d[7:0];           pr_i[12].a_we = tl_we;
    pr_i[11].b_addr = {6'd0, !bdr, vctrl_0_o.lb_a};
    pr_i[12].b_addr = {6'd0, !bdr, vctrl_0_o.lb_a};
    pr_i[15].a_addr = {8'd0, dsp_0_o.ram_a};  pr_i[15].a_d = dsp_0_o.ram_d[15:8];  pr_i[15].a_we = dsp_0_o.ram_we;
    pr_i[16].a_addr = {8'd0, dsp_0_o.ram_a};  pr_i[16].a_d = dsp_0_o.ram_d[7:0];   pr_i[16].a_we = dsp_0_o.ram_we;
end
logic hs_lo;
always_ff @(posedge clk) hs_lo <= hs_address[0];
assign hs_data_out = hs_lo ? pr_o[1].b_q : pr_o[0].b_q;

endmodule
