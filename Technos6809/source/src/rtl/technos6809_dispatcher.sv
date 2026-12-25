//============================================================================
//  technos6809_dispatcher - Technos6809 shared pools and board select
//  Copyright (C) 2026 Rodimus
//============================================================================

module technos6809_dispatcher
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    input  logic  [7:0] variant,
    input  logic  [7:0] core_byte,
    input  logic  [7:0] game_flags2,
    output logic        ce_pix,

    input  logic [47:0] in_ports,

    input  logic [24:0] ioctl_addr,
    input  logic  [7:0] ioctl_dout,
    input  logic        ioctl_wr0,

    // DDR3 index-0 image (top level ddr_rom, ROM_DDR = 1): row port (rom_rows below) and byte port (samples)
    output logic        ddr_row_req,
    output logic [24:0] ddr_row_addr,
    input  logic [63:0] ddr_row_q,
    input  logic        ddr_row_rdy,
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

    output logic signed [15:0] audio_l,
    output logic signed [15:0] audio_r,

    input  logic [15:0] hs_address,
    input  logic  [7:0] hs_data_in,
    output logic  [7:0] hs_data_out,
    input  logic        hs_write
);

// variant: 0 test card, 1 dd, 2 d2, 3 cg, 4 xs, 5 bl
wire is_tc = variant == 8'd0;
wire is_dd = variant == 8'd1;
wire is_d2 = variant == 8'd2;
wire is_cg = variant == 8'd3;
wire is_xs = variant == 8'd4;
wire is_bl = variant == 8'd5;

/////////////////////////////  Clock enables  /////////////////////////////

// clk = 48 MHz = 4 x the 12 MHz crystal; every rate of that crystal is a plain divide inside the board. The second
// crystals have no common multiple with it: exact-ratio enables, one clk wide.
//   ce_3m58  3.579545 MHz = 48 x 105 / 1408    ce_oki  1.056 MHz = 48 x 11 / 500    ce_9m26  9.26375 MHz = 48 x 7411 / 38400
logic        ce_3m58, ce_oki, ce_9m26;
logic [10:0] fm_acc  = '0;
logic  [8:0] oki_acc = '0;
logic [15:0] mcu_acc = '0;
always_ff @(posedge clk) begin
    ce_3m58 <= fm_acc  >= 11'd1303;
    fm_acc  <= fm_acc  >= 11'd1303 ? fm_acc - 11'd1303 : fm_acc + 11'd105;
    ce_oki  <= oki_acc >= 9'd489;
    oki_acc <= oki_acc >= 9'd489 ? oki_acc - 9'd489 : oki_acc + 9'd11;
    ce_9m26 <= mcu_acc >= 16'd30989;
    mcu_acc <= mcu_acc >= 16'd30989 ? mcu_acc - 16'd30989 : mcu_acc + 16'd7411;
end

/////////////////////////////  Shared CPU / sound chip pool  /////////////////////////////

localparam chip_pool_pkg::mc68705p3_i_t MC68705P3_IDLE = {1'b1, {($bits(chip_pool_pkg::mc68705p3_i_t) - 1){1'b0}}};
localparam chip_pool_pkg::ym2151_i_t YM2151_IDLE = {1'b1, {($bits(chip_pool_pkg::ym2151_i_t) - 1){1'b0}}};
localparam chip_pool_pkg::ym2203sv_i_t YM2203SV_IDLE = {1'b1, {($bits(chip_pool_pkg::ym2203sv_i_t) - 1){1'b0}}};
localparam chip_pool_pkg::ym3526_i_t YM3526_IDLE = {1'b1, {($bits(chip_pool_pkg::ym3526_i_t) - 1){1'b0}}};
localparam chip_pool_pkg::okim6295_i_t OKIM6295_IDLE = {1'b1, {($bits(chip_pool_pkg::okim6295_i_t) - 1){1'b0}}};

chip_pool_pkg::m6809_i_t m6809_0_i;
chip_pool_pkg::m6809_o_t m6809_0_o;
chip_pool_pkg::m6809_i_t m6809_1_i;
chip_pool_pkg::m6809_o_t m6809_1_o;
chip_pool_pkg::m6809_i_t m6809_2_i;
chip_pool_pkg::m6809_o_t m6809_2_o;
chip_pool_pkg::m680x_i_t m680x_0_i;
chip_pool_pkg::m680x_o_t m680x_0_o;
chip_pool_pkg::m680x_i_t m680x_1_i;
chip_pool_pkg::m680x_o_t m680x_1_o;
chip_pool_pkg::z80r_i_t z80r_0_i;
chip_pool_pkg::z80r_o_t z80r_0_o;
chip_pool_pkg::z80_i_t z80_0_i;
chip_pool_pkg::z80_o_t z80_0_o;
chip_pool_pkg::mc68705p3_i_t mc68705p3_0_i;
chip_pool_pkg::mc68705p3_o_t mc68705p3_0_o;
chip_pool_pkg::mcs48_i_t mcs48_0_i;
chip_pool_pkg::mcs48_o_t mcs48_0_o;
chip_pool_pkg::ym2151_i_t ym2151_0_i;
chip_pool_pkg::ym2151_o_t ym2151_0_o;
chip_pool_pkg::ym2203sv_i_t ym2203sv_0_i;
chip_pool_pkg::ym2203sv_o_t ym2203sv_0_o;
chip_pool_pkg::ym2203sv_i_t ym2203sv_1_i;
chip_pool_pkg::ym2203sv_o_t ym2203sv_1_o;
chip_pool_pkg::ym3526_i_t ym3526_0_i;
chip_pool_pkg::ym3526_o_t ym3526_0_o;
chip_pool_pkg::okim6295_i_t okim6295_0_i;
chip_pool_pkg::okim6295_o_t okim6295_0_o;
chip_pool_pkg::msm5205_i_t msm5205_0_i;
chip_pool_pkg::msm5205_o_t msm5205_0_o;
chip_pool_pkg::msm5205_i_t msm5205_1_i;
chip_pool_pkg::msm5205_o_t msm5205_1_o;

