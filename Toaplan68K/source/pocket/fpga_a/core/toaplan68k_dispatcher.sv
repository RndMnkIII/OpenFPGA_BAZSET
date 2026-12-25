//============================================================================
//  toaplan68k_dispatcher - Toaplan68K shared pools and board select
//  Copyright (C) 2026 Rodimus
//============================================================================

module toaplan68k_dispatcher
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

    // DDR3 index-0 image: row port (68000 program, graphics) and byte port (samples)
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

wire is_t1   = variant <= 8'd8;                       // toaplan1.cpp (0-6), fireshrk.cpp (7), rallybik.cpp (8)
wire is_cobr = variant >= 8'd9 && variant <= 8'd13;   // twincobr.cpp
wire is_snow = 1'b0;  // snowbros.cpp (SemiCom from 16), core clock 48 MHz (pll_switch)

/////////////////////////////  Board pool buses  /////////////////////////////

chip_pool_pkg::m68k_i_t   t1_m68k_0_i;
logic                     t1_m68k_0_cen_p, t1_m68k_0_cen_n;
chip_pool_pkg::z80r_i_t   t1_z80_0_i;
chip_pool_pkg::ym3526_i_t t1_ym3526_0_i;
chip_pool_pkg::toaplan_bcu_i_t   t1_bcu_0_i;
chip_pool_pkg::toaplan_fcu_i_t   t1_fcu_0_i;
chip_pool_pkg::toaplan_scu_i_t   t1_scu_0_i, cobr_scu_0_i;
chip_pool_pkg::toaplan_dsp_i_t   t1_dsp_0_i, cobr_dsp_0_i;
chip_pool_pkg::toaplan_vctrl_i_t t1_vctrl_0_i, cobr_vctrl_0_i;
chip_pool_pkg::m68k_i_t   cobr_m68k_0_i;
logic                     cobr_m68k_0_cen_p, cobr_m68k_0_cen_n;
chip_pool_pkg::z80r_i_t   cobr_z80_0_i;
chip_pool_pkg::ym3526_i_t cobr_ym3526_0_i;
chip_pool_pkg::m68k_i_t   snow_m68k_0_i;
logic                     snow_m68k_0_cen_p, snow_m68k_0_cen_n;
chip_pool_pkg::z80r_i_t   snow_z80_0_i;
chip_pool_pkg::ym3526_i_t snow_ym3526_0_i;
chip_pool_pkg::ym2151_i_t   snow_ym2151_0_i;
chip_pool_pkg::okim6295_i_t snow_okim6295_0_i;
chip_pool_pkg::mcs51_i_t    snow_mcs51_0_i;

localparam int ROWS = 3;                            // DDR3 row clients
logic [ROWS-1:0]                row_c_gnt, row_c_rdy;
ram_pool_pkg::pram_o_t [16:0]   pool_o;             // RAM pool read data

/////////////////////////////  Shared CPU / sound chip pool  /////////////////////////////

// Idle values: a slot no board owns stays in reset
chip_pool_pkg::m68k_i_t   m68k_idle;
chip_pool_pkg::z80r_i_t   z80_idle;
chip_pool_pkg::ym3526_i_t ym3526_idle;
always_comb begin
    m68k_idle           = '0;
    z80_idle            = '0;
    ym3526_idle         = '0;
    ym3526_idle.rst     = 1'b1;
    ym3526_idle.cs_n    = 1'b1;
    ym3526_idle.we_n    = 1'b1;
    ym3526_idle.rd_n    = 1'b1;
    ym3526_idle.ic_n    = 1'b1;
end

// m68k_0: main 68000. Users: every board (10 MHz; 7 MHz on the Japan twincobr / fshark sets; 8 MHz snowbros).
chip_pool_pkg::m68k_i_t m68k_0_i;
chip_pool_pkg::m68k_o_t m68k_0_o;
wire m68k_0_cen_p = is_t1 ? t1_m68k_0_cen_p : is_cobr ? cobr_m68k_0_cen_p : is_snow ? snow_m68k_0_cen_p : 1'b0;
wire m68k_0_cen_n = is_t1 ? t1_m68k_0_cen_n : is_cobr ? cobr_m68k_0_cen_n : is_snow ? snow_m68k_0_cen_n : 1'b0;
assign m68k_0_i = is_t1 ? t1_m68k_0_i : is_cobr ? cobr_m68k_0_i : is_snow ? snow_m68k_0_i : m68k_idle;
m68ksv_fleet #(.CPU(68000), .RES(0)) m68k_0 (.clk(clk), .cen_p(m68k_0_cen_p), .cen_n(m68k_0_cen_n), .i(m68k_0_i), .o(m68k_0_o));

