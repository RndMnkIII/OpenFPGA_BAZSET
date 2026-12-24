//============================================================================
//  d2_board - Double Dragon II
//  Copyright (C) 2026 Rodimus
//  Based on MAME ddragon.cpp (BSD-3-Clause, Philip Bennett, Carlos A. Lozano, Rob Rosenbrock, Phil Stroffolino, Ernesto Corvi, David Haywood, R. Belmont)
//
//  RAM pool: 0 work (B hiscore), 1 sound, 3 text, 4 background, 5 shared (A main, B sprite CPU), 6 sprites, 7 palette.
//  ROM readers: 0 main, 2 sound; the sprite CPU's program comes through the row cache (subrom_*).
//============================================================================

module d2_board
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    input  logic        ce_3m58,
    input  logic        ce_oki,
    input  logic [47:0] in_ports,

    output chip_pool_pkg::m6809_i_t m6809_0_i,
    input  chip_pool_pkg::m6809_o_t m6809_0_o,
    output chip_pool_pkg::z80r_i_t z80r_0_i,
    input  chip_pool_pkg::z80r_o_t z80r_0_o,
    output chip_pool_pkg::z80_i_t z80_0_i,
    input  chip_pool_pkg::z80_o_t z80_0_o,
    output chip_pool_pkg::ym2151_i_t ym2151_0_i,
    input  chip_pool_pkg::ym2151_o_t ym2151_0_o,
    output chip_pool_pkg::okim6295_i_t okim6295_0_i,
    input  chip_pool_pkg::okim6295_o_t okim6295_0_o,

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

logic [3:0] div, div12;
wire        run  = !pause;
wire        ce4m = run && div12 == 4'd11;
always_ff @(posedge clk) begin
    if (reset) begin
        div   <= '0;
        div12 <= '0;
    end else if (run) begin
        div   <= div + 4'd1;
        div12 <= div12 == 4'd11 ? 4'd0 : div12 + 4'd1;
    end
end

// ------------------------------------------------------------------ main CPU, HD6309E 3 MHz
logic [7:0] mq, mq_r;
always_ff @(posedge clk) mq_r <= mq;
wire [15:0] ma  = m6809_0_o.a;
wire  [7:0] md  = m6809_0_o.dout;
wire        mst = run && div == 4'd14 && m6809_0_o.drive;
wire        mwr = mst && !m6809_0_o.rw;
wire        io  = ma[15:8] == 8'h38;
logic [7:0] ctl, sxl, syl, latch;
logic       nmi, firq, irq, snd_nmi, sub_nmi, vc3_q, vb_q;
wire        sub_irq_w, sub_ack_w, snd_rd, free;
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
assign m6809_0_i.d         = mq_r;

