//  Copyright (C) 2026 Rodimus
//  Based on MAME vsnes.cpp (Pierpaolo Prazzoli, Brad Oliver, Fabio Priuli, BSD-3-Clause)

module vsdual_board
(
    input  logic        clk,            // CLK_SYS = 42.954545 MHz = 2 x the master crystal
    input  logic        reset,
    input  logic        pause,
    input  logic        adv,            // the board may advance this clk (raster_pace)
    input  logic  [7:0] game_flags2,    // bit 5: twin gun set
    // light guns in picture pixels (gun 1 = screen 1, gun 2 = screen 2); crosshair on / off
    input  logic  [8:0] gun_x,
    input  logic  [8:0] gun_y,
    input  logic  [8:0] gun2_x,
    input  logic  [8:0] gun2_y,
    input  logic        xhair_en,
    output logic        ce_pix,
    input  logic [63:0] in_ports,       // IN0, IN1, IN2, IN3, COINS1, COINS2, DSW0, DSW1 (gen_mra PORTS_BY_MACHINE vsdual)
    input  logic [719:0] rom_layout,
    output logic [16:0] rom0_a,         // on-chip PRG store (128 KB)
    input  logic  [7:0] rom0_d,
    output logic [16:0] rom1_a,
    input  logic  [7:0] rom1_d,
    output chip_pool_pkg::rp2a03_i_t  rp2a03_0_i,
    input  chip_pool_pkg::rp2a03_o_t  rp2a03_0_o,
    output chip_pool_pkg::rp2a03_i_t  rp2a03_1_i,
    input  chip_pool_pkg::rp2a03_o_t  rp2a03_1_o,
    output chip_pool_pkg::rp2c0x_i_t  ppu_0_i,
    input  chip_pool_pkg::rp2c0x_o_t  ppu_0_o,
    output chip_pool_pkg::rp2c0x_i_t  ppu_1_i,
    input  chip_pool_pkg::rp2c0x_o_t  ppu_1_o,
    output ram_pool_pkg::pram_i_t [4:0] pr_i,
    input  ram_pool_pkg::pram_o_t [4:0] pr_o,
    // CHR ROM through the dispatcher's ddr_row_cache of PPU slot 0 (chr0_*) and slot 1 (chr1_*)
    output logic [24:0] chr0_rd_ix,
    output logic [24:0] chr0_la_ix,
    input  logic [12:0] chr0_sw_addr,
    output logic [24:0] chr0_sw_ix,
    input  logic  [7:0] chr0_q,
    input  logic        chr0_hit,
    output logic        chr0_need,
    output logic [24:0] chr1_rd_ix,
    output logic [24:0] chr1_la_ix,
    input  logic [12:0] chr1_sw_addr,
    output logic [24:0] chr1_sw_ix,
    input  logic  [7:0] chr1_q,
    input  logic        chr1_hit,
    output logic        chr1_need,
    // screen 1 = main half, screen 2 = sub half; one raster (syncs / blanks / ce_pix apply to both)
    output logic  [7:0] video_r,
    output logic  [7:0] video_g,
    output logic  [7:0] video_b,
    output logic  [7:0] video2_r,
    output logic  [7:0] video2_g,
    output logic  [7:0] video2_b,
    output logic        video_hs,
    output logic        video_vs,
    output logic        video_hblank,
    output logic        video_vblank,
    output logic signed [15:0] audio_l,
    output logic signed [15:0] audio_r
);

wire [23:0] prg_base0 = rom_layout[0*48 +: 24];
wire [23:0] prg_base1 = rom_layout[2*48 +: 24];
wire [23:0] chr_base0 = rom_layout[1*48 +: 24];
wire [23:0] chr_base1 = rom_layout[3*48 +: 24];
wire [23:0] chr_len0  = rom_layout[1*48+24 +: 24];
wire [23:0] chr_len1  = rom_layout[3*48+24 +: 24];