// z80_0: sound CPU. Users: every board (Z80 3.5 MHz, snowbros 6 MHz; vimana, fireshrk: the HD647180X).
chip_pool_pkg::z80r_i_t z80_0_i;
chip_pool_pkg::z80r_o_t z80_0_o;
assign z80_0_i = is_t1 ? t1_z80_0_i : is_cobr ? cobr_z80_0_i : is_snow ? snow_z80_0_i : z80_idle;
t80sv_z80r z80_0 (.clk(clk), .i(z80_0_i), .o(z80_0_o));

// ym3526_0: YM3812 (opl2 = 1) on every board, YM3526 (opl2 = 0) on fnshark. Run-time TYPE 2.
chip_pool_pkg::ym3526_i_t ym3526_0_i;
chip_pool_pkg::ym3526_o_t ym3526_0_o;
chip_pool_pkg::ym3526_i_t ym_raw;
assign ym_raw = is_t1 ? t1_ym3526_0_i : is_cobr ? cobr_ym3526_0_i : is_snow ? snow_ym3526_0_i : ym3526_idle;
logic ym_cs_q, ym_we_q, ym_a0_q;
logic [7:0] ym_din_q;
always_ff @(posedge clk) begin
    ym_cs_q  <= ym_raw.cs_n;
    ym_we_q  <= ym_raw.we_n;
    ym_a0_q  <= ym_raw.a0;
    ym_din_q <= ym_raw.din;
end
always_comb begin
    ym3526_0_i      = ym_raw;
    ym3526_0_i.cs_n = ym_cs_q;
    ym3526_0_i.we_n = ym_we_q;
    ym3526_0_i.a0   = ym_a0_q;
    ym3526_0_i.din  = ym_din_q;
end
ym3526sv_fleet #(.TYPE(2)) ym3526_0 (.clk(clk), .i(ym3526_0_i), .o(ym3526_0_o));

// ym2151_0, okim6295_0 (samples on the DDR3 byte port), mcs51_0 (protection MCU). Users: the SemiCom sets of snowbros.
chip_pool_pkg::ym2151_i_t   ym2151_0_i;
chip_pool_pkg::ym2151_o_t   ym2151_0_o;
chip_pool_pkg::okim6295_i_t okim6295_0_i;
chip_pool_pkg::okim6295_o_t okim6295_0_o;
chip_pool_pkg::mcs51_i_t    mcs51_0_i;
chip_pool_pkg::mcs51_o_t    mcs51_0_o;
always_comb begin
    ym2151_0_i         = '0;
    ym2151_0_i.rst     = 1'b1;
    ym2151_0_i.cs_n    = 1'b1;
    ym2151_0_i.we_n    = 1'b1;
    ym2151_0_i.rd_n    = 1'b1;
    ym2151_0_i.ic_n    = 1'b1;
    okim6295_0_i       = '0;
    okim6295_0_i.reset = 1'b1;
    okim6295_0_i.pin7  = 1'b1;
    mcs51_0_i          = '0;
    mcs51_0_i.rst      = 1'b1;
    mcs51_0_i.por      = 1'b1;
    if (is_snow) begin
        ym2151_0_i   = snow_ym2151_0_i;
        okim6295_0_i = snow_okim6295_0_i;
        mcs51_0_i    = snow_mcs51_0_i;
    end
end
ym2151sv_fleet ym2151_0 (.clk(clk), .i(ym2151_0_i), .o(ym2151_0_o));
okim6295 okim6295_0
(
    .clk(clk), .reset(okim6295_0_i.reset), .cen(okim6295_0_i.cen), .pin7(okim6295_0_i.pin7), .vrst(okim6295_0_i.vrst),
    .wr(okim6295_0_i.wr), .din(okim6295_0_i.din), .dout(okim6295_0_o.dout), .idle(okim6295_0_o.idle),
    .rom_addr(okim6295_0_o.rom_addr), .rom_rd(okim6295_0_o.rom_rd), .rom_data(okim6295_0_i.rom_data),
    .rom_ok(okim6295_0_i.rom_ok), .sample(okim6295_0_o.sample), .sample_ce(okim6295_0_o.sample_ce)
);
mcs51sv_fleet mcs51_0 (.clk(clk), .i(mcs51_0_i), .o(mcs51_0_o));

