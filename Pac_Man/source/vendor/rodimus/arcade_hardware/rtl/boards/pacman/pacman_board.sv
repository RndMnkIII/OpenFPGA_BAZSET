//============================================================================
//
//  pacman_board.sv - the Pac-Man board family: Namco / Midway Pac-Man and every derivative the core runs
//  Copyright (C) 2026 Rodimus
//  Based on MAME pacman.cpp (Nicola Salmoria, Stephane Humbert, BSD-3-Clause)
//
//  Permission is hereby granted, free of charge, to any person obtaining a
//  copy of this software and associated documentation files (the "Software"),
//  to deal in the Software without restriction, including without limitation
//  the rights to use, copy, modify, merge, publish, distribute, sublicense,
//  and/or sell copies of the Software, and to permit persons to whom the
//  Software is furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
//  FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
//  DEALINGS IN THE SOFTWARE.
//
//  One board, many variants (the variant byte below): 6.144 MHz pixel clock, 384 x 264 raster (hcnt 080-1FF,
//  vcnt 0F8-1FF), Z80 at 3.072 MHz (or the S2650 daughterboard's CPU on the same bus), and the sync bus: the
//  1K video RAM / 1K colour RAM / 1K work RAM / sprite registers / I/O at 4000-7FFF are shared by time slots, the
//  CPU while 2H (hcnt[1]) is low and the video while it is high; a CPU read in the video half waits.
//  Per variant: ROM map, protection / decryption, I/O map, sound board (WSG, AY, SN76496, Super Chick's own Z80).
//
//============================================================================

module pacman_board
(
    input               clk,
    input               reset,
    input               ce6,
    input               pause,

    input         [7:0] variant,        // 0 Pac-Man, 1 Ms. Pac-Man aux board, 2 Zola-Puc (mschamp), 3 Ms. Pac-Man Twin,
                                        // 4 ROM at 8000 (woodpek), 5 + Piranha vector, 6 N. Mouse vector, 7 Ms. Pac-Man II,
                                        // 8 Make Trax protection, 9 Make Trax bootleg protection, 10 Crush Roller AY board,
                                        // 11-13 Epos daughterboard (The Glob, Atlantic City Action, Eeekk!),
                                        // 14 Cannon Ball, 15 Number Crash, 16 Pengo on Pac-Man, 17 Club Pac-Man,
                                        // 18 Dream Shopper (AY, NMI), 19 Van-Van (2 x SN76496, NMI), 20 Jr. Pac-Man,
                                        // 21 Pengo, 22 Pengo 315-5010, 23 Pengo 315-5007, 24 Jr. Pac-Man on Pengo board,
                                        // 25 Birdiy, 26 Ali Baba, 27 Rock Tris, 28 Big Bucks, 29 Super ABC (SDRAM),
                                        // 30-32 S2650 daughterboard (Driving Force, Eight Ball Action, Porky), 33 Super Chick
    input         [3:0] rom_dec,        // CPU ROM decode: 0 none, 1 Eyes, 2 Pac-Man Plus, 3 Jump Shot, 4 Super Glob,
                                        // 5 D3/D4 (mspackpls), 6 A0/A1 in 1000-1FFF (mspacmbe), 7 page-inverted (mspacmbn),
                                        // 8 D6/D7 (clubpacma), 9 D0/D6 (8bpm), 10 D0/D4 (porky)
    output              sdr_req,
    output       [19:0] sdr_addr,
    input         [7:0] sdr_data,
    input               sdr_busy,

    input               wide_hblank,
    input         [3:0] gfx_dec,

    input         [7:0] in0,
    input         [7:0] in1,
    input         [7:0] dsw1,
    input         [7:0] dsw2,

    input        [24:0] ioctl_addr,

    input               crt_flip,
    input  signed [3:0] h_adj,
    input  signed [3:0] v_adj,

    output        [7:0] video_r,
    output        [7:0] video_g,
    output        [7:0] video_b,
    output reg          video_hs = 1'b0,
    output              video_vs,
    output reg          video_hblank = 1'b1,
    output reg          video_vblank = 1'b1,

    output signed [15:0] audio,

    output chip_pool_pkg::z80sed_i_t        pm_z80sed_0_i,
    input  chip_pool_pkg::z80sed_o_t        z80sed_0_o,
    output chip_pool_pkg::z80sed_i_t        sch_z80sed_1_i,
    input  chip_pool_pkg::z80sed_o_t        z80sed_1_o,
    output chip_pool_pkg::s2650_i_t         s26_s2650_0_i,
    input  chip_pool_pkg::s2650_o_t         s2650_0_o,
    output chip_pool_pkg::ay8910_i_t  [0:0] pm_ay_i,
    output chip_pool_pkg::ay8910_i_t  [2:0] sch_ay_i,
    input  chip_pool_pkg::ay8910_o_t  [2:0] ay_o,
    output chip_pool_pkg::sn76489_i_t [1:0] vv_sn76489_i,
    output chip_pool_pkg::sn76489_i_t [0:0] s26_sn76489_i,
    input  chip_pool_pkg::sn76489_o_t [1:0] sn76489_o,

    output       [15:0] prog_a,
    input         [7:0] prog_q,
    output       [15:0] gfx_a_a,
    input         [7:0] gfx_a_q,
    output       [15:0] gfx_b_a,
    input         [7:0] gfx_b_q,
    output        [7:0] lut_a_a,
    input         [7:0] lut_a_q,
    output        [7:0] lut_b_a,
    input         [7:0] lut_b_q,
    output       [10:0] clk_a_a,
    input         [7:0] clk_a_q,
    output       [10:0] clk_b_a,
    input         [7:0] clk_b_q,
    output        [4:0] pal_a,
    input         [7:0] pal_q,
    output        [4:0] jrpal_a,
    input         [7:0] jrlo_q,
    input         [7:0] jrhi_q,
    output        [7:0] wave_a,
    input         [7:0] wave_q,
    output       [12:0] sch_rom_a,
    input         [7:0] sch_rom_d,

    output ram_pool_pkg::pram_i_t [6:0] pr_i,
    input  ram_pool_pkg::pram_o_t [6:0] pr_o
);

// ---------------------------------------------------------------- variant decode

wire v_ms    = variant == 8'd1;
wire v_champ = variant == 8'd2;
wire v_twin  = variant == 8'd3;
wire v_wood  = variant == 8'd4 || variant == 8'd5 || variant == 8'd7;
wire v_pir   = variant == 8'd5;
wire v_mouse = variant == 8'd6;
wire v_msii  = variant == 8'd7;
wire v_mt    = variant == 8'd8;
wire v_mb    = variant == 8'd9;
wire v_crs   = variant == 8'd10;
wire v_epos  = variant >= 8'd11 && variant <= 8'd13;
wire v_cball = variant == 8'd14;
wire v_numc  = variant == 8'd15;
wire v_pengo = variant == 8'd16;
wire v_club  = variant == 8'd17;
wire v_dshop = variant == 8'd18;
wire v_van   = variant == 8'd19;
wire v_jr    = variant == 8'd20;
wire v_jrbl  = variant == 8'd24;
wire v_sch   = variant == 8'd33;
wire v_pgb   = (variant >= 8'd21 && variant <= 8'd24) | v_sch;
wire jr_tm   = v_jr | v_jrbl;
wire v_bird  = variant == 8'd25;
wire v_alib  = variant == 8'd26;
wire v_rt    = variant == 8'd27;
wire v_bb    = variant == 8'd28;
wire v_sabc  = variant == 8'd29;
wire v_s26   = variant >= 8'd30 && variant <= 8'd32;
wire v_nmi   = v_dshop | v_van;
wire rom_hi  = v_wood | v_numc | v_club | v_dshop | v_van;
wire ram_48  = v_cball | v_dshop | v_van | v_pengo | v_jr | v_pgb | v_sabc;

// ---------------------------------------------------------------- raster timing: hcnt 080-1FF, vcnt 0F8-1FF; video hblank / vblank / sync (H / V Position)

reg [8:0] hcnt = 9'h080;
reg [8:0] vcnt = 9'h0F8;
reg       hblank = 1'b1;

