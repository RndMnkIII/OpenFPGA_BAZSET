//============================================================================
//  toaplan_scu - Toaplan SCU sprite generator (512 sprites, 16 x 16 x 4 bpp)
//  Copyright (C) 2026 Rodimus
//
//  SPDX-License-Identifier: BSD-3-Clause
//  Based on MAME src/mame/toaplan/toaplan_scu.cpp (Quench, BSD-3-Clause)
//  No schematic: a line ends when its time is up (late); the chip's own per-line limit is unknown.
//
//  Host: h_a = word 0-7FF of sprite RAM, h_we per byte ([1] = D15-8), written in the clock h_we is high; h_q one clock
//  after h_a. Hold the host off while busy. Sprite RAM (outside, 4K x 16, one clock to q): 000-7FF live, 800-FFF the copy
//  drawn. copy = start of vblank: live -> drawn copy (4,096 clocks, busy).
//  Sprite: 0 code 10-0, 1 {priority 11-10, flip y 9, flip x 8, colour 5-0}, 2 x 15-7, 3 y 15-7 (100 = off). Priority 0 is
//  not drawn. Shown at x - xofs (- xofs_f when flipped in x), y - 16.
//  Pattern row = 8 bytes at base + code * 128 + y * 8: planes 3 (most significant), 2, 1, 0 left half, then right half.
//  The highest sprite number owns a pixel. lb_d = {1, priority * 4 + 1, colour, pixel}; the caller clears the line buffer.
//  mirror: the caller shows the buffer mirrored 180 degrees (320 x 240) but these sprites must not be mirrored.
//============================================================================
module toaplan_scu
(
    input  logic        clk,
    input  logic        reset,

    input  logic [10:0] h_a,
    input  logic  [1:0] h_we,
    input  logic [15:0] h_d,
    output logic [15:0] h_q,
    input  logic        copy,
    output logic        busy,

    output logic [11:0] ha_a,
    output logic  [1:0] ha_we,
    output logic [15:0] ha_d,
    input  logic [15:0] ha_q,
    output logic [11:0] ra_a,
    input  logic [15:0] ra_q,

    input  logic  [5:0] xofs,
    input  logic  [5:0] xofs_f,
    input  logic        mirror,
    input  logic [24:0] base,

    input  logic        ls,
    input  logic  [8:0] ly,

    output logic        rr_req,
    output logic [24:0] rr_addr,
    input  logic        rr_gnt,
    input  logic        rr_rdy,
    input  logic [63:0] rr_q,

    output logic  [8:0] lb_a,
    output logic        lb_we,
    output logic [14:0] lb_d,
    input  logic        lb_q,
    output logic        late
);