wire nobank = ctl[7:5] >= 3'd6;
assign rom_a[0] = {1'b0, ma[15] ? {2'b00, ma[14:0]} : {ctl[7:5] + 3'd2, ma[13:0]}};
assign rom_a[1] = '0;
assign rom_a[3] = '0;

always_ff @(posedge clk) begin
    vc3_q <= vid_o.vc[3];
    vb_q  <= vid_o.vblank;
    if (vid_o.vblank && !vb_q)  nmi     <= 1'b1;
    if (vid_o.vc[3] && !vc3_q)  firq    <= 1'b1;
    if (sub_irq_w)              irq     <= 1'b1;
    if (sub_ack_w)              sub_nmi <= 1'b0;
    if (snd_rd)                 snd_nmi <= 1'b0;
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
            8'h0E:   begin snd_nmi <= 1'b1; latch <= m6809_0_o.rw ? 8'hFF : md; end
            8'h0F:   sub_nmi <= 1'b1;
            default: ;
        endcase
    end
    if (reset) begin
        {nmi, firq, irq, sub_nmi, snd_nmi} <= '0;
        ctl <= 8'h04;
        {sxl, syl, latch} <= '0;
    end
end

always_comb begin
    vid_i      = '0;
    vid_i.sx0  = {ctl[0], sxl};
    vid_i.sy0  = {ctl[1], syl};
    vid_i.flip = !ctl[2];
end

wire cs_ram = ma[15:13] == 3'd0 && ma[12:11] != 2'b11;
wire cs_txt = ma[15:11] == 5'b0001_1;
wire cs_com = ma[15:11] == 5'b0010_0;
wire cs_spr = ma[15:11] == 5'b0010_1;
wire cs_bg  = ma[15:11] == 5'b0011_0;
wire cs_pal = ma[15:10] == 6'b0011_11;
always_comb begin
    if      (ma[15])   mq = rom_d[0];
    else if (ma[14])   mq = nobank ? 8'hFF : rom_d[0];
    else if (cs_ram)   mq = pr_o[0].a_q;
    else if (cs_txt)   mq = pr_o[3].a_q;
    else if (cs_com)   mq = free ? pr_o[5].a_q : 8'hFF;
    else if (cs_spr)   mq = pr_o[6].a_q;
    else if (cs_bg)    mq = pr_o[4].a_q;
    else if (cs_pal)   mq = pr_o[7].a_q;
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

// ------------------------------------------------------------------ sprite CPU, Z80 4 MHz; halted through BUSRQ
wire        sub_rst_n = !reset && ctl[3];
wire [15:0] ca   = z80r_0_o.a;
wire        cmem = !z80r_0_o.mreq_n && z80r_0_o.rfsh_n && z80r_0_o.busak_n;
wire        cwr  = cmem && !z80r_0_o.wr_n;
wire        c_com = ca[15:10] == 6'b1100_00;
assign subrom_a  = {1'b0, ca};
assign subrom_rd = cmem && !z80r_0_o.rd_n && ca[15:14] != 2'b11;
assign sub_ack_w = cwr && ca == 16'hD000;
assign sub_irq_w = cwr && ca == 16'hE000;
assign free      = !sub_rst_n || !z80r_0_o.busak_n;
assign z80r_0_i.reset_n = sub_rst_n;
assign z80r_0_i.ce      = ce4m;
assign z80r_0_i.wait_n  = !(subrom_rd && !subrom_ok);
assign z80r_0_i.int_n   = 1'b1;
assign z80r_0_i.nmi_n   = !sub_nmi;
assign z80r_0_i.busrq_n = !ctl[4];
assign z80r_0_i.di      = ca[15:14] != 2'b11 ? subrom_d : c_com ? pr_o[5].b_q : 8'hFF;

// ------------------------------------------------------------------ sound CPU, Z80 3.579545 MHz
wire [15:0] za   = z80_0_o.a;
wire  [7:0] zdo  = z80_0_o.dout;
wire        zmem = !z80_0_o.mreq_n && z80_0_o.rfsh_n;
wire        zwr  = zmem && !z80_0_o.wr_n;
wire        zrd  = zmem && !z80_0_o.rd_n;
assign rom_a[2] = {3'b100, za[14:0]};
assign z80_0_i.ce    = ce_3m58 && run;
assign z80_0_i.nmi_n = !snd_nmi;
assign z80_0_i.int_n = ym2151_0_o.irq_n;
wire  z_ym  = za[15:1] == 15'h4400;
wire  z_oki = za == 16'h9800;
logic zwr_q;
always_ff @(posedge clk) zwr_q <= zwr;
assign snd_rd = zrd && za == 16'hA000;
assign z80_0_i.di = !za[15] ? rom_d[2] : za[15:11] == 5'b1000_0 ? pr_o[1].a_q : z_ym ? ym2151_0_o.dout :
                    z_oki ? okim6295_0_o.dout : za == 16'hA000 ? latch : 8'hFF;

assign ym2151_0_i.rst  = reset;
assign ym2151_0_i.ce   = ce_3m58 && run;
assign ym2151_0_i.cs_n = !(zwr && z_ym);
assign ym2151_0_i.we_n = !(zwr && z_ym);
assign ym2151_0_i.rd_n = 1'b1;
assign ym2151_0_i.a0   = za[0];
assign ym2151_0_i.din  = zdo;
assign ym2151_0_i.ic_n = 1'b1;

assign okim6295_0_i.reset    = reset;
assign okim6295_0_i.cen      = ce_oki && run;
assign okim6295_0_i.pin7     = 1'b1;
assign okim6295_0_i.vrst     = 1'b0;
assign okim6295_0_i.wr       = zwr && !zwr_q && z_oki;
assign okim6295_0_i.din      = zdo;
assign okim6295_0_i.rom_data = ddr_byte_q;
assign okim6295_0_i.rom_ok   = ddr_byte_rdy;
assign ddr_byte_en   = okim6295_0_o.rom_rd;
assign ddr_byte_addr = {7'h03, okim6295_0_o.rom_addr};

// YM2151 0.35 per side, MSM6295 0.20
wire signed [16:0] fm    = {ym2151_0_o.left[15], ym2151_0_o.left} + {ym2151_0_o.right[15], ym2151_0_o.right};
wire signed [25:0] fm_g  = fm * 9'sd90;
wire signed [26:0] oki_g = okim6295_0_o.sample * 7'sd51;
logic signed [18:0] mix;
always_ff @(posedge clk) begin
    mix   <= {fm_g[25], fm_g[25:8]} + {oki_g[26], oki_g[26:9]};
    audio <= mix > 19'sd32767 ? 16'sd32767 : mix < -19'sd32768 ? -16'sd32768 : mix[15:0];
end

// ------------------------------------------------------------------ RAM pool
always_comb begin
    pr_i = '0;
    pr_i[0].a_addr = {3'd0, ma[12:0]};
    pr_i[0].a_d    = md;
    pr_i[0].a_we   = mwr && cs_ram;
    pr_i[0].b_addr = {3'd0, hs_address[12:0]};
    pr_i[0].b_d    = hs_data_in;
    pr_i[0].b_we   = hs_write;
    pr_i[1].a_addr = {5'd0, za[10:0]};
    pr_i[1].a_d    = zdo;
    pr_i[1].a_we   = zwr && za[15:11] == 5'b1000_0;
    pr_i[3].a_addr = {5'd0, ma[10:0]};
    pr_i[3].a_d    = md;
    pr_i[3].a_we   = mwr && cs_txt;
    pr_i[4].a_addr = {5'd0, ma[10:0]};
    pr_i[4].a_d    = md;
    pr_i[4].a_we   = mwr && cs_bg;
    pr_i[5].a_addr = {7'd0, ma[8:0]};
    pr_i[5].a_d    = md;
    pr_i[5].a_we   = mwr && cs_com && free;
    pr_i[5].b_addr = {6'd0, ca[9:0]};
    pr_i[5].b_d    = z80r_0_o.dout;
    pr_i[5].b_we   = cwr && c_com;
    pr_i[6].a_addr = {5'd0, ma[10:0]};
    pr_i[6].a_d    = md;
    pr_i[6].a_we   = mwr && cs_spr;
    pr_i[7].a_addr = {6'd0, ma[9:0]};
    pr_i[7].a_d    = md;
    pr_i[7].a_we   = mwr && cs_pal;
end
assign hs_data_out = pr_o[0].b_q;

endmodule