wire   [1:0] chr_wait;
wire         ce_m = adv && chr_wait == 2'b00;
assign chr0_need = chr_wait[0];
assign chr1_need = chr_wait[1];
logic  [7:0] wd_hold = 8'd0;
wire         rst = reset || wd_hold != 8'd0;
logic [3:0] mc = 4'd4, rc = 4'd0;
always_ff @(posedge clk) begin
    if (rst) begin
        mc <= 4'd4;
        if (ce_m) rc <= (rc == 4'd11) ? 4'd0 : rc + 4'd1;
    end else if (ce_m && !(pause && mc == 4'd0))        // pause: hold at a CPU-cycle boundary (m2 low), PPUs run on
        mc <= (mc == 4'd11) ? 4'd0 : mc + 4'd1;
end
wire run    = !(pause && mc == 4'd0);
wire ce_cpu = ce_m && (rst ? rc == 4'd11 : (mc == 4'd11 && run));
wire m2     = !rst && mc >= 4'd6;

// watchdog 1.3 s (1.23 - 1.33 s measured on hardware) in master ticks (freezes with pause / stalls); expiry resets both halves for 256 ticks, RAM kept
localparam logic [24:0] WD_TICKS = 25'd27_920_454;
logic [24:0] wd_cnt = 25'd0;
wire         wd_kick;
always_ff @(posedge clk) begin
    if (reset || wd_kick) wd_cnt <= 25'd0;
    else if (ce_m && run) wd_cnt <= (wd_cnt == WD_TICKS) ? 25'd0 : wd_cnt + 25'd1;
    if (reset) wd_hold <= 8'd0;
    else if (ce_m && run && wd_cnt == WD_TICKS) wd_hold <= 8'hFF;
    else if (ce_m && wd_hold != 8'd0) wd_hold <= wd_hold - 8'd1;
end

wire       twin = game_flags2[5];
wire [1:0] light;

chip_pool_pkg::rp2a03_i_t [1:0] rp_i;
chip_pool_pkg::rp2a03_o_t [1:0] rp_o;
chip_pool_pkg::rp2c0x_i_t [1:0] pp_i;
chip_pool_pkg::rp2c0x_o_t [1:0] pp_o;
assign rp_o = {rp2a03_1_o, rp2a03_0_o};
assign pp_o = {ppu_1_o, ppu_0_o};
assign rp2a03_0_i = rp_i[0];
assign rp2a03_1_i = rp_i[1];
assign ppu_0_i    = pp_i[0];
assign ppu_1_i    = pp_i[1];

wire  [1:0]        x_irq;                                   // x_irq[h] = half h asserts the OTHER half's /IRQ
wire  [1:0]        kick;
wire  [1:0][16:0]  prg_a;
wire  [1:0][10:0]  ram_a;
wire  [1:0][7:0]   ram_wd;
wire  [1:0]        wram_we, sram_we, nt_we;
wire  [1:0][11:0]  nt_a;
wire  [1:0][7:0]   nt_wd;
wire  [1:0][15:0]  snd;
wire  [1:0][7:0]   prg_d, wram_q, sram_q, nt_q, chr_q;
wire  [1:0][23:0]  prg_base, chr_base;
wire  [1:0]        chr_16k, chr_hit;
wire  [1:0][12:0]  sw_addr;
wire  [1:0][24:0]  rd_ix, la_ix, sw_ix;
assign prg_d    = {rom1_d, rom0_d};
assign wram_q   = {pr_o[4].a_q, pr_o[0].a_q};
assign sram_q   = {pr_o[1].b_q, pr_o[1].a_q};
assign nt_q     = {pr_o[3].a_q, pr_o[2].a_q};
assign chr_q    = {chr1_q, chr0_q};
assign chr_hit  = {chr1_hit, chr0_hit};
assign sw_addr  = {chr1_sw_addr, chr0_sw_addr};
assign prg_base = {prg_base1, prg_base0};
assign chr_base = {chr_base1, chr_base0};
assign chr_16k  = {chr_len1[14], chr_len0[14]};

genvar h;
generate
for (h = 0; h < 2; h = h + 1) begin : g_half
    wire [15:0] a  = rp_o[h].ext_a;
    wire        rw = rp_o[h].ext_rw;
    wire  [7:0] wd = rp_o[h].ext_dout;
    wire        wr_cyc = ce_cpu && !rw;
    wire        rd_cyc = ce_cpu &&  rw;

    wire ppu_cs = a[15:13] == 3'b001;
    logic [7:0] ppu_dq = 8'h00;
    always_ff @(posedge clk) if (m2) ppu_dq <= pp_o[h].dout;
    assign pp_i[h].rst_n  = !rst;
    assign pp_i[h].por    = reset;
    assign pp_i[h].model  = 3'd2;
    assign pp_i[h].ce_m   = ce_m;
    assign pp_i[h].cs     = ppu_cs;
    assign pp_i[h].a      = a[2:0];
    assign pp_i[h].rw     = rw;
    assign pp_i[h].m2     = m2;
    assign pp_i[h].din    = wd;
    assign pp_i[h].pal_we = 1'b0;
    assign pp_i[h].pal_a  = 8'h00;
    assign pp_i[h].pal_d  = 8'h00;

    // inputs: this half's pads, coins, DIP bank; $4016 bit 7 = side (main 0, sub 1)
    // twin gun: the sub half takes only the routed bits (IN2 bit 7 gun 2 trigger, COINS2 bits 5 / 6 coins 3 / 4) + the main half's IN1, alarm bit and DIP bank
    wire       tw    = twin && h == 1;
    wire [7:0] pad_a = (tw ? ((in_ports[23:16] & 8'h80) | (in_ports[7:0] & 8'h10)) : in_ports[16*h +: 8])
                       | (light[h] ? 8'h40 : 8'h00);
    wire [7:0] pad_b = tw ? in_ports[15:8]           : in_ports[16*h+8 +: 8];
    wire [7:0] coins = tw ? (in_ports[47:40] & 8'h60) : in_ports[32+8*h +: 8];
    wire [7:0] dsw   = tw ? in_ports[55:48]           : in_ports[48+8*h +: 8];
    logic       in_strobe, irq_q, chr_hi;
    logic [7:0] lat0, lat1, coin_q;
    wire  [7:0] r4016 = {h == 1, 2'b00, dsw[1:0], 3'b000} | coins | {7'd0, in_strobe ? pad_a[0] : lat0[0]};
    wire  [7:0] r4017 = (dsw & 8'hFC) | {7'd0, in_strobe ? pad_b[0] : lat1[0]};

    always_ff @(posedge clk) begin
        if (rst) begin
            in_strobe <= 1'b0; lat0 <= 8'd0; lat1 <= 8'd0; coin_q <= 8'd0; irq_q <= 1'b0; chr_hi <= 1'b0;
        end else begin
            if (wr_cyc && a == 16'h4016) begin
                if (in_strobe && !wd[0]) begin lat0 <= pad_a; lat1 <= pad_b; end
                in_strobe <= wd[0];
                chr_hi    <= wd[2];
                irq_q     <= !wd[1];
            end
            if (rd_cyc && a == 16'h4016) lat0 <= in_strobe ? {1'b0, pad_a[7:1]} : {1'b0, lat0[7:1]};
            if (rd_cyc && a == 16'h4017) lat1 <= in_strobe ? {1'b0, pad_b[7:1]} : {1'b0, lat1[7:1]};
            if (wr_cyc && a >= 16'h4020 && a < 16'h6000) coin_q <= wd;
        end
    end
    assign x_irq[h] = irq_q;
    assign kick[h]  = h == 1 && rd_cyc && a == 16'h4017;

    wire wram = a[15:13] == 3'b000;
    wire sram = a[15:13] == 3'b011;
    assign prg_a[h]   = 17'(prg_base[h]) + 17'(a[14:0]);
    assign ram_a[h]   = a[10:0];
    assign ram_wd[h]  = wd;
    assign wram_we[h] = wr_cyc && wram;
    assign sram_we[h] = wr_cyc && sram;

    logic [7:0] bus_q = 8'hFF;
    logic [7:0] rd;
    always_comb begin
        rd = bus_q;
        if (a[15])                               rd = prg_d[h];
        else if (wram)                           rd = wram_q[h];
        else if (ppu_cs)                         rd = ppu_dq;
        else if (a == 16'h4016)                  rd = r4016;
        else if (a == 16'h4017)                  rd = r4017;
        else if (a >= 16'h4020 && a < 16'h6000)  rd = coin_q;
        else if (sram)                           rd = sram_q[h];
    end
    always_ff @(posedge clk) if (ce_cpu) bus_q <= rw ? rd : wd;

    assign rp_i[h].reset   = rst;
    assign rp_i[h].ce      = ce_cpu;
    assign rp_i[h].nmi_n   = pp_o[h].int_n;
    assign rp_i[h].ext_din = rd;
    assign rp_i[h].irq_n   = !x_irq[1-h];                   // the other half's $4016 bit 1

    wire [13:0] va     = pp_o[h].vaddr;
    wire        pa_chr = va[13] == 1'b0;
    assign nt_a[h]  = va[11:0];
    assign nt_wd[h] = pp_o[h].vd_o;
    assign nt_we[h] = !pp_o[h].wr_n && va[13] && va[13:8] != 6'h3F;
    wire        bank = chr_hi && chr_16k[h];
    assign rd_ix[h] = 25'(chr_base[h]) + {11'd0, bank, va[12:0]};
    assign la_ix[h] = 25'(chr_base[h]) + {11'd0, bank, pp_o[h].la_addr[12:0]};
    assign sw_ix[h] = 25'(chr_base[h]) + {11'd0, bank, sw_addr[h]};
    assign pp_i[h].vd_i = pa_chr ? chr_q[h] : nt_q[h];
    // a CHR ROM read in progress waits until the cache confirms its row (chr_hit is one clock behind rd_ix)
    logic [24:0] rd_ix_q = 25'd0;
    always_ff @(posedge clk) rd_ix_q <= rd_ix[h];
    assign chr_wait[h] = !pp_o[h].rd_n && pa_chr && (!chr_hit[h] || rd_ix[h] != rd_ix_q);

    // sound: this half's MDS-02 chain (see vsuni_board); the sub half's R101-R109 / C37-C46 equal the main half's
    logic [19:0] snd_x = 20'd0;
    always_ff @(posedge clk) snd_x <= {4'd0, rp_o[h].aux_a} * 20'd3 + {4'd0, rp_o[h].aux_b} * 20'd5;
    logic signed [47:0] snd_hp = 48'sd0, snd_lp1 = 48'sd0, snd_lp2 = 48'sd0;
    wire  signed [47:0] snd_xq = {8'd0, snd_x, 20'd0};
    wire  signed [47:0] snd_ac = snd_xq - snd_hp;
    always_ff @(posedge clk) begin
        if (reset) begin
            snd_hp <= snd_xq; snd_lp1 <= 48'sd0; snd_lp2 <= 48'sd0;
        end else if (ce_cpu) begin
            snd_hp  <= snd_hp  + (snd_ac >>> 20) * 48'sd116;
            snd_lp1 <= snd_lp1 + ((snd_ac - snd_lp1) >>> 20) * 48'sd4659;
            snd_lp2 <= snd_lp2 + ((snd_lp1 - snd_lp2) >>> 20) * 48'sd26878;
        end
    end
    wire signed [27:0] snd_y = 28'(snd_lp2 >>> 22);
    assign snd[h] = (snd_y > 28'sd32767) ? 16'sd32767 : (snd_y < -28'sd32768) ? 16'sh8000 : snd_y[15:0];
end
endgenerate

assign wd_kick    = kick[1];
assign rom0_a     = prg_a[0];
assign rom1_a     = prg_a[1];
assign chr0_rd_ix = rd_ix[0];
assign chr0_la_ix = la_ix[0];
assign chr0_sw_ix = sw_ix[0];
assign chr1_rd_ix = rd_ix[1];
assign chr1_la_ix = la_ix[1];
assign chr1_sw_ix = sw_ix[1];

// RAM pool. Block 1 port B = the sub CPU (the NVRAM save / load path takes it only while the board is paused)
assign pr_i[0].a_addr = 16'(ram_a[0]); assign pr_i[0].a_d = ram_wd[0]; assign pr_i[0].a_we = wram_we[0];
assign pr_i[0].b_addr = '0;            assign pr_i[0].b_d = '0;        assign pr_i[0].b_we = 1'b0;
assign pr_i[1].a_addr = 16'(ram_a[0]); assign pr_i[1].a_d = ram_wd[0]; assign pr_i[1].a_we = sram_we[0];
assign pr_i[1].b_addr = 16'(ram_a[1]); assign pr_i[1].b_d = ram_wd[1]; assign pr_i[1].b_we = sram_we[1];
assign pr_i[2].a_addr = 16'(nt_a[0]);  assign pr_i[2].a_d = nt_wd[0];  assign pr_i[2].a_we = nt_we[0];
assign pr_i[2].b_addr = '0;            assign pr_i[2].b_d = '0;        assign pr_i[2].b_we = 1'b0;
assign pr_i[3].a_addr = 16'(nt_a[1]);  assign pr_i[3].a_d = nt_wd[1];  assign pr_i[3].a_we = nt_we[1];
assign pr_i[3].b_addr = '0;            assign pr_i[3].b_d = '0;        assign pr_i[3].b_we = 1'b0;
assign pr_i[4].a_addr = 16'(ram_a[1]); assign pr_i[4].a_d = ram_wd[1]; assign pr_i[4].a_we = wram_we[1];
assign pr_i[4].b_addr = '0;            assign pr_i[4].b_d = '0;        assign pr_i[4].b_we = 1'b0;

logic [8:0] crop_x = 9'd0, crop_y = 9'd0, vline = 9'd0;
logic       crop_hb = 1'b1, crop_vb = 1'b1, vfirst = 1'b0;
wire  [8:0] pic_x  = crop_x - 9'd17;                     // picture x of the pixel on the outputs now
wire        pic_on = !ppu_0_o.hblank && !ppu_0_o.vblank && crop_x >= 9'd17 && crop_x < 9'd273 && crop_y < 9'd240;
always_ff @(posedge clk) begin
    if (ppu_0_o.pix_ce) begin
        crop_x  <= ppu_0_o.hblank ? 9'd0 : crop_x + 9'd1;
        crop_hb <= ppu_0_o.hblank;
        crop_vb <= ppu_0_o.vblank;
        if (ppu_0_o.vblank) crop_y <= 9'd0;
        else if (ppu_0_o.hblank && !crop_hb) crop_y <= crop_y + 9'd1;
        if (!ppu_0_o.vblank && crop_vb) vfirst <= 1'b1;
        if (!ppu_0_o.hblank && crop_x == 9'd17) begin vline <= vfirst ? 9'd0 : vline + 9'd1; vfirst <= 1'b0; end
    end
end

// zapper photodiode per half (vsuni_board's), on that half's picture
wire [1:0]       xh;
wire [1:0][23:0] pic_rgb;
assign pic_rgb = {ppu_1_o.r8, ppu_1_o.g8, ppu_1_o.b8, ppu_0_o.r8, ppu_0_o.g8, ppu_0_o.b8};
genvar g;
generate
for (g = 0; g < 2; g = g + 1) begin : g_gun
    wire [8:0] gun_px = g == 0 ? gun_x : gun2_x;
    wire [8:0] gun_py = g == 0 ? gun_y : gun2_y;
    logic [8:0] gx = 9'd128, gy = 9'd120;
    logic [10*14+13:0] rsum;
    wire  signed [9:0] dxs = $signed({1'b0, pic_x}) - $signed({1'b0, gx});
    wire  signed [9:0] dys = $signed({1'b0, crop_y}) - $signed({1'b0, gy});
    wire  [9:0] adx = dxs[9] ? -dxs : dxs;
    wire  [9:0] ady = dys[9] ? -dys : dys;
    wire  [9:0] chord = ady == 10'd0 ? 10'd5 : ady <= 10'd3 ? 10'd4 : ady == 10'd4 ? 10'd3 : ady == 10'd5 ? 10'd0 : 10'd1023;
    wire        in_circle = ady <= 10'd5 && adx <= chord;
    wire  [3:0] crow = 4'(dys + 10'sd5);
    always_ff @(posedge clk) begin
        if (ppu_0_o.pix_ce) begin
            if (!ppu_0_o.vblank && crop_vb) begin gx <= gun_px; gy <= gun_py; rsum <= '0; end
            if (pic_on && in_circle)
                rsum[crow*14 +: 14] <= rsum[crow*14 +: 14] + 14'(pic_rgb[g][23:16]) + 14'(pic_rgb[g][15:8])
                                       + 14'(pic_rgb[g][7:0]);
        end
    end
    logic [17:0] lsum;
    integer gr;
    always_comb begin
        lsum = 18'd0;
        for (gr = 0; gr < 11; gr = gr + 1)
            if ({1'b0, gy} + 10'(gr) >= 10'd5 && {1'b0, gy} + 10'(gr) - 10'd5 <= {1'b0, vline} &&
                {1'b0, gy} + 10'(gr) - 10'd5 + 10'd22 > {1'b0, vline})
                lsum = lsum + 18'(rsum[gr*14 +: 14]);
    end
    assign light[g] = twin && lsum >= 18'd15552;          // 0xC0 x 81
    wire [8:0] xdx = pic_x - gun_px, xdy = crop_y - gun_py;
    assign xh[g] = xhair_en && twin && pic_on &&
                   ((xdx == 9'd0 && (xdy <= 9'd4 || xdy >= 9'd508)) || (xdy == 9'd0 && (xdx <= 9'd4 || xdx >= 9'd508)));
end
endgenerate

assign ce_pix       = ppu_0_o.pix_ce;
assign video_r      = xh[0] ? 8'hFF : ppu_0_o.r8;
assign video_g      = xh[0] ? 8'hFF : ppu_0_o.g8;
assign video_b      = xh[0] ? 8'hFF : ppu_0_o.b8;
assign video2_r     = xh[1] ? 8'hFF : ppu_1_o.r8;
assign video2_g     = xh[1] ? 8'hFF : ppu_1_o.g8;
assign video2_b     = xh[1] ? 8'hFF : ppu_1_o.b8;
assign video_hs     = ppu_0_o.hsync;
assign video_vs     = ppu_0_o.vsync;
assign video_hblank = ppu_0_o.hblank || crop_x < 9'd17 || crop_x >= 9'd273;
assign video_vblank = ppu_0_o.vblank || crop_y >= 9'd240;
assign audio_l      = snd[0];
assign audio_r      = snd[1];

`ifdef VERILATOR
integer vd_frames = 0, vd_stall = 0, vd_lit0 = 0, vd_lit1 = 0;
logic   vd_vb_q = 1'b0;
logic [1:0] vd_lit = 2'b00;
always_ff @(posedge clk) begin
    if (chr_wait != 2'b00) vd_stall <= vd_stall + 1;
    vd_lit <= vd_lit | light;
    vd_vb_q <= ppu_0_o.vblank;
    if (ppu_0_o.vblank && !vd_vb_q) begin
        vd_frames <= vd_frames + 1;
        vd_lit0 <= vd_lit0 + (vd_lit[0] ? 1 : 0);
        vd_lit1 <= vd_lit1 + (vd_lit[1] ? 1 : 0);
        vd_lit  <= 2'b00;
        if (vd_frames % 60 == 59) $display("vsdual frame %0d: stall clocks %0d, gun light frames %0d / %0d",
                                           vd_frames + 1, vd_stall, vd_lit0, vd_lit1);
    end
end
`endif

endmodule