//--------------------------------------------------------------------------- host, copy
logic [10:0] ci;
logic        cph;
assign h_q = ha_q;
always_comb begin
    ha_a  = {1'b0, h_a};
    ha_d  = h_d;
    ha_we = h_we;
    if (busy) begin
        ha_a  = {cph, ci};
        ha_d  = ha_q;
        ha_we = {2{cph}};
    end
end
always_ff @(posedge clk) begin
    if (busy) begin
        cph <= !cph;
        if (cph) begin
            ci <= ci + 11'd1;
            if (ci == 11'h7FF) busy <= 1'b0;
        end
    end else if (copy) begin busy <= 1'b1; ci <= 11'd0; cph <= 1'b0; end
    if (reset) begin busy <= 1'b0; ci <= 11'd0; cph <= 1'b0; end
end

//--------------------------------------------------------------------------- scan 511 -> 0
localparam logic [2:0] S_IDLE = 3'd0, S_DRAIN = 3'd1, S_Y = 3'd2, S_AT = 3'd3, S_X = 3'd4, S_CD = 3'd5, S_REQ = 3'd6,
                       S_GNT = 3'd7;
logic  [2:0] st;
logic  [8:0] n, y;
logic  [3:0] row;
logic  [9:0] att;                                   // {priority, flip y, flip x, colour}
logic [10:0] code_r;
logic        hold;                                  // first clock of S_REQ: the code word is on ra_q
logic  [9:0] sx;
logic        want;

logic  [1:0] qw, qd, qr;
logic  [2:0] qn, fly;
logic  [3:0] q_got, q_fx;
logic  [3:0][9:0] q_x;
logic  [3:0][5:0] q_clr;
logic  [3:0][1:0] q_pri;
logic  [3:0][63:0] q_px;
logic        d_pop;

always_comb begin
    case (st)
        S_AT:    ra_a = {1'b1, n, 2'd1};
        S_X:     ra_a = {1'b1, n, 2'd2};
        S_CD:    ra_a = {1'b1, n, 2'd0};
        S_REQ:   ra_a = {1'b1, n, 2'd0};
        default: ra_a = {1'b1, n, 2'd3};
    endcase
end

wire  [8:0] sy    = ra_q[15:7];
wire  [9:0] top   = mirror ? 10'd240 - {1'b0, sy} : {1'b0, sy} - 10'd16;
wire  [9:0] dy    = {1'b0, y} - top;
wire        on_y  = sy != 9'h100 && dy[9:4] == 6'd0;                          // in S_AT: ra_q = y word
wire        fxi   = ra_q[8] ^ mirror;                                         // in S_X: ra_q = attribute
wire  [9:0] xs    = {1'b0, ra_q[15:7]} - {4'd0, xofs} - (att[6] ? {4'd0, xofs_f} : 10'd0);   // in S_CD: ra_q = x word
wire  [9:0] xm    = mirror ? 10'd304 - xs : xs;
wire        on_x  = xm[9] ? xm > 10'h3F0 : xm < 10'd320;
wire [10:0] code  = (st == S_REQ && hold) ? ra_q[10:0] : code_r;
wire        push  = st == S_GNT && rr_gnt;
assign rr_req  = st == S_REQ && qn != 3'd4;
assign rr_addr = base + {7'd0, code, row, 3'd0};

always_ff @(posedge clk) begin
    late <= 1'b0;
    if (rr_rdy && fly != 3'd0) begin q_px[qd] <= rr_q; q_got[qd] <= 1'b1; qd <= qd + 2'd1; end
    fly <= fly + {2'd0, rr_gnt && want} - {2'd0, rr_rdy && fly != 3'd0};
    qn  <= qn + {2'd0, push} - {2'd0, d_pop};
    if (d_pop) begin q_got[qr] <= 1'b0; qr <= qr + 2'd1; end
    if (push) begin
        q_x[qw] <= sx; q_clr[qw] <= att[5:0]; q_pri[qw] <= att[9:8]; q_fx[qw] <= att[7];
        qw <= qw + 2'd1;
    end
    if (rr_req) want <= 1'b1;
    else if (rr_gnt) want <= 1'b0;
    case (st)
        S_Y:  st <= S_AT;
        S_AT: begin
            row <= dy[3:0];
            if (on_y) st <= S_X;
            else begin n <= n - 9'd1; st <= n == 9'd0 ? S_IDLE : S_Y; end
        end
        S_X: begin
            att <= {ra_q[11:10], fxi, ra_q[8], ra_q[5:0]};
            row <= row ^ {4{ra_q[9] ^ mirror}};
            if (ra_q[11:10] != 2'd0) st <= S_CD;
            else begin n <= n - 9'd1; st <= n == 9'd0 ? S_IDLE : S_Y; end
        end
        S_CD: begin
            sx   <= xm;
            hold <= 1'b1;
            if (on_x) st <= S_REQ;
            else begin n <= n - 9'd1; st <= n == 9'd0 ? S_IDLE : S_Y; end
        end
        S_REQ: begin
            hold <= 1'b0;
            if (qn != 3'd4) st <= S_GNT;
        end
        S_GNT: if (rr_gnt) begin n <= n - 9'd1; st <= n == 9'd0 ? S_IDLE : S_Y; end
        S_DRAIN: if (fly == 3'd0 && !want) begin
            qw <= 2'd0; qd <= 2'd0; qr <= 2'd0; qn <= 3'd0; q_got <= 4'd0;
            n <= 9'd511; st <= S_Y;
        end
        default: ;
    endcase
    if (st == S_REQ && hold) code_r <= ra_q[10:0];
    if (ls) begin
        y    <= ly;
        late <= st != S_IDLE || qn != 3'd0;
        st   <= S_DRAIN;
    end
    if (reset) begin
        st <= S_IDLE; qw <= 2'd0; qd <= 2'd0; qr <= 2'd0; qn <= 3'd0; fly <= 3'd0; q_got <= 4'd0; want <= 1'b0; n <= 9'd0;
        hold <= 1'b0;
    end
end

//--------------------------------------------------------------------------- draw: read "taken", then write
logic  [3:0] px;
logic        ph;
wire         d_on = st != S_DRAIN && !ls && qn != 3'd0 && q_got[qr];
wire  [63:0] w    = q_px[qr];
wire   [3:0] cx   = px ^ {4{q_fx[qr]}};                               // pixel in the pattern, 0 = left
wire   [2:0] b    = ~cx[2:0];
wire   [3:0] pix  = {w[{cx[3], 2'd0, b}], w[{cx[3], 2'd1, b}], w[{cx[3], 2'd2, b}], w[{cx[3], 2'd3, b}]};
wire   [9:0] x    = q_x[qr] + {6'd0, px};
wire         rmw  = !x[9] && x[8:0] < 9'd320 && pix != 4'd0;
wire         step = !rmw || ph;
assign lb_a  = x[8:0];
assign lb_d  = {1'b1, q_pri[qr], 2'b01, q_clr[qr], pix};
assign lb_we = d_on && rmw && ph && !lb_q;
assign d_pop = d_on && step && px == 4'd15;
always_ff @(posedge clk) begin
    if (!d_on) begin px <= 4'd0; ph <= 1'b0; end
    else begin
        ph <= rmw && !ph;
        if (step) px <= px + 4'd1;
    end
end

endmodule
