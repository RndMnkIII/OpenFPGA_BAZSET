//============================================================================
//  dd_board - Double Dragon, its bootlegs and the games converted from it
//  Copyright (C) 2026 Rodimus
//  Based on MAME ddragon.cpp (BSD-3-Clause, Philip Bennett, Carlos A. Lozano, Rob Rosenbrock, Phil Stroffolino, Ernesto Corvi, David Haywood, R. Belmont)
//
//  RAM pool: 0 work (B hiscore), 1 sound, 2 sprite CPU (bootlegs), 3 text, 4 background, 5 shared (A main, B sprite CPU),
//  6 sprites, 7 palette. ROM readers: 0 main, 2 sound, 3 sprite CPU.
//============================================================================

module dd_board
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    input  logic        ce_3m58,
    input  logic  [7:0] opt,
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
    output chip_pool_pkg::mc68705p3_i_t mc68705p3_0_i,
    input  chip_pool_pkg::mc68705p3_o_t mc68705p3_0_o,
    output chip_pool_pkg::ym2151_i_t ym2151_0_i,
    input  chip_pool_pkg::ym2151_o_t ym2151_0_o,
    output chip_pool_pkg::msm5205_i_t msm5205_0_i,
    input  chip_pool_pkg::msm5205_o_t msm5205_0_o,
    output chip_pool_pkg::msm5205_i_t msm5205_1_i,
    input  chip_pool_pkg::msm5205_o_t msm5205_1_o,

    output logic  [3:0][17:0] rom_a,
    input  logic  [3:0] [7:0] rom_d,
    output logic        ddr_byte_en,
    output logic [24:0] ddr_byte_addr,
    input  logic  [7:0] ddr_byte_q,
    input  logic        ddr_byte_rdy,

    output tn_pkg::vid_i_t vid_i,
    input  tn_pkg::vid_o_t vid_o,

    output logic signed [15:0] audio,

    input  logic [15:0] hs_address,
    input  logic  [7:0] hs_data_in,
    output logic  [7:0] hs_data_out,
    input  logic        hs_write,

    output ram_pool_pkg::pram_i_t [9:0] pr_i,
    input  ram_pool_pkg::pram_o_t [9:0] pr_o
);

wire sub_y0   = opt[1:0] == 2'd0;
wire sub_6309 = opt[1:0] == 2'd1;
wire sub_6803 = opt[1:0] == 2'd2;
wire sub_none = opt[1:0] == 2'd3;
wire has_mcu  = opt[2];
wire toffy    = opt[3];
wire crypt    = opt[4];
wire tstrike  = opt[7];

// ------------------------------------------------------------------ clocks: E 3 MHz = 16 clk, 1.5 MHz = 32, 6 MHz = 8, 4 MHz = 12
logic [4:0] div;
logic [3:0] div12;
wire        run  = !pause;
wire        ce6m = run && div[2:0] == 3'd7;
wire        ce4m = run && div12 == 4'd11;
always_ff @(posedge clk) begin
    if (reset) begin
        div   <= '0;
        div12 <= '0;
    end else if (run) begin
        div   <= div + 5'd1;
        div12 <= div12 == 4'd11 ? 4'd0 : div12 + 4'd1;
    end
end

// ------------------------------------------------------------------ main CPU
logic [7:0] mq, mq_r, cdi, cdi_r, sq, sq_r;     // CPU data in, registered: the CPUs take it at E fall
always_ff @(posedge clk) begin
    mq_r  <= mq;
    cdi_r <= cdi;
    sq_r  <= sq;
end
wire [15:0] ma  = m6809_0_o.a;
wire  [7:0] md  = m6809_0_o.dout;
wire        mst = run && div[3:0] == 4'd14 && m6809_0_o.drive;
wire        mwr = mst && !m6809_0_o.rw;
wire        io  = ma[15:8] == 8'h38;
logic [7:0] ctl, sxl, syl;
logic       nmi, firq, irq, snd_irq, sub_nmi, vc3_q, vb_q;
logic [7:0] latch;
wire        sub_irq_ck, sub_nmi_clr, snd_rd, free;