// bcu_0: Toaplan BCU tile generator. Users: toaplan1, fireshrk, rallybik.
chip_pool_pkg::toaplan_bcu_i_t bcu_0_i, bcu_idle;
chip_pool_pkg::toaplan_bcu_o_t bcu_0_o;
always_comb begin bcu_idle = '0; bcu_idle.rst = 1'b1; end
assign bcu_0_i = is_t1 ? t1_bcu_0_i : bcu_idle;
toaplan_bcu bcu_0
(
    .clk(clk), .reset(bcu_0_i.rst), .h_stb(bcu_0_i.h_stb), .h_we(bcu_0_i.h_we), .h_a(bcu_0_i.h_a), .h_be(bcu_0_i.h_be),
    .h_d(bcu_0_i.h_d), .h_q(bcu_0_o.h_q), .ofs_stb(bcu_0_i.ofs_stb), .ofs_a(bcu_0_i.ofs_a), .flip(bcu_0_o.flip),
    .ha_a(bcu_0_o.ha_a), .ha_we(bcu_0_o.ha_we), .ha_d(bcu_0_o.ha_d), .ha_q(bcu_0_i.ha_q),
    .ra_a(bcu_0_o.ra_a), .ra_q(bcu_0_i.ra_q), .kx(bcu_0_i.kx), .ky(bcu_0_i.ky), .kxf(bcu_0_i.kxf), .kyf(bcu_0_i.kyf),
    .big(bcu_0_i.big), .base(bcu_0_i.base), .ls(bcu_0_i.ls), .ly(bcu_0_i.ly),
    .rr_req(bcu_0_o.rr_req), .rr_addr(bcu_0_o.rr_addr), .rr_gnt(bcu_0_i.rr_gnt), .rr_rdy(bcu_0_i.rr_rdy), .rr_q(bcu_0_i.rr_q),
    .lb_a(bcu_0_o.lb_a), .lb_we(bcu_0_o.lb_we), .lb_d(bcu_0_o.lb_d), .lb_q(bcu_0_i.lb_q), .late(bcu_0_o.late)
);

// fcu_0: Toaplan FCU sprite generator. Users: toaplan1, fireshrk.
chip_pool_pkg::toaplan_fcu_i_t fcu_0_i, fcu_idle;
chip_pool_pkg::toaplan_fcu_o_t fcu_0_o;
always_comb begin fcu_idle = '0; fcu_idle.rst = 1'b1; end
assign fcu_0_i = is_t1 ? t1_fcu_0_i : fcu_idle;
toaplan_fcu fcu_0
(
    .clk(clk), .reset(fcu_0_i.rst), .h_stb(fcu_0_i.h_stb), .h_we(fcu_0_i.h_we), .h_a(fcu_0_i.h_a), .h_be(fcu_0_i.h_be),
    .h_d(fcu_0_i.h_d), .h_q(fcu_0_o.h_q), .copy(fcu_0_i.copy), .busy(fcu_0_o.busy),
    .ha_a(fcu_0_o.ha_a), .ha_we(fcu_0_o.ha_we), .ha_d(fcu_0_o.ha_d), .ha_q(fcu_0_i.ha_q),
    .ra_a(fcu_0_o.ra_a), .ra_q(fcu_0_i.ra_q), .big(fcu_0_i.big), .base(fcu_0_i.base), .ls(fcu_0_i.ls), .ly(fcu_0_i.ly),
    .rr_req(fcu_0_o.rr_req), .rr_addr(fcu_0_o.rr_addr), .rr_gnt(fcu_0_i.rr_gnt), .rr_rdy(fcu_0_i.rr_rdy), .rr_q(fcu_0_i.rr_q),
    .lb_a(fcu_0_o.lb_a), .lb_we(fcu_0_o.lb_we), .lb_d(fcu_0_o.lb_d), .lb_q(fcu_0_i.lb_q), .late(fcu_0_o.late)
);

