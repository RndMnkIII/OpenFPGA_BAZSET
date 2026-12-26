//  Copyright (C) 2026 Rodimus
//  Based on MAME segas16a.cpp (Aaron Giles, BSD-3-Clause)

module s16a_sound
#(
    parameter bit DAC_RESET_FF = 1'b0
)
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    input  logic [39:0] game_cfg,

    input  logic  [7:0] latch,
    input  logic        nmi,
    output logic        ack,

    output chip_pool_pkg::z80r_i_t         z80_0_i,
    input  chip_pool_pkg::z80r_o_t         z80_0_o,
    output chip_pool_pkg::sega_decrypt_i_t sega_decrypt_0_i,
    input  chip_pool_pkg::sega_decrypt_o_t sega_decrypt_0_o,
    output chip_pool_pkg::ym2151_i_t         ym2151_0_i,
    input  chip_pool_pkg::ym2151_o_t         ym2151_0_o,
    output chip_pool_pkg::mcs48_i_t        mcs48_0_i,
    input  chip_pool_pkg::mcs48_o_t        mcs48_0_o,
    output chip_pool_pkg::t8243_i_t        t8243_0_i,
    input  chip_pool_pkg::t8243_o_t        t8243_0_o,

    output logic [14:0] rom0_a,
    input  logic  [7:0] rom0_d,
    output logic  [9:0] rom1_a,
    input  logic  [7:0] rom1_d,

    output logic        smp_en,
    output logic [16:0] smp_a,
    input  logic  [7:0] smp_q,
    input  logic        smp_rdy,

    output ram_pool_pkg::pram_i_t ram_i,
    input  ram_pool_pkg::pram_o_t ram_o,

    output logic signed [15:0] audio
);

wire       has7751 = game_cfg[8];
wire       zcrypt  = game_cfg[9];
wire [2:0] nroms_c = game_cfg[12:10];
wire [2:0] nroms   = (nroms_c == 3'd0 || nroms_c > 3'd4) ? 3'd4 : nroms_c;
wire [4:0] zchip   = zcrypt ? game_cfg[20:16] : 5'd0;

localparam [16:0] CE_DEN   = 17'd62937;
localparam [16:0] CE_4M    = 17'd5000;
localparam [16:0] CE_6M    = 17'd7500;

logic [16:0] acc4 = 17'd0, acc6 = 17'd0;
logic        ce4 = 1'b0, ce6 = 1'b0;

always_ff @(posedge clk) begin
    ce4    <= 1'b0;
    ce6    <= 1'b0;
    if (!pause) begin
        if (acc4 >= CE_DEN - CE_4M) begin
            acc4   <= acc4 - (CE_DEN - CE_4M);
            ce4    <= 1'b1;
        end
        else acc4 <= acc4 + CE_4M;
        if (acc6 >= CE_DEN - CE_6M) begin
            acc6 <= acc6 - (CE_DEN - CE_6M);
            ce6  <= 1'b1;
        end
        else acc6 <= acc6 + CE_6M;
    end
end

wire [15:0] za     = z80_0_o.a;
wire        z_io   = !z80_0_o.iorq_n && z80_0_o.m1_n;
wire        z_mem  = !z80_0_o.mreq_n && z80_0_o.rfsh_n;
wire        z_rd   = !z80_0_o.rd_n;
wire        z_wr   = !z80_0_o.wr_n;
wire        z_ram  = za[15:11] == 5'b11111;

localparam [2:0] SRC_FF = 3'd0, SRC_ROM = 3'd1, SRC_RAM = 3'd2, SRC_LATCH = 3'd3, SRC_YM = 3'd4;
logic [2:0] src0, src1 = SRC_FF, src2 = SRC_FF;

