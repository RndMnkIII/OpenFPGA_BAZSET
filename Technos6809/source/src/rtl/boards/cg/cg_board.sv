//============================================================================
//  cg_board - China Gate and the Sai Yu Gou Ma Roku bootlegs
//  Copyright (C) 2026 Rodimus
//  Based on MAME chinagat.cpp (BSD-3-Clause, Nicola Salmoria, Paul Hampson, Quench)
//
//  RAM pool: 0 shared (A main, B sub / hiscore while paused), 1 sound, 3 text, 4 background, 6 sprites, 7 palette.
//  ROM readers: 0 main, 2 sound, 3 i8748; the sub CPU's program comes through the row cache (subrom_*).
//============================================================================

module cg_board
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    input  logic        ce_3m58,
    input  logic        ce_oki,
    input  logic        ce_9m26,
    input  logic  [7:0] opt,
    input  logic [47:0] in_ports,

    output chip_pool_pkg::m6809_i_t m6809_0_i,
    input  chip_pool_pkg::m6809_o_t m6809_0_o,
    output chip_pool_pkg::m6809_i_t m6809_1_i,
    input  chip_pool_pkg::m6809_o_t m6809_1_o,
    output chip_pool_pkg::z80_i_t z80_0_i,
    input  chip_pool_pkg::z80_o_t z80_0_o,
    output chip_pool_pkg::mcs48_i_t mcs48_0_i,
    input  chip_pool_pkg::mcs48_o_t mcs48_0_o,
    output chip_pool_pkg::ym2151_i_t ym2151_0_i,
    input  chip_pool_pkg::ym2151_o_t ym2151_0_o,
    output chip_pool_pkg::ym2203sv_i_t ym2203sv_0_i,
    input  chip_pool_pkg::ym2203sv_o_t ym2203sv_0_o,
    output chip_pool_pkg::ym2203sv_i_t ym2203sv_1_i,
    input  chip_pool_pkg::ym2203sv_o_t ym2203sv_1_o,
    output chip_pool_pkg::okim6295_i_t okim6295_0_i,
    input  chip_pool_pkg::okim6295_o_t okim6295_0_o,
    output chip_pool_pkg::msm5205_i_t msm5205_0_i,
    input  chip_pool_pkg::msm5205_o_t msm5205_0_o,

    output logic  [3:0][17:0] rom_a,
    input  logic  [3:0] [7:0] rom_d,
    output logic [16:0] subrom_a,
    output logic        subrom_rd,
    input  logic  [7:0] subrom_d,
    input  logic        subrom_ok,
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

wire snd_oki = opt[1:0] == 2'd0;
wire snd_mcu = opt[1:0] == 2'd1;
wire snd_opn = opt[1:0] == 2'd2;

// ------------------------------------------------------------------ both CPUs 1.5 MHz = 32 clk; the sub CPU's E stays high while its program byte is fetched
logic [4:0] div, sdiv;
// the hiscore borrows the sub CPU's RAM port while paused: the CPUs go on once the sub CPU's own byte is back
logic [2:0] pause_q = '0;
always_ff @(posedge clk) pause_q <= {pause_q[1:0], pause};
wire        run   = !pause && pause_q == 3'd0;
wire        shold = sdiv == 5'd28 && subrom_rd && !subrom_ok;
always_ff @(posedge clk) begin
    if (reset) begin
        div  <= '0;
        sdiv <= '0;
    end else if (run) begin
        div <= div + 5'd1;
        if (!shold) sdiv <= sdiv + 5'd1;
    end
end
logic [7:0] mq, mq_r, cq, cq_r;
always_ff @(posedge clk) begin
    mq_r <= mq;
    cq_r <= cq;
end

