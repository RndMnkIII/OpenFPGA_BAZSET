//  Copyright (C) 2026 Rodimus

module segasystem16_dispatcher
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    input  logic  [7:0] variant,
    input  logic  [7:0] core_byte,
    input  logic  [7:0] game_flags2,
    input  logic [55:0] game_cfg,
    output logic        ce_pix,

    input  logic [63:0] in_ports,
    input  logic [63:0] analog,             // {ACCEL, STEER, Z2, Z1, P2 Y, P2 X, P1 Y, P1 X} (top level, controllers.sv)
    input  logic [28:0] mahjong,            // mahjong panel keys, 1 = held (top level, controllers.sv ctl_mahjong)

    input  logic [24:0] ioctl_addr,
    input  logic  [7:0] ioctl_dout,
    input  logic        ioctl_wr0,

    output logic        rom_req,
    output logic [24:0] rom_addr,
    input  logic [63:0] rom_q,
    input  logic        rom_rdy,

    output logic        rom_b_en,
    output logic [24:0] rom_b_addr,
    input  logic  [7:0] rom_b_q,
    input  logic        rom_b_rdy,

    output logic        ram_we,
    output logic [24:0] ram_addr,
    output logic [63:0] ram_din,
    output logic  [7:0] ram_be,
    input  logic        ram_wbusy,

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

    output logic signed [15:0] audio_l,
    output logic signed [15:0] audio_r,

    input  logic        ioctl_wr4,
    input  logic [13:0] nv_addr,
    output logic  [7:0] nv_q
);

wire is_s16a = variant == 8'd1;
wire is_s16b = variant == 8'd2;

logic [14:0] rom0_a, s16a_rom0_a, s16b_rom0_a;
logic  [9:0] rom1_a, s16a_rom1_a;
logic [12:0] rom2_a;
logic  [7:0] rom0_d, rom1_d, rom2_d;

/////////////////////////////  Shared CPU / sound chip pool  /////////////////////////////

// m68k_0: main 68000 (m68ksv), users: s16a, s16b (every set)
chip_pool_pkg::m68k_i_t m68k_0_i, m68k_0_idle, s16a_m68k_0_i, s16b_m68k_0_i;
chip_pool_pkg::m68k_o_t m68k_0_o;
logic m68k_0_cen_p, m68k_0_cen_n, s16a_m68k_0_cen_p, s16a_m68k_0_cen_n, s16b_m68k_0_cen_p, s16b_m68k_0_cen_n;

always_comb begin
    m68k_0_idle         = '0;
    m68k_0_idle.dtack_n = 1'b1;
    m68k_0_idle.dsack_n = 2'b11;
    m68k_0_idle.sterm_n = 1'b1;
    m68k_0_idle.berr_n  = 1'b1;
    m68k_0_idle.halt_n  = 1'b0;
    m68k_0_idle.reset_n = 1'b0;
    m68k_0_idle.vpa_n   = 1'b1;
    m68k_0_idle.avec_n  = 1'b1;
    m68k_0_idle.cdis_n  = 1'b1;
    m68k_0_idle.ipl_n   = 3'b111;
    m68k_0_idle.br_n    = 1'b1;
    m68k_0_idle.bgack_n = 1'b1;
    m68k_0_idle.mode    = 1'b1;
end

assign m68k_0_i     = is_s16a ? s16a_m68k_0_i : is_s16b ? s16b_m68k_0_i : m68k_0_idle;
assign m68k_0_cen_p = (is_s16a & s16a_m68k_0_cen_p) | (is_s16b & s16b_m68k_0_cen_p);
assign m68k_0_cen_n = (is_s16a & s16a_m68k_0_cen_n) | (is_s16b & s16b_m68k_0_cen_n);

m68ksv_fleet #(.CPU(68000)) m68k_0
(
    .clk(clk), .cen_p(m68k_0_cen_p), .cen_n(m68k_0_cen_n), .i(m68k_0_i), .o(m68k_0_o)
);

// sega68k_decrypt_0: m68k_0 decrypt stage (FD1089A / FD1089B / FD1094, dec_mode = game_cfg[7:0]), users: encrypted sets
logic [22:0] m68k_0_dec_a, s16a_m68k_0_dec_a, s16b_m68k_0_dec_a;
logic        m68k_0_dec_op, s16a_m68k_0_dec_op, s16b_m68k_0_dec_op;
logic [15:0] m68k_0_dec_din, s16a_m68k_0_dec_din, s16b_m68k_0_dec_din, m68k_0_dec_dout;
logic  [1:0] m68k_0_dec_mode, s16a_m68k_0_dec_mode, s16b_m68k_0_dec_mode;
logic [12:0] sega68k_decrypt_0_key_a;
logic        m68k_0_dec_ready, m68k_0_as_q, m68k_0_iack;
logic  [7:0] sega68k_decrypt_0_state;
logic        sega68k_decrypt_0_irq;

assign m68k_0_dec_a    = is_s16a ? s16a_m68k_0_dec_a    : is_s16b ? s16b_m68k_0_dec_a    : '0;
assign m68k_0_dec_op   = (is_s16a & s16a_m68k_0_dec_op) | (is_s16b & s16b_m68k_0_dec_op);
assign m68k_0_dec_din  = is_s16a ? s16a_m68k_0_dec_din  : is_s16b ? s16b_m68k_0_dec_din  : '0;
assign m68k_0_dec_mode = is_s16a ? s16a_m68k_0_dec_mode : is_s16b ? s16b_m68k_0_dec_mode : 2'd0;

always_ff @(posedge clk) m68k_0_as_q <= m68k_0_o.as_n;
assign m68k_0_iack = m68k_0_o.fc == 3'b111 && !m68k_0_o.as_n && m68k_0_as_q;

sega68k_decrypt sega68k_decrypt_0
(
    .clk(clk), .chip(m68k_0_dec_mode), .op(m68k_0_dec_op), .a(m68k_0_dec_a), .din(m68k_0_dec_din),
    .key_a(sega68k_decrypt_0_key_a), .key_d(rom2_d), .dout(m68k_0_dec_dout), .ready(m68k_0_dec_ready),
    .ev_reset(!m68k_0_i.reset_n && !m68k_0_i.halt_n), .ev_iack(m68k_0_iack),
    .ev_rte(m68k_0_o.ev_rte), .ev_cmp(m68k_0_o.ev_cmp), .cmp_reg(m68k_0_o.cmp_reg), .cmp_imm(m68k_0_o.cmp_imm),
    .fd1094_state(sega68k_decrypt_0_state), .fd1094_irq(sega68k_decrypt_0_irq)
);

