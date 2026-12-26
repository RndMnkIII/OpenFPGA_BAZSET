//  Copyright (C) 2026 Rodimus
//  Based on MAME sega/segas16b.cpp (Aaron Giles, BSD-3-Clause)

module s16b_sound
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    input  logic [23:0] game_cfg,

    input  logic  [7:0] latch,
    input  logic        pbf,
    output logic        snd_rd,
    output logic        snd_iack,
    input  logic  [2:0] smap,               // bootleg board map (s16b core byte 87 [3:1]; 0 = 315-5195 board)

    output chip_pool_pkg::z80r_i_t    z80_0_i,
    input  chip_pool_pkg::z80r_o_t    z80_0_o,
    output chip_pool_pkg::ym2151_i_t    ym2151_0_i,
    input  chip_pool_pkg::ym2151_o_t    ym2151_0_o,
    output chip_pool_pkg::upd7759_i_t upd7759_0_i,
    input  chip_pool_pkg::upd7759_o_t upd7759_0_o,
    output chip_pool_pkg::mc8123_i_t  mc8123_0_i,
    input  chip_pool_pkg::mc8123_o_t  mc8123_0_o,
    output chip_pool_pkg::okim6295_i_t okim6295_0_i,
    input  chip_pool_pkg::okim6295_o_t okim6295_0_o,

    output logic [14:0] rom0_a,
    input  logic  [7:0] rom0_d,

    output logic        smp_en,
    output logic [19:0] smp_a,
    input  logic  [7:0] smp_q,
    input  logic        smp_rdy,

    output ram_pool_pkg::pram_i_t ram_i,
    input  ram_pool_pkg::pram_o_t ram_o,

    output logic signed [15:0] audio
);

wire [2:0] romboard = game_cfg[6:4];
wire [1:0] bsize    = game_cfg[10:9];
wire       has_bank = bsize != 2'd0;
wire       mc8123   = game_cfg[11];
wire [19:0] bmask   = bsize == 2'd2 ? 20'h7FFFF : 20'h3FFFF;
wire       dfjail   = smap == 3'd2;
wire       lockon   = smap == 3'd3;
wire       fpoint   = smap == 3'd4;

localparam [16:0] CE_DEN = 17'd62937;
localparam [16:0] CE_5M  = 17'd6250;
localparam [16:0] CE_8M  = 17'd10000;
localparam [16:0] CE_4M  = 17'd5000;
wire       [16:0] ce_z   = dfjail ? CE_8M : lockon ? CE_4M : CE_5M;
localparam [16:0] CE_1M  = 17'd1250;
logic [16:0] acc1 = 17'd0;
logic        ce1 = 1'b0;
localparam [16:0] CE_640 = 17'd800;
logic [16:0] acc5 = 17'd0, acc4 = 17'd0, acc6 = 17'd0;
logic        ce5 = 1'b0, ce4 = 1'b0, ce640 = 1'b0;

always_ff @(posedge clk) begin
    ce5    <= 1'b0;
    ce4    <= 1'b0;
    ce640  <= 1'b0;
    if (!pause) begin
        if (acc5 >= CE_DEN - ce_z) begin acc5 <= acc5 - (CE_DEN - ce_z); ce5 <= 1'b1; end
        else acc5 <= acc5 + ce_z;
        if (acc4 >= CE_DEN - CE_4M) begin
            acc4   <= acc4 - (CE_DEN - CE_4M);
            ce4    <= 1'b1;
        end
        else acc4 <= acc4 + CE_4M;
        if (acc6 >= CE_DEN - CE_640) begin acc6 <= acc6 - (CE_DEN - CE_640); ce640 <= 1'b1; end
        else acc6 <= acc6 + CE_640;
    end
end

always_ff @(posedge clk) begin
    ce1 <= 1'b0;
    if (!pause) begin
        if (acc1 >= CE_DEN - CE_1M) begin acc1 <= acc1 - (CE_DEN - CE_1M); ce1 <= 1'b1; end
        else acc1 <= acc1 + CE_1M;
    end
end

wire        z_rst  = reset;
wire [15:0] za     = z80_0_o.a;
wire        z_io   = !z80_0_o.iorq_n && z80_0_o.m1_n;
wire        z_mem  = !z80_0_o.mreq_n && z80_0_o.rfsh_n;
wire        z_rd   = !z80_0_o.rd_n;
wire        z_wr   = !z80_0_o.wr_n;
wire        z_ram  = za[15:11] == 5'b11111;
wire        z_win  = lockon ? (za[15] && !z_ram) : !fpoint && za[15] && za[15:13] != 3'b111;