// Shared RAM: both CPUs can meet on one address in one clock, which is undefined in an M10K. The reader gets the byte being
// written; if both write, the main CPU's byte stays.
wire        sh_eq = pr_i[0].a_addr[12:0] == pr_i[0].b_addr[12:0];
logic       sh_a, sh_b;
logic [7:0] sh_ad, sh_bd;
wire  [7:0] sh_mq = sh_a ? sh_ad : pr_o[0].a_q;
wire  [7:0] sh_cq = sh_b ? sh_bd : pr_o[0].b_q;
always_ff @(posedge clk) begin
    sh_a  <= sh_eq && pr_i[0].b_we && !pr_i[0].a_we;
    sh_b  <= sh_eq && pr_i[0].a_we;
    sh_ad <= pr_i[0].b_d;
    sh_bd <= pr_i[0].a_d;
end

// ------------------------------------------------------------------ main CPU
wire [15:0] ma  = m6809_0_o.a;
wire  [7:0] md  = m6809_0_o.dout;
wire        mwr = run && div == 5'd30 && m6809_0_o.drive && !m6809_0_o.rw;
logic [7:0] sxl, syl, latch;
logic [2:0] vctl, mbank, sbank;
logic       nmi, firq, sub_irq, snd_nmi, vc3_q, vb_q;
wire        snd_rd, sub_ack;
assign m6809_0_i.reset_n   = !reset;
assign m6809_0_i.halt_n    = 1'b1;
assign m6809_0_i.cen4      = 1'b0;
assign m6809_0_i.e         = div[4];
assign m6809_0_i.q         = div[4] ^ div[3];
assign m6809_0_i.nmi_n     = !nmi;
assign m6809_0_i.firq_n    = !firq;
assign m6809_0_i.irq_n     = 1'b1;
assign m6809_0_i.mrdy      = 1'b1;
assign m6809_0_i.dmabreq_n = 1'b1;
assign m6809_0_i.tsc       = 1'b0;
assign m6809_0_i.d         = mq_r;
assign rom_a[0] = {1'b0, ma[15] ? {2'b00, ma[14:0]} : {mbank + 3'd2, ma[13:0]}};
assign rom_a[1] = '0;

always_ff @(posedge clk) begin
    vc3_q <= vid_o.vc[3];
    vb_q  <= vid_o.vblank;
    if (vid_o.vblank && !vb_q) nmi     <= 1'b1;
    if (vid_o.vc[3] && !vc3_q) firq    <= 1'b1;
    if (sub_ack)               sub_irq <= 1'b0;
    if (snd_rd)                snd_nmi <= 1'b0;
    if (mwr) begin
        case (ma)
            16'h3E00: begin snd_nmi <= 1'b1; latch <= md; end
            16'h3E01: nmi     <= 1'b0;
            16'h3E02: firq    <= 1'b0;
            16'h3E04: sub_irq <= 1'b1;
            16'h3E06: syl     <= md;
            16'h3E07: sxl     <= md;
            16'h3F00: vctl    <= md[2:0];
            16'h3F01: mbank   <= md[2:0];
            default:  ;
        endcase
    end
    if (reset) begin
        {nmi, firq, sub_irq, snd_nmi} <= '0;
        {sxl, syl, latch, mbank} <= '0;
        vctl <= 3'b100;
    end
end

always_comb begin
    vid_i      = '0;
    vid_i.sx0  = {vctl[0], sxl};
    vid_i.sy0  = {vctl[1], syl};
    vid_i.flip = !vctl[2];
end

wire cs_ram = ma[15:13] == 3'd0;
wire cs_txt = ma[15:11] == 5'b0010_0;
wire cs_bg  = ma[15:11] == 5'b0010_1;
wire cs_pal = ma[15:11] == 5'b0011_0 && !ma[9];
wire cs_spr = ma[15:9] == 7'b0011_100;
always_comb begin
    if      (ma[15])   mq = rom_d[0];
    else if (ma[14])   mq = mbank >= 3'd6 ? 8'hFF : rom_d[0];
    else if (cs_ram)   mq = sh_mq;
    else if (cs_txt)   mq = pr_o[3].a_q;
    else if (cs_bg)    mq = pr_o[4].a_q;
    else if (cs_spr)   mq = pr_o[6].a_q;
    else begin
        case (ma)
            16'h3F00: mq = {in_ports[7:1], vid_o.vblank};
            16'h3F01: mq = in_ports[15:8];
            16'h3F02: mq = in_ports[23:16];
            16'h3F03: mq = in_ports[31:24];
            16'h3F04: mq = in_ports[39:32];
            default:  mq = 8'hFF;
        endcase
    end
end

// ------------------------------------------------------------------ sub CPU
wire [15:0] ca  = m6809_1_o.a;
wire  [7:0] cdo = m6809_1_o.dout;
wire        cwr = run && sdiv == 5'd30 && m6809_1_o.drive && !m6809_1_o.rw;
wire        c_rom  = ca[15] || (ca[14] && sbank < 3'd6);
assign subrom_a  = ca[15] ? {2'b00, ca[14:0]} : {sbank + 3'd2, ca[13:0]};
assign subrom_rd = c_rom && m6809_1_o.drive && m6809_1_o.rw && sdiv >= 5'd6;
assign sub_ack   = cwr && ca == 16'h2800;
assign cq        = c_rom ? subrom_d : ca[15:13] == 3'd0 ? sh_cq : 8'hFF;
assign m6809_1_i.reset_n   = !reset;
assign m6809_1_i.halt_n    = 1'b1;
assign m6809_1_i.cen4      = 1'b0;
assign m6809_1_i.e         = sdiv[4];
assign m6809_1_i.q         = sdiv[4] ^ sdiv[3];
assign m6809_1_i.nmi_n     = 1'b1;
assign m6809_1_i.firq_n    = 1'b1;
assign m6809_1_i.irq_n     = !sub_irq;
assign m6809_1_i.mrdy      = 1'b1;
assign m6809_1_i.dmabreq_n = 1'b1;
assign m6809_1_i.tsc       = 1'b0;
assign m6809_1_i.d         = cq_r;
always_ff @(posedge clk) begin
    if (cwr && ca == 16'h2000) sbank <= cdo[2:0];
    if (reset) sbank <= '0;
end

// ------------------------------------------------------------------ sound CPU, Z80 3.579545 MHz
wire [15:0] za   = z80_0_o.a;
wire  [7:0] zdo  = z80_0_o.dout;
wire        zmem = !z80_0_o.mreq_n && z80_0_o.rfsh_n;
wire        zwr  = zmem && !z80_0_o.wr_n;
wire        zrd  = zmem && !z80_0_o.rd_n;
assign rom_a[2] = {3'b100, za[14:0]};
assign z80_0_i.ce    = ce_3m58 && run;
assign z80_0_i.nmi_n = !snd_nmi;
assign z80_0_i.int_n = snd_opn ? ym2203sv_0_o.irq_n : ym2151_0_o.irq_n;
wire  z_ym  = za[15:1] == 15'h4400;
wire  z_ym2 = za[15:1] == 15'h4402 && snd_opn;
wire  z_oki = za == 16'h9800;
logic zwr_q;
logic [7:0] cmd;
always_ff @(posedge clk) begin
    zwr_q <= zwr;
    if (zwr && z_oki && snd_mcu) cmd <= zdo;
    if (reset) cmd <= '0;
end
assign snd_rd = zrd && za == 16'hA000;
assign z80_0_i.di = !za[15] ? rom_d[2] : za[15:11] == 5'b1000_0 ? pr_o[1].a_q :
                    z_ym ? (snd_opn ? ym2203sv_0_o.dout : ym2151_0_o.dout) : z_ym2 ? ym2203sv_1_o.dout :
                    z_oki && snd_oki ? okim6295_0_o.dout : za == 16'hA000 ? latch : 8'hFF;

assign ym2151_0_i.rst  = reset;
assign ym2151_0_i.ce   = ce_3m58 && run && !snd_opn;
assign ym2151_0_i.cs_n = !(zwr && z_ym && !snd_opn);
assign ym2151_0_i.we_n = !(zwr && z_ym && !snd_opn);
assign ym2151_0_i.rd_n = 1'b1;
assign ym2151_0_i.a0   = za[0];
assign ym2151_0_i.din  = zdo;
assign ym2151_0_i.ic_n = 1'b1;

assign ym2203sv_0_i.rst    = reset;
assign ym2203sv_0_i.ce     = ce_3m58 && run && snd_opn;
assign ym2203sv_0_i.ic_n   = 1'b1;
assign ym2203sv_0_i.cs_n   = !(zwr && z_ym && snd_opn);
assign ym2203sv_0_i.we_n   = !(zwr && z_ym && snd_opn);
assign ym2203sv_0_i.rd_n   = 1'b1;
assign ym2203sv_0_i.a0     = za[0];
assign ym2203sv_0_i.din    = zdo;
assign ym2203sv_0_i.ioa_in = 8'hFF;
assign ym2203sv_0_i.iob_in = 8'hFF;
assign ym2203sv_1_i.rst    = reset;
assign ym2203sv_1_i.ce     = ce_3m58 && run && snd_opn;
assign ym2203sv_1_i.ic_n   = 1'b1;
assign ym2203sv_1_i.cs_n   = !(zwr && z_ym2 && snd_opn);
assign ym2203sv_1_i.we_n   = !(zwr && z_ym2 && snd_opn);
assign ym2203sv_1_i.rd_n   = 1'b1;
assign ym2203sv_1_i.a0     = za[0];
assign ym2203sv_1_i.din    = zdo;
assign ym2203sv_1_i.ioa_in = 8'hFF;
assign ym2203sv_1_i.iob_in = 8'hFF;

// ------------------------------------------------------------------ samples: MSM6295, or i8748 + MSM5205
assign okim6295_0_i.reset    = reset;
assign okim6295_0_i.cen      = ce_oki && run && snd_oki;
assign okim6295_0_i.pin7     = 1'b1;
assign okim6295_0_i.vrst     = 1'b0;
assign okim6295_0_i.wr       = zwr && !zwr_q && z_oki && snd_oki;
assign okim6295_0_i.din      = zdo;
assign okim6295_0_i.rom_data = ddr_byte_q;
assign okim6295_0_i.rom_ok   = ddr_byte_rdy;

logic [17:0] ad_a;
logic  [7:0] p2_q;
logic        half;
logic  [3:0] nib;
logic [10:0] vck;
logic        step;
wire   [7:0] p1 = mcs48_0_o.p1;
wire   [7:0] p2 = mcs48_0_o.p2;
assign mcs48_0_i.reset_n = !reset && snd_mcu;
assign mcs48_0_i.xtal_en = ce_9m26 && run;
assign mcs48_0_i.int_n   = 1'b1;
assign mcs48_0_i.t0      = 1'b1;
assign mcs48_0_i.t1      = 1'b0;
assign mcs48_0_i.p1_in   = 8'hFF;
assign mcs48_0_i.p2_in   = 8'hFF;
assign mcs48_0_i.db      = cmd;
assign mcs48_0_i.pmem_d  = rom_d[3];
assign rom_a[3] = {8'b1010_0000, mcs48_0_o.pmem_a[9:0]};
always_ff @(posedge clk) begin
    p2_q <= p2;
    step <= 1'b0;
    if (p2_q[3:2] != p2[3:2] && !p2[7]) begin
        if (p2_q[3:2] == 2'd0) ad_a[14:7] <= p1;
        if (p2_q[3:2] == 2'd1) {ad_a[6:0], half} <= p1;
        if (p2_q[3] && p2[3:2] == 2'd1) nib <= half ? ddr_byte_q[7:4] : ddr_byte_q[3:0];
    end
    if (!p2[7]) ad_a[17:15] <= p2[6:4];
    if (ce_9m26 && run) begin
        vck <= vck == 11'd1535 ? 11'd0 : vck + 11'd1;
        if (vck == 11'd1535) step <= 1'b1;
    end
    if (reset) begin
        {ad_a, half, nib, vck, step} <= '0;
        p2_q <= '1;
    end
end
assign msm5205_0_i.step = step;
assign msm5205_0_i.rst  = p2[7];
assign msm5205_0_i.data = nib;
assign ddr_byte_en   = snd_mcu || (snd_oki && okim6295_0_o.rom_rd);
assign ddr_byte_addr = {7'h03, snd_mcu ? ad_a : okim6295_0_o.rom_addr};

// YM2151 0.80 per side, MSM6295 0.80; MSM5205 0.60; YM2203 SSG 0.50, FM 0.80
wire signed [16:0] opm   = {ym2151_0_o.left[15], ym2151_0_o.left} + {ym2151_0_o.right[15], ym2151_0_o.right};
wire signed [16:0] opn   = {ym2203sv_0_o.fm[15], ym2203sv_0_o.fm} + {ym2203sv_1_o.fm[15], ym2203sv_1_o.fm};
wire signed [16:0] fm    = snd_opn ? opn : opm;
wire signed [25:0] fm_g  = fm * 9'sd205;
wire signed [28:0] oki_g = okim6295_0_o.sample * 9'sd205;
wire signed [18:0] msm_g = msm5205_0_o.signal * 7'sd39;
wire        [16:0] ssg   = {3'd0, ym2203sv_0_o.ssg_a} + {3'd0, ym2203sv_0_o.ssg_b} + {3'd0, ym2203sv_0_o.ssg_c}
                         + {3'd0, ym2203sv_1_o.ssg_a} + {3'd0, ym2203sv_1_o.ssg_b} + {3'd0, ym2203sv_1_o.ssg_c};
logic signed [30:0] ssg_dc;
wire signed [19:0] ssg_s = $signed({4'd0, ssg[16:1]});
wire signed [19:0] ssg_x = ssg_s - {{1{ssg_dc[30]}}, ssg_dc[30:12]};
logic signed [20:0] mix;
always_ff @(posedge clk) begin
    if (step) ssg_dc <= ssg_dc + {{11{ssg_x[19]}}, ssg_x};
    mix <= {{3{fm_g[25]}}, fm_g[25:8]} + (snd_oki ? {oki_g[28], oki_g[28:9]} : snd_mcu ? {{5{msm_g[18]}}, msm_g[18:3]} : {ssg_x[19], ssg_x});
    audio <= mix > 21'sd32767 ? 16'sd32767 : mix < -21'sd32768 ? -16'sd32768 : mix[15:0];
    if (reset) ssg_dc <= '0;
end

// ------------------------------------------------------------------ RAM pool
always_comb begin
    pr_i = '0;
    pr_i[0].a_addr = {3'd0, ma[12:0]};
    pr_i[0].a_d    = md;
    pr_i[0].a_we   = mwr && cs_ram;
    pr_i[0].b_addr = {3'd0, pause ? hs_address[12:0] : ca[12:0]};
    pr_i[0].b_d    = pause ? hs_data_in : cdo;
    pr_i[0].b_we   = pause ? hs_write : cwr && ca[15:13] == 3'd0 && !(mwr && cs_ram && ma[12:0] == ca[12:0]);
    pr_i[1].a_addr = {5'd0, za[10:0]};
    pr_i[1].a_d    = zdo;
    pr_i[1].a_we   = zwr && za[15:11] == 5'b1000_0;
    pr_i[3].a_addr = {5'd0, ma[10:0]};
    pr_i[3].a_d    = md;
    pr_i[3].a_we   = mwr && cs_txt;
    pr_i[4].a_addr = {5'd0, ma[10:0]};
    pr_i[4].a_d    = md;
    pr_i[4].a_we   = mwr && cs_bg;
    pr_i[6].a_addr = {7'd0, ma[8:0]};
    pr_i[6].a_d    = md;
    pr_i[6].a_we   = mwr && cs_spr;
    pr_i[7].a_addr = {6'd0, ma[10], ma[8:0]};
    pr_i[7].a_d    = md;
    pr_i[7].a_we   = mwr && cs_pal;
end
assign hs_data_out = pr_o[0].b_q;

endmodule