assign m6809_0_i.reset_n   = !reset;
assign m6809_0_i.halt_n    = 1'b1;
assign m6809_0_i.cen4      = 1'b0;
assign m6809_0_i.e         = div[3];
assign m6809_0_i.q         = div[3] ^ div[2];
assign m6809_0_i.nmi_n     = !nmi;
assign m6809_0_i.firq_n    = !firq;
assign m6809_0_i.irq_n     = !irq;
assign m6809_0_i.mrdy      = 1'b1;
assign m6809_0_i.dmabreq_n = 1'b1;
assign m6809_0_i.tsc       = 1'b0;

wire  [2:0] bank   = toffy ? {2'b00, ctl[5]} : ctl[7:5];
wire        mcu_bk = has_mcu && bank == 3'd4;
wire        nobank = bank >= 3'd6;
assign rom_a[0] = {1'b0, ma[15] ? {2'b00, ma[14:0]} : {bank + 3'd2, ma[13:0]}};
wire  [7:0] prg = crypt ? {rom_d[0][6], rom_d[0][7], rom_d[0][5:0]} : rom_d[0];

logic sub_irq_q;
always_ff @(posedge clk) begin
    vc3_q     <= vid_o.vc[3];
    vb_q      <= vid_o.vblank;
    sub_irq_q <= sub_irq_ck;
    if (vid_o.vblank && !vb_q)        nmi     <= 1'b1;
    if (vid_o.vc[3] && !vc3_q)        firq    <= 1'b1;
    if (sub_irq_ck && !sub_irq_q)     irq     <= 1'b1;
    if (sub_nmi_clr)                  sub_nmi <= 1'b0;
    if (snd_rd)                       snd_irq <= 1'b0;
    if (mwr && io) begin
        case (ma[7:0])
            8'h08:   ctl <= md;
            8'h09:   sxl <= md;
            8'h0A:   syl <= md;
            default: ;
        endcase
    end
    if (mst && io) begin
        case (ma[7:0])
            8'h0B:   nmi     <= 1'b0;
            8'h0C:   firq    <= 1'b0;
            8'h0D:   irq     <= 1'b0;
            8'h0E:   begin snd_irq <= 1'b1; latch <= m6809_0_o.rw ? 8'hFF : md; end
            8'h0F:   sub_nmi <= !sub_none;
            default: ;
        endcase
    end
    if (reset) begin
        {nmi, firq, irq, sub_nmi, snd_irq} <= '0;
        ctl <= 8'h04;
        {sxl, syl, latch} <= '0;
    end
end

assign vid_i.sx0   = {ctl[0], sxl};
assign vid_i.sy0   = {ctl[1], syl};
assign vid_i.sx1   = '0;
assign vid_i.sy1   = '0;
assign vid_i.pri   = '0;
assign vid_i.flip  = !ctl[2] && !toffy && !has_mcu;
assign vid_i.gfx1k = opt[6:5] != 2'd0;
assign vid_i.half  = opt[6];
assign vid_i.swap  = crypt;

// ------------------------------------------------------------------ protection MCU (Dark Tower family)
logic [7:0] pb, be1;
logic [15:0] fetch;                     // last program byte read: the byte after LDA 1,X (dummy read) at the two boot checks
wire  [7:0] mcu_q = tstrike ? (fetch == 16'h9ACE ? 8'h00 : fetch == 16'h9AE4 ? 8'h63 : be1)
                            : (ma[13:0] == 14'h0001 || ma[13:0] == 14'h1401) ? mc68705p3_0_o.pa_out : 8'hFF;
always_ff @(posedge clk) begin
    if (mst && m6809_0_o.rw && ma[15] && ma != 16'hFFFF) fetch <= ma;
    if (mwr && ma == 16'h0BE1) be1 <= md;
    if (mwr && ma[15:14] == 2'b01 && mcu_bk && (ma[13:0] == 14'h0000 || ma[13:0] == 14'h1400))
        pb <= {md[0], md[1], md[2], md[3], md[4], md[5], md[6], md[7]};
    if (reset) begin
        pb    <= 8'hFF;
        be1   <= '0;
        fetch <= '0;
    end
end
assign mc68705p3_0_i.reset    = reset || !has_mcu;
assign mc68705p3_0_i.ce_4m    = ce4m;
assign mc68705p3_0_i.irq_n    = 1'b1;
assign mc68705p3_0_i.pa_in    = 8'hFF;
assign mc68705p3_0_i.pb_in    = pb;
assign mc68705p3_0_i.pc_in    = 8'hFF;
assign mc68705p3_0_i.rom_wr   = 1'b0;
assign mc68705p3_0_i.rom_addr = '0;
assign mc68705p3_0_i.rom_data = '0;
assign mc68705p3_0_i.pd_in    = 8'hFF;
assign mc68705p3_0_i.an_in    = '1;

// ------------------------------------------------------------------ main map
wire cs_ram = ma[15:12] == 4'h0;
wire cs_pal = ma[15:10] == 6'b0001_00;
wire cs_txt = ma[15:11] == 5'b0001_1;
wire cs_com = ma[15:11] == 5'b0010_0;
wire cs_spr = ma[15:11] == 5'b0010_1;
wire cs_bg  = ma[15:11] == 5'b0011_0;
always_comb begin
    if      (ma[15])   mq = prg;
    else if (ma[14])   mq = mcu_bk ? mcu_q : nobank ? 8'hFF : prg;
    else if (cs_ram)   mq = pr_o[0].a_q;
    else if (cs_pal)   mq = pr_o[7].a_q;
    else if (cs_txt)   mq = pr_o[3].a_q;
    else if (cs_com)   mq = free ? pr_o[5].a_q : 8'hFF;
    else if (cs_spr)   mq = pr_o[6].a_q;
    else if (cs_bg)    mq = pr_o[4].a_q;
    else if (io) begin
        case (ma[7:0])
            8'h00:   mq = in_ports[7:0];
            8'h01:   mq = in_ports[15:8];
            8'h02:   mq = {in_ports[23:21], !free, vid_o.vblank, in_ports[18:16]};
            8'h03:   mq = in_ports[31:24];
            8'h04:   mq = in_ports[39:32];
            default: mq = 8'hFF;
        endcase
    end
    else mq = 8'hFF;
end
assign m6809_0_i.d = mq_r;

// ------------------------------------------------------------------ sprite CPU, one of three
wire        sub_rst_n = !reset && ctl[3] && !sub_none;
wire        halt      = ctl[4];
logic [15:0] ca;
logic  [7:0] cdo;
logic        cwr;

// HD63701Y0
wire y0_end = ce6m && m680x_0_o.e && !m680x_0_o.q;
wire [7:0] p6 = m680x_0_o.p6_out | ~m680x_0_o.p6_ddr;
assign m680x_0_i.reset_n = sub_rst_n && sub_y0;
assign m680x_0_i.halt_n  = 1'b1;
assign m680x_0_i.mr      = 1'b1;
assign m680x_0_i.re      = 1'b1;
assign m680x_0_i.irq_n   = 1'b1;
assign m680x_0_i.nmi_n   = !sub_nmi;
assign m680x_0_i.irq2_n  = 1'b1;
assign m680x_0_i.is3_n   = 1'b1;
assign m680x_0_i.tin     = 1'b1;
assign m680x_0_i.cen4    = ce6m;
assign m680x_0_i.d       = cdi_r;
assign m680x_0_i.rom_d   = rom_d[3];
assign m680x_0_i.p1_in   = 8'hFF;
assign m680x_0_i.p2_in   = 8'hFF;
assign m680x_0_i.p3_in   = 8'hFF;
assign m680x_0_i.p4_in   = 8'hFF;
assign m680x_0_i.p5_in   = {4'hF, !halt, 3'b111};
assign m680x_0_i.p6_in   = 8'hFF;
assign m680x_0_i.p7_in   = 8'hFF;

// HD6309E, 1.5 MHz
wire       s9_end = run && div == 5'd30 && m6809_1_o.drive;
logic [7:0] s9_port;
assign m6809_1_i.reset_n   = sub_rst_n && sub_6309;
assign m6809_1_i.halt_n    = !halt;
assign m6809_1_i.cen4      = 1'b0;
assign m6809_1_i.e         = div[4];
assign m6809_1_i.q         = div[4] ^ div[3];
assign m6809_1_i.nmi_n     = !sub_nmi;
assign m6809_1_i.firq_n    = 1'b1;
assign m6809_1_i.irq_n     = 1'b1;
assign m6809_1_i.mrdy      = 1'b1;
assign m6809_1_i.dmabreq_n = 1'b1;
assign m6809_1_i.tsc       = 1'b0;
assign m6809_1_i.d         = cdi_r;
always_ff @(posedge clk) begin
    if (s9_end && !m6809_1_o.rw && ca == 16'h0017) s9_port <= cdo;
    if (!sub_rst_n) s9_port <= 8'hFF;
end

// MC6803: no HALT pin, its clock is stopped between two bus cycles
wire       s3_stop = halt && !m680x_1_o.e && !m680x_1_o.q;
wire       s3_end  = ce6m && m680x_1_o.e && !m680x_1_o.q && m680x_1_o.x_cs;
wire [7:0] p2      = m680x_1_o.p2_out | ~m680x_1_o.p2_ddr;
assign m680x_1_i.reset_n = sub_rst_n && sub_6803;
assign m680x_1_i.halt_n  = 1'b1;
assign m680x_1_i.mr      = 1'b1;
assign m680x_1_i.re      = 1'b1;
assign m680x_1_i.irq_n   = 1'b1;
assign m680x_1_i.nmi_n   = !sub_nmi;
assign m680x_1_i.irq2_n  = 1'b1;
assign m680x_1_i.is3_n   = 1'b1;
assign m680x_1_i.tin     = 1'b1;
assign m680x_1_i.cen4    = ce6m && !s3_stop;
assign m680x_1_i.d       = cdi_r;
assign m680x_1_i.rom_d   = 8'hFF;
assign m680x_1_i.p1_in   = 8'hFF;
assign m680x_1_i.p2_in   = 8'b1111_1010;
assign m680x_1_i.p3_in   = 8'hFF;
assign m680x_1_i.p4_in   = 8'hFF;
assign m680x_1_i.p5_in   = 8'hFF;
assign m680x_1_i.p6_in   = 8'hFF;
assign m680x_1_i.p7_in   = 8'hFF;

always_comb begin
    ca  = m680x_0_o.a;
    cdo = m680x_0_o.dout;
    cwr = y0_end && m680x_0_o.x_cs && !m680x_0_o.rw;
    if (sub_6309) begin
        ca  = m6809_1_o.a;
        cdo = m6809_1_o.dout;
        cwr = s9_end && !m6809_1_o.rw;
    end
    if (sub_6803) begin
        ca  = m680x_1_o.a;
        cdo = m680x_1_o.dout;
        cwr = s3_end && !m680x_1_o.rw;
    end
end
assign free        = !sub_none && (!sub_rst_n || (sub_y0 ? m680x_0_o.ba : sub_6309 ? m6809_1_o.ba && m6809_1_o.bs : s3_stop));
assign sub_irq_ck  = sub_y0 ? p6[1]  : sub_6309 ? s9_port[1]  : p2[4];
assign sub_nmi_clr = sub_y0 ? !p6[0] : sub_6309 ? !s9_port[0] : sub_6803 && !p2[3];
assign cdi = ca[15:14] == 2'b11 ? rom_d[3] : ca[15:9] == 7'h40 ? pr_o[5].b_q : ca[15:12] == 4'h0 ? pr_o[2].a_q : 8'hFF;
assign rom_a[3] = {4'b1010, sub_y0 ? m680x_0_o.rom_a : ca[13:0]};
assign rom_a[1] = '0;

// ------------------------------------------------------------------ sound CPU
wire [15:0] sa    = m6809_2_o.a;
wire  [7:0] sdo   = m6809_2_o.dout;
wire        s_end = ce6m && m6809_2_o.e && !m6809_2_o.q && m6809_2_o.drive;
wire        s_wr  = s_end && !m6809_2_o.rw;
wire        cs_ym = sa[15:1] == 15'h1400;
logic [1:0] idle;
assign snd_rd = s_end && m6809_2_o.rw && sa == 16'h1000;
always_comb begin
    if      (sa[15])          sq = rom_d[2];
    else if (sa[15:12] == 0)  sq = pr_o[1].a_q;
    else if (sa == 16'h1000)  sq = latch;
    else if (sa == 16'h1800)  sq = toffy ? 8'hFF : {6'd0, idle};
    else if (cs_ym)           sq = ym2151_0_o.dout;
    else                      sq = 8'hFF;
end
assign rom_a[2] = {3'b100, sa[14:0]};
assign m6809_2_i.reset_n   = !reset;
assign m6809_2_i.halt_n    = 1'b1;
assign m6809_2_i.cen4      = ce6m;
assign m6809_2_i.e         = 1'b0;
assign m6809_2_i.q         = 1'b0;
assign m6809_2_i.nmi_n     = 1'b1;
assign m6809_2_i.firq_n    = ym2151_0_o.irq_n;
assign m6809_2_i.irq_n     = !snd_irq;
assign m6809_2_i.mrdy      = 1'b1;
assign m6809_2_i.dmabreq_n = 1'b1;
assign m6809_2_i.tsc       = 1'b0;
assign m6809_2_i.d         = sq_r;

assign ym2151_0_i.rst  = reset;
assign ym2151_0_i.ce   = ce_3m58 && run;
assign ym2151_0_i.cs_n = !(s_wr && cs_ym);
assign ym2151_0_i.we_n = !(s_wr && cs_ym);
assign ym2151_0_i.rd_n = 1'b1;
assign ym2151_0_i.a0   = sa[0];
assign ym2151_0_i.din  = sdo;
assign ym2151_0_i.ic_n = 1'b1;

// ------------------------------------------------------------------ two MSM5205, 375 kHz / 48
logic [12:0]      vck;
logic             vck_t, step, bsel;
logic [1:0][15:0] pos, stop;
logic [1:0][15:0] fa;
logic [1:0] [7:0] fd;
logic [1:0]       have, arst;
logic [1:0] [3:0] nib, low;
wire              ap_wr = s_wr && !toffy && sa[15:3] == 13'h0700;
assign ddr_byte_en   = !toffy;
assign ddr_byte_addr = {5'd0, 2'b11, 1'b0, bsel, 16'd0} + {9'd0, pos[bsel]};
always_ff @(posedge clk) begin
    vck_t <= 1'b0;
    step  <= vck_t;
    if (run) begin
        vck   <= vck == 13'd6143 ? 13'd0 : vck + 13'd1;
        vck_t <= vck == 13'd6143;
    end
    if (ddr_byte_rdy) begin
        fa[bsel] <= pos[bsel];
        fd[bsel] <= ddr_byte_q;
        bsel     <= !bsel;
    end
    for (int k = 0; k < 2; k = k + 1) begin
        if (vck_t) begin
            if (pos[k] >= stop[k]) begin
                idle[k] <= 1'b1;
                arst[k] <= 1'b1;
            end else if (have[k]) begin
                nib[k]  <= low[k];
                have[k] <= 1'b0;
            end else if (fa[k] == pos[k]) begin
                {nib[k], low[k]} <= fd[k];
                have[k] <= 1'b1;
                pos[k]  <= pos[k] + 16'd1;
            end
        end
    end
    if (ap_wr) begin
        case (sa[2:1])
            2'd0:    begin idle[sa[0]] <= 1'b0; arst[sa[0]] <= 1'b0; end
            2'd1:    stop[sa[0]] <= {sdo[6:0], 9'd0};
            2'd2:    pos[sa[0]]  <= {sdo[6:0], 9'd0};
            default: begin idle[sa[0]] <= 1'b1; arst[sa[0]] <= 1'b1; end
        endcase
    end
    if (reset) begin
        {vck, vck_t, step, bsel, pos, stop, have, nib, low} <= '0;
        idle <= 2'b11;
        arst <= 2'b11;
        fa   <= '1;
    end
end
assign msm5205_0_i.step = step;
assign msm5205_0_i.rst  = arst[0];
assign msm5205_0_i.data = nib[0];
assign msm5205_1_i.step = step;
assign msm5205_1_i.rst  = arst[1];
assign msm5205_1_i.data = nib[1];

// YM2151 0.35 per side, MSM5205 1.0 each (12 bits = half scale)
wire signed [16:0] fm   = {ym2151_0_o.left[15], ym2151_0_o.left} + {ym2151_0_o.right[15], ym2151_0_o.right};
wire signed [25:0] fm_g = fm * 9'sd90;
wire signed [12:0] ad   = {msm5205_0_o.signal[11], msm5205_0_o.signal} + {msm5205_1_o.signal[11], msm5205_1_o.signal};
logic signed [17:0] mix;
always_ff @(posedge clk) begin
    mix   <= fm_g[25:8] + (toffy ? 18'sd0 : {{2{ad[12]}}, ad, 3'b000});
    audio <= mix > 18'sd32767 ? 16'sd32767 : mix < -18'sd32768 ? -16'sd32768 : mix[15:0];
end

// ------------------------------------------------------------------ RAM pool
always_comb begin
    pr_i = '0;
    pr_i[0].a_addr = {4'd0, ma[11:0]};
    pr_i[0].a_d    = md;
    pr_i[0].a_we   = mwr && cs_ram;
    pr_i[0].b_addr = {4'd0, hs_address[11:0]};
    pr_i[0].b_d    = hs_data_in;
    pr_i[0].b_we   = hs_write;
    pr_i[1].a_addr = {4'd0, sa[11:0]};
    pr_i[1].a_d    = sdo;
    pr_i[1].a_we   = s_wr && sa[15:12] == 4'd0;
    pr_i[2].a_addr = {4'd0, ca[11:0]};
    pr_i[2].a_d    = cdo;
    pr_i[2].a_we   = cwr && ca[15:12] == 4'd0;
    pr_i[3].a_addr = {5'd0, ma[10:0]};
    pr_i[3].a_d    = md;
    pr_i[3].a_we   = mwr && cs_txt;
    pr_i[4].a_addr = {5'd0, ma[10:0]};
    pr_i[4].a_d    = md;
    pr_i[4].a_we   = mwr && cs_bg;
    pr_i[5].a_addr = {7'd0, ma[8:0]};
    pr_i[5].a_d    = md;
    pr_i[5].a_we   = mwr && cs_com && free;
    pr_i[5].b_addr = {7'd0, ca[8:0]};
    pr_i[5].b_d    = cdo;
    pr_i[5].b_we   = cwr && ca[15:9] == 7'h40;
    pr_i[6].a_addr = {5'd0, ma[10:0]};
    pr_i[6].a_d    = md;
    pr_i[6].a_we   = mwr && cs_spr;
    pr_i[7].a_addr = {6'd0, ma[9:0]};
    pr_i[7].a_d    = md;
    pr_i[7].a_we   = mwr && cs_pal;
end
assign hs_data_out = pr_o[0].b_q;

endmodule
