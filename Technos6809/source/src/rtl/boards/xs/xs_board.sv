//============================================================================
//  xs_board - Xain'd Sleena / Solar Warrior and bootlegs
//  Copyright (C) 2026 Rodimus
//  Based on MAME xain.cpp (BSD-3-Clause, Carlos A. Lozano, Rob Rosenbrock, Phil Stroffolino)
//
//  RAM pool: 0 shared (A main, B sub / hiscore while paused), 1 sound, 2 background 1, 3 text, 4 background 0, 6 sprites,
//  7 palette. ROM readers: 0 main, 1 sub, 2 sound.
//============================================================================

module xs_board
(
    input  logic        clk,
    input  logic        reset,
    input  logic        pause,
    input  logic  [7:0] opt,
    input  logic [47:0] in_ports,

    output chip_pool_pkg::m6809_i_t m6809_0_i,
    input  chip_pool_pkg::m6809_o_t m6809_0_o,
    output chip_pool_pkg::m6809_i_t m6809_1_i,
    input  chip_pool_pkg::m6809_o_t m6809_1_o,
    output chip_pool_pkg::m6809_i_t m6809_2_i,
    input  chip_pool_pkg::m6809_o_t m6809_2_o,
    output chip_pool_pkg::mc68705p3_i_t mc68705p3_0_i,
    input  chip_pool_pkg::mc68705p3_o_t mc68705p3_0_o,
    output chip_pool_pkg::ym2203sv_i_t ym2203sv_0_i,
    input  chip_pool_pkg::ym2203sv_o_t ym2203sv_0_o,
    output chip_pool_pkg::ym2203sv_i_t ym2203sv_1_i,
    input  chip_pool_pkg::ym2203sv_o_t ym2203sv_1_o,

    output logic  [3:0][17:0] rom_a,
    input  logic  [3:0] [7:0] rom_d,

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

wire no_mcu = opt[0];

// ------------------------------------------------------------------ clocks: E 1.5 MHz = 32 clk, 6 MHz = 8, 3 MHz = 16
logic [4:0] div;
// the hiscore borrows the sub CPU's RAM port while paused: the CPUs go on once the sub CPU's own byte is back
logic [2:0] pause_q = '0;
always_ff @(posedge clk) pause_q <= {pause_q[1:0], pause};
wire        run   = !pause && pause_q == 3'd0;
wire        ce6m = run && div[2:0] == 3'd7;
wire        ce3m = run && div[3:0] == 4'd15;
always_ff @(posedge clk) begin
    if (reset)    div <= '0;
    else if (run) div <= div + 5'd1;
end
logic [7:0] mq, mq_r, cq, cq_r, sq, sq_r;
always_ff @(posedge clk) begin
    mq_r <= mq;
    cq_r <= cq;
    sq_r <= sq;
end

// Shared RAM: both CPUs can meet on one address in one clock, which is undefined in an M10K. The reader gets the byte being
// written; if both write, the main CPU's byte stays.
wire        sh_eq = pr_i[0].a_addr[12:0] == pr_i[0].b_addr[12:0];
logic       sh_a, sh_b;
logic [7:0] sh_ad, sh_bd;
wire  [7:0] sh_mq = sh_a ? sh_ad : pr_o[0].a_q;
wire  [7:0] sh_cq = sh_b ? sh_bd : pr_o[0].b_q;
always_ff @(posedge clk) begin
    sh_a  <= sh_eq && pr_i[0].b_we && !pr_i[0].a_we;
    sh_b  <= sh_eq && pr_i[0].a_we;
    sh_ad <= pr_i[0].b_d;
    sh_bd <= pr_i[0].a_d;
end

// ------------------------------------------------------------------ main CPU
wire [15:0] ma  = m6809_0_o.a;
wire  [7:0] md  = m6809_0_o.dout;
wire        mst = run && div == 5'd30 && m6809_0_o.drive;
wire        mwr = mst && !m6809_0_o.rw;
wire        mrd = mst && m6809_0_o.rw;
wire        io  = ma[15:4] == 12'h3A0;
logic [7:0] latch;
logic [8:0] sx0, sy0, sx1, sy1;
logic [2:0] pri;
logic       mbank, sbank, flip;
logic       nmi, firq, irq, sub_irq, snd_irq, vc3_q, vb_q;
wire        snd_rd, main_irq_w, sub_ack;
assign m6809_0_i.reset_n   = !reset;
assign m6809_0_i.halt_n    = 1'b1;
assign m6809_0_i.cen4      = 1'b0;
assign m6809_0_i.e         = div[4];
assign m6809_0_i.q         = div[4] ^ div[3];
assign m6809_0_i.nmi_n     = !nmi;
assign m6809_0_i.firq_n    = !firq;
assign m6809_0_i.irq_n     = !irq;
assign m6809_0_i.mrdy      = 1'b1;
assign m6809_0_i.dmabreq_n = 1'b1;
assign m6809_0_i.tsc       = 1'b0;
assign m6809_0_i.d         = mq_r;
assign rom_a[0] = {2'b00, ma[15] ? {1'b0, ma[14:0]} : {1'b1, mbank, ma[13:0]}};

always_ff @(posedge clk) begin
    vc3_q <= vid_o.vc[3];
    vb_q  <= vid_o.vblank;
    if (vid_o.vblank && !vb_q) nmi     <= 1'b1;
    if (vid_o.vc[3] && !vc3_q) firq    <= 1'b1;
    if (main_irq_w)            irq     <= 1'b1;
    if (sub_ack)               sub_irq <= 1'b0;
    if (snd_rd)                snd_irq <= 1'b0;
    if (mwr && io) begin
        case (ma[3:0])
            4'h0:    sx1[7:0] <= md;
            4'h1:    sx1[8]   <= md[0];
            4'h2:    sy1[7:0] <= md;
            4'h3:    sy1[8]   <= md[0];
            4'h4:    sx0[7:0] <= md;
            4'h5:    sx0[8]   <= md[0];
            4'h6:    sy0[7:0] <= md;
            4'h7:    sy0[8]   <= md[0];
            4'h8:    begin latch <= md; snd_irq <= 1'b1; end
            4'h9:    nmi      <= 1'b0;
            4'hA:    firq     <= 1'b0;
            4'hB:    irq      <= 1'b0;
            4'hC:    sub_irq  <= 1'b1;
            4'hD:    flip     <= md[0];
            4'hF:    {mbank, pri} <= md[3:0];
            default: ;
        endcase
    end
    if (reset) begin
        {nmi, firq, irq, sub_irq, snd_irq} <= '0;
        {sx0, sy0, sx1, sy1, pri, mbank, flip, latch} <= '0;
    end
end

always_comb begin
    vid_i      = '0;
    vid_i.sx0  = sx0;
    vid_i.sy0  = sy0;
    vid_i.sx1  = sx1;
    vid_i.sy1  = sy1;
    vid_i.pri  = pri;
    vid_i.flip = flip;
end

// ------------------------------------------------------------------ MC68705P5: PB1 = take the CPU's byte, PB2 = give one
logic       host_f, mcu_f, pb1_q, pb2_q;
logic [7:0] host_l, mcu_l;
logic [4:0] mrst;
wire  [7:0] pb     = mc68705p3_0_o.pb_out | ~mc68705p3_0_o.pb_ddr;
wire  [7:0] pa_drv = pb[1] ? 8'hFF : host_l;
always_ff @(posedge clk) begin
    pb1_q <= pb[1];
    pb2_q <= pb[2];
    if (pb[1] && !pb1_q) host_f <= 1'b0;
    if (!pb[2])          mcu_f  <= 1'b1;
    if (!pb[2] && pb2_q) mcu_l  <= mc68705p3_0_o.pa_out & pa_drv;
    if (mrd && io && ma[3:0] == 4'h4) mcu_f <= 1'b0;
    if (mwr && io && ma[3:0] == 4'hE) begin
        host_l <= md;
        host_f <= 1'b1;
    end
    if (mrst != 5'd0 && ce3m) mrst <= mrst - 5'd1;
    if (mrd && io && ma[3:0] == 4'h6) mrst <= 5'd31;
    if (reset || mrst != 5'd0) {host_f, mcu_f} <= '0;
    if (reset) begin
        mrst   <= '0;
        host_l <= '1;
        mcu_l  <= '1;
        {pb1_q, pb2_q} <= '1;
    end
end
assign mc68705p3_0_i.reset    = reset || no_mcu || mrst != 5'd0;
assign mc68705p3_0_i.ce_4m    = ce3m;
assign mc68705p3_0_i.irq_n    = !host_f;
assign mc68705p3_0_i.pa_in    = pa_drv;
assign mc68705p3_0_i.pb_in    = 8'hFF;
assign mc68705p3_0_i.pc_in    = {6'h3F, !mcu_f, host_f};
assign mc68705p3_0_i.rom_wr   = 1'b0;
assign mc68705p3_0_i.rom_addr = '0;
assign mc68705p3_0_i.rom_data = '0;
assign mc68705p3_0_i.pd_in    = 8'hFF;
assign mc68705p3_0_i.an_in    = '1;

wire cs_ram = ma[15:13] == 3'd0;
wire cs_txt = ma[15:11] == 5'b0010_0;
wire cs_bg1 = ma[15:11] == 5'b0010_1;
wire cs_bg0 = ma[15:11] == 5'b0011_0;
wire cs_spr = ma[15:9] == 7'b0011_100;
wire cs_pal = ma[15:10] == 6'b0011_11;
always_comb begin
    if      (ma[15:14] != 2'd0) mq = rom_d[0];
    else if (cs_ram)   mq = sh_mq;
    else if (cs_txt)   mq = pr_o[3].a_q;
    else if (cs_bg1)   mq = pr_o[2].a_q;
    else if (cs_bg0)   mq = pr_o[4].a_q;
    else if (cs_spr)   mq = pr_o[6].a_q;
    else if (io) begin
        case (ma[3:0])
            4'h0:    mq = in_ports[7:0];
            4'h1:    mq = in_ports[15:8];
            4'h2:    mq = in_ports[23:16];
            4'h3:    mq = in_ports[31:24];
            4'h4:    mq = no_mcu ? 8'hFF : mcu_l;
            4'h5:    mq = {in_ports[39:38], vid_o.vblank, !host_f || no_mcu, !mcu_f || no_mcu, in_ports[34:32]};
            default: mq = 8'hFF;
        endcase
    end
    else mq = 8'hFF;
end

// ------------------------------------------------------------------ sub CPU
wire [15:0] ca  = m6809_1_o.a;
wire  [7:0] cdo = m6809_1_o.dout;
wire        cwr = run && div == 5'd30 && m6809_1_o.drive && !m6809_1_o.rw;
assign rom_a[1]   = {2'b01, ca[15] ? {1'b0, ca[14:0]} : {1'b1, sbank, ca[13:0]}};
assign rom_a[3]   = '0;
assign main_irq_w = cwr && ca == 16'h2000;
assign sub_ack    = cwr && ca == 16'h2800;
assign cq         = ca[15:14] != 2'd0 ? rom_d[1] : ca[15:13] == 3'd0 ? sh_cq : 8'hFF;
assign m6809_1_i.reset_n   = !reset;
assign m6809_1_i.halt_n    = 1'b1;
assign m6809_1_i.cen4      = 1'b0;
assign m6809_1_i.e         = div[4];
assign m6809_1_i.q         = div[4] ^ div[3];
assign m6809_1_i.nmi_n     = 1'b1;
assign m6809_1_i.firq_n    = 1'b1;
assign m6809_1_i.irq_n     = !sub_irq;
assign m6809_1_i.mrdy      = 1'b1;
assign m6809_1_i.dmabreq_n = 1'b1;
assign m6809_1_i.tsc       = 1'b0;
assign m6809_1_i.d         = cq_r;
always_ff @(posedge clk) begin
    if (cwr && ca == 16'h3000) sbank <= cdo[0];
    if (reset) sbank <= 1'b0;
end

// ------------------------------------------------------------------ sound CPU
wire [15:0] sa    = m6809_2_o.a;
wire  [7:0] sdo   = m6809_2_o.dout;
wire        s_end = ce6m && m6809_2_o.e && !m6809_2_o.q && m6809_2_o.drive;
wire        s_wr  = s_end && !m6809_2_o.rw;
assign rom_a[2] = {3'b100, sa[14:0]};
assign snd_rd   = s_end && m6809_2_o.rw && sa == 16'h1000;
assign sq       = sa[15] ? rom_d[2] : sa[15:11] == 5'd0 ? pr_o[1].a_q : sa == 16'h1000 ? latch : 8'hFF;
assign m6809_2_i.reset_n   = !reset;
assign m6809_2_i.halt_n    = 1'b1;
assign m6809_2_i.cen4      = ce6m;
assign m6809_2_i.e         = 1'b0;
assign m6809_2_i.q         = 1'b0;
assign m6809_2_i.nmi_n     = 1'b1;
assign m6809_2_i.firq_n    = ym2203sv_0_o.irq_n;
assign m6809_2_i.irq_n     = !snd_irq;
assign m6809_2_i.mrdy      = 1'b1;
assign m6809_2_i.dmabreq_n = 1'b1;
assign m6809_2_i.tsc       = 1'b0;
assign m6809_2_i.d         = sq_r;

assign ym2203sv_0_i.rst    = reset;
assign ym2203sv_0_i.ce     = ce3m;
assign ym2203sv_0_i.ic_n   = 1'b1;
assign ym2203sv_0_i.cs_n   = !(s_wr && sa[15:1] == 15'h1400);
assign ym2203sv_0_i.we_n   = !(s_wr && sa[15:1] == 15'h1400);
assign ym2203sv_0_i.rd_n   = 1'b1;
assign ym2203sv_0_i.a0     = sa[0];
assign ym2203sv_0_i.din    = sdo;
assign ym2203sv_0_i.ioa_in = 8'hFF;
assign ym2203sv_0_i.iob_in = 8'hFF;
assign ym2203sv_1_i.rst    = reset;
assign ym2203sv_1_i.ce     = ce3m;
assign ym2203sv_1_i.ic_n   = 1'b1;
assign ym2203sv_1_i.cs_n   = !(s_wr && sa[15:1] == 15'h1800);
assign ym2203sv_1_i.we_n   = !(s_wr && sa[15:1] == 15'h1800);
assign ym2203sv_1_i.rd_n   = 1'b1;
assign ym2203sv_1_i.a0     = sa[0];
assign ym2203sv_1_i.din    = sdo;
assign ym2203sv_1_i.ioa_in = 8'hFF;
assign ym2203sv_1_i.iob_in = 8'hFF;

// SSG 0.50, FM 0.40 each; the SSG's DC level is taken out
wire signed [16:0] fm   = {ym2203sv_0_o.fm[15], ym2203sv_0_o.fm} + {ym2203sv_1_o.fm[15], ym2203sv_1_o.fm};
wire signed [25:0] fm_g = fm * 9'sd102;
wire        [16:0] ssg  = {3'd0, ym2203sv_0_o.ssg_a} + {3'd0, ym2203sv_0_o.ssg_b} + {3'd0, ym2203sv_0_o.ssg_c}
                        + {3'd0, ym2203sv_1_o.ssg_a} + {3'd0, ym2203sv_1_o.ssg_b} + {3'd0, ym2203sv_1_o.ssg_c};
logic signed [30:0] ssg_dc;
logic         [8:0] dc_n;
wire signed [19:0] ssg_x = $signed({4'd0, ssg[16:1]}) - {ssg_dc[30], ssg_dc[30:12]};
logic signed [20:0] mix;
always_ff @(posedge clk) begin
    if (ce3m) begin
        dc_n <= dc_n + 9'd1;
        if (dc_n == '0) ssg_dc <= ssg_dc + {{11{ssg_x[19]}}, ssg_x};
    end
    mix   <= {{3{fm_g[25]}}, fm_g[25:8]} + {ssg_x[19], ssg_x};
    audio <= mix > 21'sd32767 ? 16'sd32767 : mix < -21'sd32768 ? -16'sd32768 : mix[15:0];
    if (reset) begin
        ssg_dc <= '0;
        dc_n   <= '0;
    end
end

// ------------------------------------------------------------------ RAM pool
always_comb begin
    pr_i = '0;
    pr_i[0].a_addr = {3'd0, ma[12:0]};
    pr_i[0].a_d    = md;
    pr_i[0].a_we   = mwr && cs_ram;
    pr_i[0].b_addr = {3'd0, pause ? hs_address[12:0] : ca[12:0]};
    pr_i[0].b_d    = pause ? hs_data_in : cdo;
    pr_i[0].b_we   = pause ? hs_write : cwr && ca[15:13] == 3'd0 && !(mwr && cs_ram && ma[12:0] == ca[12:0]);
    pr_i[1].a_addr = {5'd0, sa[10:0]};
    pr_i[1].a_d    = sdo;
    pr_i[1].a_we   = s_wr && sa[15:11] == 5'd0;
    pr_i[2].a_addr = {5'd0, ma[10:0]};
    pr_i[2].a_d    = md;
    pr_i[2].a_we   = mwr && cs_bg1;
    pr_i[3].a_addr = {5'd0, ma[10:0]};
    pr_i[3].a_d    = md;
    pr_i[3].a_we   = mwr && cs_txt;
    pr_i[4].a_addr = {5'd0, ma[10:0]};
    pr_i[4].a_d    = md;
    pr_i[4].a_we   = mwr && cs_bg0;
    pr_i[6].a_addr = {7'd0, ma[8:0]};
    pr_i[6].a_d    = md;
    pr_i[6].a_we   = mwr && cs_spr;
    pr_i[7].a_addr = {6'd0, ma[9:0]};
    pr_i[7].a_d    = md;
    pr_i[7].a_we   = mwr && cs_pal;
end
assign hs_data_out = pr_o[0].b_q;

endmodule