// main CPU: dd, d2, cg = HD6309; cg bootlegs, xs, bl = MC6809E (emulation mode)
m6309sv #(.MODEL("HD6309E")) u_m6809_0
(
    .clk(clk), .cen4(m6809_0_i.cen4), .e_in(m6809_0_i.e), .q_in(m6809_0_i.q), .reset_n(m6809_0_i.reset_n), .halt_n(m6809_0_i.halt_n),
    .nmi_n(m6809_0_i.nmi_n), .firq_n(m6809_0_i.firq_n), .irq_n(m6809_0_i.irq_n), .mrdy(m6809_0_i.mrdy),
    .dmabreq_n(m6809_0_i.dmabreq_n), .tsc(m6809_0_i.tsc), .d(m6809_0_i.d),
    .a(m6809_0_o.a), .dout(m6809_0_o.dout), .rw(m6809_0_o.rw), .ba(m6809_0_o.ba), .bs(m6809_0_o.bs), .e(m6809_0_o.e),
    .q(m6809_0_o.q), .lic(m6809_0_o.lic), .avma(m6809_0_o.avma), .busy(m6809_0_o.busy), .drive(m6809_0_o.drive)
);

// sub CPU: cg, ddragonbl = HD6309; cg bootlegs, xs, bl = MC6809E (emulation mode)
m6309sv #(.MODEL("HD6309E")) u_m6809_1
(
    .clk(clk), .cen4(m6809_1_i.cen4), .e_in(m6809_1_i.e), .q_in(m6809_1_i.q), .reset_n(m6809_1_i.reset_n), .halt_n(m6809_1_i.halt_n),
    .nmi_n(m6809_1_i.nmi_n), .firq_n(m6809_1_i.firq_n), .irq_n(m6809_1_i.irq_n), .mrdy(m6809_1_i.mrdy),
    .dmabreq_n(m6809_1_i.dmabreq_n), .tsc(m6809_1_i.tsc), .d(m6809_1_i.d),
    .a(m6809_1_o.a), .dout(m6809_1_o.dout), .rw(m6809_1_o.rw), .ba(m6809_1_o.ba), .bs(m6809_1_o.bs), .e(m6809_1_o.e),
    .q(m6809_1_o.q), .lic(m6809_1_o.lic), .avma(m6809_1_o.avma), .busy(m6809_1_o.busy), .drive(m6809_1_o.drive)
);

// sound CPU: dd, xs
m6809sv #(.MODEL("MC6809")) u_m6809_2
(
    .clk(clk), .cen4(m6809_2_i.cen4), .e_in(m6809_2_i.e), .q_in(m6809_2_i.q), .reset_n(m6809_2_i.reset_n), .halt_n(m6809_2_i.halt_n),
    .nmi_n(m6809_2_i.nmi_n), .firq_n(m6809_2_i.firq_n), .irq_n(m6809_2_i.irq_n), .mrdy(m6809_2_i.mrdy),
    .dmabreq_n(m6809_2_i.dmabreq_n), .tsc(m6809_2_i.tsc), .d(m6809_2_i.d),
    .a(m6809_2_o.a), .dout(m6809_2_o.dout), .rw(m6809_2_o.rw), .ba(m6809_2_o.ba), .bs(m6809_2_o.bs), .e(m6809_2_o.e),
    .q(m6809_2_o.q), .lic(m6809_2_o.lic), .avma(m6809_2_o.avma), .busy(m6809_2_o.busy), .drive(m6809_2_o.drive)
);

