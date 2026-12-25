//  Copyright (C) 2026 Rodimus
//  Based on MAME sega/segas16b.cpp (Aaron Giles, BSD-3-Clause)

module s16b_board
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    input  logic [55:0] game_cfg,
    output logic        ce_pix,

    input  logic [63:0] in_ports,
    input  logic [63:0] analog,             // {ACCEL, STEER, Z2, Z1, P2 Y, P2 X, P1 Y, P1 X} (top level, controllers.sv)
    input  logic [28:0] mahjong,            // mahjong panel keys, 1 = held (top level, controllers.sv ctl_mahjong)

    output chip_pool_pkg::m68k_i_t          m68k_0_i,
    input  chip_pool_pkg::m68k_o_t          m68k_0_o,
    output logic                            m68k_0_cen_p,
    output logic                            m68k_0_cen_n,
    output logic [22:0]                     m68k_0_dec_a,
    output logic                            m68k_0_dec_op,
    output logic [15:0]                     m68k_0_dec_din,
    output logic  [1:0]                     m68k_0_dec_mode,
    input  logic [15:0]                     m68k_0_dec_dout,
    input  logic                            m68k_0_dec_ready,

    output chip_pool_pkg::sega_315_5195_i_t sega_315_5195_0_i,
    input  chip_pool_pkg::sega_315_5195_o_t sega_315_5195_0_o,
    input  logic  [3:0]                     m5195_tgt,
    input  logic [19:1]                     m5195_tgt_a,
    output chip_pool_pkg::sega_315_5248_i_t sega_315_5248_0_i,
    input  chip_pool_pkg::sega_315_5248_o_t sega_315_5248_0_o,
    output chip_pool_pkg::sega_315_5250_i_t sega_315_5250_0_i,
    input  chip_pool_pkg::sega_315_5250_o_t sega_315_5250_0_o,
    output chip_pool_pkg::sega_315_5250_i_t sega_315_5250_1_i,
    input  chip_pool_pkg::sega_315_5250_o_t sega_315_5250_1_o,

    output chip_pool_pkg::z80r_i_t          z80_0_i,
    input  chip_pool_pkg::z80r_o_t          z80_0_o,
    output chip_pool_pkg::ym2151_i_t          ym2151_0_i,
    input  chip_pool_pkg::ym2151_o_t          ym2151_0_o,
    output chip_pool_pkg::upd7759_i_t       upd7759_0_i,
    input  chip_pool_pkg::upd7759_o_t       upd7759_0_o,
    output chip_pool_pkg::mc8123_i_t        mc8123_0_i,
    input  chip_pool_pkg::mc8123_o_t        mc8123_0_o,
    output chip_pool_pkg::okim6295_i_t      okim6295_0_i,
    input  chip_pool_pkg::okim6295_o_t      okim6295_0_o,
    output chip_pool_pkg::ym2413_i_t        ym2413_0_i,
    input  chip_pool_pkg::ym2413_o_t        ym2413_0_o,
    output chip_pool_pkg::mcs51_i_t         mcs51_0_i,
    input  chip_pool_pkg::mcs51_o_t         mcs51_0_o,

    output logic [14:0] rom0_a,
    input  logic  [7:0] rom0_d,

    output logic        rc_req,
    output logic  [2:0] rc_bank,
    output logic [19:0] rc_a,
    input  logic  [7:0] rc_d,
    input  logic        rc_ack,
    output logic        til_req,
    output logic [19:0] til_a,
    input  logic        til_take,
    input  logic        til_rdy,
    output logic        spr_req,
    output logic [20:0] spr_a,
    input  logic        spr_take,
    input  logic        spr_rdy,
    input  logic [63:0] drom_q,
    output logic        smp_en,
    output logic [19:0] smp_a,
    input  logic  [7:0] smp_q,
    input  logic        smp_rdy,

    output logic        dram_req,
    output logic [17:3] dram_a,
    input  logic        dram_take,
    input  logic        dram_rdy,
    output logic        dram_we,
    output logic [17:3] dram_wa,
    output logic [63:0] dram_wd,
    output logic  [7:0] dram_wbe,
    input  logic        dram_wbusy,
    input  logic        dram_fresh,
    output logic        dram_fresh_clr,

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

    output ram_pool_pkg::pram_i_t [28:0] pr_i,
    input  ram_pool_pkg::pram_o_t [28:0] pr_o
);

wire [1:0] dec_mode = game_cfg[1:0];
wire       mcu_en   = game_cfg[24];
wire [1:0] msim     = game_cfg[29:28];
wire       wram_ddr = game_cfg[3];
wire [7:0] io_var   = game_cfg[39:32];
wire       ym_snd   = game_cfg[12];
wire [1:0] t2_mode  = game_cfg[31:30];
wire       no_spr   = game_cfg[45:40] == 6'd0;

localparam [7:0] IO_DUNKSHOT = 8'd2, IO_HWCHAMP = 8'd3, IO_PASSSHTJ = 8'd4, IO_SDI = 8'd5,
                 IO_SJRYUKO = 8'd6, IO_AFIGHTER = 8'd7, IO_WFISHING = 8'd8;

localparam [3:0] T_NONE = 4'd0, T_IO = 4'd1, T_PAL = 4'd2, T_TILE = 4'd3, T_TEXT = 4'd4, T_SPR = 4'd5, T_WRAM = 4'd6,
                 T_ROM = 4'd7, T_BANK = 4'd8, T_CMP2 = 4'd9, T_MATH = 4'd10, T_YM = 4'd11;
localparam [3:0] T_DRAM = 4'd12;

function automatic [3:0] tgt_of(input [3:0] t, input ddr);
    tgt_of = (t == T_WRAM && ddr) ? T_DRAM : t;
endfunction

wire [2:0] bmap = game_cfg[27:25];
wire       boot = bmap != 3'd0;
localparam [2:0] BM_SPLIT = 3'd1, BM_DFJAIL = 3'd2, BM_LOCKON = 3'd3, BM_FPOINT = 3'd4;
wire       dram_on    = wram_ddr || bmap == BM_SPLIT || bmap == BM_DFJAIL || bmap == BM_LOCKON;
wire       dram_cache = wram_ddr || bmap == BM_LOCKON;
wire       dram_64k   = bmap == BM_LOCKON;
localparam [3:0] T_SLAT = 4'd13;
localparam [3:0] T_BSCR = 4'd14;