// scu_0: Toaplan SCU sprite generator. Users: rallybik, twincobr.
chip_pool_pkg::toaplan_scu_i_t scu_0_i, scu_idle;
chip_pool_pkg::toaplan_scu_o_t scu_0_o;
always_comb begin scu_idle = '0; scu_idle.rst = 1'b1; end
assign scu_0_i = is_t1 ? t1_scu_0_i : is_cobr ? cobr_scu_0_i : scu_idle;
toaplan_scu scu_0
(
    .clk(clk), .reset(scu_0_i.rst), .h_a(scu_0_i.h_a), .h_we(scu_0_i.h_we), .h_d(scu_0_i.h_d), .h_q(scu_0_o.h_q),
    .copy(scu_0_i.copy), .busy(scu_0_o.busy), .ha_a(scu_0_o.ha_a), .ha_we(scu_0_o.ha_we), .ha_d(scu_0_o.ha_d),
    .ha_q(scu_0_i.ha_q), .ra_a(scu_0_o.ra_a), .ra_q(scu_0_i.ra_q), .xofs(scu_0_i.xofs), .xofs_f(scu_0_i.xofs_f),
    .mirror(scu_0_i.mirror), .base(scu_0_i.base), .ls(scu_0_i.ls), .ly(scu_0_i.ly),
    .rr_req(scu_0_o.rr_req), .rr_addr(scu_0_o.rr_addr), .rr_gnt(scu_0_i.rr_gnt), .rr_rdy(scu_0_i.rr_rdy), .rr_q(scu_0_i.rr_q),
    .lb_a(scu_0_o.lb_a), .lb_we(scu_0_o.lb_we), .lb_d(scu_0_o.lb_d), .lb_q(scu_0_i.lb_q), .late(scu_0_o.late)
);

// dsp_0: TMS320C10 with the Toaplan host interface, program = aux ROM store. Users: demonwld, twincobr (every set).
chip_pool_pkg::toaplan_dsp_i_t dsp_0_i, dsp_idle;
chip_pool_pkg::toaplan_dsp_o_t dsp_0_o;
logic [11:0] dsp_rom_a;
logic [15:0] dsp_rom_q;
always_comb begin dsp_idle = '0; dsp_idle.rst = 1'b1; end
assign dsp_0_i = is_t1 ? t1_dsp_0_i : is_cobr ? cobr_dsp_0_i : dsp_idle;
toaplan_dsp dsp_0
(
    .clk(clk), .reset(dsp_0_i.rst), .ce(dsp_0_i.ce), .on_we(dsp_0_i.on_we), .on(dsp_0_i.on), .host_halt(dsp_0_o.host_halt),
    .exec_seg(dsp_0_i.exec_seg), .hb_req(dsp_0_o.hb_req), .hb_we(dsp_0_o.hb_we), .hb_seg(dsp_0_o.hb_seg), .hb_a(dsp_0_o.hb_a),
    .hb_d(dsp_0_o.hb_d), .hb_q(dsp_0_i.hb_q), .hb_ack(dsp_0_i.hb_ack), .rom_a(dsp_rom_a), .rom_q(dsp_rom_q),
    .ram_a(dsp_0_o.ram_a), .ram_we(dsp_0_o.ram_we), .ram_d(dsp_0_o.ram_d), .ram_q(dsp_0_i.ram_q)
);

// vctrl_0: Toaplan video controller (raster, palette, mix), 70 / 10 = 7 MHz pixels. Users: toaplan1, twincobr.
chip_pool_pkg::toaplan_vctrl_i_t vctrl_0_i, vctrl_idle;
chip_pool_pkg::toaplan_vctrl_o_t vctrl_0_o;
always_comb begin vctrl_idle = '0; vctrl_idle.rst = 1'b1; end
assign vctrl_0_i = is_t1 ? t1_vctrl_0_i : is_cobr ? cobr_vctrl_0_i : vctrl_idle;
toaplan_vctrl #(.DIV(10)) vctrl_0
(
    .clk(clk), .reset(vctrl_0_i.rst), .h_stb(vctrl_0_i.h_stb), .h_we(vctrl_0_i.h_we), .h_a(vctrl_0_i.h_a),
    .h_be(vctrl_0_i.h_be), .h_d(vctrl_0_i.h_d), .h_q(vctrl_0_o.h_q), .inten(vctrl_0_o.inten),
    .pa_a(vctrl_0_o.pa_a), .pa_we(vctrl_0_o.pa_we), .pa_d(vctrl_0_o.pa_d), .pa_q(vctrl_0_i.pa_q),
    .pb_a(vctrl_0_o.pb_a), .pb_q(vctrl_0_i.pb_q), .htot(vctrl_0_i.htot), .vtot(vctrl_0_i.vtot), .vtop(vctrl_0_i.vtop), .flip(vctrl_0_i.flip),
    .h_adj(vctrl_0_i.h_adj), .v_adj(vctrl_0_i.v_adj), .ce_pix(vctrl_0_o.ce_pix), .ls(vctrl_0_o.ls), .ly(vctrl_0_o.ly),
    .vblank(vctrl_0_o.vblank), .vbl_start(vctrl_0_o.vbl_start), .lb_a(vctrl_0_o.lb_a), .lb_bank(vctrl_0_o.lb_bank),
    .lb_clr(vctrl_0_o.lb_clr), .lt_q(vctrl_0_i.lt_q), .ls_q(vctrl_0_i.ls_q),
    .r(vctrl_0_o.r), .g(vctrl_0_o.g), .b(vctrl_0_o.b), .hs(vctrl_0_o.hs), .vs(vctrl_0_o.vs), .hbl(vctrl_0_o.hbl), .vbl(vctrl_0_o.vbl)
);