always_comb begin
    if (z_io)                 src0 = (za[7:6] == 2'b11) ? SRC_LATCH : (za[7:6] == 2'b00 && za[0]) ? SRC_YM : SRC_FF;
    else if (!za[15])         src0 = SRC_ROM;
    else if (za == 16'hE800)  src0 = SRC_LATCH;
    else if (z_ram)           src0 = SRC_RAM;
    else                      src0 = SRC_FF;
end

logic [15:0] dec_a = 16'd0;
logic        dec_op = 1'b0;
logic  [7:0] ram_q2 = 8'hFF, z_di = 8'hFF;

always_ff @(posedge clk) begin
    src1   <= src0;
    src2   <= src1;
    dec_a  <= za;
    dec_op <= !z80_0_o.m1_n;
    ram_q2 <= ram_o.a_q;
    case (src2)
        SRC_ROM:   z_di <= sega_decrypt_0_o.dout;
        SRC_RAM:   z_di <= ram_q2;
        SRC_LATCH: z_di <= latch;
        SRC_YM:    z_di <= ym2151_0_o.dout;
        default:   z_di <= 8'hFF;
    endcase
end

assign rom0_a = za[14:0];

always_comb begin
    sega_decrypt_0_i      = '0;
    sega_decrypt_0_i.chip = zchip;
    sega_decrypt_0_i.op   = dec_op;
    sega_decrypt_0_i.a    = dec_a;
    sega_decrypt_0_i.din  = rom0_d;
end

always_comb begin
    ram_i        = '0;
    ram_i.a_addr = {5'd0, za[10:0]};
    ram_i.a_d    = z80_0_o.dout;
    ram_i.a_we   = z_mem && z_wr && z_ram;
end

wire  io_wr = z_io && z_wr;
logic io_wr_q = 1'b0, io_wr_qq = 1'b0;
wire  io_wr_go = io_wr_q && !io_wr_qq;

logic       ym_we = 1'b0, ym_a0 = 1'b0;
logic [7:0] ym_din = 8'd0;
logic [2:0] n_sel = 3'd0;
logic [2:0] n_bank = 3'd0;

always_ff @(posedge clk) begin
    io_wr_q  <= io_wr;
    io_wr_qq <= io_wr_q;
    ym_we    <= io_wr_go && za[7:6] == 2'b00;
    if (io_wr_go) begin
        ym_a0  <= za[0];
        ym_din <= z80_0_o.dout;
    end
    if (reset) begin
        n_sel  <= 3'd0;
        n_bank <= 3'd0;
    end
    else if (io_wr_go && za[7:6] == 2'b10 && has7751) begin
        n_sel     <= z80_0_o.dout[7:5];
        n_bank[0] <= z80_0_o.dout[0];
        n_bank[1] <= (!z80_0_o.dout[2] && nroms >= 3'd2) || (!z80_0_o.dout[4] && nroms >= 3'd4);
        n_bank[2] <= (!z80_0_o.dout[3] && nroms >= 3'd3) || (!z80_0_o.dout[4] && nroms >= 3'd4);
    end
end

logic ack_r = 1'b0;
always_ff @(posedge clk)
    ack_r <= z_rd && ((z_io && za[7:6] == 2'b11) || (z_mem && za == 16'hE800));
assign ack = ack_r;

logic nmi_arm = 1'b0;
always_ff @(posedge clk)
    if (reset)     nmi_arm <= 1'b0;
    else if (!nmi) nmi_arm <= 1'b1;

always_comb begin
    z80_0_i         = '0;
    z80_0_i.reset_n = !reset;
    z80_0_i.ce      = ce4;
    z80_0_i.wait_n  = 1'b1;
    z80_0_i.int_n   = 1'b1;
    z80_0_i.nmi_n   = !nmi || !nmi_arm;
    z80_0_i.di      = z_di;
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
end

logic smp_rdy_q = 1'b0;
always_ff @(posedge clk) smp_rdy_q <= smp_rdy;

wire n_rst_n = !reset && has7751 && ym2151_0_o.ct1;
wire n_stall = !mcs48_0_o.rd_n && !smp_rdy_q;

logic [3:0] n_owe = 4'd0;
logic [1:0] n_gap = 2'd0;
wire        n_en  = has7751 && !n_stall && (ce6 || (n_owe != 4'd0 && n_gap == 2'd3 && !pause));

always_ff @(posedge clk) begin
    if (!n_rst_n) n_owe <= 4'd0;
    else if (ce6 && n_stall) begin
        if (n_owe != 4'd15) n_owe <= n_owe + 4'd1;
    end
    else if (!ce6 && n_en) n_owe <= n_owe - 4'd1;
    if (n_en)                n_gap <= 2'd0;
    else if (n_gap != 2'd3)  n_gap <= n_gap + 2'd1;
end

logic [3:0] p4_pin = 4'h0, p5_pin = 4'h0, p6_pin = 4'h0, p7_pin = 4'h0;
always_ff @(posedge clk) begin
    p4_pin <= t8243_0_o.p4;
    p5_pin <= t8243_0_o.p5;
    p6_pin <= t8243_0_o.p6;
    p7_pin <= t8243_0_o.p7;
end

always_comb begin
    mcs48_0_i         = '0;
    mcs48_0_i.reset_n = n_rst_n;
    mcs48_0_i.xtal_en = n_en;
    mcs48_0_i.int_n   = ym2151_0_o.ct2;
    mcs48_0_i.t0      = 1'b0;
    mcs48_0_i.t1      = 1'b0;
    mcs48_0_i.p1_in   = mcs48_0_o.p1;
    mcs48_0_i.p2_in   = {{1'b1, n_sel} & mcs48_0_o.p2[7:4],
                         t8243_0_o.p2_en ? t8243_0_o.p2 : mcs48_0_o.p2[3:0]};
    mcs48_0_i.db      = smp_q;
    mcs48_0_i.pmem_d  = rom1_d;

    t8243_0_i         = '0;
    t8243_0_i.reset_n = !reset;
    t8243_0_i.clk_en  = n_en;
    t8243_0_i.cs_n    = !has7751;
    t8243_0_i.prog_n  = mcs48_0_o.prog_n;
    t8243_0_i.p2      = mcs48_0_o.p2[3:0];
    t8243_0_i.p4      = p4_pin;
    t8243_0_i.p5      = p5_pin;
    t8243_0_i.p6      = p6_pin;
    t8243_0_i.p7      = p7_pin;
end

logic [7:0] dac_q = 8'h80;
always_ff @(posedge clk)
    if (reset)             dac_q <= DAC_RESET_FF ? 8'hFF : 8'h80;
    else if (n_rst_n)      dac_q <= mcs48_0_o.p1;
    else if (DAC_RESET_FF) dac_q <= 8'hFF;

// registered: changes only at an 8243 write or a command write, never during the BUS read
logic [16:0] smp_a_q = 17'd0;
always_ff @(posedge clk) smp_a_q <= {n_bank, t8243_0_o.p7[1:0], t8243_0_o.p6, t8243_0_o.p5, t8243_0_o.p4};

assign rom1_a = mcs48_0_o.pmem_a[9:0];
assign smp_en = has7751 && !reset;
assign smp_a  = smp_a_q;

wire signed [16:0] ym_sum = $signed({ym2151_0_o.left[15], ym2151_0_o.left}) + $signed({ym2151_0_o.right[15], ym2151_0_o.right});
wire signed [28:0] ym_x   = {{12{ym_sum[16]}}, ym_sum};
wire signed [28:0] ym43   = (ym_x <<< 10) + (ym_x <<< 9) + (ym_x <<< 7) + (ym_x <<< 6) + (ym_x <<< 5) + ym_x;
wire signed  [8:0] dac    = has7751 ? $signed({1'b0, dac_q} - 9'd128) : 9'sd0;
wire signed [19:0] dac_x  = {{11{dac[8]}}, dac};
wire signed [19:0] dac40  = (dac_x <<< 10) + (dac_x <<< 9) + (dac_x <<< 6) + (dac_x <<< 5) + (dac_x <<< 2) +
                            (dac_x <<< 1);
wire signed [17:0] ym50   = $signed({ym_sum[16], ym_sum}) >>> 1;
wire signed [17:0] mix    = has7751 ? 18'(ym43 >>> 12) + 18'(dac40 >>> 4) : ym50;

logic signed [15:0] mix_q = 16'sd0;
always_ff @(posedge clk)
    mix_q <= (mix > 18'sd32767) ? 16'sh7FFF : (mix < -18'sd32768) ? 16'sh8000 : mix[15:0];
assign audio = mix_q;

/* verilator lint_off UNUSED */
wire unused_snd = &{1'b0, game_cfg[39:21], game_cfg[15:13], game_cfg[7:0], ym2151_0_o.irq_n, ym2151_0_o.sample_ce, ym2151_0_o.ovf, mcs48_0_o.pmem_a[11:10],
                    mcs48_0_o.wr_n, mcs48_0_o.ale, mcs48_0_o.db, mcs48_0_o.db_dir, t8243_0_o.p4_en, t8243_0_o.p5_en,
                    t8243_0_o.p6_en, t8243_0_o.p7_en, ram_o.b_q};
/* verilator lint_on UNUSED */

endmodule