/* verilator lint_off UNUSED */
wire unused_sega68k_decrypt_0 = &{1'b0, sega68k_decrypt_0_state, sega68k_decrypt_0_irq};
/* verilator lint_on UNUSED */

// z80_0: sound Z80 (t80sv), users: s16a, s16b (every set)
chip_pool_pkg::z80r_i_t z80_0_i, z80_0_idle, s16a_z80_0_i, s16b_z80_0_i;
chip_pool_pkg::z80r_o_t z80_0_o;

always_comb begin
    z80_0_idle        = '0;
    z80_0_idle.wait_n = 1'b1;
    z80_0_idle.int_n  = 1'b1;
    z80_0_idle.nmi_n  = 1'b1;
end

assign z80_0_i = is_s16a ? s16a_z80_0_i : is_s16b ? s16b_z80_0_i : z80_0_idle;

t80sv_z80r z80_0 (.clk(clk), .i(z80_0_i), .o(z80_0_o));

// sega_decrypt_0: sound Z80 opcode / data decrypt (317-5000), users: s16a fantzonep
chip_pool_pkg::sega_decrypt_i_t sega_decrypt_0_i, s16a_sega_decrypt_0_i;
chip_pool_pkg::sega_decrypt_o_t sega_decrypt_0_o;
logic [7:0] sega_decrypt_0_dout;

assign sega_decrypt_0_i = is_s16a ? s16a_sega_decrypt_0_i : '0;

sega_decrypt sega_decrypt_0
(
    .clk(clk), .chip(sega_decrypt_0_i.chip), .op(sega_decrypt_0_i.op), .a(sega_decrypt_0_i.a),
    .din(sega_decrypt_0_i.din), .dout(sega_decrypt_0_dout)
);
assign sega_decrypt_0_o.dout = sega_decrypt_0_dout;

// ym2151_0: YM2151 (ym2151sv), users: s16a, s16b (every set)
chip_pool_pkg::ym2151_i_t ym2151_0_i, ym2151_0_idle, s16a_ym2151_0_i, s16b_ym2151_0_i;
chip_pool_pkg::ym2151_o_t ym2151_0_o;

always_comb begin
    ym2151_0_idle      = '0;
    ym2151_0_idle.rst  = 1'b1;
    ym2151_0_idle.cs_n = 1'b1;
    ym2151_0_idle.we_n = 1'b1;
    ym2151_0_idle.rd_n = 1'b1;
    ym2151_0_idle.ic_n = 1'b1;
end

assign ym2151_0_i = is_s16a ? s16a_ym2151_0_i : is_s16b ? s16b_ym2151_0_i : ym2151_0_idle;

ym2151sv_fleet ym2151_0 (.clk(clk), .i(ym2151_0_i), .o(ym2151_0_o));

// mcs48_0: N7751 (t48sv, internal ROM = rom1), users: s16a sets with the 7751 sound board (game_cfg[8])
chip_pool_pkg::mcs48_i_t mcs48_0_i, mcs48_0_idle, s16a_mcs48_0_i;
chip_pool_pkg::mcs48_o_t mcs48_0_o;

always_comb begin
    mcs48_0_idle       = '0;
    mcs48_0_idle.int_n = 1'b1;
    mcs48_0_idle.p1_in = 8'hFF;
    mcs48_0_idle.p2_in = 8'hFF;
    mcs48_0_idle.db    = 8'hFF;
end

assign mcs48_0_i = is_s16a ? s16a_mcs48_0_i : mcs48_0_idle;

t48sv_mcs48_pool #(.RAM_AW(6)) mcs48_0 (.clk(clk), .i(mcs48_0_i), .o(mcs48_0_o));

// t8243_0: 8243 port expander on the N7751, users: s16a sets with the 7751 board
chip_pool_pkg::t8243_i_t t8243_0_i, t8243_0_idle, s16a_t8243_0_i;
chip_pool_pkg::t8243_o_t t8243_0_o;
logic [3:0] t8243_0_p2, t8243_0_p4, t8243_0_p5, t8243_0_p6, t8243_0_p7;
logic       t8243_0_p2_en, t8243_0_p4_en, t8243_0_p5_en, t8243_0_p6_en, t8243_0_p7_en;

always_comb begin
    t8243_0_idle        = '0;
    t8243_0_idle.cs_n   = 1'b1;
    t8243_0_idle.prog_n = 1'b1;
    t8243_0_idle.p4     = 4'hF;
    t8243_0_idle.p5     = 4'hF;
    t8243_0_idle.p6     = 4'hF;
    t8243_0_idle.p7     = 4'hF;
end

assign t8243_0_i = is_s16a ? s16a_t8243_0_i : t8243_0_idle;

t48sv_t8243_sync_notri t8243_0
(
    .clk_i(clk), .clk_en_i(t8243_0_i.clk_en), .reset_n_i(t8243_0_i.reset_n), .cs_n_i(t8243_0_i.cs_n),
    .prog_n_i(mcs48_0_o.prog_n),
    .p2_i(t8243_0_i.p2), .p2_o(t8243_0_p2), .p2_en_o(t8243_0_p2_en),
    .p4_i(t8243_0_i.p4), .p4_o(t8243_0_p4), .p4_en_o(t8243_0_p4_en),
    .p5_i(t8243_0_i.p5), .p5_o(t8243_0_p5), .p5_en_o(t8243_0_p5_en),
    .p6_i(t8243_0_i.p6), .p6_o(t8243_0_p6), .p6_en_o(t8243_0_p6_en),
    .p7_i(t8243_0_i.p7), .p7_o(t8243_0_p7), .p7_en_o(t8243_0_p7_en)
);
assign t8243_0_o.p2    = t8243_0_p2;
assign t8243_0_o.p2_en = t8243_0_p2_en;
assign t8243_0_o.p4    = t8243_0_p4;
assign t8243_0_o.p4_en = t8243_0_p4_en;
assign t8243_0_o.p5    = t8243_0_p5;
assign t8243_0_o.p5_en = t8243_0_p5_en;
assign t8243_0_o.p6    = t8243_0_p6;
assign t8243_0_o.p6_en = t8243_0_p6_en;
assign t8243_0_o.p7    = t8243_0_p7;
assign t8243_0_o.p7_en = t8243_0_p7_en;

/* verilator lint_off UNUSED */
wire unused_t8243_0_prog = t8243_0_i.prog_n;
/* verilator lint_on UNUSED */

// i8255_0: 8255 PPI, users: s16a (every set)
chip_pool_pkg::i8255_i_t i8255_0_i, i8255_0_idle, s16a_i8255_0_i;
chip_pool_pkg::i8255_o_t i8255_0_o;
logic [7:0] i8255_0_dout, i8255_0_pa, i8255_0_pb, i8255_0_pc;

always_comb begin
    i8255_0_idle         = '0;
    i8255_0_idle.reset   = 1'b1;
    i8255_0_idle.stb_a_n = 1'b1;
    i8255_0_idle.ack_a_n = 1'b1;
    i8255_0_idle.pc2_n   = 1'b1;
end

assign i8255_0_i = is_s16a ? s16a_i8255_0_i : i8255_0_idle;

i8255 #(.TRI_PA(8'h00), .TRI_PB(8'h00), .TRI_PC(8'h00)) i8255_0
(
    .clk(clk), .reset(i8255_0_i.reset), .cs(i8255_0_i.cs), .rd(i8255_0_i.rd), .wr(i8255_0_i.wr), .a(i8255_0_i.a),
    .din(i8255_0_i.din), .dout(i8255_0_dout), .pa_in(i8255_0_i.pa_in), .pb_in(i8255_0_i.pb_in),
    .pc_in(i8255_0_i.pc_in), .stb_a_n(i8255_0_i.stb_a_n), .ack_a_n(i8255_0_i.ack_a_n), .pc2_n(i8255_0_i.pc2_n),
    .pa_out(i8255_0_pa), .pb_out(i8255_0_pb), .pc_out(i8255_0_pc)
);
assign i8255_0_o.dout   = i8255_0_dout;
assign i8255_0_o.pa_out = i8255_0_pa;
assign i8255_0_o.pb_out = i8255_0_pb;
assign i8255_0_o.pc_out = i8255_0_pc;

// mcs51_0: i8751 MCU (mcs51sv, program = rom2, 0 from 0x1000 up), users: s16a bodyslam / quartet sets, s16b i8751 sets
chip_pool_pkg::mcs51_i_t mcs51_0_i, mcs51_0_idle, s16a_mcs51_0_i, s16b_mcs51_0_i;
chip_pool_pkg::mcs51_o_t mcs51_0_o;
logic [11:0] mcs51_0_pmem_a;
logic        mcs51_0_rom_hi = 1'b0;

always_comb begin
    mcs51_0_idle       = '0;
    mcs51_0_idle.rst   = 1'b1;
    mcs51_0_idle.x_di  = 8'hFF;
    mcs51_0_idle.p0_in = 8'hFF;
    mcs51_0_idle.p1_in = 8'hFF;
    mcs51_0_idle.p2_in = 8'hFF;
    mcs51_0_idle.p3_in = 8'hFF;
end

always_ff @(posedge clk) mcs51_0_rom_hi <= |mcs51_0_o.rom_a[15:12];

always_comb begin
    mcs51_0_i       = is_s16a ? s16a_mcs51_0_i : is_s16b ? s16b_mcs51_0_i : mcs51_0_idle;
    mcs51_0_i.rom_d = mcs51_0_rom_hi ? 8'h00 : rom2_d;
end
assign mcs51_0_pmem_a = mcs51_0_o.rom_a[11:0];

mcs51sv_fleet mcs51_0 (.clk(clk), .i(mcs51_0_i), .o(mcs51_0_o));

// sega_315_5195_0: 315-5195 memory mapper, users: s16b (every set); claim and region routing from sega_315_5195_s16b
chip_pool_pkg::sega_315_5195_i_t sega_315_5195_0_i, sega_315_5195_0_idle, s16b_sega_315_5195_0_i;
chip_pool_pkg::sega_315_5195_o_t sega_315_5195_0_o;
logic  [7:0] m5195_claim;
logic  [3:0] m5195_tgt;
logic [19:1] m5195_tgt_a;

always_comb begin
    sega_315_5195_0_idle      = '0;
    sega_315_5195_0_idle.rst  = 1'b1;
    sega_315_5195_0_idle.obus = 8'hFF;
end

always_comb begin
    sega_315_5195_0_i       = is_s16b ? s16b_sega_315_5195_0_i : sega_315_5195_0_idle;
    sega_315_5195_0_i.claim = m5195_claim;
end

sega_315_5195_fleet sega_315_5195_0 (.clk(clk), .i(sega_315_5195_0_i), .o(sega_315_5195_0_o));

sega_315_5195_s16b sega_315_5195_0_rgn
(
    .romboard(game_cfg[6:4]), .rom_64k(game_cfg[23:16]), .wram_256k(game_cfg[3]),
    .dec_a(sega_315_5195_0_o.dec_a[18:1]), .dec_rw(sega_315_5195_0_o.dec_rw), .rsize(sega_315_5195_0_o.rsize[5:0]),
    .claim(m5195_claim),
    .acc_rgn(sega_315_5195_0_o.acc_rgn), .acc_off(sega_315_5195_0_o.acc_off[18:1]),
    .acc_size(sega_315_5195_0_o.acc_size), .acc_rw(sega_315_5195_0_o.acc_rw),
    .tgt(m5195_tgt), .tgt_a(m5195_tgt_a)
);

// sega_315_5248_0: 315-5248 multiplier, users: s16b 171-5797 ROM board sets
chip_pool_pkg::sega_315_5248_i_t sega_315_5248_0_i, sega_315_5248_0_idle, s16b_sega_315_5248_0_i;
chip_pool_pkg::sega_315_5248_o_t sega_315_5248_0_o;

always_comb begin
    sega_315_5248_0_idle     = '0;
    sega_315_5248_0_idle.rst = 1'b1;
end

assign sega_315_5248_0_i = is_s16b ? s16b_sega_315_5248_0_i : sega_315_5248_0_idle;

sega_315_5248_fleet sega_315_5248_0 (.clk(clk), .i(sega_315_5248_0_i), .o(sega_315_5248_0_o));

// sega_315_5250_0 / sega_315_5250_1: 315-5250 compare / timers, users: s16b 171-5797 sets
chip_pool_pkg::sega_315_5250_i_t sega_315_5250_0_i, sega_315_5250_1_i, sega_315_5250_idle;
chip_pool_pkg::sega_315_5250_i_t s16b_sega_315_5250_0_i, s16b_sega_315_5250_1_i;
chip_pool_pkg::sega_315_5250_o_t sega_315_5250_0_o, sega_315_5250_1_o;

always_comb begin
    sega_315_5250_idle     = '0;
    sega_315_5250_idle.rst = 1'b1;
end

assign sega_315_5250_0_i = is_s16b ? s16b_sega_315_5250_0_i : sega_315_5250_idle;
assign sega_315_5250_1_i = is_s16b ? s16b_sega_315_5250_1_i : sega_315_5250_idle;

sega_315_5250_fleet sega_315_5250_0 (.clk(clk), .i(sega_315_5250_0_i), .o(sega_315_5250_0_o));
sega_315_5250_fleet sega_315_5250_1 (.clk(clk), .i(sega_315_5250_1_i), .o(sega_315_5250_1_o));

// upd7759_0: uPD7759 ADPCM (slave mode), users: s16b sets with speech ROMs
chip_pool_pkg::upd7759_i_t upd7759_0_i, upd7759_0_idle, s16b_upd7759_0_i;
chip_pool_pkg::upd7759_o_t upd7759_0_o;

always_comb begin
    upd7759_0_idle         = '0;
    upd7759_0_idle.rst     = 1'b1;
    upd7759_0_idle.md      = 1'b1;
    upd7759_0_idle.reset_n = 1'b1;
    upd7759_0_idle.start   = 1'b1;
    upd7759_0_idle.rom_ack = 1'b1;
end

assign upd7759_0_i = is_s16b ? s16b_upd7759_0_i : upd7759_0_idle;

upd7759sv_fleet #(.UPD7756(0), .START_DELAY(0)) upd7759_0 (.clk(clk), .i(upd7759_0_i), .o(upd7759_0_o));

// mc8123_0: MC-8123 sound Z80 decrypt (key = rom2), users: s16b MC-8123 sets
chip_pool_pkg::mc8123_i_t mc8123_0_i, s16b_mc8123_0_i;
chip_pool_pkg::mc8123_o_t mc8123_0_o;
wire                      mc8123_set = is_s16b && game_cfg[11];

always_comb begin
    mc8123_0_i       = is_s16b ? s16b_mc8123_0_i : '0;
    mc8123_0_i.key_d = rom2_d;
end

mc8123_fleet #(.STAGES(1)) mc8123_0 (.clk(clk), .i(mc8123_0_i), .o(mc8123_0_o));

// okim6295_0: OKI MSM6295, users: s16b lockonph
chip_pool_pkg::okim6295_i_t okim6295_0_i, okim6295_0_idle, s16b_okim6295_0_i;
chip_pool_pkg::okim6295_o_t okim6295_0_o;
logic  [7:0] okim6295_0_dout;
logic        okim6295_0_idle_o, okim6295_0_rom_rd, okim6295_0_sample_ce;
logic [17:0] okim6295_0_rom_addr;
logic signed [19:0] okim6295_0_sample;

always_comb begin
    okim6295_0_idle       = '0;
    okim6295_0_idle.reset = 1'b1;
end

assign okim6295_0_i = is_s16b ? s16b_okim6295_0_i : okim6295_0_idle;

okim6295 okim6295_0
(
    .clk(clk), .reset(okim6295_0_i.reset), .cen(okim6295_0_i.cen), .pin7(okim6295_0_i.pin7), .vrst(okim6295_0_i.vrst),
    .wr(okim6295_0_i.wr), .din(okim6295_0_i.din), .dout(okim6295_0_dout), .idle(okim6295_0_idle_o),
    .rom_addr(okim6295_0_rom_addr), .rom_rd(okim6295_0_rom_rd), .rom_data(okim6295_0_i.rom_data),
    .rom_ok(okim6295_0_i.rom_ok), .sample(okim6295_0_sample), .sample_ce(okim6295_0_sample_ce)
);
assign okim6295_0_o.dout      = okim6295_0_dout;
assign okim6295_0_o.idle      = okim6295_0_idle_o;
assign okim6295_0_o.rom_addr  = okim6295_0_rom_addr;
assign okim6295_0_o.rom_rd    = okim6295_0_rom_rd;
assign okim6295_0_o.sample    = okim6295_0_sample;
assign okim6295_0_o.sample_ce = okim6295_0_sample_ce;

// ym2413_0: YM2413 on the 68000, users: s16b atomicp, snapper
chip_pool_pkg::ym2413_i_t ym2413_0_i, ym2413_0_idle, s16b_ym2413_0_i;
chip_pool_pkg::ym2413_o_t ym2413_0_o;

always_comb begin
    ym2413_0_idle      = '0;
    ym2413_0_idle.rst  = 1'b1;
    ym2413_0_idle.cs_n = 1'b1;
    ym2413_0_idle.we_n = 1'b1;
    ym2413_0_idle.ic_n = 1'b1;
end

assign ym2413_0_i = is_s16b ? s16b_ym2413_0_i : ym2413_0_idle;

ym2413sv_fleet ym2413_0 (.clk(clk), .i(ym2413_0_i), .o(ym2413_0_o));

/////////////////////////////  Shared ROM blocks  /////////////////////////////

// Index 0 (tools/gen_mra.py REGIONS, one layout for every set); load decode by address only, never by variant.
//   0x000000-0x11FFFF  maincpu_hi / maincpu_lo / gfx1 / sprites_hi / sprites_lo / upd7751data: DDR3 store (ddr_rom,
//                      top level); boards read it through the four region ports below
//   0x120000  rom0  soundcpu     32K  sound Z80 program            reader: z80_0 (board; s16b: soundcpu 0000-7FFF)
//   0x128000  rom1  upd7751       1K  N7751 internal ROM           reader: mcs48_0 pmem (board)
//   0x12A000  rom2  maincpu:key   8K  FD1089 / FD1094 key          reader: sega68k_decrypt_0
//                   or mcu        4K  i8751 program                reader: mcs51_0, i8751 sets
//                   or soundcpu:key 8K MC-8123 key                 reader: mc8123_0, s16b MC-8123 sets
logic        rom2_mcu;

assign rom2_mcu = game_cfg[24];

assign rom0_a = is_s16a ? s16a_rom0_a : is_s16b ? s16b_rom0_a : '0;
assign rom1_a = is_s16a ? s16a_rom1_a : '0;
assign rom2_a = rom2_mcu ? {1'b0, mcs51_0_pmem_a} : mc8123_set ? mc8123_0_o.key_a : sega68k_decrypt_0_key_a;

/* verilator lint_off PINCONNECTEMPTY */

dpram_dc #(.widthad_a(15)) rom0
(
    .clock_a(clk), .address_a(ioctl_addr[14:0]), .data_a(ioctl_dout), .wren_a(ioctl_wr0 && ioctl_addr[24:15] == 10'h024),
    .q_a(),
    .clock_b(clk), .address_b(rom0_a), .data_b(8'd0), .wren_b(1'b0), .byteena_a(1'b1), .byteena_b(1'b1),
    .q_b(rom0_d)
);

dpram_dc #(.widthad_a(10)) rom1
(
    .clock_a(clk), .address_a(ioctl_addr[9:0]), .data_a(ioctl_dout), .wren_a(ioctl_wr0 && ioctl_addr[24:10] == 15'h04A0),
    .q_a(),
    .clock_b(clk), .address_b(rom1_a), .data_b(8'd0), .wren_b(1'b0), .byteena_a(1'b1), .byteena_b(1'b1),
    .q_b(rom1_d)
);

dpram_dc #(.widthad_a(13)) rom2
(
    .clock_a(clk), .address_a(ioctl_addr[12:0]), .data_a(ioctl_dout), .wren_a(ioctl_wr0 && ioctl_addr[24:13] == 12'h095),
    .q_a(),
    .clock_b(clk), .address_b(rom2_a), .data_b(8'd0), .wren_b(1'b0), .byteena_a(1'b1), .byteena_b(1'b1),
    .q_b(rom2_d)
);
/* verilator lint_on PINCONNECTEMPTY */

// DDR3 ROM store: four region read ports (offsets inside the region; the dispatcher adds the running board's base)
//   port  board  region                      base      size  path
//   prg   s16a   maincpu_hi / maincpu_lo     0x000000  256K  row port (hi plane at offset 0, lo plane at 0x20000); its
//                                                            only user is the ROM cache below (the boards' program port)
//         s16b   b_maincpu_hi / _lo          0x000000    1M  row port (hi plane at offset 0, lo plane at 0x80000)
//   til   s16a   gfx1                        0x040000  192K  row port (planes at 0, 0x10000, 0x20000 on every set:
//                                                            gen_mra.py places the 32K planes of the 96K sets there too)
//         s16b   b_tiles                     0x200000    1M  row port (plane p at p x 0x40000 on every set)
//   spr   s16a   sprites_hi / sprites_lo     0x080000  512K  row port (hi plane at offset 0, lo plane at 0x40000)
//         s16b   b_sprites_hi / _lo          0x300000    2M  row port (hi plane at offset 0, lo plane at 0x100000)
//   smp   s16a   upd7751data                 0x100000  128K  byte port
//         s16b   b_soundbank                 0x500000  512K  byte port (soundcpu 0x10000 and up)
//   dram  s16b   DDR3 work RAM               0x600000  256K  row port (read) + ddr_rom's RAM write port (below)
localparam int RD_INFL = 8;
localparam [24:0] PRG_BASE = 25'h000000, TIL_BASE = 25'h040000, SPR_BASE = 25'h080000, SMP_BASE = 25'h100000;
localparam [24:0] B_TIL_BASE = 25'h200000, B_SPR_BASE = 25'h300000, B_SMP_BASE = 25'h500000, B_DRAM_BASE = 25'h600000;

logic        prg_req, prg_take, prg_rdy;
logic [19:0] prg_a;
logic        til_req, s16a_til_req, s16b_til_req, til_take, til_rdy;
logic [19:0] til_a, s16b_til_a;
logic [17:0] s16a_til_a;
logic        spr_req, s16a_spr_req, s16b_spr_req, spr_take, spr_rdy;
logic [20:0] spr_a, s16b_spr_a;
logic [18:0] s16a_spr_a;
logic        smp_en, s16a_smp_en, s16b_smp_en, smp_rdy;
logic [19:0] smp_a, s16b_smp_a;
logic [16:0] s16a_smp_a;
logic  [7:0] smp_q;
logic [63:0] drom_q;
logic [24:0] til_base, spr_base, smp_base;
logic        dram_req, s16b_dram_req, dram_take, dram_rdy;
logic [17:3] dram_a, s16b_dram_a;
logic        s16b_dram_we, dram_wbusy, dram_fresh = 1'b0, s16b_dram_fresh_clr;
logic [17:3] s16b_dram_wa;
logic [63:0] s16b_dram_wd;
logic  [7:0] s16b_dram_wbe;

assign til_req  = (is_s16a & s16a_til_req) | (is_s16b & s16b_til_req);
assign til_a    = is_s16a ? {2'd0, s16a_til_a} : is_s16b ? s16b_til_a : '0;
assign spr_req  = (is_s16a & s16a_spr_req) | (is_s16b & s16b_spr_req);
assign spr_a    = is_s16a ? {2'd0, s16a_spr_a} : is_s16b ? s16b_spr_a : '0;
assign smp_en   = (is_s16a & s16a_smp_en) | (is_s16b & s16b_smp_en);
assign smp_a    = is_s16a ? {3'd0, s16a_smp_a} : is_s16b ? s16b_smp_a : '0;
assign til_base = is_s16b ? B_TIL_BASE : TIL_BASE;
assign spr_base = is_s16b ? B_SPR_BASE : SPR_BASE;
assign smp_base = is_s16b ? B_SMP_BASE : SMP_BASE;
assign dram_req = is_s16b & s16b_dram_req;
assign dram_a   = s16b_dram_a;

assign ram_we     = is_s16b && s16b_dram_we && !reset;
assign ram_addr   = B_DRAM_BASE + {7'd0, s16b_dram_wa, 3'd0};
assign ram_din    = s16b_dram_wd;
assign ram_be     = s16b_dram_wbe;
assign dram_wbusy = ram_wbusy;

always_ff @(posedge clk) begin
    if (ioctl_wr0 && ioctl_addr == 25'd0) dram_fresh <= 1'b1;
    else if (is_s16b && s16b_dram_fresh_clr) dram_fresh <= 1'b0;
end

logic  [3:0] r_out = 4'd0;
logic  [1:0] r_own [RD_INFL];
logic  [2:0] r_wp = 3'd0, r_rp = 3'd0;
wire         r_can = r_out < 4'(RD_INFL);
wire         r_ret = rom_rdy && r_out != 4'd0;
wire         r_iss = prg_take || dram_take || spr_take || til_take;

assign prg_take  = prg_req && r_can && !reset;
assign dram_take = dram_req && r_can && !prg_req && !reset;
assign spr_take  = spr_req && r_can && !prg_req && !dram_req && !reset;
assign til_take  = til_req && r_can && !prg_req && !dram_req && !spr_req && !reset;

always_ff @(posedge clk) begin
    rom_req <= r_iss;
    if (prg_take) begin
        rom_addr    <= PRG_BASE + {5'd0, prg_a[19:3], 3'd0};
        r_own[r_wp] <= 2'd0;
    end
    else if (dram_take) begin
        rom_addr    <= B_DRAM_BASE + {7'd0, dram_a, 3'd0};
        r_own[r_wp] <= 2'd3;
    end
    else if (spr_take) begin
        rom_addr    <= spr_base + {4'd0, spr_a[20:3], 3'd0};
        r_own[r_wp] <= 2'd2;
    end
    else if (til_take) begin
        rom_addr    <= til_base + {5'd0, til_a[19:3], 3'd0};
        r_own[r_wp] <= 2'd1;
    end
    if (r_iss) r_wp <= r_wp + 3'd1;
    if (r_ret) r_rp <= r_rp + 3'd1;
    r_out <= r_out + {3'd0, r_iss} - {3'd0, r_ret};
end

assign drom_q  = rom_q;
/* verilator lint_off UNUSED */
wire unused_row_byte = &{1'b0, prg_a[2:0], til_a[2:0], spr_a[2:0]};
/* verilator lint_on UNUSED */
assign prg_rdy = r_ret && r_own[r_rp] == 2'd0;
assign til_rdy = r_ret && r_own[r_rp] == 2'd1;
assign spr_rdy = r_ret && r_own[r_rp] == 2'd2;
assign dram_rdy = r_ret && r_own[r_rp] == 2'd3;

assign rom_b_en   = smp_en && !reset;
assign rom_b_addr = smp_base + {5'd0, smp_a};
assign smp_q      = rom_b_q;
assign smp_rdy    = rom_b_rdy;

// ROM cache over the prg row port: the board holds rc_req with rc_bank / rc_a until the rc_ack pulse (rc_d valid with it)
logic        rc_req, s16a_rc_req, s16b_rc_req, rc_ack;
logic  [2:0] rc_bank, s16a_rc_bank, s16b_rc_bank;
logic [19:0] rc_a, s16b_rc_a;
logic [17:0] s16a_rc_a;
logic  [7:0] rc_d;

assign rc_req  = (is_s16a & s16a_rc_req) | (is_s16b & s16b_rc_req);
assign rc_bank = is_s16a ? s16a_rc_bank : is_s16b ? s16b_rc_bank : 3'd0;
assign rc_a    = is_s16a ? {2'd0, s16a_rc_a} : is_s16b ? s16b_rc_a : 20'd0;

localparam [2:0] C_IDLE = 3'd0, C_RD = 3'd1, C_CMP = 3'd2, C_FILL = 3'd3, C_WAIT = 3'd4;
logic  [2:0] c_st = C_IDLE;
logic [19:0] c_a = 20'd0;
logic  [2:0] c_bank = 3'd0;
logic [63:0] c_data [0:511];
logic [10:0] c_tag  [0:511];
logic [511:0] c_valid = '0;
logic [63:0] c_dq;
logic [10:0] c_tq;
logic        c_vq, c_preq = 1'b0;
wire   [8:0] c_idx = {c_bank, c_a[8:3]};
wire         c_we  = c_st == C_FILL && prg_rdy && !reset;

assign prg_req = c_preq;
assign prg_a   = c_a;

always_ff @(posedge clk) begin
    if (c_we) begin
        c_data[c_idx] <= rom_q;
        c_tag[c_idx]  <= c_a[19:9];
    end
    c_dq <= c_data[c_idx];
    c_tq <= c_tag[c_idx];
end

always_ff @(posedge clk) begin
    rc_ack <= 1'b0;
    if (prg_take) c_preq <= 1'b0;
    if (reset) begin
        c_st    <= C_IDLE;
        c_valid <= '0;
        c_preq  <= 1'b0;
    end
    else case (c_st)
        C_IDLE: if (rc_req) begin c_a <= rc_a; c_bank <= rc_bank; c_st <= C_RD; end
        C_RD: begin
            c_vq <= c_valid[c_idx];
            c_st <= C_CMP;
        end
        C_CMP:
            if (c_vq && c_tq == c_a[19:9]) begin
                rc_d   <= c_dq[{c_a[2:0], 3'b000} +: 8];
                rc_ack <= 1'b1;
                c_st   <= C_WAIT;
            end
            else begin
                c_preq <= 1'b1;
                c_st   <= C_FILL;
            end
        C_FILL:
            if (prg_rdy) begin
                c_valid[c_idx] <= 1'b1;
                rc_d   <= rom_q[{c_a[2:0], 3'b000} +: 8];
                rc_ack <= 1'b1;
                c_st   <= C_WAIT;
            end
        C_WAIT: if (!rc_req) c_st <= C_IDLE;
        default: c_st <= C_IDLE;
    endcase
end

/////////////////////////////  Shared RAM pool  /////////////////////////////

//   blk  size        s16a (System 16A)                                  s16b (System 16B; addresses = mapper regions)
//   0    8K x 8      work RAM D15-D8 (c70000, NVRAM); port B = NVRAM     work RAM D15-D8 (region 3, NVRAM); B = NVRAM
//   1    8K x 8      work RAM D7-D0 (NVRAM); port B = NVRAM              work RAM D7-D0
//   2   32K x 8      tile RAM D15-D8 (400000, 8 pages: low 16K);         tile RAM D15-D8 (region 5, 64 KB, 16 pages);
//                    B = tilemap fetch                                   B = video
//   3   32K x 8      tile RAM D7-D0 (low 16K)                            tile RAM D7-D0
//   4    2K x 8      text RAM D15-D8 (410000, text + scroll); B = video  text RAM D15-D8 (region 5 + 0x10000)
//   5    2K x 8      text RAM D7-D0                                      text RAM D7-D0
//   6    4K x 8      palette RAM D15-D8 (840000, low 2K); B = colour     palette RAM D15-D8 (region 6; 4K: the
//                    lookup                                              Philko 4096-colour palette)
//   7    4K x 8      palette RAM D7-D0 (low 2K)                          palette RAM D7-D0
//   8    2K x 8      sprite RAM D15-D8 (440000, low 1K); B = sprite      sprite RAM D15-D8 (region 4; 2K: the 256-entry
//                    engine                                              bootleg list)
//   9    2K x 8      sprite RAM D7-D0 (low 1K)                           sprite RAM D7-D0
//   10   2K x 8      sound Z80 RAM (f800)                                sound Z80 RAM (f800)
//   11   1K x 8      sprite line buffer bits 7-0 (2 lines x 512, A = render, B = scan-out / clear)      s16b video
//   12   1K x 8      sprite line buffer bits 11-8 (priority, colour)                                    s16b video
//   13  32K x 8      68000 program word cache data D15-D8 (raw ROM words, 64 KB direct-mapped)          same
//   14  32K x 8      68000 program word cache data D7-D0                                                same
//   15   8K x 8      word cache line tags {valid word 3..0, ROM word address above the index}           same
//   16   1K x 8      tile line buffer bits 7-0 (2 lines x 512; A = tile engine, B = scan-out)           s16b video
//   17   1K x 8      tile line buffer bits 12-8 (threshold, colour, pen)                                s16b video
//   18-25 1K x 8      tile row cache byte lanes 0-7 ({plane, slot}; A = lookup read, B = fill from DDR3) s16b video
//   26   256 x 8     tile row cache tags bits 7-0 (A = lookup read, B = write)                          s16b video
//   27   256 x 8     tile row cache tags bits 12-8                                                      s16b video
//   28   2K x 8      —                                       DDR3 work RAM cache tags {valid, RAM address above the
//                                                            index} (sets with the work RAM in DDR3: blocks 0 / 1 are
//                                                            then the cache data, 2048 lines of 8 bytes)
localparam int RAM_BLOCKS = 29;

ram_pool_pkg::pram_i_t [RAM_BLOCKS-1:0] s16a_pr_i, s16b_pr_i, pool_sel, pool_i;
ram_pool_pkg::pram_o_t [RAM_BLOCKS-1:0] pool_o;

assign pool_sel = is_s16a ? s16a_pr_i : is_s16b ? s16b_pr_i : '0;

// NVRAM = blocks 0 / 1, port B on every board (.nvm byte n = 68000 byte c70000 + n: even bytes block 0, odd block 1)
logic [12:0] nv_clr_a = 13'd0;
logic        nv_clr = 1'b0, nv_odd_q = 1'b0;
logic [15:0] nv_b_addr;
logic  [7:0] nv_b_d;

always_ff @(posedge clk) begin
    if (ioctl_wr0 && ioctl_addr == 25'd0) begin
        nv_clr   <= 1'b1;
        nv_clr_a <= 13'd0;
    end
    else if (nv_clr) begin
        nv_clr_a <= nv_clr_a + 13'd1;
        if (&nv_clr_a) nv_clr <= 1'b0;
    end
    nv_odd_q <= nv_addr[0];
end

assign nv_b_addr = ioctl_wr4 ? {3'd0, ioctl_addr[13:1]} : nv_clr ? {3'd0, nv_clr_a} : {3'd0, nv_addr[13:1]};
assign nv_b_d    = ioctl_wr4 ? ioctl_dout : 8'd0;

always_comb begin
    pool_i           = pool_sel;
    pool_i[0].b_addr = nv_b_addr;
    pool_i[0].b_d    = nv_b_d;
    pool_i[0].b_we   = nv_clr || (ioctl_wr4 && !ioctl_addr[0]);
    pool_i[1].b_addr = nv_b_addr;
    pool_i[1].b_d    = nv_b_d;
    pool_i[1].b_we   = nv_clr || (ioctl_wr4 && ioctl_addr[0]);
end
assign nv_q = nv_odd_q ? pool_o[1].b_q : pool_o[0].b_q;

function automatic int ram_aw(input int n);
    case (n)
        0, 1:    ram_aw = 13;
        2, 3:    ram_aw = 15;
        4, 5:    ram_aw = 11;
        6, 7:    ram_aw = 12;
        8, 9:    ram_aw = 11;
        10:      ram_aw = 11;
        13, 14:  ram_aw = 15;
        15:      ram_aw = 13;
        26, 27:  ram_aw = 8;
        28:      ram_aw = 11;
        default: ram_aw = 10;
    endcase
endfunction

genvar pn;
generate
    for (pn = 0; pn < RAM_BLOCKS; pn = pn + 1) begin : rpool
        localparam int AW = ram_aw(pn);
        dpram_dc #(.widthad_a(AW)) ram
        (
            .clock_a(clk), .address_a(pool_i[pn].a_addr[AW-1:0]), .data_a(pool_i[pn].a_d), .wren_a(pool_i[pn].a_we),
            .q_a(pool_o[pn].a_q),
            .clock_b(clk), .address_b(pool_i[pn].b_addr[AW-1:0]), .data_b(pool_i[pn].b_d), .wren_b(pool_i[pn].b_we),
            .byteena_a(1'b1), .byteena_b(1'b1),
            .q_b(pool_o[pn].b_q)
        );
    end
endgenerate

/////////////////////////////  Boards  /////////////////////////////

// s16a: System 16A (variant 1, rtl/boards/s16a/s16a_board.sv)
logic        s16a_ce, s16a_hs, s16a_vs, s16a_hb, s16a_vb;
logic  [7:0] s16a_r, s16a_g, s16a_b;
logic signed [15:0] s16a_audio;

s16a_board s16a
(
    .clk(clk),
    .reset(reset | ~is_s16a),
    .pause(pause),
    .game_cfg(game_cfg),
    .ce_pix(s16a_ce),
    .in_ports(in_ports),
    .analog(analog),
    .mahjong(mahjong),
    .m68k_0_i(s16a_m68k_0_i), .m68k_0_o(m68k_0_o), .m68k_0_cen_p(s16a_m68k_0_cen_p), .m68k_0_cen_n(s16a_m68k_0_cen_n),
    .m68k_0_dec_a(s16a_m68k_0_dec_a), .m68k_0_dec_op(s16a_m68k_0_dec_op), .m68k_0_dec_din(s16a_m68k_0_dec_din),
    .m68k_0_dec_mode(s16a_m68k_0_dec_mode), .m68k_0_dec_dout(m68k_0_dec_dout), .m68k_0_dec_ready(m68k_0_dec_ready),
    .z80_0_i(s16a_z80_0_i), .z80_0_o(z80_0_o),
    .sega_decrypt_0_i(s16a_sega_decrypt_0_i), .sega_decrypt_0_o(sega_decrypt_0_o),
    .ym2151_0_i(s16a_ym2151_0_i), .ym2151_0_o(ym2151_0_o),
    .mcs48_0_i(s16a_mcs48_0_i), .mcs48_0_o(mcs48_0_o),
    .t8243_0_i(s16a_t8243_0_i), .t8243_0_o(t8243_0_o),
    .i8255_0_i(s16a_i8255_0_i), .i8255_0_o(i8255_0_o),
    .mcs51_0_i(s16a_mcs51_0_i), .mcs51_0_o(mcs51_0_o),
    .rom0_a(s16a_rom0_a), .rom0_d(rom0_d), .rom1_a(s16a_rom1_a), .rom1_d(rom1_d),
    .rc_req(s16a_rc_req), .rc_bank(s16a_rc_bank), .rc_a(s16a_rc_a), .rc_d(rc_d), .rc_ack(rc_ack),
    .til_req(s16a_til_req), .til_a(s16a_til_a), .til_take(til_take), .til_rdy(til_rdy),
    .spr_req(s16a_spr_req), .spr_a(s16a_spr_a), .spr_take(spr_take), .spr_rdy(spr_rdy),
    .drom_q(drom_q),
    .smp_en(s16a_smp_en), .smp_a(s16a_smp_a), .smp_q(smp_q), .smp_rdy(smp_rdy),
    .crt_flip(crt_flip), .h_adj(h_adj), .v_adj(v_adj),
    .video_r(s16a_r), .video_g(s16a_g), .video_b(s16a_b),
    .video_hs(s16a_hs), .video_vs(s16a_vs), .video_hblank(s16a_hb), .video_vblank(s16a_vb),
    .audio(s16a_audio),
    .pr_i(s16a_pr_i[27:0]), .pr_o(pool_o[27:0])
);
assign s16a_pr_i[28] = '0;

// s16b: System 16B (variant 2, rtl/boards/s16b/s16b_board.sv)
logic        s16b_ce, s16b_hs, s16b_vs, s16b_hb, s16b_vb;
logic  [7:0] s16b_r, s16b_g, s16b_b;
logic signed [15:0] s16b_audio;

s16b_board s16b
(
    .clk(clk),
    .reset(reset | ~is_s16b),
    .pause(pause),
    .game_cfg(game_cfg),
    .ce_pix(s16b_ce),
    .in_ports(in_ports),
    .analog(analog),
    .mahjong(mahjong),
    .m68k_0_i(s16b_m68k_0_i), .m68k_0_o(m68k_0_o), .m68k_0_cen_p(s16b_m68k_0_cen_p), .m68k_0_cen_n(s16b_m68k_0_cen_n),
    .m68k_0_dec_a(s16b_m68k_0_dec_a), .m68k_0_dec_op(s16b_m68k_0_dec_op), .m68k_0_dec_din(s16b_m68k_0_dec_din),
    .m68k_0_dec_mode(s16b_m68k_0_dec_mode), .m68k_0_dec_dout(m68k_0_dec_dout), .m68k_0_dec_ready(m68k_0_dec_ready),
    .sega_315_5195_0_i(s16b_sega_315_5195_0_i), .sega_315_5195_0_o(sega_315_5195_0_o),
    .m5195_tgt(m5195_tgt), .m5195_tgt_a(m5195_tgt_a),
    .sega_315_5248_0_i(s16b_sega_315_5248_0_i), .sega_315_5248_0_o(sega_315_5248_0_o),
    .sega_315_5250_0_i(s16b_sega_315_5250_0_i), .sega_315_5250_0_o(sega_315_5250_0_o),
    .sega_315_5250_1_i(s16b_sega_315_5250_1_i), .sega_315_5250_1_o(sega_315_5250_1_o),
    .z80_0_i(s16b_z80_0_i), .z80_0_o(z80_0_o),
    .ym2151_0_i(s16b_ym2151_0_i), .ym2151_0_o(ym2151_0_o),
    .upd7759_0_i(s16b_upd7759_0_i), .upd7759_0_o(upd7759_0_o),
    .mc8123_0_i(s16b_mc8123_0_i), .mc8123_0_o(mc8123_0_o),
    .okim6295_0_i(s16b_okim6295_0_i), .okim6295_0_o(okim6295_0_o),
    .ym2413_0_i(s16b_ym2413_0_i), .ym2413_0_o(ym2413_0_o),
    .mcs51_0_i(s16b_mcs51_0_i), .mcs51_0_o(mcs51_0_o),
    .rom0_a(s16b_rom0_a), .rom0_d(rom0_d),
    .rc_req(s16b_rc_req), .rc_bank(s16b_rc_bank), .rc_a(s16b_rc_a), .rc_d(rc_d), .rc_ack(rc_ack),
    .til_req(s16b_til_req), .til_a(s16b_til_a), .til_take(til_take), .til_rdy(til_rdy),
    .spr_req(s16b_spr_req), .spr_a(s16b_spr_a), .spr_take(spr_take), .spr_rdy(spr_rdy),
    .drom_q(drom_q),
    .smp_en(s16b_smp_en), .smp_a(s16b_smp_a), .smp_q(smp_q), .smp_rdy(smp_rdy),
    .dram_req(s16b_dram_req), .dram_a(s16b_dram_a), .dram_take(dram_take), .dram_rdy(dram_rdy),
    .dram_we(s16b_dram_we), .dram_wa(s16b_dram_wa), .dram_wd(s16b_dram_wd), .dram_wbe(s16b_dram_wbe),
    .dram_wbusy(dram_wbusy), .dram_fresh(dram_fresh), .dram_fresh_clr(s16b_dram_fresh_clr),
    .crt_flip(crt_flip), .h_adj(h_adj), .v_adj(v_adj),
    .video_r(s16b_r), .video_g(s16b_g), .video_b(s16b_b),
    .video_hs(s16b_hs), .video_vs(s16b_vs), .video_hblank(s16b_hb), .video_vblank(s16b_vb),
    .audio(s16b_audio),
    .pr_i(s16b_pr_i), .pr_o(pool_o)
);

/* verilator lint_off UNUSED */
wire unused_s16a = &{1'b0, core_byte, game_flags2, sega_315_5250_0_o.irq, sega_315_5250_0_o.zq, sega_315_5250_0_o.zint,
                     sega_315_5250_1_o.irq, sega_315_5250_1_o.zq, sega_315_5250_1_o.zint};
/* verilator lint_on UNUSED */

// the running board's raster and audio (variant 0: the s16a outputs, its board held in reset)
assign ce_pix       = is_s16b ? s16b_ce    : s16a_ce;
assign video_r      = is_s16b ? s16b_r     : s16a_r;
assign video_g      = is_s16b ? s16b_g     : s16a_g;
assign video_b      = is_s16b ? s16b_b     : s16a_b;
assign video_hs     = is_s16b ? s16b_hs    : s16a_hs;
assign video_vs     = is_s16b ? s16b_vs    : s16a_vs;
assign video_hblank = is_s16b ? s16b_hb    : s16a_hb;
assign video_vblank = is_s16b ? s16b_vb    : s16a_vb;
assign audio_l      = is_s16b ? s16b_audio : s16a_audio;
assign audio_r      = is_s16b ? s16b_audio : s16a_audio;

endmodule