function automatic [22:0] boot_dec(input [2:0] m, input [23:1] a, input rd, input op);
    logic split, ph;
    split = m == BM_SPLIT || m == BM_DFJAIL;
    ph    = m == BM_DFJAIL || m == BM_LOCKON;
    boot_dec = {T_NONE, 19'd0};
    if (m == BM_SPLIT && a[23:18] == 6'd0)                              boot_dec = {T_ROM,  1'b0, op, a[17:1]};
    else if (m == BM_DFJAIL && a[23:19] == 5'd0)                        boot_dec = {T_ROM,  1'b0, a[18:1]};
    else if ((m == BM_LOCKON || m == BM_FPOINT) && a[23:20] == 4'd0 && a[19:18] != 2'b11)
                                                                        boot_dec = {T_ROM,  a[19:1]};
    else if (split && a[23:18] == 6'b001000)                            boot_dec = {T_DRAM, 2'd0, a[17:1]};
    else if (m != BM_FPOINT && a[23:16] == 8'h3F && !rd)                boot_dec = {T_BANK, 4'd0, a[15:1]};
    else if (a[23:16] == 8'h40)                                         boot_dec = {T_TILE, 4'd0, a[15:1]};
    else if (a[23:12] == 12'h410)                                       boot_dec = {T_TEXT, 8'd0, a[11:1]};
    else if (m == BM_FPOINT && a[23:12] == 12'h440)                     boot_dec = {T_SPR,  8'd0, a[11:1]};
    else if (a[23:11] == 13'h0880)                                      boot_dec = {T_SPR,  9'd0, a[10:1]};
    else if (m == BM_LOCKON && a[23:13] == 11'h420)                     boot_dec = {T_PAL,  7'd0, a[12:1]};
    else if (a[23:12] == 12'h840)                                       boot_dec = {T_PAL,  8'd0, a[11:1]};
    else if ((split || ph) && a[23:14] == 10'h310)                      boot_dec = {T_IO,   6'd0, a[13:1]};
    else if (m == BM_FPOINT && a[23:13] == 11'h300 && !(a[12:1] == 12'h003 && !rd))
                                                                        boot_dec = {T_IO,   6'd0, a[13:1]};
    else if (m == BM_FPOINT && a[23:6] == 18'h31180 && a[5:1] < 5'd20)  boot_dec = {T_BSCR, 14'd0, a[5:1]};
    else if (split && a[23:1] == 23'h091A03 && !rd)                     boot_dec = {T_SLAT, 19'd0};
    else if (m == BM_LOCKON && a[23:1] == 23'h3BBB83 && !rd)            boot_dec = {T_SLAT, 19'd0};
    else if (m == BM_FPOINT && a[23:1] == 23'h300003 && !rd)            boot_dec = {T_SLAT, 19'd0};
    else if (m == BM_LOCKON && a[23:16] == 8'hFF)                       boot_dec = {T_DRAM, 4'd0, a[15:1]};
    else if (a[23:14] == 10'h3FF)                                       boot_dec = {T_WRAM, 6'd0, a[13:1]};
endfunction

localparam [16:0] F_MOD = 17'd62937, PH_INC = 17'd25000, PH_INC8 = 17'd20000, MCU_INC = 17'd10000;
logic [16:0] ph_acc = 17'd0, mcu_acc = 17'd0;
logic        ph_sel = 1'b0, cen_p = 1'b0, cen_n = 1'b0, mcu_ce = 1'b0;
wire         run = ~pause;
wire  [16:0] ph_inc = (bmap == BM_DFJAIL || bmap == BM_LOCKON) ? PH_INC8 : PH_INC;

always_ff @(posedge clk) begin
    cen_p  <= 1'b0;
    cen_n  <= 1'b0;
    mcu_ce <= 1'b0;
    if (run) begin
        if (ph_acc + ph_inc >= F_MOD) begin
            ph_acc <= ph_acc + ph_inc - F_MOD;
            ph_sel <= ~ph_sel;
            cen_p  <= ~ph_sel;
            cen_n  <= ph_sel;
        end
        else ph_acc <= ph_acc + ph_inc;
        if (mcu_acc + MCU_INC >= F_MOD) begin
            mcu_acc <= mcu_acc + MCU_INC - F_MOD;
            mcu_ce  <= 1'b1;
        end
        else mcu_acc <= mcu_acc + MCU_INC;
    end
end

assign m68k_0_cen_p = cen_p;
assign m68k_0_cen_n = cen_n;

wire brd_rst = reset;

localparam int WC_W = 15;
localparam int WT_B = 19 - WC_W;
logic [WC_W-3:0] wc_clr_a = '0;
logic            wc_clr = 1'b1;
always_ff @(posedge clk) begin
    if (brd_rst) begin
        wc_clr   <= 1'b1;
        wc_clr_a <= '0;
    end
    else if (wc_clr) begin
        wc_clr_a <= wc_clr_a + 1'b1;
        if (&wc_clr_a) wc_clr <= 1'b0;
    end
end

logic vid_vblank;
logic vbr_q = 1'b1, st_wait = 1'b1;
logic pl_done;
logic dclr_done;
wire  vb_rise = vid_vblank && !vbr_q;
always_ff @(posedge clk) begin
    vbr_q <= vid_vblank;
    if (brd_rst) st_wait <= 1'b1;
    else if (!wc_clr && pl_done && dclr_done && vb_rise) st_wait <= 1'b0;
end
wire sys_rst = brd_rst | wc_clr | st_wait;

chip_pool_pkg::sega_315_5195_o_t mo;
assign mo = sega_315_5195_0_o;
wire cpu_rst = sys_rst | (mo.cpu_rst && !boot);

wire                          korean = game_cfg[6:4] == 3'd5 || bmap == BM_DFJAIL || bmap == BM_LOCKON || bmap == BM_FPOINT;
logic                         vid_overrun;
logic                         vflip, disp_en;
logic                   [2:0] tbank0, tbank1;
ram_pool_pkg::pram_i_t [27:0] vid_pr_i;

(* ramstyle = "logic" *) logic [15:0] bsr [0:19];
logic [95:0] bl_regs;

wire [63:0] vid_drom_q = (no_spr && spr_rdy) ? 64'd0 : (bmap == BM_FPOINT && til_rdy) ? ~drom_q : drom_q;

s16b_video video
(
    .clk(clk), .rst(brd_rst),
    .vctl_flip(vflip), .vctl_disp_en(disp_en | korean), .tile_bank0(tbank0), .tile_bank1(tbank1),
    .tilemap_alt(game_cfg[55]), .til_code_mask({game_cfg[54:48], 8'hFF}), .spr_numbanks(game_cfg[45:41]),
    .spr_bank_alt(game_cfg[6:5] == 2'b00), .pal_philko(bmap == BM_DFJAIL || bmap == BM_LOCKON),
    .bpp4(bmap == BM_LOCKON), .bl_lat(bmap == BM_FPOINT), .bl_regs(bl_regs), .spr_256(bmap == BM_FPOINT),
    .spr_org_boot(bmap == BM_FPOINT), .crt_flip(crt_flip), .h_adj(h_adj), .v_adj(v_adj),
    .ce_pix(ce_pix), .video_r(video_r), .video_g(video_g), .video_b(video_b), .video_hs(video_hs),
    .video_vs(video_vs), .video_hblank(video_hblank), .video_vblank(vid_vblank), .vid_overrun(vid_overrun),
    .p_tile_hi_i(vid_pr_i[2]), .p_tile_hi_o(pr_o[2]), .p_tile_lo_i(vid_pr_i[3]), .p_tile_lo_o(pr_o[3]),
    .p_text_hi_i(vid_pr_i[4]), .p_text_hi_o(pr_o[4]), .p_text_lo_i(vid_pr_i[5]), .p_text_lo_o(pr_o[5]),
    .p_pal_hi_i(vid_pr_i[6]),  .p_pal_hi_o(pr_o[6]),  .p_pal_lo_i(vid_pr_i[7]),  .p_pal_lo_o(pr_o[7]),
    .p_spr_hi_i(vid_pr_i[8]),  .p_spr_hi_o(pr_o[8]),  .p_spr_lo_i(vid_pr_i[9]),  .p_spr_lo_o(pr_o[9]),
    .p_slb_lo_i(vid_pr_i[11]), .p_slb_lo_o(pr_o[11]), .p_slb_hi_i(vid_pr_i[12]), .p_slb_hi_o(pr_o[12]),
    .p_tlb_lo_i(vid_pr_i[16]), .p_tlb_lo_o(pr_o[16]), .p_tlb_hi_i(vid_pr_i[17]), .p_tlb_hi_o(pr_o[17]),
    .p_tcl_i(vid_pr_i[25:18]), .p_tcl_o(pr_o[25:18]),
    .p_tct_lo_i(vid_pr_i[26]), .p_tct_lo_o(pr_o[26]), .p_tct_hi_i(vid_pr_i[27]), .p_tct_hi_o(pr_o[27]),
    .til_req(til_req), .til_a(til_a), .til_take(til_take), .til_rdy(til_rdy),
    .spr_req(spr_req), .spr_a(spr_a), .spr_take(spr_take), .spr_rdy(spr_rdy), .drom_q(vid_drom_q)
);
assign video_vblank = vid_vblank;
assign vid_pr_i[0]  = '0;
assign vid_pr_i[1]  = '0;
assign vid_pr_i[10] = '0;
assign vid_pr_i[13] = '0;
assign vid_pr_i[14] = '0;
assign vid_pr_i[15] = '0;

ram_pool_pkg::pram_i_t snd_pr_i;
logic                  snd_rd, snd_iack;
logic signed    [15:0] snd_audio;
logic            [7:0] bl_latch = 8'd0;
logic                  bl_int = 1'b0;
wire                   bl_word = bmap == BM_SPLIT || bmap == BM_DFJAIL;

s16b_sound sound
(
    .clk(clk), .reset(sys_rst | ym_snd), .pause(pause), .game_cfg(game_cfg[23:0]),
    .latch(boot ? bl_latch : mo.snd_dout), .pbf(boot ? bl_int : mo.pbf), .snd_rd(snd_rd), .snd_iack(snd_iack),
    .smap(bmap),
    .z80_0_i(z80_0_i), .z80_0_o(z80_0_o), .ym2151_0_i(ym2151_0_i), .ym2151_0_o(ym2151_0_o),
    .upd7759_0_i(upd7759_0_i), .upd7759_0_o(upd7759_0_o),
    .mc8123_0_i(mc8123_0_i), .mc8123_0_o(mc8123_0_o), .okim6295_0_i(okim6295_0_i), .okim6295_0_o(okim6295_0_o),
    .rom0_a(rom0_a), .rom0_d(rom0_d),
    .smp_en(smp_en), .smp_a(smp_a), .smp_q(smp_q), .smp_rdy(smp_rdy),
    .ram_i(snd_pr_i), .ram_o(pr_o[10]),
    .audio(snd_audio)
);

wire [23:1] ca     = m68k_0_o.a[23:1];
wire        c_as   = !m68k_0_o.as_n;
wire        c_uds  = !m68k_0_o.uds_n;
wire        c_lds  = !m68k_0_o.lds_n;
wire        c_ds   = c_uds | c_lds;
wire        c_rw   = m68k_0_o.rw;
wire        c_iack = m68k_0_o.fc == 3'b111;
wire        c_prog = m68k_0_o.fc[1:0] == 2'b10;

localparam [1:0] C_IDLE = 2'd0, C_REQ = 2'd1, C_DONE = 2'd2;
logic  [1:0] cst = C_IDLE;
logic        wp_busy = 1'b0;
logic [23:1] wp_a = '0;
logic [15:0] wp_d = 16'd0;
logic  [1:0] wp_be = 2'b00;
logic [15:0] mrd = 16'hFFFF;
logic        srv_ack;
logic [15:0] obus_w = 16'hFFFF;
logic        acc_ack;
logic [15:0] acc_din;
wire         cpu_ack_x  = boot ? acc_ack : mo.cpu_ack;
wire  [15:0] cpu_dout_x = boot ? acc_din : mo.cpu_dout;

wire c_go    = cst == C_IDLE && !cpu_rst && c_as && c_ds && !c_iack && !wp_busy;
wire c_rd_go = c_go && c_rw;
wire c_wr_go = c_go && !c_rw;
wire c_req   = wp_busy || c_rd_go || cst == C_REQ;

always_ff @(posedge clk) begin
    if (brd_rst) begin
        cst     <= C_IDLE;
        wp_busy <= 1'b0;
    end
    else begin
        if (wp_busy && cpu_ack_x) wp_busy <= 1'b0;
        case (cst)
            C_IDLE:
                if (c_rd_go) begin
                    if (cpu_ack_x) begin mrd <= cpu_dout_x; cst <= C_DONE; end
                    else cst <= C_REQ;
                end
                else if (c_wr_go) begin
                    wp_busy <= 1'b1;
                    wp_a    <= ca;
                    wp_d    <= m68k_0_o.d[15:0];
                    wp_be   <= {c_uds, c_lds};
                    cst     <= C_DONE;
                end
            C_REQ:
                if (cpu_ack_x) begin mrd <= cpu_dout_x; cst <= C_DONE; end
            C_DONE: if (!c_as || !c_ds) cst <= C_IDLE;
            default: cst <= C_IDLE;
        endcase
    end
end

logic        rd_reg;
assign rd_reg = (c_rd_go || cst == C_REQ) && cpu_ack_x && !srv_ack;

logic iack_q = 1'b0;
always_ff @(posedge clk) iack_q <= c_as && c_iack;
wire  iack_go = c_as && c_iack && !iack_q;

logic        mcu_req = 1'b0, mcu_rw = 1'b1;
logic        ms_ram_req, ms_ram_we, ms_map_req;
logic [12:0] ms_ram_a;
logic [15:0] ms_ram_d;
logic  [7:0] ms_map_d;
logic  [4:0] mcu_a = 5'd0;
logic  [7:0] mcu_din = 8'd0;

always_comb begin
    sega_315_5195_0_i          = '0;
    sega_315_5195_0_i.rst      = sys_rst | boot;
    sega_315_5195_0_i.cpu_req  = c_req;
    sega_315_5195_0_i.cpu_a    = wp_busy ? wp_a : ca;
    sega_315_5195_0_i.cpu_rw   = wp_busy ? 1'b0 : c_rw;
    sega_315_5195_0_i.cpu_be   = wp_busy ? wp_be : {c_uds, c_lds};
    sega_315_5195_0_i.cpu_din  = wp_d;
    sega_315_5195_0_i.mcu_req  = mcu_en ? mcu_req : ms_map_req;
    sega_315_5195_0_i.mcu_a    = mcu_en ? mcu_a   : 5'd3;
    sega_315_5195_0_i.mcu_rw   = mcu_en ? mcu_rw  : 1'b0;
    sega_315_5195_0_i.mcu_din  = mcu_en ? mcu_din : ms_map_d;
    sega_315_5195_0_i.acc_ack  = acc_ack;
    sega_315_5195_0_i.acc_din  = acc_din;
    sega_315_5195_0_i.obus     = obus_w[7:0];
    sega_315_5195_0_i.snd_rd   = snd_rd;
    sega_315_5195_0_i.iack     = iack_go;
    sega_315_5195_0_i.iack_lvl = ca[3:1];
end

wire         ra_req = boot ? c_req : mo.acc_req;
wire         x_dma  = !boot && mo.acc_dma;
wire         x_rw   = boot ? !wp_busy : mo.acc_rw;
wire  [1:0]  x_be   = boot ? (wp_busy ? wp_be : {c_uds, c_lds}) : mo.acc_be;
wire [15:0]  x_dout = boot ? wp_d : mo.acc_dout;
wire [23:1]  x_a    = boot ? (wp_busy ? wp_a : ca) : mo.acc_a;
wire [22:0]  x_dec  = boot_dec(bmap, x_a, x_rw, c_prog && !wp_busy);
wire  [3:0]  x_tgt  = boot ? x_dec[22:19] : m5195_tgt;
wire [19:1]  x_ta   = boot ? x_dec[18:0] : m5195_tgt_a;

logic  [3:0] pd_tgt = T_NONE;
logic [19:1] pd_ta = '0;
logic [23:1] pd_a = '0;
logic        pd_ok = 1'b0;
always_ff @(posedge clk) begin
    pd_tgt <= x_tgt;
    pd_ta  <= x_ta;
    pd_a   <= x_a;
    pd_ok  <= !x_dma && !wp_busy && !mcu_req;
end

localparam [4:0] S_IDLE = 5'd0, S_SLOW = 5'd1, S_RD = 5'd2, S_ROM = 5'd3, S_ROMHI = 5'd4, S_ROMGAP = 5'd5,
                 S_ROMLO = 5'd6, S_DEC1 = 5'd7, S_DEC2 = 5'd8, S_RAW = 5'd9, S_PLHI = 5'd10, S_PLGAP = 5'd11,
                 S_PLLO = 5'd12, S_PLWR = 5'd13, S_DLK = 5'd14, S_DWR = 5'd15, S_DMR = 5'd16, S_DMW = 5'd17,
                 S_DF = 5'd18, S_DACK = 5'd19, S_MS = 5'd20, S_MSQ = 5'd21;
logic  [4:0] sst = S_IDLE;
logic  [3:0] a_tgt = T_NONE;
logic [19:1] a_ta = '0;
logic [23:1] a_a = '0;
logic        a_rw = 1'b1, a_op = 1'b0;
logic  [1:0] a_be = 2'b11;
logic [15:0] a_d = 16'd0;
logic  [7:0] rhi = 8'd0;
logic        a_raw = 1'b0;
logic [15:0] rawq = 16'hFFFF;
logic [WC_W-1:0] pl_w = '0;
logic        pl_end = 1'b0;
assign pl_done = pl_end;

logic        d_hit = 1'b0;
logic  [1:0] d_fw = 2'd0;
logic [63:0] d_line = 64'd0;
wire   [7:0] d_tq   = pr_o[28].a_q;
wire         d_hitc = dram_cache && d_tq[4] && d_tq[3:0] == a_ta[17:14];
wire         d_wgo  = sst == S_DWR && !dram_wbusy && !dram_we;
wire  [15:0] d_word = {d_line[{a_ta[2:1], 4'd0} +: 8], d_line[{a_ta[2:1], 4'd0} + 5'd8 +: 8]};

wire fast = !x_dma && pd_ok && !wp_busy && x_rw;

wire [19:1] ra     = (sst == S_IDLE) ? pd_ta : a_ta;
logic        wc_we = 1'b0;
logic [15:0] wc_d = 16'd0;
logic  [7:0] wc_t = 8'd0;
wire   [7:0] wc_tq  = pr_o[15].a_q;
wire  [15:0] wc_q   = {pr_o[13].a_q, pr_o[14].a_q};
wire   [3:0] wc_wb  = 4'd1 << a_ta[2:1];
wire         wc_tok = wc_tq[WT_B-1:0] == a_ta[19:WC_W+1];
wire         wc_hit = wc_tok && |(wc_tq[WT_B+3:WT_B] & wc_wb);

logic [15:0] io_rd, rd_q;

always_ff @(posedge clk) begin
    wc_we <= 1'b0;
    if (brd_rst) begin
        sst    <= S_IDLE;
        rc_req <= 1'b0;
        pl_w   <= '0;
        pl_end <= 1'b0;
    end
    else case (sst)
        S_IDLE:
            if (!pl_end) begin
                if (!wc_clr) begin
                    a_ta    <= {{(19-WC_W){1'b0}}, pl_w};
                    rc_bank <= 3'd0;
                    rc_a    <= {1'b0, {(19-WC_W){1'b0}}, pl_w};
                    rc_req  <= 1'b1;
                    sst     <= S_PLHI;
                end
            end
            else if (ms_ram_req) begin
                a_tgt <= T_WRAM;
                a_ta  <= {6'd0, ms_ram_a};
                a_rw  <= !ms_ram_we;
                a_be  <= 2'b11;
                a_d   <= ms_ram_d;
                sst   <= S_MS;
            end
            else if (ra_req) begin
                a_raw <= x_dma && x_rw && dec_mode == 2'd0;
                a_rw <= x_rw;
                a_be <= x_be;
                a_d  <= x_dout;
                a_op <= c_prog && !x_dma;
                if (fast) begin
                    a_tgt <= tgt_of(pd_tgt, wram_ddr);
                    a_ta  <= pd_ta;
                    a_a   <= pd_a;
                    sst   <= pd_tgt == T_ROM ? S_ROM : tgt_of(pd_tgt, wram_ddr) == T_DRAM ? S_DLK : S_RD;
                end
                else begin
                    a_tgt <= tgt_of(x_tgt, wram_ddr);
                    a_ta  <= x_ta;
                    a_a   <= x_a;
                    sst   <= S_SLOW;
                end
            end
        S_SLOW:
            if (a_tgt == T_DRAM)     sst <= S_DLK;
            else if (!a_rw)          sst <= S_IDLE;
            else if (a_tgt == T_ROM) sst <= S_ROM;
            else                     sst <= S_RD;
        S_DLK:
            if (!a_rw) begin d_hit <= d_hitc; sst <= S_DWR; end
            else if (d_hitc) sst <= S_IDLE;
            else sst <= S_DMR;
        S_DWR: if (d_wgo) sst <= S_IDLE;
        S_DMR: if (dram_take) sst <= S_DMW;
        S_DMW:
            if (dram_rdy) begin
                d_line <= drom_q;
                d_fw   <= 2'd0;
                sst    <= dram_cache ? S_DF : S_DACK;
            end
        S_DF: begin
            d_fw <= d_fw + 2'd1;
            if (d_fw == 2'd3) sst <= S_DACK;
        end
        S_DACK: sst <= S_IDLE;
        S_MS:   sst <= a_rw ? S_MSQ : S_IDLE;
        S_MSQ:  sst <= S_IDLE;
        S_RD: sst <= S_IDLE;
        S_ROM:
            if (a_raw && wc_hit) begin
                rawq <= wc_q;
                sst  <= S_RAW;
            end
            else if (m68k_0_dec_ready || a_raw) begin
                if (wc_hit) sst <= S_DEC1;
                else begin
                    rc_bank <= 3'd0;
                    rc_a    <= {1'b0, a_ta[19:1]};
                    rc_req  <= 1'b1;
                    wc_t    <= wc_tok ? (wc_tq | 8'({wc_wb, {WT_B{1'b0}}}))
                                      : 8'({wc_wb, a_ta[19:WC_W+1]});
                    sst     <= S_ROMHI;
                end
            end
        S_ROMHI:
            if (rc_ack) begin
                rhi    <= rc_d;
                rc_req <= 1'b0;
                sst    <= S_ROMGAP;
            end
        S_ROMGAP: begin
            rc_bank <= 3'd1;
            rc_a    <= {1'b1, a_ta[19:1]};
            rc_req  <= 1'b1;
            sst     <= S_ROMLO;
        end
        S_ROMLO:
            if (rc_ack) begin
                rc_req <= 1'b0;
                wc_we  <= 1'b1;
                wc_d   <= {rhi, rc_d};
                rawq   <= {rhi, rc_d};
                sst    <= a_raw ? S_RAW : S_DEC1;
            end
        S_DEC1: sst <= S_DEC2;
        S_DEC2: sst <= S_IDLE;
        S_RAW:  sst <= S_IDLE;
        S_PLHI:
            if (rc_ack) begin
                rhi    <= rc_d;
                rc_req <= 1'b0;
                sst    <= S_PLGAP;
            end
        S_PLGAP: begin
            rc_bank <= 3'd1;
            rc_a    <= {1'b1, {(19-WC_W){1'b0}}, pl_w};
            rc_req  <= 1'b1;
            sst     <= S_PLLO;
        end
        S_PLLO:
            if (rc_ack) begin
                rc_req <= 1'b0;
                wc_we  <= 1'b1;
                wc_d   <= {rhi, rc_d};
                wc_t   <= 8'({(4'd2 << pl_w[1:0]) - 4'd1, {WT_B{1'b0}}});
                sst    <= S_PLWR;
            end
        S_PLWR: begin
            pl_w <= pl_w + 1'b1;
            if (&pl_w) pl_end <= 1'b1;
            sst  <= S_IDLE;
        end
        default: sst <= S_IDLE;
    endcase
end

assign acc_ack = sst == S_RD || sst == S_DEC2 || sst == S_RAW || (sst == S_SLOW && !a_rw && a_tgt != T_DRAM) ||
                 (sst == S_DLK && a_rw && d_hitc) || d_wgo || sst == S_DACK;
assign acc_din = sst == S_DEC2 ? m68k_0_dec_dout : sst == S_RAW ? rawq : sst == S_DACK ? d_word : rd_q;

logic        dclr = 1'b0;
logic [17:3] dclr_a = '0;

assign dram_req = sst == S_DMR;
assign dram_a   = a_ta[17:3];
always_ff @(posedge clk) begin
    dram_we <= 1'b0;
    if (brd_rst) ;
    else if (dclr && !dram_wbusy && !dram_we) begin
        dram_we  <= 1'b1;
        dram_wa  <= dclr_a;
        dram_wd  <= 64'd0;
        dram_wbe <= 8'hFF;
    end
    else if (d_wgo) begin
        dram_we  <= 1'b1;
        dram_wa  <= a_ta[17:3];
        dram_wd  <= {4{a_d[7:0], a_d[15:8]}};
        dram_wbe <= {2'b00, 2'b00, 2'b00, a_be[0], a_be[1]} << {a_ta[2:1], 1'b0};
    end
end

always_ff @(posedge clk) begin
    dram_fresh_clr <= 1'b0;
    if (brd_rst) begin
        dclr      <= 1'b0;
        dclr_done <= 1'b0;
        dclr_a    <= '0;
    end
    else if (!dclr_done) begin
        if (!dram_on || !dram_fresh) dclr_done <= 1'b1;
        else if (!dclr) dclr <= 1'b1;
        else if (!dram_wbusy && !dram_we) begin
            dclr_a <= dclr_a + 1'b1;
            if (&dclr_a[15:3] && (dram_64k || &dclr_a[17:16])) begin
                dclr           <= 1'b0;
                dclr_done      <= 1'b1;
                dram_fresh_clr <= 1'b1;
            end
        end
    end
end
assign srv_ack = acc_ack;

assign m68k_0_dec_mode = dec_mode;
assign m68k_0_dec_a    = a_a;
assign m68k_0_dec_op   = a_op;
assign m68k_0_dec_din  = sst == S_ROMLO ? {rhi, rc_d} : wc_q;

always_ff @(posedge clk) begin
    if (sst == S_ROM && m68k_0_dec_ready && wc_hit) obus_w <= wc_q;
    else if (sst == S_ROMLO && rc_ack)              obus_w <= {rhi, rc_d};
    else if (sst == S_RD)                           obus_w <= rd_q;
    else if (sst == S_DLK && a_rw && d_hitc)        obus_w <= rd_q;
    else if (sst == S_DACK)                         obus_w <= d_word;
    else if (sst == S_SLOW && !a_rw)                obus_w <= a_d;
    else if (rd_reg)                                obus_w <= cpu_dout_x;
end

wire w_go = sst == S_SLOW && !a_rw;
wire w_hi = w_go && a_be[1];
wire w_lo = w_go && a_be[0];

wire [7:0] in_svc = in_ports[7:0],   in_p1  = in_ports[15:8],  in_unu = in_ports[23:16], in_p2 = in_ports[31:24];
wire [7:0] in_ds1 = in_ports[39:32], in_ds2 = in_ports[47:40], in_p3  = in_ports[55:48], in_p4 = in_ports[63:56];
wire [7:0] an_x1 = analog[7:0],   an_y1 = analog[15:8], an_x2 = analog[23:16], an_y2 = analog[31:24];
wire [7:0] an_z1 = analog[39:32], an_z2 = analog[47:40];
wire [7:0] af_steer = analog[55:48], af_accel = analog[63:56];

wire [7:0] mj_r0 = ~{3'b000, mahjong[28], mahjong[3:0]};
wire [7:0] mj_r1 = ~{4'b0000, mahjong[7:4]};
wire [7:0] mj_r2 = ~{4'b0000, mahjong[11:8]};
wire [7:0] mj_r3 = ~{3'b000, mahjong[22], mahjong[18], mahjong[19], mahjong[13:12]};
wire [7:0] mj_r4 = ~{6'b000000, mahjong[23], mahjong[24]};
wire [7:0] mj_r5 = ~{5'b00000, mahjong[21], mahjong[20], mahjong[17]};
logic [2:0] mj_num = 3'd0;
logic [7:0] mj_row;
always_comb begin
    case (mj_num)
        3'd0:    mj_row = mj_r0;
        3'd1:    mj_row = mj_r1;
        3'd2:    mj_row = mj_r2;
        3'd3:    mj_row = mj_r3;
        3'd4:    mj_row = mj_r4;
        3'd5:    mj_row = mj_r5;
        default: mj_row = 8'hFF;
    endcase
end

function automatic [7:0] onehot8(input [2:0] n);
    onehot8 = 8'd1 << n;
endfunction
wire  [3:0] af_sn    = af_steer[7:4];
wire  [7:0] af_left  = af_sn[3] ? 8'h00 : onehot8(3'd7 - af_sn[2:0]);
wire  [7:0] af_right = af_sn[3] ? onehot8(af_sn[2:0]) : 8'h00;
wire  [2:0] af_acc   = af_accel[7:6] == 2'd0 ? 3'b000 : 3'b001 << (af_accel[7:6] - 2'd1);

logic [7:0] adc_sr = 8'd0;
logic [7:0] adc_ch;
always_comb begin
    case (a_ta[2:1])
        2'd0:    adc_ch = an_x1;
        2'd1:    adc_ch = an_z2;
        2'd2:    adc_ch = an_z1;
        default: adc_ch = 8'd0;
    endcase
end
wire [7:0] hw_lim = {4'hF, an_y1 < 8'h40, an_y1 > 8'hC0, an_y2 < 8'h40, an_y2 > 8'hC0};

localparam [14:0] WF_STEP = 15'd25000;
logic  [7:0] wf_pos = 8'd0;
logic signed [9:0] wf_delta = 10'sd0;
logic [14:0] wf_tmr = 15'd0;
logic        wf_mn = 1'b0, wf_pl = 1'b0;
logic  [1:0] wf_dir = 2'b00;
wire  [7:0]  wf_d8 = an_x1 - wf_pos;
always_ff @(posedge clk) begin
    if (sys_rst || io_var != IO_WFISHING) begin
        wf_pos   <= an_x1;
        wf_delta <= 10'sd0;
        wf_tmr   <= 15'd0;
        wf_mn    <= 1'b0;
        wf_pl    <= 1'b0;
        wf_dir   <= 2'b00;
    end
    else begin
        wf_pos <= an_x1;
        if (wf_tmr != 15'd0) wf_tmr <= wf_tmr - 15'd1;
        if (wf_tmr == 15'd0 && wf_delta != 10'sd0) begin
            wf_tmr <= WF_STEP;
            if (wf_delta > 10'sd0) begin
                if (wf_mn == wf_pl) begin wf_mn <= !wf_mn; if (!wf_mn) wf_dir <= wf_pl ? 2'b10 : 2'b01; end
                else                wf_pl <= !wf_pl;
            end
            else begin
                if (wf_mn == wf_pl) wf_pl <= !wf_pl;
                else begin wf_mn <= !wf_mn; if (!wf_mn) wf_dir <= wf_pl ? 2'b10 : 2'b01; end
            end
            wf_delta <= wf_delta + (wf_delta > 10'sd0 ? -10'sd1 : 10'sd1) + {{2{wf_d8[7]}}, wf_d8};
        end
        else wf_delta <= wf_delta + {{2{wf_d8[7]}}, wf_d8};
    end
end
wire [7:0] wf_p1 = {~wf_dir[1], ~wf_dir[0], in_p1[5:4], ~wf_mn, in_p1[2:0]};

logic [7:0] in_slot;
always_comb begin
    case (a_ta[2:1])
        2'd0:    in_slot = in_svc;
        2'd1:    in_slot = in_p1;
        2'd2:    in_slot = in_unu;
        default: in_slot = in_p2;
    endcase
    case (io_var)
        IO_SJRYUKO:  if (a_ta[2:1] == 2'd1)      in_slot = mj_row != 8'hFF ? ~onehot8(mj_num) : 8'hFF;
                     else if (a_ta[2:1] == 2'd2) in_slot = mj_row;
        IO_AFIGHTER: case (a_ta[2:1])
                         2'd1: in_slot = {in_p1[7:4], 1'b1, ~af_acc};
                         2'd2: in_slot = ~af_right;
                         2'd3: in_slot = ~af_left;
                         default: ;
                     endcase
        IO_WFISHING: if (a_ta[2:1] == 2'd1) in_slot = wf_p1;
        default: ;
    endcase
end

logic [7:0] dk_an;
always_comb begin
    case (a_ta[4:2])
        3'd0:    dk_an = an_x1;
        3'd1:    dk_an = an_y1;
        3'd2:    dk_an = an_x2;
        3'd3:    dk_an = an_y2;
        3'd4:    dk_an = an_z1;
        3'd5:    dk_an = an_z2;
        3'd6:    dk_an = af_steer;
        default: dk_an = af_accel;
    endcase
end

always_comb begin
    case (a_ta[13:12])
        2'd1:    io_rd = {8'h00, in_slot};
        2'd2:    io_rd = {8'h00, a_ta[1] ? in_ds1 : in_ds2};
        2'd3:    io_rd = boot ? 16'hFFFF : obus_w;
        default: io_rd = boot ? 16'hFFFF : obus_w;
    endcase
    if (a_ta[13:12] == 2'd3)
        case (io_var)
            IO_DUNKSHOT: io_rd = a_ta[1] ? {12'd0, dk_an[7:4]} : {4'd0, dk_an, 4'd0};
            IO_HWCHAMP:  if (a_ta[5:4] == 2'b10)      io_rd = {8'h00, 7'h7F, adc_sr[7]};
                         else if (a_ta[5:4] == 2'b11) io_rd = {8'h00, hw_lim};
            IO_PASSSHTJ: case (a_ta[2:1])
                             2'd0:    io_rd = {8'h00, in_p1};
                             2'd1:    io_rd = {8'h00, in_p2};
                             2'd2:    io_rd = {8'h00, in_p3};
                             default: io_rd = {8'h00, in_p4};
                         endcase
            IO_SDI:      case (a_ta[3:2])
                             2'd0:    io_rd = {8'h00, an_x1};
                             2'd1:    io_rd = {8'h00, an_y1};
                             2'd2:    io_rd = {8'h00, an_x2};
                             default: io_rd = {8'h00, an_y2};
                         endcase
            default: ;
        endcase
    if (bmap == BM_FPOINT)
        case (a_ta[13:1])
            13'h0000: io_rd = {8'h00, in_ds2};
            13'h0001: io_rd = {8'h00, in_ds1};
            13'h0800: io_rd = {8'h00, in_svc};
            13'h0801: io_rd = {8'h00, in_p1};
            13'h0802: io_rd = {8'h00, in_p2};
            default:  io_rd = 16'h0000;
        endcase
    if (bmap == BM_DFJAIL || bmap == BM_LOCKON)
        case (a_ta[13:1])
            13'h0800: io_rd = {8'h00, in_p1};
            13'h0801: io_rd = {8'h00, in_p2};
            13'h0802: io_rd = {8'h00, in_svc};
            13'h1000: io_rd = {8'h00, in_ds1};
            13'h1001: io_rd = {8'h00, in_ds2};
            default:  io_rd = 16'h0000;
        endcase