// pandora_0: Kaneko Pandora sprite generator. Users: snowbros (one board: plain pins, no chip_pool_pkg type).
logic [11:0] pan_h_a, pan_va_a, pan_vb_a;
logic        pan_h_we, pan_copy, pan_flip, pan_ls, pan_va_we, pan_lw_we, pan_lx_we, pan_rr_req, pan_lb_we, pan_late;
logic  [7:0] pan_h_d, pan_h_q, pan_ly, pan_va_d, pan_lx_d, pan_lb_a, pan_lb_d;
logic  [3:0] pan_banks;
logic        pan_fmt;
logic [24:0] pan_base, pan_rr_addr;
logic [63:0] pan_rr_q;
logic  [9:0] pan_lw_a, pan_lr_a;
logic [15:0] pan_lw_d;
kaneko_pandora pandora_0
(
    .clk(clk), .reset(reset | ~is_snow), .h_a(pan_h_a), .h_we(pan_h_we), .h_d(pan_h_d), .h_q(pan_h_q), .copy(pan_copy),
    .flip(pan_flip), .va_a(pan_va_a), .va_we(pan_va_we), .va_d(pan_va_d), .va_q(pool_o[7].a_q),
    .vb_a(pan_vb_a), .vb_q(pool_o[7].b_q), .lw_a(pan_lw_a), .lw_we(pan_lw_we), .lw_d(pan_lw_d),
    .lx_we(pan_lx_we), .lx_d(pan_lx_d), .lr_a(pan_lr_a), .lr_q({pool_o[11].b_q, pool_o[12].b_q}), .lx_q(pool_o[8].b_q),
    .banks(pan_banks), .fmt(pan_fmt), .base(pan_base), .ls(pan_ls), .ly(pan_ly),
    .rr_req(pan_rr_req), .rr_addr(pan_rr_addr), .rr_gnt(row_c_gnt[2]), .rr_rdy(row_c_rdy[2]), .rr_q(pan_rr_q),
    .lb_a(pan_lb_a), .lb_we(pan_lb_we), .lb_d(pan_lb_d), .late(pan_late)
);

/////////////////////////////  Shared ROM blocks  /////////////////////////////

// ioctl index 0 (tools/gen_mra.py REGIONS), decode by address only:
//   snd store 0x0000-0x7FFF  Z80 program / HD647180X internal ROM
//   aux store 0x8000-0xBFFF  0x8000 TMS320C10 program (bootleg nibble PROMs to 0x9FFF), 0xA000 PROMs
//   0x10000 up is DDR3 only (68000 program, all graphics): top level ddr_rom, read through ddr_row_*.
// Two blocks: the sound CPU and the DSP fetch in the same clocks.
logic [14:0] t1_snd_a, cobr_snd_a, snow_snd_a, snd_a;
logic [13:0] aux_a;
logic  [7:0] snd_d, aux_d;

assign snd_a = is_t1 ? t1_snd_a : is_cobr ? cobr_snd_a : is_snow ? snow_snd_a : '0;
// the DSP is the aux store's only reader; game_flags2 bit 0 = nibble PROMs (bootlegs)
dsp_rom dsp_prog (.clk(clk), .nib(game_flags2[0]), .a(dsp_rom_a), .q(dsp_rom_q), .rom_a(aux_a), .rom_d(aux_d));