wire line_step    = (hcnt == 9'h0AF);

wire [8:0] hs_start    = 9'h0AF + {{4{h_adj[3]}}, h_adj, 1'b0};
wire [8:0] v_line   = vcnt - 9'h0F8;
wire [8:0] vs_start = v_adj[3] ? 9'd264 + {{5{1'b1}}, v_adj} : {5'd0, v_adj};
wire [9:0] vs_end   = {1'b0, vs_start} + 10'd8;
wire rising_vblank = line_step & (vcnt == 9'h1EF);

always @(posedge clk) begin
    if (ce6) begin
        hcnt <= (hcnt == 9'h1FF) ? 9'h080 : hcnt + 9'd1;
        if (line_step) vcnt <= (vcnt == 9'h1FF) ? 9'h0F8 : vcnt + 9'd1;

        if      (hcnt == 9'h097) video_hblank <= 1'b1;
        else if (hcnt == (wide_hblank ? 9'h1FF : 9'h08F)) hblank <= 1'b1;
        else if (hcnt == (wide_hblank ? 9'h0FF : 9'h0EF)) hblank <= 1'b0;
        else if (hcnt == 9'h0F7) video_hblank <= 1'b0;

        if      (hcnt == hs_start)          video_hs <= 1'b1;
        else if (hcnt == hs_start + 9'h020) video_hs <= 1'b0;

        if (line_step) begin
            if      (vcnt == 9'h1EF) video_vblank <= 1'b1;
            else if (vcnt == 9'h10F) video_vblank <= 1'b0;
        end
    end
end

assign video_vs = (v_line >= vs_start && {1'b0, v_line} < vs_end) || (vs_end > 10'd264 && {1'b0, v_line} < vs_end - 10'd264);

// ---------------------------------------------------------------- CPU: z80sed_0 (pool), or the S2650 daughterboard bridged onto the Z80 bus

wire        cpu_m1_n, cpu_mreq_n, cpu_iorq_n, cpu_rd_n, cpu_wr_n, cpu_rfsh_n;
wire [15:0] cpu_addr;
wire  [7:0] cpu_dout;
wire        z80_m1_n, z80_mreq_n, z80_iorq_n, z80_rd_n, z80_wr_n, z80_rfsh_n;
wire [15:0] z80_addr;
wire  [7:0] z80_dout;
reg   [7:0] cpu_din;
reg         cpu_int_n = 1'b1;
wire        sb_wait_n;

reg   [7:0] control_reg = 8'd0;
reg   [4:0] watchdog = 5'd0;
wire        watchdog_reset = (watchdog == 5'd16);

assign pm_z80sed_0_i.reset_n = ~(reset | watchdog_reset | v_s26);
assign pm_z80sed_0_i.ce      = ce6 & hcnt[0] & ~pause;
assign pm_z80sed_0_i.wait_n  = sb_wait_n & ~sdr_busy;
assign pm_z80sed_0_i.int_n   = cpu_int_n | v_nmi;
assign pm_z80sed_0_i.nmi_n   = cpu_int_n | ~v_nmi;
assign pm_z80sed_0_i.di      = cpu_din;
assign z80_m1_n   = z80sed_0_o.m1_n;
assign z80_mreq_n = z80sed_0_o.mreq_n;
assign z80_iorq_n = z80sed_0_o.iorq_n;
assign z80_rd_n   = z80sed_0_o.rd_n;
assign z80_wr_n   = z80sed_0_o.wr_n;
assign z80_rfsh_n = z80sed_0_o.rfsh_n;
assign z80_addr   = z80sed_0_o.a;
assign z80_dout   = z80sed_0_o.dout;

wire        s26_req, s26_wr, s26_mio, s26_ene, s26_dc, s26_intack;
wire [14:0] s26_ad;
wire  [7:0] s26_dw;
wire  [1:0] s26_ph;
wire  [7:0] s26_dr;
reg   [1:0] s26_div = 2'd0;
reg         s26_new = 1'b0, s26_req_t = 1'b0, s26_mio_t = 1'b1, s26_ene_t = 1'b0, s26_dc_t = 1'b0;
reg         s26_act = 1'b0, s26_io = 1'b0, s26_ene_r = 1'b0, s26_w = 1'b0, s26_sn_w = 1'b0, s26_int = 1'b0;
reg  [14:0] s26_a = 15'd0, s26_lastcode = 15'd0;
reg   [7:0] s26_d = 8'd0;
reg         s26_pbank = 1'b0;

wire s26_ack = v_s26 & ce6 & ~pause & hcnt[1:0] == 2'b00 & s26_div == 2'd0;

always @(posedge clk) begin
    if (ce6 && hcnt[1:0] == 2'b00) s26_div <= (s26_div == 2'd2) ? 2'd0 : s26_div + 2'd1;

    s26_new <= s26_ack;
    if (s26_ack) {s26_req_t, s26_mio_t, s26_ene_t, s26_dc_t} <= {s26_req, s26_mio, s26_ene, s26_dc};
    if (reset | watchdog_reset | ~v_s26) begin
        s26_act   <= 1'b1;
        s26_io    <= 1'b0;
        s26_a     <= 15'd0;
        s26_w     <= 1'b0;
    end
    else if (s26_new) begin
        s26_act   <= s26_req_t;
        s26_io    <= ~s26_mio_t;
        s26_ene_r <= s26_ene_t;
        s26_a     <= s26_ad;
        s26_w     <= s26_wr;
        s26_d     <= s26_dw;
        if (s26_req_t && s26_mio_t && s26_ph == 2'b00) s26_lastcode <= s26_ad;
    end
    s26_sn_w <= s26_new & s26_req_t & ~s26_mio_t & s26_wr & ~s26_ene_t & s26_dc_t;

    if (reset | ~v_s26 | s26_intack) s26_int <= 1'b0;
    else if (ce6 & rising_vblank)    s26_int <= 1'b1;

    if (reset | ~v_s26) s26_pbank <= 1'b0;
    else if (ce6 && variant == 8'd32 && s26_act && !s26_io && s26_w && s26_a[12:0] == 13'h15C7) s26_pbank <= s26_d[0];
end

assign s26_s2650_0_i.reset   = reset | watchdog_reset | ~v_s26;
assign s26_s2650_0_i.ack     = s26_ack;
assign s26_s2650_0_i.dr      = s26_dr;
assign s26_s2650_0_i.irq     = s26_int;
assign s26_s2650_0_i.sense   = ~video_vblank;
assign s26_req    = s2650_0_o.req;
assign s26_ad     = s2650_0_o.ad;
assign s26_wr     = s2650_0_o.wr;
assign s26_dw     = s2650_0_o.dw;
assign s26_mio    = s2650_0_o.mio;
assign s26_ene    = s2650_0_o.ene;
assign s26_dc     = s2650_0_o.dc;
assign s26_ph     = s2650_0_o.ph;
assign s26_intack = s2650_0_o.intack;

wire [14:0] s26_pc = s26_lastcode + 15'd1;
wire        s26_prot = variant == 8'd30 ? (s26_pc == 15'h0030 || s26_pc == 15'h0291) :
                       variant == 8'd31 ? (s26_pc == 15'h0030 || s26_pc == 15'h0466) : s26_pc == 15'h0034;
wire  [7:0] s26_io_q = {7'd0, s26_ene_r & s26_a[7:0] == 8'h01 & s26_prot};

wire [15:0] s26_zaddr = ~s26_a[12]                 ? {2'b00, s26_a[13:0]} :
                        s26_a[11:10] == 2'b00       ? {11'b0100_0100_000, s26_a[4:0]} :
                        s26_a[11:10] == 2'b10       ? {6'b010000, s26_a[9:0]} :
                        s26_a[11:10] == 2'b11       ? {6'b010011, s26_a[9:0]} :
                        s26_a[8]                    ? {8'h50, s26_a[7:0]} : {8'h48, s26_a[7:0]};

wire s26_mem = s26_act & ~s26_io;
assign cpu_m1_n   = v_s26 | z80_m1_n;
assign cpu_mreq_n = v_s26 ? ~s26_mem : z80_mreq_n;
assign cpu_iorq_n = v_s26 | z80_iorq_n;
assign cpu_rd_n   = v_s26 ? ~(s26_mem & ~s26_w) : z80_rd_n;
assign cpu_wr_n   = v_s26 ? ~(s26_mem & s26_w) : z80_wr_n;
assign cpu_rfsh_n = v_s26 | z80_rfsh_n;
assign cpu_addr   = v_s26 ? s26_zaddr : z80_addr;
assign cpu_dout   = v_s26 ? s26_d : z80_dout;

// ---------------------------------------------------------------- control latch, interrupt, watchdog

wire c_int   = v_bird ? control_reg[1] : v_alib ? control_reg[2] : control_reg[0];
wire c_sound = v_bird ? 1'b1 : v_alib ? control_reg[0] : control_reg[1];
wire c_flip  = ((v_alib ? control_reg[1] : control_reg[3]) & ~v_numc & ~v_sch) ^ crt_flip;

wire wdr_w, bb_tick;

always @(posedge clk) begin
    if (ce6) begin
        if (!c_int)             cpu_int_n <= 1'b1;
        else if (rising_vblank | bb_tick) cpu_int_n <= 1'b0;

        if (reset | wdr_w | pause) watchdog <= 5'd0;
        else if (rising_vblank)    watchdog <= watchdog_reset ? 5'd0 : watchdog + 5'd1;
    end
end

// ---------------------------------------------------------------- sync bus decode

// 4000-7FFF (A15 unused): CPU owns the bus while 2H is low, video while 2H is high; reads wait out the video half
wire rom_cs = v_sch   ? ~cpu_addr[15] | cpu_addr[15:13] == 3'b111 :
              (v_pengo | v_pgb) ? ~cpu_addr[15] :
              v_rt    ? ~cpu_addr[14] | cpu_addr[15] | cpu_addr[13] :
              v_bb    ? ~cpu_addr[14] & (~cpu_addr[15] | ~cpu_addr[13]) :
              v_alib  ? ~cpu_addr[14] & ~(cpu_addr[15] & ~cpu_addr[13] & cpu_addr[12]) :
              v_jr    ? ~cpu_addr[14] | (cpu_addr[15] & ~cpu_addr[13]) :
                        ~cpu_addr[14] | (v_twin & ~cpu_addr[15] & cpu_addr[13]);
wire xram_cs = (v_pengo & cpu_addr[15:12] == 4'hF) | (v_alib & cpu_addr[15:12] == 4'h9);
wire sb_cs  = ~cpu_mreq_n & cpu_rfsh_n & ((v_pengo | v_pgb) ? cpu_addr[15:13] == 3'b100 :
                                          v_jr    ? cpu_addr[15:14] == 2'b01  :
                                          (v_rt | v_bb) ? cpu_addr[15:13] == 3'b010 : ~rom_cs);
wire sb_stb = sb_cs & ~hcnt[1];
wire sb_wr  = sb_stb & cpu_rd_n;
assign sb_wait_n = ~(sb_cs & hcnt[1] & ~cpu_rd_n);

wire io_sel = sb_stb & cpu_addr[12];
wire out_w  = io_sel &  sb_wr & (v_pgb  ? cpu_addr[7:3] == 5'b01000 :
                                 v_alib ? cpu_addr[7:6] == 2'd3 && cpu_addr[5:3] == 3'd0 : cpu_addr[7:6] == 2'd0);
wire grp_w  = io_sel &  sb_wr & cpu_addr[7:6] == 2'd1;
assign wdr_w  = io_sel &  sb_wr & (v_pgb  ? cpu_addr[7:0] == 8'h70 :
                                 v_alib ? cpu_addr[7:6] == 2'd0 && cpu_addr[2:0] == 3'd0 : cpu_addr[7:6] == 2'd3);
wire in0_r  = io_sel & ~sb_wr & cpu_addr[7:6] == (v_pgb ? 2'd3 : 2'd0);
wire in1_r  = io_sel & ~sb_wr & cpu_addr[7:6] == (v_pgb ? 2'd2 : 2'd1);
wire dsw1_r = io_sel & ~sb_wr & cpu_addr[7:6] == (v_pgb ? 2'd1 : 2'd2);
wire dsw2_r = io_sel & ~sb_wr & cpu_addr[7:6] == (v_pgb ? 2'd0 : 2'd3);
wire sub_w  = io_sel &  sb_wr & cpu_addr[7:6] == 2'd2;
wire pgb_w  = io_sel & sb_wr & v_pgb;
wire bird_w = io_sel & sb_wr & v_bird & cpu_addr[7:6] == 2'd2;
wire wr0_w  = v_pgb  ? pgb_w & cpu_addr[7:4] == 4'h0 : v_bird ? bird_w & cpu_addr[5:4] == 2'd0 :
                                                        grp_w & ~v_bird & cpu_addr[5:4] == 2'd0;
wire wr1_w  = v_pgb  ? pgb_w & cpu_addr[7:4] == 4'h1 : v_bird ? bird_w & cpu_addr[5:4] == 2'd1 :
              v_alib ? grp_w & cpu_addr[5:4] == 2'd2 : grp_w & cpu_addr[5:4] == 2'd1;
wire wr2_w  = v_pgb  ? pgb_w & cpu_addr[7:4] == 4'h2 : v_bird ? bird_w & cpu_addr[5:4] == 2'd2 :
              v_alib ? grp_w & cpu_addr[5:4] == 2'd1 : grp_w & cpu_addr[5:4] == 2'd2;

always @(posedge clk) begin
    if (ce6) begin
        if (watchdog_reset | reset) control_reg <= 8'd0;
        else if (out_w)             control_reg[cpu_addr[2:0]] <= cpu_dout[0];
    end
end

// ---------------------------------------------------------------- Ali Baba mystery clock

reg  [7:0] mys_ctrl = 8'd0;
reg  [5:0] mys_pre = 6'd0;
reg  [4:0] mys_clock = 5'd0;
reg [15:0] mys_lfsr = 16'hACE1;
wire [3:0] mys_rand = mys_lfsr[3:0];
always @(posedge clk) begin
    mys_lfsr <= {mys_lfsr[14:0], mys_lfsr[15] ^ mys_lfsr[13] ^ mys_lfsr[12] ^ mys_lfsr[10]};
    if (ce6) begin
        if (v_alib && sub_w && cpu_addr[5:0] == 6'd0) begin
            if (mys_ctrl[0] ^ cpu_dout[0]) begin
                mys_pre   <= 6'd0;
                mys_clock <= 5'd0;
            end
            mys_ctrl <= cpu_dout;
        end
        else if (rising_vblank) begin
            mys_pre <= mys_pre + 6'd1;
            if (mys_pre == 6'h3F && mys_ctrl[0]) mys_clock <= mys_clock + 5'd1;
        end
    end
end

// ---------------------------------------------------------------- Jr. Pac-Man latches / scroll, tile addresses

reg  [7:0] jr_latch2 = 8'd0;
reg  [7:0] jr_scroll = 8'd0;
always @(posedge clk) begin
    if (ce6) begin
        if (watchdog_reset | reset)                         jr_latch2 <= 8'd0;
        else if (v_jr && grp_w && cpu_addr[5:3] == 3'b110) jr_latch2[cpu_addr[2:0]] <= cpu_dout[0];
        if ((v_jr && sub_w && cpu_addr[5:0] == 6'd0) || (v_jrbl && pgb_w && cpu_addr[7:0] == 8'h30)) jr_scroll <= cpu_dout;
    end
end

wire [5:0] hc      = hcnt[8:3];
wire [5:0] vis_col = (hc >= 6'h1E) ? hc - 6'h1E : hc + 6'd18;
wire [5:0] jr_mc   = (c_flip ? 6'd35 - vis_col : vis_col) - 6'd2;
wire       jr_hud  = jr_mc[5];
wire [7:0] vis_y   = vcnt[7:0] - 8'h10;
wire [7:0] jr_ly   = c_flip ? 8'd223 - vis_y : vis_y;
wire [8:0] py_raw  = {1'b0, jr_ly} + {1'b0, jr_scroll};
wire [8:0] jr_py   = (py_raw >= 9'd432) ? py_raw - 9'd432 : py_raw;
wire [5:0] jr_mr   = jr_hud ? {1'b0, jr_ly[7:3]} + 6'd2 : jr_py[8:3] + 6'd2;
wire [2:0] jr_line = jr_hud ? jr_ly[2:0] : jr_py[2:0];
wire [11:0] jr_code  = ~jr_hud     ? {6'd0, jr_mc} + {1'b0, jr_mr, 5'd0} :
                       jr_mr[5]    ? 12'h77F :
                                     {6'd0, jr_mr} + {1'b0, 4'b1110, jr_mc[1:0], 5'd0};
wire [11:0] jr_color = jr_hud ? jr_code + 12'h080 : {7'd0, jr_mc[4:0]};
wire [11:0] jr_vram  = hcnt[2] ? jr_color : jr_code;

wire [4:0] hp = hcnt[7:3] ^ {5{c_flip}};
wire [4:0] vp = vcnt[7:3] ^ {5{c_flip}};

// ---------------------------------------------------------------- S2650 boards: tile banks, column scroll

wire       s26_dbw = ce6 & v_s26 & s26_mem & s26_w & s26_a[12:8] == 5'h14;
reg  [1:0] s26_tbank[32];
reg  [1:0] s26_sbank[8];
always @(posedge clk) begin
    if (s26_dbw && s26_a[7:5] == 3'b101)                s26_tbank[s26_a[4:0]] <= s26_d[1:0];
    if (s26_dbw && s26_a[7:4] == 4'h9 && !s26_a[0])     s26_sbank[s26_a[3:1]] <= s26_d[1:0];
end

wire [7:0] s26_scroll;
ram_pool_pkg::pram_i_t s26_pr6_i, sch_pr6_i;
assign s26_pr6_i.a_addr = {11'd0, s26_a[4:0]};
assign s26_pr6_i.a_d    = s26_d;
assign s26_pr6_i.a_we   = s26_dbw & s26_a[7:5] == 3'b000;
assign s26_pr6_i.b_addr = {11'd0, hp};
assign s26_pr6_i.b_d    = 8'd0;
assign s26_pr6_i.b_we   = 1'b0;
assign pr_i[6]          = v_s26 ? s26_pr6_i : sch_pr6_i;
assign s26_scroll       = pr_o[6].b_q;

wire  [7:0] s26_ty   = (vcnt[7:0] ^ {8{c_flip}}) + s26_scroll;
wire [11:0] s26_vram = hcnt[2] ? {7'b0100000, hp} : {2'b00, s26_ty[7:3], hp};
wire  [1:0] s26_bank = hblank ? s26_sbank[hcnt[6:4]] : s26_tbank[hp];
// hblank: the 74LS157 sends the sprite-register / sprite-code addresses (sprite slots 0 / 7 read the X / Y side)
wire        spr_reg_sel  = (hcnt[6:4] == 3'b000) | (hcnt[6:4] == 3'b111);
wire [11:0] spr_reg_addr = spr_reg_sel ? {1'b0, hcnt[2], hp[3], hp[3], hp[3], hp[3], hp[0], vp[4], vp[3:0]}
                       : {8'hFF, hcnt[6:4], hcnt[2]};
wire [11:0] vram_addr = (jr_tm & ~hblank) ? jr_vram :
                        (v_s26 & ~hblank) ? s26_vram :
                        hcnt[8]     ? {1'b0, hcnt[2], vp, hp} :
                        wide_hblank ? {8'hFF, hcnt[6:4], hcnt[2]} :
                        (v_alib & hblank) ? {8'hEF, hcnt[6:4], hcnt[2]} : spr_reg_addr;

// ---------------------------------------------------------------- sync bus: address / data, video + work RAM (pr 0), IM 2 vector, bus latch

wire [11:0] ab = hcnt[1] ? vram_addr : cpu_addr[11:0];
wire  [7:0] ram_data;
wire  [7:0] sb_db = hcnt[1] ? ram_data : cpu_dout;

wire ram_we = ce6 & sb_wr & ~cpu_addr[12] & (ram_48 | ~(cpu_addr[11] & ~cpu_addr[10]));

assign pr_i[0].a_addr = {4'd0, ab};
assign pr_i[0].a_d    = cpu_dout;
assign pr_i[0].a_we   = ram_we;
assign pr_i[0].b_addr = 16'd0;
assign pr_i[0].b_d    = 8'd0;
assign pr_i[0].b_we   = 1'b0;
assign ram_data       = pr_o[0].a_q;

wire [7:0] vec_in = v_pir   ? (cpu_dout == 8'hFA ? 8'h78 : cpu_dout) :
                    v_mouse ? (cpu_dout == 8'hBF ? 8'h3C : cpu_dout == 8'hC6 ? 8'h40 : cpu_dout) :
                    v_msii  ? (cpu_dout == 8'hFB ? 8'hFE : cpu_dout) : cpu_dout;
reg [7:0] int_vector = 8'd0;
reg [7:0] sb_latch = 8'd0;
always @(posedge clk) begin
    if (ce6) begin
        if (~cpu_iorq_n & cpu_m1_n & (~(v_champ | v_pir | v_mouse) | cpu_addr[7:0] == 8'h00)) int_vector <= vec_in;
        if (hcnt[1:0] == 2'b01)      sb_latch <= cpu_din;
    end
end
assign s26_dr = s26_io ? s26_io_q : sb_latch;

// ---------------------------------------------------------------- Make Trax / Magic Brush protection

reg  [5:0] mt_counter = 6'd0;
reg  [4:0] mt_offset = 5'd0;
reg        mt_disable = 1'b0;
reg        mt_armed = 1'b1;
always @(posedge clk) begin
    if (cpu_mreq_n) mt_armed <= 1'b1;
    if (reset) begin
        mt_counter <= 6'd0;
        mt_offset  <= 5'd0;
        mt_disable <= 1'b0;
    end
    else if (ce6 && v_mt && out_w && cpu_addr[7:0] == 8'h04 && mt_armed) begin
        mt_armed <= 1'b0;
        if (cpu_dout == 8'd0) begin
            mt_counter <= 6'd0;
            mt_offset  <= 5'd0;
            mt_disable <= 1'b1;
        end
        else if (cpu_dout == 8'd1) begin
            mt_disable <= 1'b0;
            if (mt_counter == 6'h3B) begin
                mt_counter <= 6'd0;
                mt_offset  <= (mt_offset == 5'h1D) ? 5'd0 : mt_offset + 5'd1;
            end
            else mt_counter <= mt_counter + 6'd1;
        end
    end
end

reg [7:0] mt_prot2, mt_prot3;
always @(*) begin
    case (mt_offset)
        5'd0 : mt_prot2 = 8'h00;
        5'd1 : mt_prot2 = 8'hC0;
        5'd2 : mt_prot2 = 8'h00;
        5'd3 : mt_prot2 = 8'h40;
        5'd4 : mt_prot2 = 8'hC0;
        5'd5 : mt_prot2 = 8'h40;
        5'd6 : mt_prot2 = 8'h00;
        5'd7 : mt_prot2 = 8'hC0;
        5'd8 : mt_prot2 = 8'h00;
        5'd9 : mt_prot2 = 8'h40;
        5'd10: mt_prot2 = 8'h00;
        5'd11: mt_prot2 = 8'hC0;
        5'd12: mt_prot2 = 8'h00;
        5'd13: mt_prot2 = 8'h40;
        5'd14: mt_prot2 = 8'hC0;
        5'd15: mt_prot2 = 8'h40;
        5'd16: mt_prot2 = 8'h00;
        5'd17: mt_prot2 = 8'hC0;
        5'd18: mt_prot2 = 8'h00;
        5'd19: mt_prot2 = 8'h40;
        5'd20: mt_prot2 = 8'h00;
        5'd21: mt_prot2 = 8'hC0;
        5'd22: mt_prot2 = 8'h00;
        5'd23: mt_prot2 = 8'h40;
        5'd24: mt_prot2 = 8'hC0;
        5'd25: mt_prot2 = 8'h40;
        5'd26: mt_prot2 = 8'h00;
        5'd27: mt_prot2 = 8'hC0;
        5'd28: mt_prot2 = 8'h00;
        5'd29: mt_prot2 = 8'h40;
        default: mt_prot2 = 8'h00;
    endcase
    case (mt_offset)
        5'd0 : mt_prot3 = 8'h1F;
        5'd1 : mt_prot3 = 8'h3F;
        5'd2 : mt_prot3 = 8'h2F;
        5'd3 : mt_prot3 = 8'h2F;
        5'd4 : mt_prot3 = 8'h0F;
        5'd5 : mt_prot3 = 8'h0F;
        5'd6 : mt_prot3 = 8'h0F;
        5'd7 : mt_prot3 = 8'h3F;
        5'd8 : mt_prot3 = 8'h0F;
        5'd9 : mt_prot3 = 8'h0F;
        5'd10: mt_prot3 = 8'h1C;
        5'd11: mt_prot3 = 8'h3C;
        5'd12: mt_prot3 = 8'h2C;
        5'd13: mt_prot3 = 8'h2C;
        5'd14: mt_prot3 = 8'h0C;
        5'd15: mt_prot3 = 8'h0C;
        5'd16: mt_prot3 = 8'h0C;
        5'd17: mt_prot3 = 8'h3C;
        5'd18: mt_prot3 = 8'h0C;
        5'd19: mt_prot3 = 8'h0C;
        5'd20: mt_prot3 = 8'h11;
        5'd21: mt_prot3 = 8'h31;
        5'd22: mt_prot3 = 8'h21;
        5'd23: mt_prot3 = 8'h21;
        5'd24: mt_prot3 = 8'h01;
        5'd25: mt_prot3 = 8'h01;
        5'd26: mt_prot3 = 8'h01;
        5'd27: mt_prot3 = 8'h31;
        5'd28: mt_prot3 = 8'h01;
        5'd29: mt_prot3 = 8'h01;
        default: mt_prot3 = 8'h00;
    endcase
end

wire [7:0] dsw1_lo = {2'b00, dsw1[5:0]};
reg  [7:0] mt_port2, mt_port3, mb_port;
always @(*) begin
    if (!mt_disable) mt_port2 = mt_prot2 | dsw1_lo;
    else case (cpu_addr[5:0])
        6'h01, 6'h04:        mt_port2 = dsw1_lo | 8'h40;
        6'h05, 6'h0E, 6'h10: mt_port2 = dsw1_lo | 8'hC0;
        default:             mt_port2 = dsw1_lo;
    endcase
    if (!mt_disable) mt_port3 = mt_prot3;
    else case (cpu_addr[5:0])
        6'h00:   mt_port3 = 8'h1F;
        6'h09:   mt_port3 = 8'h30;
        6'h0C:   mt_port3 = 8'h00;
        default: mt_port3 = 8'h20;
    endcase
    case (cpu_addr[6:0])
        7'h00, 7'h04, 7'h07, 7'h0E, 7'h0F:         mb_port = dsw1_lo | 8'hC0;
        7'h40, 7'h41, 7'h47, 7'h49, 7'h4D, 7'h5D: mb_port = 8'h00;
        7'h42, 7'h43, 7'h46, 7'h4C, 7'h50:         mb_port = 8'h02;
        7'h7F:                                     mb_port = 8'h10;
        default:                                   mb_port = dsw1_lo;
    endcase
end

// ---------------------------------------------------------------- Zola-Puc bank / I/O mux, Twin / Club sub-latch, port data

reg       champ_bank = 1'b0;
reg       champ_mux = 1'b0;
reg [7:0] champ_mux_data = 8'd0;
reg [7:0] twin_sub = 8'd0;
always @(posedge clk) begin
    if (reset) champ_bank <= dsw2[3];
    if (ce6 && ~cpu_iorq_n && cpu_m1_n && ~cpu_wr_n && cpu_addr[7:1] == 7'b0001000) begin
        champ_mux      <= cpu_addr[0];
        champ_mux_data <= cpu_dout;
    end
    if (ce6 && sub_w) twin_sub <= cpu_dout;
end
wire [7:0] ay_dout;
wire [7:0] io_data = v_sch   ? ((cpu_addr[7:0] == 8'h00 || cpu_addr[7:0] == 8'h0A || cpu_addr[7:0] == 8'h76 ||
                                 cpu_addr[7:0] == 8'h78) ? 8'hFF : 8'h00) :
                     v_epos  ? 8'h00 :
                     v_crs   ? (cpu_addr[1] ? dsw1 : ay_dout) :
                     champ_mux ? champ_mux_data : {5'd0, dsw2[2:0]};

// ---------------------------------------------------------------- Ms. Pac-Man auxiliary board

// Ms. Pac-Man aux board: trap regions switch ROM sets on the same access; 40 patches in 0000-2FFF map to 8000-81EF
reg  ms_dec = 1'b1;
wire [12:0] trap = cpu_addr[15:3];
wire trap_on  = trap == 13'h07FF;
wire trap_off = trap == 13'h0007 || trap == 13'h0076 || trap == 13'h02C0 || trap == 13'h0424 ||
                trap == 13'h07FE || trap == 13'h1000 || trap == 13'h12FE;
wire ms_bank  = trap_on | (ms_dec & ~trap_off);
always @(posedge clk) if (~cpu_mreq_n & cpu_rfsh_n) ms_dec <= ms_bank;

function [13:0] ms_patch(input [12:0] a);
    case (a)
        13'h0082: ms_patch = {1'b1, 13'h1001};
        13'h011C: ms_patch = {1'b1, 13'h103B};
        13'h0146: ms_patch = {1'b1, 13'h1023};
        13'h017A: ms_patch = {1'b1, 13'h101B};
        13'h0184: ms_patch = {1'b1, 13'h1024};
        13'h01CB: ms_patch = {1'b1, 13'h102D};
        13'h01D5: ms_patch = {1'b1, 13'h1033};
        13'h0200: ms_patch = {1'b1, 13'h1004};
        13'h0201: ms_patch = {1'b1, 13'h1002};
        13'h0251: ms_patch = {1'b1, 13'h1013};
        13'h0269: ms_patch = {1'b1, 13'h1009};
        13'h02D1: ms_patch = {1'b1, 13'h1011};
        13'h02D6: ms_patch = {1'b1, 13'h1031};
        13'h02DB: ms_patch = {1'b1, 13'h1019};
        13'h02DF: ms_patch = {1'b1, 13'h1039};
        13'h0335: ms_patch = {1'b1, 13'h1015};
        13'h0337: ms_patch = {1'b1, 13'h1035};
        13'h040C: ms_patch = {1'b1, 13'h1029};
        13'h0421: ms_patch = {1'b1, 13'h1003};
        13'h0434: ms_patch = {1'b1, 13'h1034};
        13'h0453: ms_patch = {1'b1, 13'h1014};
        13'h047C: ms_patch = {1'b1, 13'h101D};
        13'h0483: ms_patch = {1'b1, 13'h1000};
        13'h0489: ms_patch = {1'b1, 13'h100B};
        13'h048E: ms_patch = {1'b1, 13'h1028};
        13'h0491: ms_patch = {1'b1, 13'h1010};
        13'h0496: ms_patch = {1'b1, 13'h1030};
        13'h049B: ms_patch = {1'b1, 13'h1018};
        13'h049F: ms_patch = {1'b1, 13'h1038};
        13'h04E9: ms_patch = {1'b1, 13'h100A};
        13'h04F0: ms_patch = {1'b1, 13'h1012};
        13'h04F7: ms_patch = {1'b1, 13'h1032};
        13'h0500: ms_patch = {1'b1, 13'h1005};
        13'h0564: ms_patch = {1'b1, 13'h1020};
        13'h0566: ms_patch = {1'b1, 13'h1022};
        13'h057E: ms_patch = {1'b1, 13'h103A};
        13'h0598: ms_patch = {1'b1, 13'h101A};
        13'h059B: ms_patch = {1'b1, 13'h101C};
        13'h059E: ms_patch = {1'b1, 13'h103C};
        13'h05AC: ms_patch = {1'b1, 13'h102C};
        default: ms_patch = {1'b0, a};
    endcase
endfunction

wire [13:0] patch = ms_patch(trap);
wire [15:0] ms_a  = patch[13] ? {patch[12:0], cpu_addr[2:0]} : cpu_addr;
wire [11:0] u7_a  = {ms_a[11], ms_a[3], ms_a[7], ms_a[9], ms_a[10], ms_a[8], ms_a[6], ms_a[5], ms_a[4], ms_a[2:0]};
wire [10:0] u5_a  = {ms_a[8], ms_a[7], ms_a[5], ms_a[9], ms_a[10], ms_a[6], ms_a[3], ms_a[4], ms_a[2:0]};
wire [10:0] u6_a  = {ms_a[3], ms_a[7], ms_a[9], ms_a[10], ms_a[8], ms_a[6], ms_a[5], ms_a[4], ms_a[2:0]};

reg [15:0] ms_rom_a;
reg        ms_swap;
always @(*) begin
    ms_swap = 1'b1;
    casez (ms_a[15:11])
        5'b0011?: ms_rom_a = {4'hB, u7_a};
        5'b10000: ms_rom_a = {5'b10000, u5_a};
        5'b10001: ms_rom_a = {5'b10011, u6_a};
        5'b10010: ms_rom_a = {5'b10010, u6_a};
        default: begin
            ms_swap = 1'b0;
            if      (ms_a[15:11] == 5'b10011) ms_rom_a = {5'b00011, ms_a[10:0]};
            else if (ms_a[15:13] == 3'b101)   ms_rom_a = {3'b001, ms_a[12:0]};
            else                              ms_rom_a = ms_a;
        end
    endcase
end

// ---------------------------------------------------------------- program ROM address, decryption

wire [15:0] rom_base = v_s26   ? {s26_pbank, s26_a[14:0]} :
                       v_sch   ? cpu_addr :
                       v_ms    ? (ms_bank ? ms_rom_a : {2'b00, cpu_addr[13:0]}) :
                       v_champ ? {champ_bank, cpu_addr[15], cpu_addr[13:0]} :
                       v_twin  ? (cpu_addr[14] ? {3'b001, cpu_addr[12:0]} : {cpu_addr[15], 1'b0, cpu_addr[13:0]}) :
                       rom_hi  ? {cpu_addr[15], 1'b0, cpu_addr[13:0]} :
                       (v_pengo | v_pgb) ? {1'b0, cpu_addr[14:0]} :
                       (v_jr | v_rt | v_bb) ? cpu_addr :
                       v_alib  ? (~cpu_addr[15] ? {2'b00, cpu_addr[13:0]} :
                                  cpu_addr[13] ? {5'b10100, cpu_addr[10:0]} : {4'b1000, cpu_addr[11:0]}) :
                                 {2'b00, cpu_addr[13:0]};

wire [15:0] rom_addr = (rom_dec == 4'd6 && rom_base[15:12] == 4'h1 && !rom_base[3]) ? {rom_base[15:2], rom_base[0], rom_base[1]} :
                       (rom_dec == 4'd7 && rom_base < 16'hC000) ? {rom_base[15:8], ~rom_base[7:0]} : rom_base;

wire [7:0] rom_raw;
reg  [7:0] rom_data;
assign prog_a  = rom_addr;
assign rom_raw = prog_q;

wire ram_nop = ~ram_48 & cpu_addr[11:10] == 2'b10;

// Encrypted program ROMs are stored as dumped and decoded on every CPU read
function [7:0] swp(input [7:0] e, input [23:0] s);
    for (int i = 0; i < 8; i++) swp[7 - i] = e[s[21 - i*3 +: 3]];
endfunction

wire [4:0]  pick_idx  = {cpu_addr[9], cpu_addr[7], cpu_addr[5], cpu_addr[2], cpu_addr[0]};
localparam [95:0] PICK_PLUS = {3'd2,3'd4,3'd2,3'd4,3'd4,3'd0,3'd4,3'd0,3'd0,3'd4,3'd2,3'd4,3'd0,3'd4,3'd2,3'd2,
                               3'd2,3'd4,3'd0,3'd4,3'd2,3'd2,3'd0,3'd2,3'd2,3'd4,3'd0,3'd4,3'd2,3'd4,3'd2,3'd0};
localparam [95:0] PICK_JMP  = {3'd3,3'd5,3'd3,3'd5,3'd5,3'd1,3'd5,3'd1,3'd3,3'd5,3'd3,3'd5,3'd1,3'd5,3'd3,3'd5,
                               3'd2,3'd0,3'd2,3'd4,3'd4,3'd2,3'd0,3'd2,3'd2,3'd0,3'd2,3'd4,3'd4,3'd4,3'd2,3'd0};
wire [2:0] method = ((rom_dec == 4'd3) ? PICK_JMP[pick_idx*3 +: 3] : PICK_PLUS[pick_idx*3 +: 3]) ^ {2'b00, cpu_addr[11]};

reg [7:0] plus_dec, jmp_dec;
always @(*) begin
    case (method)
        3'd1:    plus_dec = rom_raw ^ 8'h28;
        3'd2:    plus_dec = swp(rom_raw, {3'd6,3'd1,3'd3,3'd2,3'd5,3'd7,3'd0,3'd4}) ^ 8'h96;
        3'd3:    plus_dec = swp(rom_raw, {3'd6,3'd1,3'd5,3'd2,3'd3,3'd7,3'd0,3'd4}) ^ 8'hBE;
        3'd4:    plus_dec = swp(rom_raw, {3'd0,3'd3,3'd7,3'd6,3'd4,3'd2,3'd1,3'd5}) ^ 8'hD5;
        3'd5:    plus_dec = swp(rom_raw, {3'd0,3'd3,3'd4,3'd6,3'd7,3'd2,3'd1,3'd5}) ^ 8'hDD;
        default: plus_dec = rom_raw;
    endcase
    case (method)
        3'd1:    jmp_dec = swp(rom_raw, {3'd7,3'd6,3'd3,3'd4,3'd5,3'd2,3'd1,3'd0}) ^ 8'h20;
        3'd2:    jmp_dec = swp(rom_raw, {3'd5,3'd0,3'd4,3'd3,3'd7,3'd1,3'd2,3'd6}) ^ 8'hA4;
        3'd3:    jmp_dec = swp(rom_raw, {3'd5,3'd0,3'd4,3'd3,3'd7,3'd1,3'd2,3'd6}) ^ 8'h8C;
        3'd4:    jmp_dec = swp(rom_raw, {3'd2,3'd3,3'd1,3'd7,3'd4,3'd6,3'd0,3'd5}) ^ 8'h6E;
        3'd5:    jmp_dec = swp(rom_raw, {3'd2,3'd3,3'd4,3'd7,3'd1,3'd6,3'd0,3'd5}) ^ 8'h4E;
        default: jmp_dec = rom_raw;
    endcase
end

wire [3:0] glob_row = {cpu_addr[12], cpu_addr[8], cpu_addr[4], cpu_addr[0]};
wire [2:0] glob_col = {rom_raw[5], rom_raw[3], rom_raw[1]} ^ {3{rom_raw[7]}};
reg [63:0] glob_xor;
always @(*) begin
    case (glob_row)
        4'h0, 4'h8:                      glob_xor = 64'hA8A8A8A8A8A8A8A8;
        4'h1, 4'h3, 4'h5, 4'h7:          glob_xor = 64'hA0A088888888A0A0;
        4'h2, 4'hA:                      glob_xor = 64'h8888000088880000;
        4'h4, 4'hC:                      glob_xor = 64'h00002828A0A08888;
        4'h6, 4'hE:                      glob_xor = 64'h8080808020202020;
        default:                         glob_xor = 64'h88880000A0A02828;
    endcase
end
wire [7:0] glob_dec = rom_raw ^ glob_xor[glob_col*8 +: 8];

reg  [3:0] epos_cnt = 4'd0;
reg  [1:0] epos_bank = 2'd0;
reg        epos_armed = 1'b1;
wire [1:0] epos_set = variant[1:0] - 2'd3;
wire [3:0] epos_step = cpu_addr[0] ? epos_cnt - 4'd1 : epos_cnt + 4'd1;
always @(posedge clk) begin
    if (cpu_iorq_n) epos_armed <= 1'b1;
    if (reset | watchdog_reset) begin
        epos_cnt  <= (epos_set == 2'd0) ? 4'hA : (epos_set == 2'd1) ? 4'hB : 4'h9;
        epos_bank <= (epos_set == 2'd0) ? 2'd2 : (epos_set == 2'd1) ? 2'd3 : 2'd1;
    end
    else if (v_epos && ~cpu_iorq_n && cpu_m1_n && ~cpu_rd_n && epos_armed) begin
        epos_armed <= 1'b0;
        epos_cnt   <= epos_step;
        if (epos_step[3:2] == 2'b10) epos_bank <= epos_step[1:0];
    end
end

reg [7:0] epos_dec;
always @(*) begin
    case ({epos_set, epos_bank})
        4'd0 : epos_dec = swp(rom_raw ^ 8'hFC, {3'd3,3'd7,3'd0,3'd6,3'd4,3'd1,3'd2,3'd5});
        4'd1 : epos_dec = swp(rom_raw ^ 8'hF6, {3'd1,3'd7,3'd0,3'd3,3'd4,3'd6,3'd2,3'd5});
        4'd2 : epos_dec = swp(rom_raw ^ 8'h7D, {3'd3,3'd0,3'd4,3'd6,3'd7,3'd1,3'd2,3'd5});
        4'd3 : epos_dec = swp(rom_raw ^ 8'h77, {3'd1,3'd0,3'd4,3'd3,3'd7,3'd6,3'd2,3'd5});
        4'd4 : epos_dec = swp(rom_raw ^ 8'hB5, {3'd1,3'd6,3'd7,3'd3,3'd4,3'd0,3'd2,3'd5});
        4'd5 : epos_dec = swp(rom_raw ^ 8'hA7, {3'd7,3'd6,3'd1,3'd3,3'd4,3'd0,3'd2,3'd5});
        4'd6 : epos_dec = swp(rom_raw ^ 8'hFC, {3'd1,3'd0,3'd7,3'd6,3'd4,3'd3,3'd2,3'd5});
        4'd7 : epos_dec = swp(rom_raw ^ 8'hEE, {3'd7,3'd0,3'd1,3'd6,3'd4,3'd3,3'd2,3'd5});
        4'd8 : epos_dec = swp(rom_raw ^ 8'hFD, {3'd7,3'd6,3'd1,3'd3,3'd0,3'd4,3'd2,3'd5});
        4'd9 : epos_dec = swp(rom_raw ^ 8'hBF, {3'd7,3'd1,3'd4,3'd3,3'd0,3'd6,3'd2,3'd5});
        4'd10: epos_dec = swp(rom_raw ^ 8'h75, {3'd7,3'd6,3'd1,3'd0,3'd3,3'd4,3'd2,3'd5});
        4'd11: epos_dec = swp(rom_raw ^ 8'h37, {3'd7,3'd1,3'd4,3'd0,3'd3,3'd6,3'd2,3'd5});
        default: epos_dec = rom_raw;
    endcase
end

// Jr. Pac-Man decryption: XOR masks 80 / 04 / 01 / 05 over address runs in 00C1-00DE and 9A47-9FB1.
// M10K ROM over the 0000-07FF and 9800-9FFF windows (index {A15, A10:A0};
// codes [2] = D7, [1] = D2, [0] = D0), read on cpu_addr in the same clock as the program ROM, so mask and byte align.
(* romstyle = "M10K" *) reg [2:0] jr_xor_rom [0:4095];
initial begin
    for (int i = 0; i < 4096; i++) jr_xor_rom[i] = 3'd0;
    for (int i = 'h0C1; i <= 'h0C2; i++) jr_xor_rom[i] = 3'd4;   // 00C1-00C2: 80
    for (int i = 'h0C7; i <= 'h0CC; i++) jr_xor_rom[i] = 3'd4;   // 00C7-00CC: 80
    for (int i = 'h0D0; i <= 'h0D1; i++) jr_xor_rom[i] = 3'd4;   // 00D0-00D1: 80
    for (int i = 'h0DB; i <= 'h0DE; i++) jr_xor_rom[i] = 3'd4;   // 00DB-00DE: 80
    for (int i = 'hA47; i <= 'hA47; i++) jr_xor_rom[i] = 3'd4;   // 9A47-9A47: 80
    for (int i = 'hA4A; i <= 'hA4A; i++) jr_xor_rom[i] = 3'd4;   // 9A4A-9A4A: 80
    for (int i = 'hA54; i <= 'hA55; i++) jr_xor_rom[i] = 3'd4;   // 9A54-9A55: 80
    for (int i = 'hA5F; i <= 'hA5F; i++) jr_xor_rom[i] = 3'd4;   // 9A5F-9A5F: 80
    for (int i = 'hB0F; i <= 'hB1C; i++) jr_xor_rom[i] = 3'd2;   // 9B0F-9B1C: 04
    for (int i = 'hB1F; i <= 'hB22; i++) jr_xor_rom[i] = 3'd2;   // 9B1F-9B22: 04
    for (int i = 'hB41; i <= 'hB41; i++) jr_xor_rom[i] = 3'd4;   // 9B41-9B41: 80
    for (int i = 'hB44; i <= 'hB44; i++) jr_xor_rom[i] = 3'd4;   // 9B44-9B44: 80
    for (int i = 'hB47; i <= 'hB48; i++) jr_xor_rom[i] = 3'd4;   // 9B47-9B48: 80
    for (int i = 'hB52; i <= 'hB53; i++) jr_xor_rom[i] = 3'd4;   // 9B52-9B53: 80
    for (int i = 'hB5D; i <= 'hB5E; i++) jr_xor_rom[i] = 3'd4;   // 9B5D-9B5E: 80
    for (int i = 'hBE2; i <= 'hBE2; i++) jr_xor_rom[i] = 3'd2;   // 9BE2-9BE2: 04
    for (int i = 'hBE3; i <= 'hBE3; i++) jr_xor_rom[i] = 3'd1;   // 9BE3-9BE3: 01
    for (int i = 'hBE5; i <= 'hBE6; i++) jr_xor_rom[i] = 3'd3;   // 9BE5-9BE6: 05
    for (int i = 'hBE8; i <= 'hBEA; i++) jr_xor_rom[i] = 3'd2;   // 9BE8-9BEA: 04
    for (int i = 'hBEB; i <= 'hBED; i++) jr_xor_rom[i] = 3'd1;   // 9BEB-9BED: 01
    for (int i = 'hBF0; i <= 'hBF0; i++) jr_xor_rom[i] = 3'd2;   // 9BF0-9BF0: 04
    for (int i = 'hBF1; i <= 'hBF3; i++) jr_xor_rom[i] = 3'd1;   // 9BF1-9BF3: 01
    for (int i = 'hBF7; i <= 'hBF9; i++) jr_xor_rom[i] = 3'd2;   // 9BF7-9BF9: 04
    for (int i = 'hBFA; i <= 'hBFA; i++) jr_xor_rom[i] = 3'd1;   // 9BFA-9BFA: 01
    for (int i = 'hC29; i <= 'hCA0; i++) jr_xor_rom[i] = 3'd1;   // 9C29-9CA0: 01
    for (int i = 'hCA1; i <= 'hCA1; i++) jr_xor_rom[i] = 3'd2;   // 9CA1-9CA1: 04
    for (int i = 'hCA2; i <= 'hCA2; i++) jr_xor_rom[i] = 3'd3;   // 9CA2-9CA2: 05
    for (int i = 'hCA4; i <= 'hCA4; i++) jr_xor_rom[i] = 3'd1;   // 9CA4-9CA4: 01
    for (int i = 'hCA5; i <= 'hCA5; i++) jr_xor_rom[i] = 3'd2;   // 9CA5-9CA5: 04
    for (int i = 'hCA8; i <= 'hCA8; i++) jr_xor_rom[i] = 3'd1;   // 9CA8-9CA8: 01
    for (int i = 'hCA9; i <= 'hCA9; i++) jr_xor_rom[i] = 3'd2;   // 9CA9-9CA9: 04
    for (int i = 'hCAC; i <= 'hCAC; i++) jr_xor_rom[i] = 3'd1;   // 9CAC-9CAC: 01
    for (int i = 'hCAD; i <= 'hCAD; i++) jr_xor_rom[i] = 3'd2;   // 9CAD-9CAD: 04
    for (int i = 'hCB0; i <= 'hCB0; i++) jr_xor_rom[i] = 3'd1;   // 9CB0-9CB0: 01
    for (int i = 'hCB1; i <= 'hCB1; i++) jr_xor_rom[i] = 3'd2;   // 9CB1-9CB1: 04
    for (int i = 'hCB2; i <= 'hCB2; i++) jr_xor_rom[i] = 3'd3;   // 9CB2-9CB2: 05
    for (int i = 'hCB4; i <= 'hCB4; i++) jr_xor_rom[i] = 3'd1;   // 9CB4-9CB4: 01
    for (int i = 'hCB5; i <= 'hCB5; i++) jr_xor_rom[i] = 3'd2;   // 9CB5-9CB5: 04
    for (int i = 'hCB8; i <= 'hCB8; i++) jr_xor_rom[i] = 3'd1;   // 9CB8-9CB8: 01
    for (int i = 'hCB9; i <= 'hCB9; i++) jr_xor_rom[i] = 3'd2;   // 9CB9-9CB9: 04
    for (int i = 'hCBC; i <= 'hCBC; i++) jr_xor_rom[i] = 3'd1;   // 9CBC-9CBC: 01
    for (int i = 'hCBD; i <= 'hCBD; i++) jr_xor_rom[i] = 3'd2;   // 9CBD-9CBD: 04
    for (int i = 'hCBE; i <= 'hCBE; i++) jr_xor_rom[i] = 3'd3;   // 9CBE-9CBE: 05
    for (int i = 'hCC0; i <= 'hE6F; i++) jr_xor_rom[i] = 3'd1;   // 9CC0-9E6F: 01
    for (int i = 'hE71; i <= 'hE72; i++) jr_xor_rom[i] = 3'd1;   // 9E71-9E72: 01
    for (int i = 'hF20; i <= 'hF50; i++) jr_xor_rom[i] = 3'd1;   // 9F20-9F50: 01
    for (int i = 'hFAD; i <= 'hFB1; i++) jr_xor_rom[i] = 3'd1;   // 9FAD-9FB1: 01
end
reg  [2:0] jr_xor_q  = 3'd0;
reg        jr_xor_in = 1'b0;
always @(posedge clk) begin
    jr_xor_q  <= jr_xor_rom[{cpu_addr[15], cpu_addr[10:0]}];
    jr_xor_in <= cpu_addr[15:11] == 5'b00000 || cpu_addr[15:11] == 5'b10011;
end
wire [7:0] jr_mask = jr_xor_in ? {jr_xor_q[2], 4'd0, jr_xor_q[1], 1'b0, jr_xor_q[0]} : 8'h00;

wire [7:0] pengo_5010, pengo_5007;
sega_315_5010 crypt_5010(.src(rom_raw), .addr(cpu_addr), .m1(~cpu_m1_n), .dout(pengo_5010));
sega_315_5007 crypt_5007(.src(rom_raw), .addr(cpu_addr), .m1(~cpu_m1_n), .dout(pengo_5007));

wire [7:0] sch_lo = cpu_addr[8] ? swp(pengo_5007 ^ 8'h41, {3'd7,3'd4,3'd5,3'd6,3'd3,3'd2,3'd1,3'd0})
                                : swp(pengo_5007 ^ 8'h51, {3'd7,3'd6,3'd5,3'd0,3'd3,3'd2,3'd1,3'd4});
wire [7:0] sch_op = cpu_addr[12] ? swp(rom_raw ^ 8'h40, {3'd7,3'd0,3'd5,3'd6,3'd3,3'd2,3'd1,3'd4}) :
                    cpu_addr[8]  ? swp(rom_raw ^ 8'h40, {3'd7,3'd4,3'd5,3'd0,3'd3,3'd2,3'd1,3'd6}) :
                                   swp(rom_raw ^ 8'h41, {3'd7,3'd0,3'd5,3'd6,3'd3,3'd2,3'd1,3'd4});
wire [7:0] sch_dt = cpu_addr[4]  ? swp(rom_raw ^ 8'h11, {3'd7,3'd0,3'd5,3'd6,3'd3,3'd2,3'd1,3'd4})
                                 : swp(rom_raw ^ 8'h51, {3'd7,3'd4,3'd5,3'd0,3'd3,3'd2,3'd1,3'd6});
wire [7:0] sch_dec = ~cpu_addr[15] ? sch_lo : ~cpu_m1_n ? sch_op : sch_dt;

reg sch_xbank = 1'b0;
always @(posedge clk) begin
    if (reset) sch_xbank <= 1'b0;
    else if (ce6 && v_sch && pgb_w && cpu_addr[7:0] == 8'h50) sch_xbank <= 1'b0;
    else if (ce6 && v_sch && pgb_w && cpu_addr[7:0] == 8'h60) sch_xbank <= 1'b1;
end

wire [7:0] twin_op = cpu_addr[0] ? swp(rom_raw ^ 8'h9A, {3'd6,3'd4,3'd5,3'd7,3'd2,3'd0,3'd3,3'd1})
                                 : swp(rom_raw,         {3'd4,3'd5,3'd6,3'd7,3'd0,3'd1,3'd2,3'd3});
wire [7:0] twin_dt = cpu_addr[0] ? swp(rom_raw ^ 8'hA3, {3'd2,3'd4,3'd6,3'd3,3'd7,3'd0,3'd5,3'd1})
                                 : swp(rom_raw,         {3'd0,3'd1,3'd2,3'd3,3'd4,3'd5,3'd6,3'd7});

always @(*) begin
    case (rom_dec)
        4'd1:    rom_data = swp(rom_raw, {3'd7,3'd6,3'd3,3'd4,3'd5,3'd2,3'd1,3'd0});
        4'd2:    rom_data = plus_dec;
        4'd3:    rom_data = jmp_dec;
        4'd4:    rom_data = glob_dec;
        4'd5:    rom_data = {rom_raw[7:5], rom_raw[3], rom_raw[4], rom_raw[2:0]};
        4'd9:    rom_data = {rom_raw[7], rom_raw[0], rom_raw[5:1], rom_raw[6]};
        4'd10:   rom_data = {rom_raw[7:5], rom_raw[0], rom_raw[3:1], rom_raw[4]};
        default: rom_data = rom_raw;
    endcase
    if (v_ms && ms_bank && ms_swap) rom_data = {rom_raw[0], rom_raw[4], rom_raw[5], rom_raw[7], rom_raw[6], rom_raw[3:1]};
    if (v_twin) rom_data = ~cpu_m1_n ? twin_op : twin_dt;
    if (v_epos) rom_data = epos_dec;
    if (rom_dec == 4'd8) rom_data = {rom_raw[6], rom_raw[7], rom_raw[5:0]};
    if (v_jr) rom_data = rom_raw ^ jr_mask;
    if (v_rt && cpu_addr == 16'h7FFE) rom_data = 8'hA7;
    if (v_rt && cpu_addr == 16'h7FEE) rom_data = 8'h6D;
    if (variant == 8'd22) rom_data = pengo_5010;
    if (variant == 8'd23) rom_data = pengo_5007;
    if (v_sch) rom_data = sch_dec;
end

// ---------------------------------------------------------------- Cannon Ball protection, Club Pac-Man joysticks, off-chip banks (DDR3), Big Bucks timer

reg [15:0] last_m1 = 16'd0;
reg  [2:0] cb_bit = 3'd7;
reg        cb_rst = 1'b0, cb_dec = 1'b0;
wire       cb_rd = v_cball & ~cpu_mreq_n & ~cpu_rd_n & cpu_m1_n & cpu_addr[15:12] == 4'h3;
always @(posedge clk) begin
    if (~cpu_m1_n & ~cpu_mreq_n) last_m1 <= cpu_addr;
    if (cb_rd) begin                                      // apply after the read so the sampled bit holds
        cb_rst <= cpu_addr[11:0] == 12'h004;
        cb_dec <= cpu_addr[11:0] == 12'h001 && last_m1 == 16'h2B97;
    end
    else if (cpu_mreq_n) begin
        if (cb_rst)      cb_bit <= 3'd7;
        else if (cb_dec) cb_bit <= cb_bit - 3'd1;
        cb_rst <= 1'b0;
        cb_dec <= 1'b0;
    end
end
wire [7:0] cb_bits = 8'h46 >> cb_bit;
wire [7:0] cb_prot = cpu_addr[11:0] == 12'h001 ? (last_m1 == 16'h2B97 ? {cb_bits[0], 7'd0} : 8'hFF) :
                     cpu_addr[11:0] == 12'h107 ? 8'h40 : 8'h00;

wire [3:0] club_joy = (control_reg[5] ? 4'hF : in0[3:0]) & (control_reg[4] ? 4'hF : in1[3:0]);

reg  [2:0] rt_bank = 3'd0, sabc_bank = 3'd0;
reg  [3:0] bb_bank = 4'd0;
reg  [7:0] rt_prot[4];
wire       mem_rd = ~cpu_mreq_n & cpu_rfsh_n & ~cpu_rd_n;
wire       rt_q   = v_rt & mem_rd & cpu_addr[15];
wire       bb_q   = v_bb & ~cpu_iorq_n & cpu_m1_n & ~cpu_rd_n;
wire       sabc_q = v_sabc & mem_rd & ~cpu_addr[14];
assign sdr_req  = rt_q | bb_q | sabc_q;
assign sdr_addr = rt_q ? {2'b00, rt_bank, cpu_addr[14:0]} :
                  bb_q ? {bb_bank, ~cpu_addr[15:0]} :
                         {1'b0, sabc_bank, ~cpu_addr[15] ? {2'b00, cpu_addr[13:0]} :
                                           cpu_addr[13]  ? cpu_addr : {3'b010, cpu_addr[12:0]}};
wire       rt_io  = v_rt & io_sel & cpu_addr[11:8] == 4'hF;
always @(posedge clk) begin
    if (reset) begin
        rt_bank   <= 3'd0;
        bb_bank   <= 4'd0;
        sabc_bank <= 3'd0;
    end
    else if (ce6) begin
        if (rt_io && sb_wr && cpu_addr[7:2] == 6'b111000) rt_prot[cpu_addr[1:0]] <= cpu_dout;
        if (rt_io && sb_wr && cpu_addr[7:0] == 8'hF0)     rt_bank <= cpu_dout[2:0];
        if (v_bb && ~cpu_mreq_n && ~cpu_wr_n && cpu_addr[15:12] == 4'h6) bb_bank <= cpu_dout[3:0];
        if (v_sabc && out_w && cpu_addr[1:0] == 2'b10)   sabc_bank <= cpu_dout[6:4];
    end
end
wire [7:0] rt_prot_q = rt_prot[cpu_addr[3:2]];
wire [7:0] rt_io_q   = cpu_addr[7:0] == 8'hFF ? dsw2 : {4'd0, rt_prot_q[7:4]};

reg [12:0] bb_div = 13'd0;
assign bb_tick = v_bb & bb_div == 13'd5119;
always @(posedge clk) if (ce6) bb_div <= bb_tick ? 13'd0 : bb_div + 13'd1;

// ---------------------------------------------------------------- extra RAM (pr 1): Pengo F000, Ali Baba 9000

wire [7:0] xram_q;
assign pr_i[1].a_addr = {4'd0, v_alib ? {2'b00, cpu_addr[9:0]} : cpu_addr[11:0]};
assign pr_i[1].a_d    = cpu_dout;
assign pr_i[1].a_we   = ce6 & xram_cs & ~cpu_mreq_n & ~cpu_wr_n;
assign pr_i[1].b_addr = 16'd0;
assign pr_i[1].b_d    = 8'd0;
assign pr_i[1].b_we   = 1'b0;
assign xram_q         = pr_o[1].a_q;

// ---------------------------------------------------------------- CPU data in

always @(*) begin
    if (~cpu_iorq_n & ~cpu_m1_n) cpu_din = (v_crs | v_pgb | v_bird | v_bb) ? 8'hFF : int_vector;
    else if (~cpu_iorq_n)         cpu_din = v_bb ? sdr_data : io_data;
    else if (rt_q | sabc_q)       cpu_din = sdr_data;
    else if (rt_io & ~sb_wr)      cpu_din = rt_io_q;
    else if (~sb_wait_n)          cpu_din = sb_latch;
    else if (xram_cs)             cpu_din = xram_q;
    else if (rom_cs)              cpu_din = (v_cball && cpu_addr[15:12] == 4'h3) ? cb_prot : rom_data;
    else if (in0_r)               cpu_din = v_club ? {in0[7:4], club_joy} : in0;
    else if (in1_r)               cpu_din = (v_msii && cpu_addr[7:0] >= 8'h4D && cpu_addr[7:0] <= 8'h6F) ?
                                            {in1[7:5], ~cpu_addr[0], in1[3:0]} :
                                  v_club ? {in1[7:4], club_joy} : in1;
    else if (dsw1_r)              cpu_din = v_mt ? mt_port2 : v_mb ? mb_port : v_crs ? in1 : dsw1;
    else if (dsw2_r)              cpu_din = v_mt ? mt_port3 : v_mb ? mb_port : (v_twin | v_club) ? twin_sub :
                                            v_alib ? (cpu_addr[5:0] == 6'd0 ? {4'd0, mys_rand} :
                                                      cpu_addr[5:0] == 6'd1 ? {7'd0, mys_clock >= 5'd24} : 8'hBF) : dsw2;
    else if (v_sch && (cpu_addr[15:13] == 3'b101 || cpu_addr[15:13] == 3'b110))
                                  cpu_din = (cpu_addr == 16'hA808) ? 8'hFF : 8'h00;
    else if (ram_nop)             cpu_din = 8'hBF;
    else                          cpu_din = ram_data;
end

// ---------------------------------------------------------------- video

wire [7:0] rgb;
wire [3:0] sch_pen;

pacman_video video
(
    .clk(clk),
    .ce6(ce6),
    .hcnt(hcnt),
    .vcnt(vcnt),
    .ab(ab),
    .db(sb_db),
    .hblank(hblank),
    .vblank(video_vblank),
    .flip(c_flip),
    .crt_flip(crt_flip ^ v_bird),
    .out_hblank(video_hblank),
    .ovl_en(v_alib & mys_ctrl[1]),
    .ovl_clock(mys_clock),
    .dl_active(reset),
    .gfx_dec({gfx_dec[3], gfx_dec[1:0]}),
    .spr_xy_we(wr2_w),

    .bankgfx(v_jr | v_pgb),
    .jr(jr_tm | v_s26),
    .pal_nib(jr_tm),
    .sabc(v_sabc),
    .sabc_bank(sabc_bank),
    .jr_charbank(v_jr ? jr_latch2[4] : control_reg[7]),
    .jr_spritebank(v_jr ? jr_latch2[5] : v_jrbl ? control_reg[5] : control_reg[7]),
    .jr_palbank(v_jr ? jr_latch2[0] : control_reg[2]),
    .jr_colbank(v_jr ? jr_latch2[1] : control_reg[6]),
    .jr_bgpri(v_jr ? jr_latch2[3] : control_reg[4] & ~v_s26 & ~v_sch),
    .jr_line(v_s26 ? s26_ty[2:0] : jr_line),
    .s26(v_s26),
    .s26_bank(s26_bank),
    .sch(v_sch),
    .sch_xbank(sch_xbank),

    .ioctl_addr(ioctl_addr),

    .gfx_a_a(gfx_a_a), .gfx_a_q(gfx_a_q), .gfx_b_a(gfx_b_a), .gfx_b_q(gfx_b_q),
    .lut_a_a(lut_a_a), .lut_a_q(lut_a_q), .lut_b_a(lut_b_a), .lut_b_q(lut_b_q),
    .clk_a_a(clk_a_a), .clk_a_q(clk_a_q), .clk_b_a(clk_b_a), .clk_b_q(clk_b_q),
    .pal_a(pal_a), .pal_q(pal_q), .jrpal_a(jrpal_a), .jrlo_q(jrlo_q), .jrhi_q(jrhi_q),
    .pr_i(pr_i[3:2]), .pr_o(pr_o[3:2]),

    .rgb(rgb),
    .pen(sch_pen)
);

// ---------------------------------------------------------------- RGB DACs

function [7:0] dac3(input [2:0] v);
    case (v)
        3'd0: dac3 = 8'd0;   3'd1: dac3 = 8'd33;  3'd2: dac3 = 8'd71;  3'd3: dac3 = 8'd104;
        3'd4: dac3 = 8'd151; 3'd5: dac3 = 8'd184; 3'd6: dac3 = 8'd222; 3'd7: dac3 = 8'd255;
    endcase
endfunction

function [7:0] dac2(input [1:0] v);
    case (v)
        2'd0: dac2 = 8'd0;   2'd1: dac2 = 8'd81;  2'd2: dac2 = 8'd174; 2'd3: dac2 = 8'd255;
    endcase
endfunction

// Super Chick: palette PROMs undumped; stand-in colours R = pen[3:2], G = pen[1:0], B = pen[2:1]
assign video_r = v_sch ? {4{sch_pen[3:2]}} : dac3(rgb[2:0]);
assign video_g = v_sch ? {4{sch_pen[1:0]}} : gfx_dec[2] ? dac2(rgb[7:6]) : dac3(rgb[5:3]);
assign video_b = v_sch ? {4{sch_pen[2:1]}} : gfx_dec[2] ? dac3(rgb[5:3]) : dac2(rgb[7:6]);

// ---------------------------------------------------------------- sound: WSG, AY (Crush Roller / Dream Shopper), SN76496 (Van-Van / S2650), Super Chick

wire signed [15:0] wsg_audio, ay_audio, sch_audio;

schick_sound sch_snd
(
    .clk(clk),
    .reset(reset | ~v_sch),
    .pause(pause),
    .vblank(video_vblank),
    .latch_wr(v_sch & ~cpu_iorq_n & cpu_m1_n & ~cpu_wr_n & cpu_addr[7:0] == 8'h00),
    .latch_din(cpu_dout),
    .rom_a(sch_rom_a),
    .rom_d(sch_rom_d),
    .pr_i(sch_pr6_i),
    .pr_o(pr_o[6]),
    .z80sed_1_i(sch_z80sed_1_i),
    .z80sed_1_o(z80sed_1_o),
    .ay_i(sch_ay_i),
    .ay_o(ay_o),
    .audio(sch_audio)
);
wire signed [10:0] sn1_snd, sn2_snd;
assign audio = (v_crs | v_dshop) ? ay_audio :
               // sn76489sv: the real chip's unipolar level, 0..1020 per chip, 0 when silent. Van-Van 2 chips 2040 x 16 and
               // the S2650 boards 1 chip 1020 x 32 both top out at 32640.
               v_van             ? ($signed({sn1_snd[10], sn1_snd}) + $signed({sn2_snd[10], sn2_snd})) * 16'sd16 :
               v_s26             ? $signed({{5{sn1_snd[10]}}, sn1_snd}) * 16'sd32 :
               v_sch             ? sch_audio :
                                   wsg_audio;

reg [15:0] ay_acc = 16'd0;
reg        ay_cen = 1'b0;
always @(posedge clk) {ay_cen, ay_acc} <= {1'b0, ay_acc} + 17'd2386;

reg  ay_armed = 1'b1;
wire sn_io    = v_van & ~cpu_iorq_n & cpu_m1_n & ~cpu_wr_n & ay_armed;
wire ay_io    = ~cpu_iorq_n & cpu_m1_n & ((v_crs & cpu_addr[7:1] == 7'd0) | (v_dshop & cpu_addr[7:1] == 7'd3));
wire ay_wr    = ay_io & ~cpu_wr_n & ay_armed;
always @(posedge clk) begin
    if (cpu_iorq_n)  ay_armed <= 1'b1;
    else if (ay_wr | sn_io) ay_armed <= 1'b0;
end

wire signed [17:0] ay_snd;
assign pm_ay_i[0].rst    = reset;
assign pm_ay_i[0].ce     = ay_cen;
assign pm_ay_i[0].sel    = 1'b1;
assign pm_ay_i[0].bc2    = 1'b1;
assign pm_ay_i[0].bdir   = ay_wr;
assign pm_ay_i[0].bc1    = ay_wr ? cpu_addr[0] : 1'b1;
assign pm_ay_i[0].din    = cpu_dout;
assign pm_ay_i[0].ioa_in = dsw2;
assign pm_ay_i[0].iob_in = 8'hFF;
assign pm_ay_i[0].ym = 1'b0;
assign ay_dout = ay_o[0].dout;
assign ay_snd  = $signed(ay_o[0].mix);

// DC blocker: the legacy output curve sits at -12288 with every channel off (mix 32768 = full scale); starts at that level
reg  signed [32:0] ay_dc = -33'sd402653184;
wire signed [17:0] ay_x  = ay_snd - ay_dc[32:15];
always @(posedge clk) if (reset) ay_dc <= -33'sd402653184; else if (ay_cen) ay_dc <= ay_dc + 33'(ay_x);
// output gain: Crush Roller 0.75, Dream Shopper 0.50
wire signed [17:0] ay_g = v_crs ? (ay_x >>> 1) + (ay_x >>> 2) : (ay_x >>> 1);
assign ay_audio = ay_g[15:0];

assign vv_sn76489_i[0].rst  = reset;
assign vv_sn76489_i[0].ce   = ay_cen;
assign vv_sn76489_i[0].wr_n = ~(sn_io & cpu_addr[7:0] == 8'h01);
assign vv_sn76489_i[0].cs_n = 1'b0;
assign vv_sn76489_i[0].din  = cpu_dout;
assign vv_sn76489_i[1].rst  = reset;
assign vv_sn76489_i[1].ce   = ay_cen;
assign vv_sn76489_i[1].wr_n = ~(sn_io & cpu_addr[7:0] == 8'h02);
assign vv_sn76489_i[1].cs_n = 1'b0;
assign vv_sn76489_i[1].din  = cpu_dout;
assign s26_sn76489_i[0].rst  = reset;
assign s26_sn76489_i[0].ce   = ce6 & hcnt[0];
assign s26_sn76489_i[0].wr_n = ~s26_sn_w;
assign s26_sn76489_i[0].cs_n = 1'b0;
assign s26_sn76489_i[0].din  = cpu_dout;
assign sn1_snd = sn76489_o[0].sound;
assign sn2_snd = sn76489_o[1].sound;

pacman_wsg wsg
(
    .clk(clk),
    .ce6(ce6 & ~pause),
    .hcnt(hcnt),
    .ab(ab[3:0]),
    .db(sb_db[3:0]),
    .wr0(wr0_w),
    .wr1(wr1_w),
    .sound_on(c_sound),

    .wave_a(wave_a),
    .wave_q(wave_q),
    .pr_i(pr_i[5:4]),
    .pr_o(pr_o[5:4]),

    .audio(wsg_audio)
);

endmodule