localparam [3:0] SRC_FF = 4'd0, SRC_ROM = 4'd1, SRC_RAM = 4'd2, SRC_LATCH = 4'd3, SRC_YM = 4'd4, SRC_STAT = 4'd5,
                 SRC_WIN = 4'd6, SRC_OKI = 4'd7, SRC_ZERO = 4'd8;
logic [3:0] src0, src1 = SRC_FF;

always_comb begin
    if (z_io && lockon) begin
        case (za[7:0])
            8'h00:   src0 = SRC_FF;
            8'h01:   src0 = SRC_YM;
            8'h80:   src0 = SRC_OKI;
            8'hC0:   src0 = SRC_LATCH;
            default: src0 = SRC_ZERO;
        endcase
    end
    else if (z_io) begin
        case (za[7:6])
            2'b00:   src0 = za[0] ? SRC_YM : SRC_FF;
            2'b10:   src0 = dfjail ? SRC_FF : SRC_STAT;
            2'b11:   src0 = SRC_LATCH;
            default: src0 = SRC_FF;
        endcase
    end
    else if (mc8123 && !z80_0_o.m1_n && za[15:13] == 3'b111) src0 = SRC_FF;
    else if (!za[15])         src0 = SRC_ROM;
    else if (z_win)           src0 = SRC_WIN;
    else if (za == (fpoint ? 16'hE000 : 16'hE800) && !lockon) src0 = SRC_LATCH;
    else if (z_ram)           src0 = SRC_RAM;
    else                      src0 = fpoint ? SRC_ZERO : SRC_FF;
end

logic [19:0] bank_off = 20'd0;
logic [19:0] win_a;
logic        win_ok = 1'b0;
logic  [7:0] win_byte = 8'hFF;
logic        smp_rdy_q = 1'b0;
wire         win_rd = z_mem && z_rd && z_win;

assign win_a = (bank_off + {5'd0, za[14:0]}) & bmask;

logic        p_oki = 1'b0;
wire         oki_rd = lockon && okim6295_0_o.rom_rd;
wire  [19:0] oki_a  = 20'h40000 + {2'd0, okim6295_0_o.rom_addr};
wire         oki_ok = p_oki && smp_a == oki_a && smp_rdy;

always_ff @(posedge clk) begin
    smp_rdy_q <= smp_rdy;
    if (oki_rd) begin
        if (!p_oki || smp_a != oki_a) begin
            p_oki  <= 1'b1;
            smp_a  <= oki_a;
            win_ok <= 1'b0;
        end
    end
    else if (win_rd && (smp_a != win_a || p_oki)) begin
        p_oki  <= 1'b0;
        smp_a  <= win_a;
        win_ok <= 1'b0;
    end
    else if (win_rd && !win_ok && smp_rdy_q && smp_rdy) begin
        win_byte <= smp_q;
        win_ok   <= 1'b1;
    end
end
assign smp_en = !z_rst && (has_bank || lockon);

logic [7:0] z_di = 8'hFF;
always_ff @(posedge clk) begin
    src1 <= src0;
    case (src1)
        SRC_ROM:   z_di <= rom0_d;
        SRC_RAM:   z_di <= ram_o.a_q;
        SRC_LATCH: z_di <= latch;
        SRC_YM:    z_di <= ym2151_0_o.dout;
        SRC_STAT:  z_di <= {upd7759_0_o.busy_n, 7'd0};
        SRC_OKI:   z_di <= okim6295_0_o.dout;
        SRC_ZERO:  z_di <= 8'h00;
        default:   z_di <= 8'hFF;
    endcase
end

assign rom0_a = za[14:0];

always_comb begin
    ram_i        = '0;
    ram_i.a_addr = {5'd0, za[10:0]};
    ram_i.a_d    = z80_0_o.dout;
    ram_i.a_we   = z_mem && z_wr && z_ram;
end

wire        z_stall = win_rd && (!win_ok || smp_a != win_a || p_oki);
logic [3:0] z_owe = 4'd0;
logic [1:0] z_gap = 2'd0;
wire        z_en  = !z_stall && (ce5 || (z_owe != 4'd0 && z_gap == 2'd3 && !pause));

always_ff @(posedge clk) begin
    if (z_rst) z_owe <= 4'd0;
    else if (ce5 && z_stall) begin
        if (z_owe != 4'd15) z_owe <= z_owe + 4'd1;
    end
    else if (!ce5 && z_en) z_owe <= z_owe - 4'd1;
    if (z_en)               z_gap <= 2'd0;
    else if (z_gap != 2'd3) z_gap <= z_gap + 2'd1;
end

wire  io_wr = z_io && z_wr;
logic io_wr_q = 1'b0, io_wr_qq = 1'b0;
wire  io_wr_go = io_wr_q && !io_wr_qq;

logic       ym_we = 1'b0, ym_a0 = 1'b0;
logic [7:0] ym_din = 8'd0;
logic       u_md = 1'b1, u_rn = 1'b1, u_wr = 1'b0, oki_wr = 1'b0;
logic [7:0] u_din = 8'd0;
wire  [7:0] zd = z80_0_o.dout;

logic [19:0] ctl_bank;
always_comb begin
    ctl_bank = 20'd0;
    case (romboard)
        3'd0, 3'd1: begin
            if (!zd[2]) ctl_bank = 20'h00000;
            if (!zd[3]) ctl_bank = 20'h10000;
            if (!zd[4]) ctl_bank = 20'h20000;
            if (!zd[5]) ctl_bank = 20'h30000;
            ctl_bank = ctl_bank + {4'd0, zd[1:0], 14'd0};
        end
        3'd4:    ctl_bank = {1'b0, zd[3], zd[4], zd[2:0], 14'd0};
        default: ctl_bank = {2'b00, zd[3], zd[2:0], 14'd0};
    endcase
end

always_ff @(posedge clk) begin
    io_wr_q  <= io_wr;
    io_wr_qq <= io_wr_q;
    ym_we    <= io_wr_go && (lockon ? za[7:1] == 7'd0 : za[7:6] == 2'b00);
    u_wr     <= io_wr_go && za[7:6] == 2'b10 && !dfjail && !lockon;
    oki_wr   <= io_wr_go && lockon && za[7:0] == 8'h80;
    if (io_wr_go) begin
        ym_a0  <= za[0];
        ym_din <= zd;
        u_din  <= zd;
    end
    if (z_rst) begin
        u_md     <= 1'b1;
        u_rn     <= 1'b1;
        bank_off <= 20'd0;
    end
    else if (io_wr_go && za[7:6] == 2'b01 && has_bank) begin
        u_md     <= !zd[7];
        u_rn     <= zd[6];
        bank_off <= ctl_bank & bmask;
    end
end

localparam [25:0] CLK_HZ = 26'd50349600;
logic        nmi_en = 1'b0, nmi_p = 1'b0;
logic  [3:0] dac_lo = 4'd0;
logic  [9:0] dac = 10'd0;
logic [25:0] t8_acc = 26'd0;
logic  [4:0] nmi_w = 5'd0;
always_ff @(posedge clk) begin
    if (z_rst || !dfjail) begin
        nmi_en <= 1'b0;
        dac_lo <= 4'd0;
        dac    <= 10'd0;
        t8_acc <= 26'd0;
        nmi_w  <= 5'd0;
        nmi_p  <= 1'b0;
    end
    else begin
        if (io_wr_go && za[7:6] == 2'b01) nmi_en <= zd[7:6] == 2'b00;
        if (io_wr_go && za[7:0] == 8'h80) dac_lo <= zd[5:2];
        if (io_wr_go && za[7:0] == 8'h81) dac <= {zd[5:0], dac_lo};
        if (!pause) t8_acc <= (t8_acc + 26'd8000 >= CLK_HZ) ? t8_acc + 26'd8000 - CLK_HZ : t8_acc + 26'd8000;
        if (!pause && t8_acc + 26'd8000 >= CLK_HZ && nmi_en) begin nmi_p <= 1'b1; nmi_w <= 5'd31; end
        else if (nmi_w != 5'd0) nmi_w <= nmi_w - 5'd1;
        else nmi_p <= 1'b0;
    end
end

logic lrd_q = 1'b0;
wire  lrd = z_rd && ((z_io && (lockon ? za[7:0] == 8'hC0 : za[7:6] == 2'b11)) ||
                    (z_mem && !lockon && za == (fpoint ? 16'hE000 : 16'hE800)));
always_ff @(posedge clk) lrd_q <= lrd;
assign snd_rd = lrd && !lrd_q;

logic iack_q = 1'b0;
wire  z_iack = !z80_0_o.m1_n && !z80_0_o.iorq_n;
always_ff @(posedge clk) iack_q <= z_iack;
assign snd_iack = z_iack && !iack_q;

always_comb begin
    z80_0_i         = '0;
    z80_0_i.reset_n = !z_rst;
    z80_0_i.ce      = z_en;
    z80_0_i.wait_n  = 1'b1;
    z80_0_i.int_n   = !pbf;
    z80_0_i.nmi_n   = dfjail ? !nmi_p : lockon ? 1'b1 : !upd7759_0_o.drq;
    z80_0_i.di      = src1 == SRC_WIN ? win_byte : (src1 == SRC_ROM && mc8123) ? mc8123_0_o.dout : z_di;
end

always_comb begin
    mc8123_0_i     = '0;
    mc8123_0_i.en  = !za[15];
    mc8123_0_i.m1  = !z80_0_o.m1_n;
    mc8123_0_i.a   = za;
    mc8123_0_i.din = rom0_d;
    mc8123_0_i.vin = 1'b1;
end

always_comb begin
    okim6295_0_i          = '0;
    okim6295_0_i.reset    = z_rst || !lockon;
    okim6295_0_i.cen      = ce1;
    okim6295_0_i.pin7     = 1'b0;
    okim6295_0_i.wr       = oki_wr;
    okim6295_0_i.din      = u_din;
    okim6295_0_i.rom_data = smp_q;
    okim6295_0_i.rom_ok   = oki_ok;
end

always_comb begin
    ym2151_0_i        = '0;
    ym2151_0_i.rst    = reset;
    ym2151_0_i.ce     = ce4;
    ym2151_0_i.cs_n   = !ym_we;
    ym2151_0_i.we_n   = !ym_we;
    ym2151_0_i.rd_n   = 1'b1;
    ym2151_0_i.a0     = ym_we ? ym_a0 : 1'b1;    // status port (A0 = 1) outside a write: reads are at Z80 A0 = 1
    ym2151_0_i.din    = ym_din;
    ym2151_0_i.ic_n   = 1'b1;

    upd7759_0_i         = '0;
    upd7759_0_i.rst     = reset;
    upd7759_0_i.ce      = ce640;
    upd7759_0_i.md      = u_md;
    upd7759_0_i.reset_n = u_rn;
    upd7759_0_i.start   = 1'b1;
    upd7759_0_i.wr      = u_wr;
    upd7759_0_i.din     = u_din;
    upd7759_0_i.rom_ack = 1'b1;
    upd7759_0_i.rom_d   = 8'h00;
end

wire signed [16:0] ym_sum = $signed({ym2151_0_o.left[15], ym2151_0_o.left}) + $signed({ym2151_0_o.right[15], ym2151_0_o.right});
wire signed [28:0] ym_x   = {{12{ym_sum[16]}}, ym_sum};
wire signed [28:0] ym43   = (ym_x <<< 10) + (ym_x <<< 9) + (ym_x <<< 7) + (ym_x <<< 6) + (ym_x <<< 5) + ym_x;
wire signed [25:0] up_x   = {{10{upd7759_0_o.sample[15]}}, upd7759_0_o.sample};
wire signed [25:0] up48   = (up_x <<< 9) + (up_x <<< 8) + (up_x <<< 7) + (up_x <<< 6) + (up_x <<< 4) + (up_x <<< 2) +
                            (up_x <<< 1) + up_x;
wire signed [11:0] dac_s  = $signed({2'b00, dac}) - 12'sd512;
wire signed [35:0] oki_x  = 36'(okim6295_0_o.sample) * 36'sd13107;
wire signed [22:0] ym_h   = {{7{ym_sum[16]}}, ym_sum[16:1]};
wire signed [22:0] dac16  = {{7{dac_s[11]}}, dac_s, 4'd0};
wire signed [22:0] mix    = lockon ? ym_h + 23'(oki_x >>> 16) :
                            23'(ym43 >>> 12) + (dfjail ? dac16 : 23'(up48 >>> 4));

logic signed [15:0] mix_q = 16'sd0;
always_ff @(posedge clk)
    mix_q <= (mix > 23'sd32767) ? 16'sh7FFF : (mix < -23'sd32768) ? 16'sh8000 : mix[15:0];
assign audio = mix_q;

/* verilator lint_off UNUSED */
wire unused_snd = &{1'b0, smap, game_cfg[23:12], game_cfg[8:7], game_cfg[3:0], ym2151_0_o.irq_n, ym2151_0_o.sample_ce, ym2151_0_o.ovf, ym2151_0_o.ct1, ym2151_0_o.ct2,
                    upd7759_0_o.rom_req, upd7759_0_o.rom_a, upd7759_0_o.sample_ce, ram_o.b_q, mc8123_0_o.key_a,
                    mc8123_0_o.vout, okim6295_0_o.idle, okim6295_0_o.sample_ce};
/* verilator lint_on UNUSED */

endmodule