// sprite MCU HD63701Y0, mode 2 (expanded with ROM): dd. p5_in: IRQ1 IRQ2 MR HALT IS on bits 0-4, active low
/* verilator lint_off PINCONNECTEMPTY */
m6301ysv #(.MODEL("HD63701Y0")) u_m680x_0
(
    .clk(clk), .cen4(m680x_0_i.cen4), .reset_n(m680x_0_i.reset_n), .mode(2'd2), .nmi_n(m680x_0_i.nmi_n), .d(m680x_0_i.d),
    .a(m680x_0_o.a), .dout(m680x_0_o.dout), .rw(m680x_0_o.rw), .x_cs(m680x_0_o.x_cs), .ba(m680x_0_o.ba), .e(m680x_0_o.e), .q(m680x_0_o.q),
    .cyc_end(), .rom_a(m680x_0_o.rom_a), .rom_d(m680x_0_i.rom_d),
    .p1_in(m680x_0_i.p1_in), .p2_in(m680x_0_i.p2_in), .p3_in(m680x_0_i.p3_in), .p4_in(m680x_0_i.p4_in), .p5_in(m680x_0_i.p5_in), .p6_in(m680x_0_i.p6_in),
    .p1_out(m680x_0_o.p1_out), .p2_out(m680x_0_o.p2_out), .p3_out(m680x_0_o.p3_out), .p4_out(m680x_0_o.p4_out), .p5_out(m680x_0_o.p5_out),
    .p6_out(m680x_0_o.p6_out), .p7_out(m680x_0_o.p7_out),
    .p1_ddr(m680x_0_o.p1_ddr), .p2_ddr(m680x_0_o.p2_ddr), .p3_ddr(m680x_0_o.p3_ddr), .p4_ddr(m680x_0_o.p4_ddr), .p5_ddr(m680x_0_o.p5_ddr),
    .p6_ddr(m680x_0_o.p6_ddr)
);
assign m680x_0_o.vma    = m680x_0_o.x_cs;
assign m680x_0_o.os3_n  = 1'b1;
assign m680x_0_o.p7_ddr = 8'hFF;

// sprite CPU MC6803: dd (ddragonbla). p2_in[2:0] = mode straps at reset
m6800sv #(.MODEL("MC6803")) u_m680x_1
(
    .clk(clk), .cen4(m680x_1_i.cen4), .reset_n(m680x_1_i.reset_n), .halt_n(1'b1), .mr(1'b1), .re(1'b1), .irq_n(m680x_1_i.irq_n),
    .nmi_n(m680x_1_i.nmi_n), .d(m680x_1_i.d), .a(m680x_1_o.a), .dout(m680x_1_o.dout), .rw(m680x_1_o.rw), .vma(m680x_1_o.vma), .ba(m680x_1_o.ba),
    .e(m680x_1_o.e), .q(m680x_1_o.q), .x_cs(m680x_1_o.x_cs), .rom_a(m680x_1_o.rom_a), .rom_d(8'hFF),
    .p1_in(m680x_1_i.p1_in), .p2_in(m680x_1_i.p2_in[4:0]), .p3_in(8'hFF), .p4_in(8'hFF), .is3_n(1'b1),
    .p1_out(m680x_1_o.p1_out), .p1_ddr(m680x_1_o.p1_ddr), .p2_out(m680x_1_o.p2_out[4:0]), .p2_ddr(m680x_1_o.p2_ddr[4:0]),
    .p3_out(m680x_1_o.p3_out), .p3_ddr(m680x_1_o.p3_ddr), .p4_out(m680x_1_o.p4_out), .p4_ddr(m680x_1_o.p4_ddr), .os3_n(m680x_1_o.os3_n), .mode()
);
/* verilator lint_on PINCONNECTEMPTY */
assign m680x_1_o.p2_out[7:5] = 3'd0;
assign m680x_1_o.p2_ddr[7:5] = 3'd0;
assign m680x_1_o.p5_out = 8'd0;
assign m680x_1_o.p5_ddr = 8'd0;
assign m680x_1_o.p6_out = 8'd0;
assign m680x_1_o.p6_ddr = 8'd0;
assign m680x_1_o.p7_out = 8'd0;
assign m680x_1_o.p7_ddr = 8'd0;

// sub CPU Z80 with RESET / WAIT / BUSRQ: d2
t80sv_z80r #(.WAIT_PIN(1'b1), .BUSRQ_PIN(1'b1)) u_z80r_0 (.clk(clk), .i(z80r_0_i), .o(z80r_0_o));

// sound CPU Z80: d2, cg
t80sv_z80 u_z80_0 (.clk(clk), .reset_n(~reset & (is_d2 | is_cg)), .i(z80_0_i), .o(z80_0_o));

// MC68705: dd (darktowr machine, P3), xs (P5). EPROM = index-0 bytes 0x2C000-0x2C7FF, loaded here
wire eprom_wr = ioctl_wr0 && ioctl_addr[24:11] == 14'h058;
mc68705p3 u_mc68705p3_0
(
    .clk(clk), .ce_4m(mc68705p3_0_i.ce_4m), .reset(mc68705p3_0_i.reset), .irq_n(mc68705p3_0_i.irq_n),
    .pa_in(mc68705p3_0_i.pa_in), .pa_out(mc68705p3_0_o.pa_out), .pa_latch_out(mc68705p3_0_o.pa_latch_out), .pa_wr_stb(mc68705p3_0_o.pa_wr_stb),
    .pb_in(mc68705p3_0_i.pb_in), .pb_out(mc68705p3_0_o.pb_out), .pb_ddr(mc68705p3_0_o.pb_ddr),
    .pc_in(mc68705p3_0_i.pc_in[3:0]), .pc_out(mc68705p3_0_o.pc_out[3:0]), .pc_ddr(mc68705p3_0_o.pc_ddr[3:0]),
    .rom_wr(eprom_wr), .rom_addr(ioctl_addr[10:0]), .rom_data(ioctl_dout), .pd_in(8'hFF), .an_in(32'hFFFFFFFF)
);
assign mc68705p3_0_o.pc_out[7:4] = 4'd0;
assign mc68705p3_0_o.pc_ddr[7:4] = 4'd0;

// i8748 (64 bytes RAM): cg (saiyugoub1); its 1K program = store 0x28000 through rom3
t48sv_mcs48_pool #(.RAM_AW(6)) u_mcs48_0 (.clk(clk), .i(mcs48_0_i), .o(mcs48_0_o));

// dd, d2, cg
ym2151sv_fleet u_ym2151_0 (.clk(clk), .i(ym2151_0_i), .o(ym2151_0_o));
// xs, cg (saiyugoub2)
ym2203sv_fleet u_ym2203sv_0 (.clk(clk), .i(ym2203sv_0_i), .o(ym2203sv_0_o));
ym2203sv_fleet u_ym2203sv_1 (.clk(clk), .i(ym2203sv_1_i), .o(ym2203sv_1_o));
// bl
ym3526sv_fleet #(.TYPE(0)) u_ym3526_0 (.clk(clk), .i(ym3526_0_i), .o(ym3526_0_o));
// d2, cg
okim6295 u_okim6295_0
(
    .clk(clk), .reset(okim6295_0_i.reset), .cen(okim6295_0_i.cen), .pin7(okim6295_0_i.pin7), .vrst(okim6295_0_i.vrst), .wr(okim6295_0_i.wr),
    .din(okim6295_0_i.din), .dout(okim6295_0_o.dout), .idle(okim6295_0_o.idle), .rom_addr(okim6295_0_o.rom_addr), .rom_rd(okim6295_0_o.rom_rd),
    .rom_data(okim6295_0_i.rom_data), .rom_ok(okim6295_0_i.rom_ok), .sample(okim6295_0_o.sample), .sample_ce(okim6295_0_o.sample_ce)
);
// dd (both), cg (saiyugoub1: 0)
msm5205 u_msm5205_0 (.clk(clk), .step(msm5205_0_i.step), .rst(msm5205_0_i.rst), .data(msm5205_0_i.data), .signal(msm5205_0_o.signal));
msm5205 u_msm5205_1 (.clk(clk), .step(msm5205_1_i.step), .rst(msm5205_1_i.rst), .data(msm5205_1_i.data), .signal(msm5205_1_o.signal));

/////////////////////////////  Shared ROM blocks  /////////////////////////////

// One packed store, index-0 bytes 0x00000-0x2BFFF (176 KB = Double Dragon, the largest set), linear load decode.
//          main program         sub program             sound program     0x28000-0x2BFFF
//   dd     00000-1FFFF          -                       20000-27FFF       sprite CPU 16K
//   d2     00000-1FFFF          DDR3 40000-4BFFF        20000-27FFF       -
//   cg     00000-1FFFF          DDR3 40000-5FFFF        20000-27FFF       i8748 1K
//   xs     00000-0FFFF          10000-1FFFF             20000-27FFF       -
//   bl     00000-0BFFF          10000-1BFFF             -                 -
// A program = its fixed half (CPU 8000-FFFF) first, then the 16K banks of the CPU 4000-7FFF window in order.
// Readers rom0 main, rom1 sub, rom2 sound, rom3 MCU: one read port, four turns; rom<n>_d = the byte at rom<n>_a at
// most 6 clk after rom<n>_a changes.
localparam int ROM_AW = 18;
localparam int ROM_RD = 4;

logic [ROM_RD-1:0][ROM_AW-1:0] rom_a;
logic [ROM_RD-1:0]       [7:0] rom_d;
logic              [1:0] rd_n = 2'd0, rd_n1 = 2'd0;
logic       [ROM_AW-1:0] st_a;
logic              [2:0] st_sel = 3'd0;
logic              [7:0] st_q0, st_q1, st_q2;

assign st_a = rom_a[rd_n];
always_ff @(posedge clk) begin
    rd_n   <= rd_n + 2'd1;
    rd_n1  <= rd_n;
    st_sel <= st_a[17:15];
    rom_d[rd_n1] <= !st_sel[2] ? st_q0 : st_sel == 3'd4 ? st_q1 : st_sel == 3'd5 ? st_q2 : 8'hFF;
end

wire st_wr = ioctl_wr0 && ioctl_addr[24:18] == 7'd0;
/* verilator lint_off PINCONNECTEMPTY */
dpram_dc #(.widthad_a(17)) rom_st0
(
    .clock_a(clk), .address_a(ioctl_addr[16:0]), .data_a(ioctl_dout), .wren_a(st_wr && !ioctl_addr[17]), .byteena_a(1'b1), .q_a(),
    .clock_b(clk), .address_b(st_a[16:0]), .data_b(8'd0), .wren_b(1'b0), .byteena_b(1'b1), .q_b(st_q0)
);
dpram_dc #(.widthad_a(15)) rom_st1
(
    .clock_a(clk), .address_a(ioctl_addr[14:0]), .data_a(ioctl_dout), .wren_a(st_wr && ioctl_addr[17:15] == 3'd4), .byteena_a(1'b1), .q_a(),
    .clock_b(clk), .address_b(st_a[14:0]), .data_b(8'd0), .wren_b(1'b0), .byteena_b(1'b1), .q_b(st_q1)
);
dpram_dc #(.widthad_a(14)) rom_st2
(
    .clock_a(clk), .address_a(ioctl_addr[13:0]), .data_a(ioctl_dout), .wren_a(st_wr && ioctl_addr[17:14] == 4'd10), .byteena_a(1'b1), .q_a(),
    .clock_b(clk), .address_b(st_a[13:0]), .data_b(8'd0), .wren_b(1'b0), .byteena_b(1'b1), .q_b(st_q2)
);
/* verilator lint_on PINCONNECTEMPTY */

// DDR3 regions (index-0 byte addresses): 40000 sub program, 60000 chars, 80000 tiles, C0000 tiles2 (xs) or samples,
// 100000 sprites. rom_rows client 0 = the sub-program cache, clients 1-4 = the board's rr_*[3:0].
logic  [4:0]       rw_req, rw_gnt, rw_rdy;
logic  [4:0][24:0] rw_addr;
logic [63:0]       rr_q;
logic  [3:0]       rr_req, rr_gnt, rr_rdy;
logic  [3:0][24:0] rr_addr;

rom_rows #(.N(5), .INFL(4)) rows
(
    .clk(clk), .reset(reset), .req(rw_req), .addr(rw_addr), .gnt(rw_gnt), .rdy(rw_rdy), .q(rr_q),
    .row_req(ddr_row_req), .row_addr(ddr_row_addr), .row_q(ddr_row_q), .row_rdy(ddr_row_rdy)
);
assign rw_req[4:1]  = rr_req;
assign rw_addr[4:1] = rr_addr;
assign rr_gnt       = rw_gnt[4:1];
assign rr_rdy       = rw_rdy[4:1];

// Sub-program cache (d2, cg): 8K of 8-byte rows in RAM pool blocks 2 (data) and 9 (tags). The board holds subrom_a and
// subrom_rd; subrom_d is the byte while subrom_ok (first possible 1 clk after subrom_a), else the CPU waits. The
// sweep fetches the 8 rows that follow the address.
wire               sc_en = is_d2 | is_cg;
logic       [16:0] subrom_a;
logic              subrom_rd, subrom_ok, sc_hit, sc_rd_q;
logic        [7:0] subrom_d;
logic       [16:0] sc_a_q;
logic        [2:0] sc_sw;
wire        [24:0] sc_ix    = {8'h02, subrom_a};
wire        [24:0] sc_sw_ix = {8'h02, subrom_a[16:3] + {11'd0, sc_sw}, 3'b000};
ram_pool_pkg::pram_i_t [1:0] sc_pr_i;
ram_pool_pkg::pram_o_t [1:0] sc_pr_o;

always_ff @(posedge clk) begin
    sc_a_q  <= subrom_a;
    sc_rd_q <= subrom_rd;
end
// the byte is kept from its first hit until the CPU's read ends: a late sweep row may take its place in the cache before that
logic              sb_v;
logic       [16:0] sb_a;
logic        [7:0] sb_q, sc_q;
wire               sc_ok  = sc_hit && sc_rd_q && sc_a_q == subrom_a;
wire               sb_hit = sb_v && subrom_rd && sb_a == subrom_a;
assign subrom_ok = sb_hit || sc_ok;
assign subrom_d  = sb_hit ? sb_q : sc_q;
always_ff @(posedge clk) begin
    if (!subrom_rd || sb_a != subrom_a) sb_v <= 1'b0;
    if (sc_ok && !sb_hit) begin
        sb_v <= subrom_rd;
        sb_a <= subrom_a;
        sb_q <= sc_q;
    end
end

ddr_row_cache #(.IW(10), .RB(16), .SWB(3)) subcache
(
    .clk(clk), .reset(reset | ~sc_en), .en(sc_en), .ann_valid(1'b0), .ann_ix(25'd0), .rd_ix(sc_ix),
    .rd_need(subrom_rd & ~subrom_ok & sc_rd_q), .sw_row(sc_sw), .sw_ix(sc_sw_ix), .rd_q(sc_q), .rd_hit(sc_hit),
    .rr_req(rw_req[0]), .rr_addr(rw_addr[0]), .rr_gnt(rw_gnt[0]), .rr_rdy(rw_rdy[0]), .rr_q(rr_q),
    .pr_i(sc_pr_i), .pr_o(sc_pr_o)
);

// shared picture (tn_video, below) of dd, d2, cg, xs: its buses
wire            is_tn = is_dd | is_d2 | is_cg | is_xs;
tn_pkg::vid_i_t dd_vid, d2_vid, cg_vid, xs_vid, vid_i;
tn_pkg::vid_o_t vid_o;
logic        tn_ce, tn_lt, tn_ls, tn_hs, tn_vs, tn_hb, tn_vb;
logic  [7:0] tn_r, tn_g, tn_b;
logic  [8:0] tn_vc;
logic  [3:0] tn_rr_req;
logic  [3:0][24:0] tn_rr_addr;
logic [12:0] txt_a, bg0_a, bg1_a;
logic  [7:0] txt_d, bg0_d, bg1_d;
logic        txt_we, bg0_we, bg1_we;
logic [10:0] tn_spr_a;
logic  [9:0] tn_pal_a;
logic  [8:0] lw_a, lr_a;
logic  [7:0] lw_d;
logic        lw_we, lr_we;
/* verilator lint_off UNUSED */
logic  [2:0] tn_pph;
logic  [8:0] tn_hc;
logic  [3:0] tn_late;
/* verilator lint_on UNUSED */

/////////////////////////////  Shared RAM pool  /////////////////////////////

//   block      dd                d2              cg              xs              bl
//   0 (8K)     work 4K           work 6K         shared 8K       shared 8K       work 4K        port B: sub CPU / hiscore
//   1 (8K)     sound 4K          sound 2K        sound 2K        sound 2K        bitmap plane 0
//   2 (8K)     sub 4K (bl, bla)  sub cache data  sub cache data  -               bitmap plane 1
//   3 (8K)     chars 2K          chars 2K        chars 2K        chars 2K        bitmap plane 2
//   4 (8K)     bg 2K             bg 2K           bg 2K           bg0 2K          bitmap CPU read-back
//   5 (2K)     sprite comm 512   sprite comm 1K  -               bg1 2K          tiles 2K
//   6 (2K)     sprites 2K        sprites 2K      sprites 384     sprites 384     sprites 256
//   7 (1K)     palette           palette         palette         palette         palette 64 + blue bit
//   8 (1K)     sprite line buffers, 2 x 256 (every board); test card: hiscore
//   9 (1K)     -                 sub cache tags  sub cache tags  -               -
localparam int RAM_BLOCKS = 10;

ram_pool_pkg::pram_i_t [0:0] tc_pr_i;
ram_pool_pkg::pram_i_t [RAM_BLOCKS-1:0] dd_pr_i, d2_pr_i, cg_pr_i, xs_pr_i, bl_pr_i, bd_pr_i, pool_i;
ram_pool_pkg::pram_o_t [RAM_BLOCKS-1:0] pool_o;

assign bd_pr_i = is_dd ? dd_pr_i : is_d2 ? d2_pr_i : is_cg ? cg_pr_i : is_xs ? xs_pr_i : is_bl ? bl_pr_i : '0;
always_comb begin
    pool_i = bd_pr_i;
    if (is_tc) pool_i[8] = tc_pr_i[0];
    if (is_tn) begin
        pool_i[3].b_addr = {3'd0, txt_a};
        pool_i[3].b_d    = txt_d;
        pool_i[3].b_we   = txt_we;
        pool_i[4].b_addr = {3'd0, bg0_a};
        pool_i[4].b_d    = bg0_d;
        pool_i[4].b_we   = bg0_we;
        pool_i[6].b_addr = {5'd0, tn_spr_a};
        pool_i[6].b_we   = 1'b0;
        pool_i[7].b_addr = {6'd0, tn_pal_a};
        pool_i[7].b_we   = 1'b0;
        pool_i[8].a_addr = {7'd0, lw_a};
        pool_i[8].a_d    = lw_d;
        pool_i[8].a_we   = lw_we;
        pool_i[8].b_addr = {7'd0, lr_a};
        pool_i[8].b_d    = 8'd0;
        pool_i[8].b_we   = lr_we;
    end
    if (is_xs) begin
        pool_i[2].b_addr = {3'd0, bg1_a};
        pool_i[2].b_d    = bg1_d;
        pool_i[2].b_we   = bg1_we;
    end
    if (sc_en) begin
        pool_i[2] = sc_pr_i[0];
        pool_i[9] = sc_pr_i[1];
    end
end
assign sc_pr_o[0] = pool_o[2];
assign sc_pr_o[1] = pool_o[9];

function automatic int ram_aw(input int n);
    ram_aw = n <= 4 ? 13 : n <= 6 ? 11 : 10;
endfunction

genvar pn;
generate
    for (pn = 0; pn < RAM_BLOCKS; pn = pn + 1) begin : rpool
        localparam int AW = ram_aw(pn);
        dpram_dc #(.widthad_a(AW)) ram
        (
            .clock_a(clk), .address_a(pool_i[pn].a_addr[AW-1:0]), .data_a(pool_i[pn].a_d), .wren_a(pool_i[pn].a_we), .byteena_a(1'b1),
            .q_a(pool_o[pn].a_q),
            .clock_b(clk), .address_b(pool_i[pn].b_addr[AW-1:0]), .data_b(pool_i[pn].b_d), .wren_b(pool_i[pn].b_we), .byteena_b(1'b1),
            .q_b(pool_o[pn].b_q)
        );
    end
endgenerate

/////////////////////////////  Shared picture (dd, d2, cg, xs)  /////////////////////////////

assign vid_i = is_dd ? dd_vid : is_d2 ? d2_vid : is_cg ? cg_vid : xs_vid;
always_ff @(posedge clk) tn_ls <= tn_lt;
assign vid_o.vc         = tn_vc;
assign vid_o.line_start = tn_ls;
assign vid_o.vblank     = tn_vc[8] | (tn_vc >= 9'h0F8);

tn_video picture
(
    .clk(clk), .reset(reset | ~is_tn), .en(is_tn), .kind(is_dd ? 2'd0 : is_d2 ? 2'd1 : is_cg ? 2'd2 : 2'd3),
    .gfx1k(vid_i.gfx1k), .half(vid_i.half), .swap(vid_i.swap), .flip(vid_i.flip ^ crt_flip), .pri(vid_i.pri),
    .sx0(vid_i.sx0), .sy0(vid_i.sy0), .sx1(vid_i.sx1), .sy1(vid_i.sy1), .h_adj(h_adj), .v_adj(v_adj),
    .ce_pix(tn_ce), .pph(tn_pph), .hc(tn_hc), .vc(tn_vc), .line_tick(tn_lt),
    .rr_req(tn_rr_req), .rr_addr(tn_rr_addr), .rr_gnt(rr_gnt), .rr_rdy(rr_rdy), .rr_q(rr_q),
    .txt_a(txt_a), .txt_d(txt_d), .txt_we(txt_we), .txt_q(pool_o[3].b_q),
    .bg0_a(bg0_a), .bg0_d(bg0_d), .bg0_we(bg0_we), .bg0_q(pool_o[4].b_q),
    .bg1_a(bg1_a), .bg1_d(bg1_d), .bg1_we(bg1_we), .bg1_q(pool_o[2].b_q),
    .spr_a(tn_spr_a), .spr_q(pool_o[6].b_q), .pal_a(tn_pal_a), .pal_q(pool_o[7].b_q),
    .lw_a(lw_a), .lw_d(lw_d), .lw_we(lw_we), .lr_a(lr_a), .lr_we(lr_we), .lr_q(pool_o[8].b_q),
    .r(tn_r), .g(tn_g), .b(tn_b), .hs(tn_hs), .vs(tn_vs), .hblank(tn_hb), .vblank(tn_vb), .late(tn_late)
);

/////////////////////////////  Boards  /////////////////////////////

/* verilator lint_off UNUSED */
logic [11:0] tc_rom_a;
/* verilator lint_on UNUSED */
logic        tc_ce, tc_hs, tc_vs, tc_hb, tc_vb;
logic  [7:0] tc_r, tc_g, tc_b, tc_hs_d;
logic signed [15:0] tc_audio;

testcard_board testcard
(
    .clk(clk),
    .reset(reset | ~is_tc),
    .pause(pause),
    .ce_pix(tc_ce),
    .in_ports(in_ports),
    .rom_a(tc_rom_a),
    .rom_d(8'd0),
    .crt_flip(crt_flip),
    .h_adj(h_adj),
    .v_adj(v_adj),
    .video_r(tc_r),
    .video_g(tc_g),
    .video_b(tc_b),
    .video_hs(tc_hs),
    .video_vs(tc_vs),
    .video_hblank(tc_hb),
    .video_vblank(tc_vb),
    .audio(tc_audio),
    .hs_address(hs_address),
    .hs_data_in(hs_data_in),
    .hs_data_out(tc_hs_d),
    .hs_write(hs_write),
    .pr_i(tc_pr_i),
    .pr_o(pool_o[8:8])
);


// dd: Double Dragon board (ddragon, darktowr, toffy)
chip_pool_pkg::m6809_i_t dd_m6809_0_i;
chip_pool_pkg::m6809_i_t dd_m6809_1_i;
chip_pool_pkg::m6809_i_t dd_m6809_2_i;
chip_pool_pkg::m680x_i_t dd_m680x_0_i;
chip_pool_pkg::m680x_i_t dd_m680x_1_i;
chip_pool_pkg::mc68705p3_i_t dd_mc68705p3_0_i;
chip_pool_pkg::ym2151_i_t dd_ym2151_0_i;
chip_pool_pkg::msm5205_i_t dd_msm5205_0_i;
chip_pool_pkg::msm5205_i_t dd_msm5205_1_i;
logic [ROM_RD-1:0][ROM_AW-1:0] dd_rom_a;
logic        dd_byte_en;
logic [24:0] dd_byte_addr;
logic  [7:0] dd_hs_d;
logic signed [15:0] dd_audio;

dd_board dd
(
    .clk(clk), .reset(reset | ~is_dd), .pause(pause), .ce_3m58(ce_3m58), .opt(game_flags2), .in_ports(in_ports),
    .m6809_0_i(dd_m6809_0_i), .m6809_0_o(m6809_0_o), .m6809_1_i(dd_m6809_1_i), .m6809_1_o(m6809_1_o),
    .m6809_2_i(dd_m6809_2_i), .m6809_2_o(m6809_2_o), .m680x_0_i(dd_m680x_0_i), .m680x_0_o(m680x_0_o),
    .m680x_1_i(dd_m680x_1_i), .m680x_1_o(m680x_1_o), .mc68705p3_0_i(dd_mc68705p3_0_i), .mc68705p3_0_o(mc68705p3_0_o),
    .ym2151_0_i(dd_ym2151_0_i), .ym2151_0_o(ym2151_0_o), .msm5205_0_i(dd_msm5205_0_i), .msm5205_0_o(msm5205_0_o),
    .msm5205_1_i(dd_msm5205_1_i), .msm5205_1_o(msm5205_1_o),
    .rom_a(dd_rom_a), .rom_d(rom_d), .ddr_byte_en(dd_byte_en), .ddr_byte_addr(dd_byte_addr), .ddr_byte_q(ddr_byte_q),
    .ddr_byte_rdy(ddr_byte_rdy), .vid_i(dd_vid), .vid_o(vid_o), .audio(dd_audio),
    .hs_address(hs_address), .hs_data_in(hs_data_in), .hs_data_out(dd_hs_d), .hs_write(hs_write), .pr_i(dd_pr_i), .pr_o(pool_o)
);

// d2: Double Dragon II board
chip_pool_pkg::m6809_i_t d2_m6809_0_i;
chip_pool_pkg::z80r_i_t d2_z80r_0_i;
chip_pool_pkg::z80_i_t d2_z80_0_i;
chip_pool_pkg::ym2151_i_t d2_ym2151_0_i;
chip_pool_pkg::okim6295_i_t d2_okim6295_0_i;
logic [ROM_RD-1:0][ROM_AW-1:0] d2_rom_a;
logic [16:0] d2_subrom_a;
logic        d2_subrom_rd;
logic        d2_byte_en;
logic [24:0] d2_byte_addr;
logic  [7:0] d2_hs_d;
logic signed [15:0] d2_audio;
d2_board d2
(
    .clk(clk), .reset(reset | ~is_d2), .pause(pause), .ce_3m58(ce_3m58), .ce_oki(ce_oki), .in_ports(in_ports),
    .m6809_0_i(d2_m6809_0_i), .m6809_0_o(m6809_0_o),
    .z80r_0_i(d2_z80r_0_i), .z80r_0_o(z80r_0_o),
    .z80_0_i(d2_z80_0_i), .z80_0_o(z80_0_o),
    .ym2151_0_i(d2_ym2151_0_i), .ym2151_0_o(ym2151_0_o),
    .okim6295_0_i(d2_okim6295_0_i), .okim6295_0_o(okim6295_0_o),
    .rom_a(d2_rom_a), .rom_d(rom_d),
    .subrom_a(d2_subrom_a), .subrom_rd(d2_subrom_rd), .subrom_d(subrom_d), .subrom_ok(subrom_ok),
    .ddr_byte_en(d2_byte_en), .ddr_byte_addr(d2_byte_addr), .ddr_byte_q(ddr_byte_q), .ddr_byte_rdy(ddr_byte_rdy),
    .vid_i(d2_vid), .vid_o(vid_o), .audio(d2_audio),
    .hs_address(hs_address), .hs_data_in(hs_data_in), .hs_data_out(d2_hs_d), .hs_write(hs_write), .pr_i(d2_pr_i), .pr_o(pool_o)
);

// cg: China Gate board
chip_pool_pkg::m6809_i_t cg_m6809_0_i;
chip_pool_pkg::m6809_i_t cg_m6809_1_i;
chip_pool_pkg::z80_i_t cg_z80_0_i;
chip_pool_pkg::mcs48_i_t cg_mcs48_0_i;
chip_pool_pkg::ym2151_i_t cg_ym2151_0_i;
chip_pool_pkg::ym2203sv_i_t cg_ym2203sv_0_i;
chip_pool_pkg::ym2203sv_i_t cg_ym2203sv_1_i;
chip_pool_pkg::okim6295_i_t cg_okim6295_0_i;
chip_pool_pkg::msm5205_i_t cg_msm5205_0_i;
logic [ROM_RD-1:0][ROM_AW-1:0] cg_rom_a;
logic [16:0] cg_subrom_a;
logic        cg_subrom_rd;
logic        cg_byte_en;
logic [24:0] cg_byte_addr;
logic  [7:0] cg_hs_d;
logic signed [15:0] cg_audio;
cg_board cg
(
    .clk(clk), .reset(reset | ~is_cg), .pause(pause), .ce_3m58(ce_3m58), .ce_oki(ce_oki), .ce_9m26(ce_9m26), .opt(game_flags2), .in_ports(in_ports),
    .m6809_0_i(cg_m6809_0_i), .m6809_0_o(m6809_0_o),
    .m6809_1_i(cg_m6809_1_i), .m6809_1_o(m6809_1_o),
    .z80_0_i(cg_z80_0_i), .z80_0_o(z80_0_o),
    .mcs48_0_i(cg_mcs48_0_i), .mcs48_0_o(mcs48_0_o),
    .ym2151_0_i(cg_ym2151_0_i), .ym2151_0_o(ym2151_0_o),
    .ym2203sv_0_i(cg_ym2203sv_0_i), .ym2203sv_0_o(ym2203sv_0_o),
    .ym2203sv_1_i(cg_ym2203sv_1_i), .ym2203sv_1_o(ym2203sv_1_o),
    .okim6295_0_i(cg_okim6295_0_i), .okim6295_0_o(okim6295_0_o),
    .msm5205_0_i(cg_msm5205_0_i), .msm5205_0_o(msm5205_0_o),
    .rom_a(cg_rom_a), .rom_d(rom_d),
    .subrom_a(cg_subrom_a), .subrom_rd(cg_subrom_rd), .subrom_d(subrom_d), .subrom_ok(subrom_ok),
    .ddr_byte_en(cg_byte_en), .ddr_byte_addr(cg_byte_addr), .ddr_byte_q(ddr_byte_q), .ddr_byte_rdy(ddr_byte_rdy),
    .vid_i(cg_vid), .vid_o(vid_o), .audio(cg_audio),
    .hs_address(hs_address), .hs_data_in(hs_data_in), .hs_data_out(cg_hs_d), .hs_write(hs_write), .pr_i(cg_pr_i), .pr_o(pool_o)
);

// xs: Xain'd Sleena board
chip_pool_pkg::m6809_i_t xs_m6809_0_i;
chip_pool_pkg::m6809_i_t xs_m6809_1_i;
chip_pool_pkg::m6809_i_t xs_m6809_2_i;
chip_pool_pkg::mc68705p3_i_t xs_mc68705p3_0_i;
chip_pool_pkg::ym2203sv_i_t xs_ym2203sv_0_i;
chip_pool_pkg::ym2203sv_i_t xs_ym2203sv_1_i;
logic [ROM_RD-1:0][ROM_AW-1:0] xs_rom_a;
logic  [7:0] xs_hs_d;
logic signed [15:0] xs_audio;
xs_board xs
(
    .clk(clk), .reset(reset | ~is_xs), .pause(pause), .opt(game_flags2), .in_ports(in_ports),
    .m6809_0_i(xs_m6809_0_i), .m6809_0_o(m6809_0_o),
    .m6809_1_i(xs_m6809_1_i), .m6809_1_o(m6809_1_o),
    .m6809_2_i(xs_m6809_2_i), .m6809_2_o(m6809_2_o),
    .mc68705p3_0_i(xs_mc68705p3_0_i), .mc68705p3_0_o(mc68705p3_0_o),
    .ym2203sv_0_i(xs_ym2203sv_0_i), .ym2203sv_0_o(ym2203sv_0_o),
    .ym2203sv_1_i(xs_ym2203sv_1_i), .ym2203sv_1_o(ym2203sv_1_o),
    .rom_a(xs_rom_a), .rom_d(rom_d),
    .vid_i(xs_vid), .vid_o(vid_o), .audio(xs_audio),
    .hs_address(hs_address), .hs_data_in(hs_data_in), .hs_data_out(xs_hs_d), .hs_write(hs_write), .pr_i(xs_pr_i), .pr_o(pool_o)
);

// bl: Battle Lane board
chip_pool_pkg::m6809_i_t bl_m6809_0_i;
chip_pool_pkg::m6809_i_t bl_m6809_1_i;
chip_pool_pkg::ym3526_i_t bl_ym3526_0_i;
logic [ROM_RD-1:0][ROM_AW-1:0] bl_rom_a;
logic  [3:0] bl_rr_req;
logic  [3:0][24:0] bl_rr_addr;
logic        bl_ce, bl_hs, bl_vs, bl_hb, bl_vb;
logic  [7:0] bl_r, bl_g, bl_b, bl_hs_d;
logic signed [15:0] bl_audio;
bl_board bl
(
    .clk(clk), .reset(reset | ~is_bl), .pause(pause), .ce_pix(bl_ce), .in_ports(in_ports),
    .m6809_0_i(bl_m6809_0_i), .m6809_0_o(m6809_0_o),
    .m6809_1_i(bl_m6809_1_i), .m6809_1_o(m6809_1_o),
    .ym3526_0_i(bl_ym3526_0_i), .ym3526_0_o(ym3526_0_o),
    .rom_a(bl_rom_a), .rom_d(rom_d),
    .rr_req(bl_rr_req), .rr_addr(bl_rr_addr), .rr_gnt(rr_gnt), .rr_rdy(rr_rdy), .rr_q(rr_q),
    .crt_flip(crt_flip), .h_adj(h_adj), .v_adj(v_adj), .video_r(bl_r), .video_g(bl_g), .video_b(bl_b),
    .video_hs(bl_hs), .video_vs(bl_vs), .video_hblank(bl_hb), .video_vblank(bl_vb), .audio(bl_audio),
    .hs_address(hs_address), .hs_data_in(hs_data_in), .hs_data_out(bl_hs_d), .hs_write(hs_write), .pr_i(bl_pr_i), .pr_o(pool_o)
);

// variant muxes
assign m6809_0_i = is_dd ? dd_m6809_0_i : is_d2 ? d2_m6809_0_i : is_cg ? cg_m6809_0_i : is_xs ? xs_m6809_0_i : is_bl ? bl_m6809_0_i : '0;
assign m6809_1_i = is_dd ? dd_m6809_1_i : is_cg ? cg_m6809_1_i : is_xs ? xs_m6809_1_i : is_bl ? bl_m6809_1_i : '0;
assign m6809_2_i = is_dd ? dd_m6809_2_i : is_xs ? xs_m6809_2_i : '0;
assign m680x_0_i = is_dd ? dd_m680x_0_i : '0;
assign m680x_1_i = is_dd ? dd_m680x_1_i : '0;
assign z80r_0_i = is_d2 ? d2_z80r_0_i : '0;
assign z80_0_i = is_d2 ? d2_z80_0_i : is_cg ? cg_z80_0_i : '0;
assign mc68705p3_0_i = is_dd ? dd_mc68705p3_0_i : is_xs ? xs_mc68705p3_0_i : MC68705P3_IDLE;
assign mcs48_0_i = is_cg ? cg_mcs48_0_i : '0;
assign ym2151_0_i = is_dd ? dd_ym2151_0_i : is_d2 ? d2_ym2151_0_i : is_cg ? cg_ym2151_0_i : YM2151_IDLE;
assign ym2203sv_0_i = is_cg ? cg_ym2203sv_0_i : is_xs ? xs_ym2203sv_0_i : YM2203SV_IDLE;
assign ym2203sv_1_i = is_cg ? cg_ym2203sv_1_i : is_xs ? xs_ym2203sv_1_i : YM2203SV_IDLE;
assign ym3526_0_i = is_bl ? bl_ym3526_0_i : YM3526_IDLE;
assign okim6295_0_i = is_d2 ? d2_okim6295_0_i : is_cg ? cg_okim6295_0_i : OKIM6295_IDLE;
assign msm5205_0_i = is_dd ? dd_msm5205_0_i : is_cg ? cg_msm5205_0_i : '0;
assign msm5205_1_i = is_dd ? dd_msm5205_1_i : '0;
assign rom_a = is_dd ? dd_rom_a : is_d2 ? d2_rom_a : is_cg ? cg_rom_a : is_xs ? xs_rom_a : is_bl ? bl_rom_a : '0;
assign subrom_a = is_d2 ? d2_subrom_a : is_cg ? cg_subrom_a : '0;
assign subrom_rd = is_d2 ? d2_subrom_rd : is_cg ? cg_subrom_rd : 1'b0;
assign rr_req = is_tn ? tn_rr_req : is_bl ? bl_rr_req : '0;
assign rr_addr = is_tn ? tn_rr_addr : is_bl ? bl_rr_addr : '0;
assign ddr_byte_en = is_dd ? dd_byte_en : is_d2 ? d2_byte_en : is_cg ? cg_byte_en : 1'b0;
assign ddr_byte_addr = is_dd ? dd_byte_addr : is_d2 ? d2_byte_addr : is_cg ? cg_byte_addr : '0;
assign ce_pix = is_tc ? tc_ce : is_tn ? tn_ce : is_bl ? bl_ce : 1'b0;
assign video_r = is_tc ? tc_r : is_tn ? tn_r : is_bl ? bl_r : 8'd0;
assign video_g = is_tc ? tc_g : is_tn ? tn_g : is_bl ? bl_g : 8'd0;
assign video_b = is_tc ? tc_b : is_tn ? tn_b : is_bl ? bl_b : 8'd0;
assign video_hs = is_tc ? tc_hs : is_tn ? tn_hs : is_bl ? bl_hs : 1'b0;
assign video_vs = is_tc ? tc_vs : is_tn ? tn_vs : is_bl ? bl_vs : 1'b0;
assign video_hblank = is_tc ? tc_hb : is_tn ? tn_hb : is_bl ? bl_hb : 1'b1;
assign video_vblank = is_tc ? tc_vb : is_tn ? tn_vb : is_bl ? bl_vb : 1'b1;
assign hs_data_out = is_tc ? tc_hs_d : is_dd ? dd_hs_d : is_d2 ? d2_hs_d : is_cg ? cg_hs_d : is_xs ? xs_hs_d : is_bl ? bl_hs_d : 8'd0;
assign audio_l = is_tc ? tc_audio : is_dd ? dd_audio : is_d2 ? d2_audio : is_cg ? cg_audio : is_xs ? xs_audio : is_bl ? bl_audio : 16'sd0;
assign audio_r = audio_l;

endmodule