dpram_dc #(.widthad_a(15)) rom_snd
(
    .clock_a(clk), .address_a(ioctl_addr[14:0]), .data_a(ioctl_dout), .wren_a(ioctl_wr0 && ioctl_addr[24:15] == 10'd0),
    .q_a(),
    .clock_b(clk), .address_b(snd_a), .data_b(8'd0), .wren_b(1'b0),
    .q_b(snd_d)
);

dpram_dc #(.widthad_a(14)) rom_aux
(
    .clock_a(clk), .address_a(ioctl_addr[13:0]), .data_a(ioctl_dout),
    .wren_a(ioctl_wr0 && ioctl_addr[24:14] == 11'd2),
    .q_a(),
    .clock_b(clk), .address_b(aux_a), .data_b(8'd0), .wren_b(1'b0),
    .q_b(aux_d)
);

// DDR3 row port: one rom_rows shared by every board (8-byte rows; INFL = the top level's ROW_INFL).
//   client 0 = 68000 program   client 1 = tile layers (BCU / twincobr), SemiCom boot copy   client 2 = sprites (FCU / SCU / Pandora)
logic [ROWS-1:0]       t1_row_req, cobr_row_req, snow_row_req, row_c_req;
logic [ROWS-1:0][24:0] t1_row_addr, cobr_row_addr, snow_row_addr, row_c_addr;
logic [63:0]           row_c_q;

assign row_c_req  = is_t1 ? t1_row_req  : is_cobr ? cobr_row_req  : is_snow ? snow_row_req  : '0;
assign row_c_addr = is_t1 ? t1_row_addr : is_cobr ? cobr_row_addr : is_snow ? snow_row_addr : '0;

rom_rows #(.N(ROWS), .INFL(8)) rows
(
    .clk(clk), .reset(reset),
    .req(row_c_req), .addr(row_c_addr), .gnt(row_c_gnt), .rdy(row_c_rdy), .q(row_c_q),
    .row_req(ddr_row_req), .row_addr(ddr_row_addr), .row_q(ddr_row_q), .row_rdy(ddr_row_rdy)
);

/////////////////////////////  Shared RAM pool  /////////////////////////////

//   block  size  toaplan1 / fireshrk        rallybik                 twincobr                     port B
//     0    16K   68000 work hi              68000 work hi            68000 / DSP RAM hi           hiscore
//     1    16K   68000 work lo              68000 work lo            68000 / DSP RAM lo           hiscore
//     2     2K   shared (68000 / sound CPU) shared (68000 / Z80)     shared (68000 / Z80)
//     3    32K   BCU tile RAM hi (4 x 64x64 x 32 bit)  BCU tile RAM  tx / bg / fg video RAM hi
//     4    32K   BCU tile RAM lo            BCU tile RAM lo          tx / bg / fg video RAM lo
//     5     2K   palette hi (BG + sprite)   palette hi               palette hi
//     6     2K   palette lo                 palette lo               palette lo
//     7     4K   sprite RAM hi (live, buffered, size RAM)   sprite RAM hi (live, buffered)
//     8     4K   sprite RAM lo                              sprite RAM lo (live, buffered)
//     9     1K   sprite line buffer hi (two lines)
//    10     1K   sprite line buffer lo
//    11     1K   tile line buffer hi (two lines)
//    12     1K   tile line buffer lo
//    13     8K   68000 program cache data (1024 DDR3 rows)
//    14     1K   68000 program cache tags
//    15    512   DSP data RAM hi (demonwld), HD647180X RAM (vimana, fireshrk)                  DSP data RAM hi
//    16    256   DSP data RAM lo (demonwld)                                                    DSP data RAM lo
//   snowbros: 0 / 1 68000 work, 2 Z80 RAM, 5 / 6 palette, 7 sprite RAM, 8 sprite list x7-0, 9 line buffer (two lines),
//             11 / 12 sprite list {y, x8, flips, colour} and code, 13 / 14 program cache; 3, 4, 10, 15, 16 unused
//   SemiCom:  as snowbros, but 3 / 4 68000 work (64K), 0 / 1 Z80 program 8000-CFFF and MCU program (filled from DDR3 at reset)
localparam int RAM_BLOCKS = 17;

ram_pool_pkg::pram_i_t [RAM_BLOCKS-1:0] t1_pr_i, cobr_pr_i, snow_pr_i, pool_i;

assign pool_i = is_t1 ? t1_pr_i : is_cobr ? cobr_pr_i : is_snow ? snow_pr_i : '0;

function automatic int ram_aw(input int n);
    case (n)
        0, 1:    ram_aw = 14;
        3, 4:    ram_aw = 15;
        7, 8:    ram_aw = 12;
        13:      ram_aw = 13;
        15:      ram_aw = 9;
        16:      ram_aw = 8;
        2, 5, 6: ram_aw = 11;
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
            .q_b(pool_o[pn].b_q)
        );
    end
endgenerate

/////////////////////////////  Boards  /////////////////////////////

logic        t1_ce, t1_hs, t1_vs, t1_hb, t1_vb;
logic  [7:0] t1_r, t1_g, t1_b, t1_hs_d;
logic signed [15:0] t1_audio;

toaplan1_board toaplan1
(
    .clk(clk), .reset(reset | ~is_t1), .pause(pause), .variant(variant), .ce_pix(t1_ce), .in_ports(in_ports),
    .m68k_0_i(t1_m68k_0_i), .m68k_0_cen_p(t1_m68k_0_cen_p), .m68k_0_cen_n(t1_m68k_0_cen_n), .m68k_0_o(m68k_0_o),
    .z80_0_i(t1_z80_0_i), .z80_0_o(z80_0_o), .ym3526_0_i(t1_ym3526_0_i), .ym3526_0_o(ym3526_0_o),
    .bcu_0_i(t1_bcu_0_i), .bcu_0_o(bcu_0_o), .fcu_0_i(t1_fcu_0_i), .fcu_0_o(fcu_0_o),
    .scu_0_i(t1_scu_0_i), .scu_0_o(scu_0_o), .dsp_0_i(t1_dsp_0_i), .dsp_0_o(dsp_0_o),
    .vctrl_0_i(t1_vctrl_0_i), .vctrl_0_o(vctrl_0_o), .snd_a(t1_snd_a), .snd_d(snd_d),
    .row_req(t1_row_req), .row_addr(t1_row_addr), .row_gnt(row_c_gnt), .row_rdy(row_c_rdy), .row_q(row_c_q),
    .crt_flip(crt_flip), .h_adj(h_adj), .v_adj(v_adj), .video_r(t1_r), .video_g(t1_g), .video_b(t1_b),
    .video_hs(t1_hs), .video_vs(t1_vs), .video_hblank(t1_hb), .video_vblank(t1_vb), .audio(t1_audio),
    .hs_address(hs_address), .hs_data_in(hs_data_in), .hs_data_out(t1_hs_d), .hs_write(hs_write),
    .pr_i(t1_pr_i), .pr_o(pool_o)
);

logic        cobr_ce, cobr_hs, cobr_vs, cobr_hb, cobr_vb;
logic  [7:0] cobr_r, cobr_g, cobr_b, cobr_hs_d;
logic signed [15:0] cobr_audio;

twincobr_board twincobr
(
    .clk(clk), .reset(reset | ~is_cobr), .pause(pause), .variant(variant), .vbl_low(game_flags2[1]), .ce_pix(cobr_ce), .in_ports(in_ports),
    .m68k_0_i(cobr_m68k_0_i), .m68k_0_cen_p(cobr_m68k_0_cen_p), .m68k_0_cen_n(cobr_m68k_0_cen_n), .m68k_0_o(m68k_0_o),
    .z80_0_i(cobr_z80_0_i), .z80_0_o(z80_0_o), .ym3526_0_i(cobr_ym3526_0_i), .ym3526_0_o(ym3526_0_o),
    .scu_0_i(cobr_scu_0_i), .scu_0_o(scu_0_o), .dsp_0_i(cobr_dsp_0_i), .dsp_0_o(dsp_0_o),
    .vctrl_0_i(cobr_vctrl_0_i), .vctrl_0_o(vctrl_0_o), .snd_a(cobr_snd_a), .snd_d(snd_d),
    .row_req(cobr_row_req), .row_addr(cobr_row_addr), .row_gnt(row_c_gnt), .row_rdy(row_c_rdy), .row_q(row_c_q),
    .crt_flip(crt_flip), .h_adj(h_adj), .v_adj(v_adj), .video_r(cobr_r), .video_g(cobr_g), .video_b(cobr_b),
    .video_hs(cobr_hs), .video_vs(cobr_vs), .video_hblank(cobr_hb), .video_vblank(cobr_vb), .audio(cobr_audio),
    .hs_address(hs_address), .hs_data_in(hs_data_in), .hs_data_out(cobr_hs_d), .hs_write(hs_write),
    .pr_i(cobr_pr_i), .pr_o(pool_o)
);

logic        snow_ce, snow_hs, snow_vs, snow_hb, snow_vb;
logic  [7:0] snow_r, snow_g, snow_b, snow_hs_d;
logic signed [15:0] snow_audio;

snowbros_board snowbros
(
    .clk(clk), .reset(reset | ~is_snow), .pause(pause), .variant(variant), .flags2(game_flags2), .ce_pix(snow_ce), .in_ports(in_ports),
    .m68k_0_i(snow_m68k_0_i), .m68k_0_cen_p(snow_m68k_0_cen_p), .m68k_0_cen_n(snow_m68k_0_cen_n), .m68k_0_o(m68k_0_o),
    .z80_0_i(snow_z80_0_i), .z80_0_o(z80_0_o), .ym3526_0_i(snow_ym3526_0_i), .ym3526_0_o(ym3526_0_o),
    .ym2151_0_i(snow_ym2151_0_i), .ym2151_0_o(ym2151_0_o), .okim6295_0_i(snow_okim6295_0_i), .okim6295_0_o(okim6295_0_o),
    .mcs51_0_i(snow_mcs51_0_i), .mcs51_0_o(mcs51_0_o),
    .byte_en(ddr_byte_en), .byte_addr(ddr_byte_addr), .byte_q(ddr_byte_q), .byte_rdy(ddr_byte_rdy),
    .pan_h_a(pan_h_a), .pan_h_we(pan_h_we), .pan_h_d(pan_h_d), .pan_h_q(pan_h_q), .pan_copy(pan_copy), .pan_flip(pan_flip),
    .pan_ls(pan_ls), .pan_ly(pan_ly), .pan_banks(pan_banks), .pan_fmt(pan_fmt), .pan_base(pan_base), .pan_rr_q(pan_rr_q),
    .pan_rr_req(pan_rr_req), .pan_rr_addr(pan_rr_addr), .pan_va_a(pan_va_a), .pan_vb_a(pan_vb_a), .pan_va_we(pan_va_we),
    .pan_va_d(pan_va_d), .pan_lw_a(pan_lw_a), .pan_lr_a(pan_lr_a), .pan_lw_we(pan_lw_we), .pan_lx_we(pan_lx_we),
    .pan_lw_d(pan_lw_d), .pan_lx_d(pan_lx_d), .pan_lb_a(pan_lb_a), .pan_lb_d(pan_lb_d), .pan_lb_we(pan_lb_we),
    .snd_a(snow_snd_a), .snd_d(snd_d),
    .row_req(snow_row_req), .row_addr(snow_row_addr), .row_gnt(row_c_gnt), .row_rdy(row_c_rdy), .row_q(row_c_q),
    .crt_flip(crt_flip), .h_adj(h_adj), .v_adj(v_adj), .video_r(snow_r), .video_g(snow_g), .video_b(snow_b),
    .video_hs(snow_hs), .video_vs(snow_vs), .video_hblank(snow_hb), .video_vblank(snow_vb), .audio(snow_audio),
    .hs_address(hs_address), .hs_data_in(hs_data_in), .hs_data_out(snow_hs_d), .hs_write(hs_write),
    .pr_i(snow_pr_i), .pr_o(pool_o)
);

assign ce_pix       = is_t1 ? t1_ce : is_cobr ? cobr_ce : is_snow ? snow_ce : 1'b0;
assign video_r      = is_t1 ? t1_r : is_cobr ? cobr_r : is_snow ? snow_r : 8'd0;
assign video_g      = is_t1 ? t1_g : is_cobr ? cobr_g : is_snow ? snow_g : 8'd0;
assign video_b      = is_t1 ? t1_b : is_cobr ? cobr_b : is_snow ? snow_b : 8'd0;
assign video_hs     = is_t1 ? t1_hs : is_cobr ? cobr_hs : is_snow ? snow_hs : 1'b0;
assign video_vs     = is_t1 ? t1_vs : is_cobr ? cobr_vs : is_snow ? snow_vs : 1'b0;
assign video_hblank = is_t1 ? t1_hb : is_cobr ? cobr_hb : is_snow ? snow_hb : 1'b1;
assign video_vblank = is_t1 ? t1_vb : is_cobr ? cobr_vb : is_snow ? snow_vb : 1'b1;
assign audio_l      = is_t1 ? t1_audio : is_cobr ? cobr_audio : is_snow ? snow_audio : 16'sd0;
assign audio_r      = is_t1 ? t1_audio : is_cobr ? cobr_audio : is_snow ? snow_audio : 16'sd0;
assign hs_data_out  = is_t1 ? t1_hs_d : is_cobr ? cobr_hs_d : is_snow ? snow_hs_d : 8'd0;

endmodule