end

logic       io_last2 = 1'b0;
wire  [7:0] io_wd = a_be[0] ? a_d[7:0] : 8'h00;
always_ff @(posedge clk) begin
    if (sys_rst) begin
        vflip   <= 1'b0;
        disp_en <= 1'b0;
        io_last2 <= 1'b0;
        mj_num  <= 3'd0;
    end
    else if (w_go && a_tgt == T_IO && a_ta[13:12] == 2'd0 && (bmap == 3'd0 || bmap == BM_SPLIT)) begin
        vflip   <= io_wd[6];
        disp_en <= io_wd[5];
        io_last2 <= io_wd[2];
        if (io_var == IO_SJRYUKO && !io_last2 && io_wd[2]) mj_num <= mj_num == 3'd5 ? 3'd0 : mj_num + 3'd1;
    end
    if (w_go && a_tgt == T_IO && a_ta[13:12] == 2'd3 && a_ta[5:4] == 2'b10 && io_var == IO_HWCHAMP) adc_sr <= adc_ch;
    else if (sst == S_RD && a_tgt == T_IO && a_ta[13:12] == 2'd3 && a_ta[5:4] == 2'b10 && io_var == IO_HWCHAMP)
        adc_sr <= {adc_sr[6:0], 1'b0};
end

always_ff @(posedge clk) begin
    if (sys_rst) begin
        tbank0 <= 3'd0;
        tbank1 <= 3'd1;
    end
    else if (w_go && a_be[0] && (a_tgt == T_BANK || (a_tgt == T_MATH && a_ta[13:12] == 2'b10))) begin
        if (a_ta[1]) tbank1 <= a_d[2:0];
        else         tbank0 <= a_d[2:0];
    end
end

wire m_mul  = a_tgt == T_MATH && a_ta[13:12] == 2'b00;
wire m_cmp0 = a_tgt == T_MATH && a_ta[13:12] == 2'b01;
wire m_cmp1 = a_tgt == T_CMP2;

always_comb begin
    sega_315_5248_0_i     = '0;
    sega_315_5248_0_i.rst = sys_rst;
    sega_315_5248_0_i.wr  = w_go && m_mul;
    sega_315_5248_0_i.a   = ra[2:1];
    sega_315_5248_0_i.be  = a_be;
    sega_315_5248_0_i.din = a_d;

    sega_315_5250_0_i     = '0;
    sega_315_5250_0_i.rst = sys_rst;
    sega_315_5250_0_i.rd  = sst == S_RD && m_cmp0;
    sega_315_5250_0_i.wr  = w_go && m_cmp0;
    sega_315_5250_0_i.a   = ra[4:1];
    sega_315_5250_0_i.be  = a_be;
    sega_315_5250_0_i.din = a_d;

    sega_315_5250_1_i     = '0;
    sega_315_5250_1_i.rst = sys_rst;
    sega_315_5250_1_i.rd  = sst == S_RD && m_cmp1;
    sega_315_5250_1_i.wr  = w_go && m_cmp1;
    sega_315_5250_1_i.a   = ra[4:1];
    sega_315_5250_1_i.be  = a_be;
    sega_315_5250_1_i.din = a_d;
end

always_comb begin
    case (a_tgt)
        T_WRAM, T_DRAM: rd_q = {pr_o[0].a_q, pr_o[1].a_q};
        T_TILE: rd_q = {pr_o[2].a_q, pr_o[3].a_q};
        T_TEXT: rd_q = {pr_o[4].a_q, pr_o[5].a_q};
        T_PAL:  rd_q = {pr_o[6].a_q, pr_o[7].a_q};
        T_SPR:  rd_q = {pr_o[8].a_q, pr_o[9].a_q};
        T_IO:   rd_q = io_rd;
        T_CMP2: rd_q = sega_315_5250_1_o.dout;
        T_MATH: rd_q = m_mul ? sega_315_5248_0_o.dout : m_cmp0 ? sega_315_5250_0_o.dout : obus_w;
        T_BSCR: rd_q = bsr[a_ta[5:1]];
        default: rd_q = boot ? 16'h0000 : 16'hFFFF;
    endcase
end

always_ff @(posedge clk) begin
    if (sys_rst) begin
        bl_latch <= 8'd0;
        bl_int   <= 1'b0;
    end
    else if (w_go && a_tgt == T_SLAT && (bl_word || a_be[0])) begin
        bl_latch <= a_d[7:0];
        bl_int   <= 1'b1;
    end
    else if (bl_word ? snd_iack : snd_rd) bl_int <= 1'b0;
end

always_ff @(posedge clk) begin
    if (sys_rst) begin
        for (int n = 0; n < 20; n++) bsr[n] <= 16'd0;
    end
    else if (w_go && a_tgt == T_BSCR) begin
        if (a_be[1]) bsr[a_ta[5:1]][15:8] <= a_d[15:8];
        if (a_be[0]) bsr[a_ta[5:1]][7:0]  <= a_d[7:0];
    end
end
assign bl_regs = {bsr[12], bsr[8], bsr[4], bsr[0], bsr[19], bsr[17]};

localparam [16:0] YM_INC = 17'd6250;
logic [16:0] ym_acc = 17'd0;
logic        ym_ce = 1'b0, ym_wr = 1'b0, ym_a0 = 1'b0;
logic  [7:0] ym_d = 8'd0;
always_ff @(posedge clk) begin
    ym_ce <= 1'b0;
    if (run) begin
        if (ym_acc + YM_INC >= F_MOD) begin ym_acc <= ym_acc + YM_INC - F_MOD; ym_ce <= 1'b1; end
        else ym_acc <= ym_acc + YM_INC;
    end
    ym_wr <= w_go && a_tgt == T_YM && ym_snd;
    if (w_go && a_tgt == T_YM) begin
        ym_a0 <= a_ta[1];
        ym_d  <= a_d[15:8];
    end
end
always_comb begin
    ym2413_0_i      = '0;
    ym2413_0_i.rst  = sys_rst | ~ym_snd;
    ym2413_0_i.ce   = ym_ce;
    ym2413_0_i.cs_n = ~ym_wr;
    ym2413_0_i.we_n = ~ym_wr;
    ym2413_0_i.a0   = ym_a0;
    ym2413_0_i.din  = ym_d;
    ym2413_0_i.ic_n = 1'b1;
end
wire signed [16:0] ym_mix = $signed({ym2413_0_o.mo[15], ym2413_0_o.mo}) + $signed({ym2413_0_o.ro[15], ym2413_0_o.ro});
logic signed [15:0] ym_audio = 16'sd0;
always_ff @(posedge clk)
    ym_audio <= (ym_mix > 17'sd32767) ? 16'sh7FFF : (ym_mix < -17'sd32768) ? 16'sh8000 : ym_mix[15:0];
assign audio = ym_snd ? ym_audio : snd_audio;

logic vb_ok = 1'b0, irq4 = 1'b0;
wire  vblank = vid_vblank & vb_ok;
wire  [2:0] m_ipl = boot ? 3'd0 : mo.ipl;
always_ff @(posedge clk) begin
    if (sys_rst) vb_ok <= 1'b0;
    else if (vb_rise) vb_ok <= 1'b1;
    if (sys_rst) irq4 <= 1'b0;
    else if ((iack_go && ca[3:1] == 3'd4) || (mo.irq_set && !boot)) irq4 <= 1'b0;
    else if (vb_rise && !mcu_en) irq4 <= 1'b1;
end

localparam [25:0] CLK_HZ = 26'd50349600;
logic [25:0] t2_acc = 26'd0;
logic  [1:0] t2_div = 2'd0;
logic        irq2 = 1'b0;
wire         t2_tick = run && t2_acc + 26'd10000 >= CLK_HZ;
always_ff @(posedge clk) begin
    if (sys_rst || t2_mode == 2'd0) begin
        t2_acc <= 26'd0;
        t2_div <= 2'd0;
        irq2   <= 1'b0;
    end
    else begin
        if (run) t2_acc <= t2_tick ? t2_acc + 26'd10000 - CLK_HZ : t2_acc + 26'd10000;
        if (t2_tick) t2_div <= t2_div + 2'd1;
        if (t2_tick && (t2_mode == 2'd1 || t2_div == 2'd3)) irq2 <= 1'b1;
        else if (iack_go && ca[3:1] == 3'd2) irq2 <= 1'b0;
    end
end
wire [2:0] ipl = (irq4 && m_ipl < 3'd4) ? 3'd4 : (irq2 && m_ipl < 3'd2) ? 3'd2 : m_ipl;

always_comb begin
    m68k_0_i         = '0;
    m68k_0_i.d       = {16'd0, mrd};
    m68k_0_i.dtack_n = !(cst == C_DONE);
    m68k_0_i.dsack_n = 2'b11;
    m68k_0_i.sterm_n = 1'b1;
    m68k_0_i.berr_n  = 1'b1;
    m68k_0_i.halt_n  = ~cpu_rst;
    m68k_0_i.reset_n = ~cpu_rst;
    m68k_0_i.vpa_n   = ~(c_iack && c_as);
    m68k_0_i.avec_n  = 1'b1;
    m68k_0_i.cdis_n  = 1'b1;
    m68k_0_i.ipl_n   = ~ipl;
    m68k_0_i.br_n    = 1'b1;   // no hold for the i8751 sets: the 315-5195's MCU mode ignores the 68000's stale register writes
    m68k_0_i.bgack_n = 1'b1;
    m68k_0_i.mode    = 1'b1;
end

wire ms_w = sst == S_MS && !a_rw;

s16b_mcu_sim mcu_sim
(
    .clk(clk), .rst(sys_rst), .mode(mcu_en ? 2'd0 : msim), .vb_go(vb_rise && !sys_rst),
    .in_svc(in_svc), .in_p1(in_p1), .in_p2(in_p2),
    .ram_req(ms_ram_req), .ram_we(ms_ram_we), .ram_a(ms_ram_a), .ram_d(ms_ram_d),
    .ram_ack(ms_w || sst == S_MSQ), .ram_q({pr_o[0].a_q, pr_o[1].a_q}),
    .map_req(ms_map_req), .map_d(ms_map_d), .map_ack(mo.mcu_ack && !mcu_en)
);

localparam [1:0] X_IDLE = 2'd0, X_MAP = 2'd1, X_END = 2'd2;
logic [1:0] xst = X_IDLE;
logic       x_ack_r = 1'b0;
logic [7:0] x_di_r = 8'hFF;
wire        x_req = mcs51_0_o.x_rd || mcs51_0_o.x_wr;

always_ff @(posedge clk) begin
    x_ack_r <= 1'b0;
    if (sys_rst || !mcu_en) begin
        xst     <= X_IDLE;
        mcu_req <= 1'b0;
    end
    else case (xst)
        X_IDLE:
            if (x_req) begin
                if (mcs51_0_o.x_a[7:5] == 3'd0) begin
                    mcu_req <= 1'b1;
                    mcu_a   <= mcs51_0_o.x_a[4:0];
                    mcu_rw  <= mcs51_0_o.x_rd;
                    mcu_din <= mcs51_0_o.x_do;
                    xst     <= X_MAP;
                end
                else begin
                    x_di_r  <= 8'hFF;
                    x_ack_r <= 1'b1;
                    xst     <= X_END;
                end
            end
        X_MAP:
            if (mo.mcu_ack) begin
                mcu_req <= 1'b0;
                x_di_r  <= mo.mcu_dout;
                x_ack_r <= 1'b1;
                xst     <= X_END;
            end
        X_END: if (!x_req && !x_ack_r) xst <= X_IDLE;
        default: xst <= X_IDLE;
    endcase
end

always_comb begin
    mcs51_0_i        = '0;
    mcs51_0_i.rst    = sys_rst | ~mcu_en;
    mcs51_0_i.por    = reset;
    mcs51_0_i.osc_ce = mcu_en & mcu_ce;
    mcs51_0_i.x_di   = x_di_r;
    mcs51_0_i.x_ack  = x_ack_r;
    mcs51_0_i.p0_in  = 8'hFF;
    mcs51_0_i.p1_in  = in_svc;
    mcs51_0_i.p2_in  = 8'hFF;
    mcs51_0_i.p3_in  = {4'hF, 1'b1, ~vblank, 2'b11};
end

always_comb begin
    pr_i = '0;
    for (int n = 2; n <= 9; n++) begin
        pr_i[n].b_addr = vid_pr_i[n].b_addr;
        pr_i[n].b_d    = vid_pr_i[n].b_d;
        pr_i[n].b_we   = vid_pr_i[n].b_we;
    end
    pr_i[11] = vid_pr_i[11];
    pr_i[12] = vid_pr_i[12];
    for (int n = 16; n <= 27; n++) pr_i[n] = vid_pr_i[n];
    pr_i[10] = snd_pr_i;

    pr_i[0].a_addr = sst == S_DF ? {3'd0, a_ta[13:3], d_fw} : {3'd0, ra[13:1]};
    pr_i[0].a_d    = sst == S_DF ? d_line[{d_fw, 4'd0} +: 8] : a_d[15:8];
    pr_i[0].a_we   = (w_hi && a_tgt == T_WRAM) || sst == S_DF || (d_wgo && d_hit && a_be[1]) || ms_w;
    pr_i[1].a_addr = sst == S_DF ? {3'd0, a_ta[13:3], d_fw} : {3'd0, ra[13:1]};
    pr_i[1].a_d    = sst == S_DF ? d_line[{d_fw, 4'd0} + 5'd8 +: 8] : a_d[7:0];
    pr_i[1].a_we   = (w_lo && a_tgt == T_WRAM) || sst == S_DF || (d_wgo && d_hit && a_be[0]) || ms_w;
    pr_i[28].a_addr = {5'd0, wc_clr ? wc_clr_a[10:0] : ra[13:3]};
    pr_i[28].a_d    = wc_clr ? 8'd0 : {3'd0, 1'b1, a_ta[17:14]};
    pr_i[28].a_we   = wc_clr || (sst == S_DF && d_fw == 2'd3);
    pr_i[2].a_addr = {1'd0, ra[15:1]};
    pr_i[2].a_d    = a_d[15:8];
    pr_i[2].a_we   = w_hi && a_tgt == T_TILE;
    pr_i[3].a_addr = {1'd0, ra[15:1]};
    pr_i[3].a_d    = a_d[7:0];
    pr_i[3].a_we   = w_lo && a_tgt == T_TILE;
    pr_i[4].a_addr = {5'd0, ra[11:1]};
    pr_i[4].a_d    = a_d[15:8];
    pr_i[4].a_we   = w_hi && a_tgt == T_TEXT;
    pr_i[5].a_addr = {5'd0, ra[11:1]};
    pr_i[5].a_d    = a_d[7:0];
    pr_i[5].a_we   = w_lo && a_tgt == T_TEXT;
    pr_i[6].a_addr = {4'd0, ra[12:1]};
    pr_i[6].a_d    = a_d[15:8];
    pr_i[6].a_we   = w_hi && a_tgt == T_PAL;
    pr_i[7].a_addr = {4'd0, ra[12:1]};
    pr_i[7].a_d    = a_d[7:0];
    pr_i[7].a_we   = w_lo && a_tgt == T_PAL;
    pr_i[8].a_addr = {5'd0, ra[11:1]};
    pr_i[8].a_d    = a_d[15:8];
    pr_i[8].a_we   = w_hi && a_tgt == T_SPR;
    pr_i[9].a_addr = {5'd0, ra[11:1]};
    pr_i[9].a_d    = a_d[7:0];
    pr_i[9].a_we   = w_lo && a_tgt == T_SPR;

    pr_i[13].a_addr = {{(16-WC_W){1'b0}}, ra[WC_W:1]};
    pr_i[13].a_d    = wc_d[15:8];
    pr_i[13].a_we   = wc_we;
    pr_i[14].a_addr = {{(16-WC_W){1'b0}}, ra[WC_W:1]};
    pr_i[14].a_d    = wc_d[7:0];
    pr_i[14].a_we   = wc_we;
    pr_i[15].a_addr = {{(18-WC_W){1'b0}}, wc_clr ? wc_clr_a : ra[WC_W:3]};
    pr_i[15].a_d    = wc_clr ? 8'd0 : wc_t;
    pr_i[15].a_we   = wc_clr || wc_we;
end

/* verilator lint_off UNUSED */
wire unused = &{1'b0, game_cfg[47:46], game_cfg[40], game_cfg[31:25], game_cfg[23:2], m68k_0_o, mcs51_0_o, pr_o,
                mahjong[16:14], mahjong[27:25], vid_overrun, vid_pr_i, a_ta[19], ra[19:16], io_wd[7], io_wd[4:3],
                io_wd[1:0], mo, upd7759_0_o, sega_315_5250_0_o, sega_315_5250_1_o, sega_315_5248_0_o, m5195_tgt_a, pd_a,
                d_tq[7:5], ym2413_0_o};
/* verilator lint_on UNUSED */

endmodule
