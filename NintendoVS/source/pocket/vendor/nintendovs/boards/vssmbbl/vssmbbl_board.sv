//  Copyright (C) 2026 Rodimus
//  Based on MAME vsnes.cpp / ppu2c0x.cpp (Pierpaolo Prazzoli, Brad Oliver, Fabio Priuli, BSD-3-Clause)

module vssmbbl_board
(
    input  logic        clk,            // CLK_SYS = 42.954545 MHz
    input  logic        reset,
    input  logic        pause,
    input  logic        adv,            // the board may advance this clk (raster_pace)
    output logic        ce_pix,
    input  logic [63:0] in_ports,       // IN0, IN1, COINS1, DSW0 (gen_mra _VS_UNI)
    input  logic [719:0] rom_layout,
    output logic [16:0] rom0_a,
    input  logic  [7:0] rom0_d,
    output logic [16:0] rom1_a,
    input  logic  [7:0] rom1_d,
    output chip_pool_pkg::t65_i_t     t65_0_i,
    input  chip_pool_pkg::t65_o_t     t65_0_o,
    output chip_pool_pkg::z80r_i_t    z80_0_i,
    input  chip_pool_pkg::z80r_o_t    z80_0_o,
    output chip_pool_pkg::sn76489_i_t sn76489_0_i,
    input  chip_pool_pkg::sn76489_o_t sn76489_0_o,
    output chip_pool_pkg::sn76489_i_t sn76489_1_i,
    input  chip_pool_pkg::sn76489_o_t sn76489_1_o,
    output ram_pool_pkg::pram_i_t [6:0] pr_i,
    input  ram_pool_pkg::pram_o_t [6:0] pr_o,
    // tile graphics ROM through the dispatcher's ddr_row_cache 0
    output logic        chr_ann,
    output logic [24:0] chr_ann_ix,
    output logic [24:0] chr_rd_ix,
    input  logic [12:0] chr_sw_addr,
    output logic [24:0] chr_sw_ix,
    input  logic  [7:0] chr_q,
    input  logic        chr_hit,
    output logic        chr_need,
    // sprite pixel ROM (3.bin) through ddr_row_cache 1
    output logic [24:0] spr_rd_ix,
    input  logic [12:0] spr_sw_addr,
    output logic [24:0] spr_sw_ix,
    input  logic  [7:0] spr_q,
    input  logic        spr_hit,
    output logic        spr_need,
    // frame buffers: the borrowed dual_screen_layout line store (A = blitter, B = display / erase)
    output logic [15:0] fb_a_addr,
    output logic [11:0] fb_a_d,
    output logic        fb_a_we,
    input  logic [11:0] fb_a_q,
    output logic [15:0] fb_b_addr,
    output logic [11:0] fb_b_d,
    output logic        fb_b_we,
    input  logic [11:0] fb_b_q,
    output logic  [7:0] video_r,
    output logic  [7:0] video_g,
    output logic  [7:0] video_b,
    output logic        video_hs,
    output logic        video_vs,
    output logic        video_hblank,
    output logic        video_vblank,
    output logic signed [15:0] audio_l,
    output logic signed [15:0] audio_r
);

wire [23:0] prg_base = rom_layout[0*48 +: 24];
wire [23:0] chr_base = rom_layout[1*48 +: 24];
wire [23:0] z80_base = rom_layout[4*48 +: 24];
wire [23:0] unk_base = rom_layout[12*48 +: 24];

localparam logic [8:0] X0 = 9'd15;          // XCOUNT of picture pixel 0 (fetch + serializer + fine delay)

wire        chr_wait, spr_wait, clr_busy;
wire        ce_m = adv && !chr_wait && !spr_wait && !clr_busy;
logic       tg = 1'b0;
always_ff @(posedge clk) if (ce_m) tg <= ~tg;
wire        tick = ce_m && tg;                                // 16 MHz tick, >= 2 clks apart (the RAM reads rely on it)

logic [1:0] tk3 = 2'd0;
logic [8:0] xc = 9'd0;
logic [8:0] yc = 9'd0;
wire        pce = tick && tk3 == 2'd2;
wire  [4:0] st  = {xc[2:0], 2'b00} - {2'b00, xc[2:0]} + {3'b000, tk3};
wire        line_end = xc == 9'd335;
always_ff @(posedge clk) begin
    if (reset) begin tk3 <= 2'd0; xc <= 9'd0; yc <= 9'd0; end
    else if (tick) begin
        tk3 <= (tk3 == 2'd2) ? 2'd0 : tk3 + 2'd1;
        if (tk3 == 2'd2) begin
            xc <= line_end ? 9'd0 : xc + 9'd1;
            if (line_end) yc <= (yc == 9'd279) ? 9'd0 : yc + 9'd1;
        end
    end
end
wire vbl = yc >= 9'd240;

logic [2:0] cc = 3'd0;
always_ff @(posedge clk)
    if (reset) cc <= 3'd0;
    else if (tick && !(pause && cc == 3'd0)) cc <= cc + 3'd1;
wire run    = !(pause && cc == 3'd0);
wire ce_cpu = tick && run && cc == 3'd7;
wire ce_z80 = tick && run && cc == 3'd3;
wire ce_sn1 = tick && run && cc == 3'd5;
wire ce_sn2 = tick && run && cc[1:0] == 2'd1;

wire [15:0] a  = t65_0_o.a;
wire        rw = t65_0_o.rw;
wire  [7:0] wd = t65_0_o.dout;
wire        wr_cyc = ce_cpu && !rw;
wire        rd_cyc = ce_cpu &&  rw;
wire        ppu_cs = a[15:13] == 3'b001;

logic       ctl_nt = 1'b0, ctl_inc32 = 1'b0, ctl_nmi = 1'b0;
logic       w = 1'b0;
logic [7:0] xscroll = 8'd0;
logic [7:0] pr_hi = 8'd0;
logic [13:0] sc = 14'd0;
logic [7:0] oam_ptr = 8'd0;
logic [7:0] rdbuf = 8'd0;
logic [7:0] pal [0:31];
logic [3:0] xp_cnt = 4'd11;
logic       vbl_lat = 1'b0;

wire        sc_nt  = sc[13] && sc[13:8] != 6'h3F;
wire        sc_pal = sc[13:8] == 6'h3F;
wire [11:0] nt_cpu = {sc[12], sc[10], sc[9:0]};
wire  [7:0] vram_q = sc[13] ? pr_o[2].b_q : pr_o[3].b_q;      // what a $2007 read refills from (the RAM under $3Fxx)
wire        xpage = xp_cnt == 4'd15;
wire  [7:0] r2002  = {1'b1, xpage, 6'h3F};
wire  [7:0] r2007  = sc_pal ? pal[sc[4:0]] : rdbuf;

integer pi;
initial for (pi = 0; pi < 32; pi = pi + 1) pal[pi] = 8'd0;

always_ff @(posedge clk) begin
    if (reset) begin
        ctl_nt <= 1'b0; ctl_inc32 <= 1'b0; ctl_nmi <= 1'b0; w <= 1'b0; xscroll <= 8'd0; sc <= 14'd0; oam_ptr <= 8'd0;
        rdbuf <= 8'd0;
    end else begin
        if (wr_cyc && ppu_cs) case (a[2:0])
            3'd0: begin ctl_nt <= wd[0]; ctl_inc32 <= wd[2]; ctl_nmi <= wd[7]; end
            3'd4: oam_ptr <= oam_ptr + 8'd1;
            3'd5: begin if (!w) xscroll <= wd; w <= ~w; end                  // no vertical scroll
            3'd6: begin if (!w) pr_hi <= wd; else sc <= {pr_hi[5:0], wd}; w <= ~w; end
            3'd7: begin
                if (sc_pal) pal[sc[4:0]] <= wd;
                sc <= sc + (ctl_inc32 ? 14'd32 : 14'd1);
            end
            default: ;
        endcase
        if (rd_cyc && ppu_cs && a[2:0] == 3'd7) begin
            rdbuf <= vram_q;                                          // the byte at SC before the increment
            sc    <= sc + (ctl_inc32 ? 14'd32 : 14'd1);
        end
        // XPAGE (UF15 LS161): preload 11 in vblank, +1 at the end of hsync on YCOUNT[2:0] = 6, stops at 15 (status-bar split)
        if (pce && xc == 9'd279 && yc[2:0] == 3'd6) begin
            if (vbl)                  xp_cnt <= 4'd11;
            else if (xp_cnt != 4'd15) xp_cnt <= xp_cnt + 4'd1;
        end
        if (pce && line_end) vbl_lat <= vbl;
    end
end

logic       in_strobe;
logic [7:0] lat0, lat1;
wire  [7:0] dsw   = in_ports[31:24];
wire  [7:0] r4016 = {3'b000, dsw[1:0], 3'b000} | in_ports[23:16] | {7'd0, in_strobe ? in_ports[0] : lat0[0]};
wire  [7:0] r4017 = (dsw & 8'hFC) | {7'd0, in_strobe ? in_ports[8] : lat1[0]};

logic [3:0] snd_off;
logic [7:0] snd_d;
logic       z_nmi, halt;
logic       z_irq;
logic [8:0] lat_line;

// Z80 bus cycle decode (A15 ignored)
wire [15:0] za     = z80_0_o.a;
wire        z_mem  = !z80_0_o.mreq_n && z80_0_o.rfsh_n;
wire        z_rd   = z_mem && !z80_0_o.rd_n;
wire        z_wr   = z_mem && !z80_0_o.wr_n;
wire        z_ram  = za[14:13] == 2'b01;
wire        z_dat  = za[14:13] == 2'b10;
wire        z_adr  = za[14:13] == 2'b11;
logic       z_rd_q = 1'b0;
wire        z_rd_go = z_rd && !z_rd_q;

// /INT (UA6 latch): scanline bit 6 unless the last data-latch read saw it set; that read clears it
wire [8:0] line_nx = yc + 9'd1;
wire       hb_tick = pce && xc == 9'd256;

always_ff @(posedge clk) begin
    z_rd_q <= z_rd;
    if (reset) begin
        snd_off <= 4'd0; snd_d <= 8'd0; z_nmi <= 1'b0; halt <= 1'b0; z_irq <= 1'b0; lat_line <= 9'd0;
        in_strobe <= 1'b0; lat0 <= 8'd0; lat1 <= 8'd0;
    end else begin
        if (wr_cyc && a[15:4] == 12'h400) begin snd_off <= a[3:0]; snd_d <= wd; z_nmi <= 1'b1; halt <= 1'b1; end
        if (wr_cyc && a == 16'h4016) begin
            if (in_strobe && !wd[0]) begin lat0 <= in_ports[7:0]; lat1 <= in_ports[15:8]; end
            in_strobe <= wd[0];
        end
        if (rd_cyc && a == 16'h4016) lat0 <= in_strobe ? {1'b0, in_ports[7:1]}  : {1'b0, lat0[7:1]};
        if (rd_cyc && a == 16'h4017) lat1 <= in_strobe ? {1'b0, in_ports[15:9]} : {1'b0, lat1[7:1]};
        if (hb_tick && !lat_line[6]) z_irq <= line_nx[6];
        // ---- Z80 reads with side effects (a 6502 write in the same clk wins: it is the newer command)
        if (z_rd_go && z_dat) begin lat_line <= yc; z_irq <= 1'b0; end
        if (z_rd_go && z_adr && !za[0] && !(wr_cyc && a[15:4] == 12'h400)) begin z_nmi <= 1'b0; halt <= 1'b0; end
    end
end

wire wram  = a[15:12] == 4'h0;
wire sram  = a[15:12] == 4'h6;
assign rom0_a = 17'(prg_base) + 17'(a[14:0]);

assign pr_i[0].a_addr = 16'(a[10:0]); assign pr_i[0].a_d = wd; assign pr_i[0].a_we = wr_cyc && wram;
assign pr_i[0].b_addr = '0;           assign pr_i[0].b_d = '0; assign pr_i[0].b_we = 1'b0;
assign pr_i[1].a_addr = 16'(a[10:0]); assign pr_i[1].a_d = wd; assign pr_i[1].a_we = wr_cyc && sram;
assign pr_i[1].b_addr = '0;           assign pr_i[1].b_d = '0; assign pr_i[1].b_we = 1'b0;

logic [7:0] bus_q = 8'hFF;
logic [7:0] rd;
always_comb begin
    rd = bus_q;
    if (a[15])                                   rd = rom0_d;
    else if (wram)                               rd = pr_o[0].a_q;
    else if (ppu_cs && a[2:0] == 3'd2)           rd = r2002;
    else if (ppu_cs && a[2:0] == 3'd4)           rd = pr_o[5].b_q;
    else if (ppu_cs && a[2:0] == 3'd7)           rd = r2007;
    else if (a == 16'h4016)                      rd = r4016;
    else if (a == 16'h4017)                      rd = r4017;
    else if (sram)                               rd = pr_o[1].a_q;
end
always_ff @(posedge clk) if (ce_cpu) bus_q <= rw ? rd : wd;

// NMI (UE15A + UF13): vblank AND vblank latched at this line's start AND $2000 bit 7 (lines 241-279)
assign t65_0_i.res_n  = !reset;
assign t65_0_i.enable = ce_cpu;
assign t65_0_i.rdy    = !halt;                               // NMOS RDY: the core stops at its next read cycle
assign t65_0_i.irq_n  = 1'b1;
assign t65_0_i.nmi_n  = !(vbl && vbl_lat && ctl_nmi);
assign t65_0_i.di     = rd;

assign rom1_a = 17'(z80_base) + 17'(za[12:0]);

assign pr_i[4].a_addr = 16'(za[10:0]); assign pr_i[4].a_d = z80_0_o.dout; assign pr_i[4].a_we = z_wr && z_ram;
assign pr_i[4].b_addr = '0;            assign pr_i[4].b_d = '0;            assign pr_i[4].b_we = 1'b0;

logic [7:0] zd;
always_comb begin
    if (!z80_0_o.iorq_n && !z80_0_o.m1_n) zd = 8'hFF;         // interrupt acknowledge: RST 38
    else case (za[14:13])
        2'b00:   zd = rom1_d;
        2'b01:   zd = pr_o[4].a_q;
        2'b10:   zd = snd_d;
        default: zd = {4'hF, snd_off};
    endcase
end

assign z80_0_i.reset_n = !reset;
assign z80_0_i.ce      = ce_z80;
assign z80_0_i.wait_n  = 1'b1;
assign z80_0_i.int_n   = !z_irq;
assign z80_0_i.nmi_n   = !z_nmi;
assign z80_0_i.di      = zd;

// SN76489 writes: $6000-$7FFF, A2 low = strobe, A0 = #1, A1 = #2 (the chip takes the write on /CS + /WE low)
wire sn_wr = z_wr && z_adr && !za[2];
assign sn76489_0_i.rst  = reset;
assign sn76489_0_i.ce   = ce_sn1;
assign sn76489_0_i.wr_n = !(sn_wr && za[0]);
assign sn76489_0_i.cs_n = !(sn_wr && za[0]);
assign sn76489_0_i.din  = z80_0_o.dout;
assign sn76489_1_i.rst  = reset;
assign sn76489_1_i.ce   = ce_sn2;
assign sn76489_1_i.wr_n = !(sn_wr && za[1]);
assign sn76489_1_i.cs_n = !(sn_wr && za[1]);
assign sn76489_1_i.din  = z80_0_o.dout;

assign pr_i[2].b_addr = 16'(nt_cpu);
assign pr_i[2].b_d    = wd;
assign pr_i[2].b_we   = wr_cyc && ppu_cs && a[2:0] == 3'd7 && sc_nt;
assign pr_i[3].a_addr = '0; assign pr_i[3].a_d = '0; assign pr_i[3].a_we = 1'b0;
assign pr_i[3].b_addr = 16'(sc[12:0]); assign pr_i[3].b_d = '0; assign pr_i[3].b_we = 1'b0;
assign pr_i[5].b_addr = 16'(oam_ptr);
assign pr_i[5].b_d    = wd;
assign pr_i[5].b_we   = wr_cyc && ppu_cs && a[2:0] == 3'd4;

// slot ticks (st): 0 NT read, 1 tile + attribute read, 2 attribute, 3 / 5 plane 0, 6 / 8 plane 1
wire  [5:0] col = xc[8:3] + {ctl_nt & xpage, xscroll[7:3]};
logic [11:0] nt_ra = 12'd0;
logic  [7:0] f_tile = 8'd0, f_lo = 8'd0, f_hi = 8'd0;
logic  [1:0] f_att = 2'd0;
logic  [4:0] f_col = 5'd0;
logic        f_nt = 1'b0;
logic [24:0] chr_ix = 25'd0, chr_ix_q = 25'd0;
assign pr_i[2].a_addr = 16'(nt_ra); assign pr_i[2].a_d = '0; assign pr_i[2].a_we = 1'b0;
assign chr_rd_ix = chr_ix;
always_ff @(posedge clk) chr_ix_q <= chr_ix;
wire  chr_cap = st == 5'd5 || st == 5'd8;
assign chr_wait = chr_cap && !(chr_hit && chr_ix == chr_ix_q);
assign chr_need = chr_wait;

logic [7:0] sr_lo = 8'd0, sr_hi = 8'd0;
logic [1:0] sr_att = 2'd0;
logic [3:0] dl [0:7];
wire  [3:0] ser_px = {sr_att, sr_hi[7], sr_lo[7]};
wire  [2:0] fine_d = 3'd7 - xscroll[2:0];
wire  [3:0] bg_px  = (fine_d == 3'd0) ? ser_px : dl[fine_d - 3'd1];
integer di;
initial for (di = 0; di < 8; di = di + 1) dl[di] = 4'd0;

always_ff @(posedge clk) begin
    chr_ann <= 1'b0;
    if (tick) begin
        case (st)
            5'd0: begin
                nt_ra <= {1'b0, col[5], yc[7:3], col[4:0]};
                f_col <= col[4:0]; f_nt <= col[5];
            end
            5'd1: begin
                f_tile <= pr_o[2].a_q;
                nt_ra  <= {1'b0, f_nt, 4'b1111, yc[7:5], f_col[4:2]};
            end
            5'd2: begin
                case ({yc[4], f_col[1]})
                    2'd0: f_att <= pr_o[2].a_q[1:0];
                    2'd1: f_att <= pr_o[2].a_q[3:2];
                    2'd2: f_att <= pr_o[2].a_q[5:4];
                    default: f_att <= pr_o[2].a_q[7:6];
                endcase
                chr_ann <= 1'b1; chr_ann_ix <= 25'(chr_base) + {12'd0, 1'b1, f_tile, 1'b0, 3'd0};
            end
            5'd3: chr_ix <= 25'(chr_base) + {12'd0, 1'b1, f_tile, 1'b0, yc[2:0]};
            5'd4: begin chr_ann <= 1'b1; chr_ann_ix <= 25'(chr_base) + {12'd0, 1'b1, f_tile, 1'b1, 3'd0}; end
            5'd5: f_lo <= chr_q;
            5'd6: chr_ix <= 25'(chr_base) + {12'd0, 1'b1, f_tile, 1'b1, yc[2:0]};
            5'd8: f_hi <= chr_q;
            default: ;
        endcase
    end
    if (pce) begin
        for (di = 7; di > 0; di = di - 1) dl[di] <= dl[di - 1];
        dl[0] <= ser_px;
        if (xc[2:0] == 3'd7) begin sr_lo <= f_lo; sr_hi <= f_hi; sr_att <= f_att; end
        else begin sr_lo <= {sr_lo[6:0], 1'b0}; sr_hi <= {sr_hi[6:0], 1'b0}; end
    end
end
assign chr_sw_ix = 25'(chr_base) + {12'd0, chr_sw_addr};

// buffer word = {pixel x|1, pixel x&~1}, pixel = {0, behind, palette[1:0], colour[1:0]} (colour 0 = empty)
logic        fbuf = 1'b0;
logic [16:0] clr_cnt = 17'd0;
assign clr_busy = !clr_cnt[16];
always_ff @(posedge clk)
    if (reset) clr_cnt <= 17'd0;
    else if (!clr_cnt[16]) clr_cnt <= clr_cnt + 17'd1;
always_ff @(posedge clk) if (pce && line_end && yc == 9'd279) fbuf <= ~fbuf;

typedef enum logic [3:0] {S_IDLE, S_OAM, S_ROMW, S_ROM, S_RD, S_RD2, S_WR, S_NEXT} sst_t;
sst_t       ss = S_IDLE;
logic [2:0] oam_k = 3'd0;
logic [7:0] s_y = 8'd0, s_tile = 8'd0, s_att = 8'd0, s_x = 8'd0;
logic [5:0] s_rc = 6'd0;
logic [7:0] s_pix = 8'd0;
logic [7:0] s_oam_a = 8'd0;
logic [8:0] s_row, s_colx;
wire  [2:0] s_r = s_rc[5:3] ^ {3{s_att[7]}};
wire  [2:0] s_c = s_rc[2:0] ^ {3{s_att[6]}};
always_comb begin
    s_row  = {1'b0, s_y} + 9'd1 + {6'd0, s_rc[5:3]};
    s_colx = {1'b0, s_x} + {6'd0, s_rc[2:0]};
end
wire        s_show = s_row < 9'd240 && s_colx >= 9'd8 && s_colx < 9'd250;
wire  [1:0] s_cl   = {s_pix[1], s_pix[0]};
wire  [5:0] s_val  = {1'b0, s_att[5], s_att[1:0], s_cl};
wire        at_pass = xc == 9'd0 && tk3 == 2'd0 && !yc[8] && !yc[0];      // lines 4s and 4s + 2
wire        pass_start = tick && at_pass;
assign spr_wait  = at_pass && ss != S_IDLE;
assign spr_need  = ss == S_ROM && !spr_hit;
assign spr_rd_ix = 25'(unk_base) + {11'd0, s_tile, s_r, s_c};
logic       fpar = 1'b0;
always_ff @(posedge clk) if (pce && line_end && yc == 9'd279) fpar <= ~fpar;
assign spr_sw_ix = 25'(unk_base) + {11'd0, fpar, spr_sw_addr};
assign pr_i[5].a_addr = 16'(s_oam_a); assign pr_i[5].a_d = '0; assign pr_i[5].a_we = 1'b0;

// pool RAM / line store q: valid the second clk after the address register changes; the row cache answers one clk later (S_ROMW)
always_ff @(posedge clk) begin
    fb_a_we <= 1'b0;
    if (reset) ss <= S_IDLE;
    else if (clr_busy) begin
        fb_a_addr <= clr_cnt[15:0]; fb_a_d <= 12'd0; fb_a_we <= 1'b1;
    end else case (ss)
        S_IDLE: if (pass_start) begin s_oam_a <= {yc[7:2], 2'd0}; oam_k <= 3'd0; ss <= S_OAM; end
        S_OAM: begin
            s_oam_a <= s_oam_a + 8'd1;
            oam_k   <= oam_k + 3'd1;
            case (oam_k)
                3'd1: s_y    <= pr_o[5].a_q;
                3'd2: s_tile <= pr_o[5].a_q;
                3'd3: s_att  <= pr_o[5].a_q;
                3'd4: s_x    <= pr_o[5].a_q;
                default: ;
            endcase
            if (oam_k == 3'd4) begin s_rc <= 6'd0; ss <= S_ROMW; end
        end
        S_ROMW: ss <= S_ROM;
        S_ROM: if (spr_hit) begin s_pix <= spr_q; ss <= S_RD; end
        S_RD: begin
            if (s_pix[1:0] != 2'd0 && s_show) begin
                fb_a_addr <= {fbuf, s_row[7:0], s_colx[7:1]};
                ss <= S_RD2;
            end else ss <= S_NEXT;
        end
        S_RD2: ss <= S_WR;
        S_WR: begin                                           // empty pixels only (sequencer EPLD undumped: the game's picture)
            if (s_colx[0] ? fb_a_q[7:6] == 2'd0 : fb_a_q[1:0] == 2'd0) begin
                fb_a_d  <= s_colx[0] ? {s_val, fb_a_q[5:0]} : {fb_a_q[11:6], s_val};
                fb_a_we <= 1'b1;
            end
            ss <= S_NEXT;
        end
        S_NEXT: begin
            s_rc <= s_rc + 6'd1;
            ss   <= (s_rc == 6'd63) ? S_IDLE : S_ROMW;
        end
        default: ss <= S_IDLE;
    endcase
end

wire  [8:0] px   = xc - X0;
wire        pic  = !vbl && xc >= X0 && xc < X0 + 9'd256;
wire  [8:0] px_n = px + 9'd2;
wire        pic_n = !vbl && xc + 9'd2 >= X0 && xc + 9'd2 < X0 + 9'd256;
logic [11:0] spair = 12'd0;
logic  [1:0] fbr = 2'd0;
always_ff @(posedge clk) begin
    fb_b_we <= 1'b0;
    fbr <= {fbr[0], 1'b0};
    if (pce && pic_n && !px_n[0]) begin
        fb_b_addr <= {~fbuf, yc[7:0], px_n[7:1]};
        fbr[0] <= 1'b1;
    end
    if (fbr[1]) begin
        spair   <= fb_b_q;
        fb_b_d  <= 12'd0;
        fb_b_we <= 1'b1;
    end
end
wire [5:0] spx = px[0] ? spair[11:6] : spair[5:0];

// pixel mux (UA15 / UE11 / UP15): sprite unless transparent or behind an opaque tile pixel; both transparent = palette 0x10
wire       t_op  = bg_px[1:0] != 2'd0;
wire       s_op  = spx[1:0] != 2'd0;
wire       s_sel = s_op && !(t_op && spx[4]);
wire [4:0] p_a   = (!t_op && !s_op) ? 5'h10 : s_sel ? {1'b1, spx[3:0]} : {1'b0, bg_px};
assign pr_i[6].a_addr = 16'(pal[p_a][6:0]);                // PROM A7 = VCC: entries 0x80-0xFF
assign pr_i[6].a_d = '0; assign pr_i[6].a_we = 1'b0;
assign pr_i[6].b_addr = '0; assign pr_i[6].b_d = '0; assign pr_i[6].b_we = 1'b0;

logic [2:0] pv = 3'd0;
logic       o_pic, o_hs, o_vs, o_hb, o_vb;
always_ff @(posedge clk) begin
    pv <= {pv[1:0], pce};
    if (pv[0]) begin                                          // XCOUNT now = the pixel the colour address is for
        o_pic <= pic;
        o_hs  <= xc >= 9'd272 && xc < 9'd280;
        o_vs  <= yc >= 9'd248 && yc < 9'd256;
        o_hb  <= !(xc >= X0 && xc < X0 + 9'd256);
        o_vb  <= vbl;
    end
end
wire [7:0] cb = pr_o[6].a_q;
wire [2:0] c_r = {cb[0], cb[1], cb[2]};
wire [2:0] c_g = {cb[3], cb[4], cb[5]};
wire [1:0] c_b = {cb[6], cb[7]};
always_ff @(posedge clk) if (pv[1]) begin
    video_r <= o_pic ? {c_r, c_r, c_r[2:1]} : 8'd0;
    video_g <= o_pic ? {c_g, c_g, c_g[2:1]} : 8'd0;
    video_b <= o_pic ? {c_b, c_b, c_b, c_b} : 8'd0;
    video_hs <= o_hs; video_vs <= o_vs; video_hblank <= o_hb; video_vblank <= o_vb;
end
assign ce_pix = pv[2];

logic [11:0] mix_sum = 12'd0;
always_ff @(posedge clk) mix_sum <= 12'(sn76489_0_o.sound) + 12'(sn76489_1_o.sound);
logic signed [15:0] mix_hp;
dc_block #(.DW(16), .K(15), .UNS(1'b1)) u_dc (.clk(clk), .cen(ce_sn1), .rst(reset), .din({mix_sum, 4'd0}), .dout(mix_hp));
assign audio_l = mix_hp;
assign audio_r = mix_hp;

`ifdef VERILATOR
integer bl_fr = 0, bl_w = 0, bl_pass = 0, bl_cw = 0, bl_sw = 0;
always_ff @(posedge clk) begin
    if (wr_cyc && ppu_cs) bl_w <= bl_w + 1;
    if (pass_start) bl_pass <= bl_pass + 1;
    if (chr_wait) bl_cw <= bl_cw + 1;
    if (spr_wait) bl_sw <= bl_sw + 1;
    if (pce && line_end && yc == 9'd279) begin
        bl_fr <= bl_fr + 1;
        if (bl_fr % 60 == 59) $display("vssmbbl frame %0d: PPU writes %0d, sprite passes %0d, chr wait %0d, blitter wait %0d, 6502 a %h, z80 a %h",
                                       bl_fr + 1, bl_w, bl_pass, bl_cw, bl_sw, a, za);
    end
end
`endif

endmodule
