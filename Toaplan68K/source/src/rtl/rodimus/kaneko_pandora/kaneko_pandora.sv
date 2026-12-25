//============================================================================
//  kaneko_pandora - Kaneko PX79C480FP-3 "Pandora" sprite generator (512 sprites, 16 x 16 x 4 bpp)
//  Copyright (C) 2026 Rodimus
//
//  SPDX-License-Identifier: BSD-3-Clause
//  Based on MAME src/mame/kaneko/kan_pand.cpp (David Haywood, Luca Elia, BSD-3-Clause)
//
//  The chip draws into two 256 x 256 frame buffers. This one draws a line at a time from a copy of the sprite list taken
//  at vblank: the same picture for a game that clears the buffer every frame. "No clear" (sprite trails) is not here.
//
//  Host: h_a = byte 000-FFF of sprite RAM, h_we / h_d; h_q one clock after h_a.
//  RAM (outside, one clock to q): live 4K x 8 (port A host, port B copy), lh / ll 1K x 16 list, lx 512 x 8 list x7-0.
//  Sprite (8 bytes): 3 {colour 7-4, relative 2, y8 1, x8 0}, 4 x, 5 y, 6 code 7-0, 7 {flip x, flip y, code 13-8}.
//  Relative: x / y are added to the previous sprite's. copy = start of vblank: 7 clocks per sprite.
//  List word n: {y, x8, flip x, flip y, colour}; word 512 + n: {00, code}.
//  Pattern = 128 bytes at base + code * 128, four 8 x 8 tiles (left / right, top / bottom), 4 bytes per row, left pixel in
//  the high nibble. A line needs one 8-byte row per 8 pixels. fmt = 1 is the SemiCom boards' order (their copy of the
//  chip): the 16 pixels of a line are spread over both rows, so both are always read. Later sprites cover earlier ones;
//  pixel 0 is transparent. Codes past the end of the pattern ROM (banks x 256 KB) wrap around.
//  ls / ly: draw line ly into the line buffer (lb_d = {colour, pixel}, never pixel 0); the caller clears it.
//============================================================================
module kaneko_pandora
(
    input  logic        clk,
    input  logic        reset,

    input  logic [11:0] h_a,
    input  logic        h_we,
    input  logic  [7:0] h_d,
    output logic  [7:0] h_q,
    input  logic        copy,
    input  logic        flip,

    output logic [11:0] va_a,                       // live RAM port A
    output logic        va_we,
    output logic  [7:0] va_d,
    input  logic  [7:0] va_q,
    output logic [11:0] vb_a,                       // live RAM port B
    input  logic  [7:0] vb_q,
    output logic  [9:0] lw_a,                       // list write
    output logic        lw_we,
    output logic [15:0] lw_d,
    output logic        lx_we,                      // at lw_a[8:0]
    output logic  [7:0] lx_d,
    output logic  [9:0] lr_a,                       // list read (x7-0 at lr_a[8:0])
    input  logic [15:0] lr_q,
    input  logic  [7:0] lx_q,

    input  logic  [3:0] banks,                      // pattern ROM size in 256 KB, 1-8
    input  logic        fmt,
    input  logic [24:0] base,

    input  logic        ls,
    input  logic  [7:0] ly,

    output logic        rr_req,
    output logic [24:0] rr_addr,
    input  logic        rr_gnt,
    input  logic        rr_rdy,
    input  logic [63:0] rr_q,

    output logic  [7:0] lb_a,
    output logic        lb_we,
    output logic  [7:0] lb_d,
    output logic        late
);

assign va_a  = h_a;
assign va_we = h_we;
assign va_d  = h_d;
assign h_q   = va_q;

//--------------------------------------------------------------------------- vblank: live list -> absolute positions
logic       cb;
logic [8:0] cn, cx, cy;
logic [2:0] cp;
logic [7:0] c3, c4, c6, c7;
wire  [8:0] fx9 = flip ? 9'd240 - cx : cx;
wire  [8:0] fy9 = flip ? 9'd240 - cy : cy;
assign vb_a  = {cn, cp + 3'd3};
assign lw_we = cb && (cp == 3'd5 || cp == 3'd6);
assign lw_a  = {cp == 3'd5, cn};
assign lw_d  = cp == 3'd5 ? {2'b00, vb_q[5:0], c6} : {fy9, fx9[8], c7[7] ^ flip, c7[6] ^ flip, c3[7:4]};
assign lx_we = cb && cp == 3'd6;
assign lx_d  = fx9[7:0];
always_ff @(posedge clk) begin
    if (cb) begin
        cp <= cp + 3'd1;
        case (cp)
            3'd1: c3 <= vb_q;
            3'd2: c4 <= vb_q;
            3'd3: begin
                cx <= {c3[0], c4}   + (c3[2] ? cx : 9'd0);
                cy <= {c3[1], vb_q} + (c3[2] ? cy : 9'd0);
            end
            3'd4: c6 <= vb_q;
            3'd5: c7 <= vb_q;
            3'd6: begin
                cp <= 3'd0;
                cn <= cn + 9'd1;
                if (cn == 9'd511) cb <= 1'b0;
            end
            default: ;
        endcase
    end else if (copy) begin cb <= 1'b1; cn <= 9'd0; cp <= 3'd0; cx <= 9'd0; cy <= 9'd0; end
    if (reset) begin cb <= 1'b0; cn <= 9'd0; cp <= 3'd0; end
end

//--------------------------------------------------------------------------- scan 0 -> 511, one sprite per clock
localparam logic [2:0] S_IDLE = 3'd0, S_DRAIN = 3'd1, S_SCAN = 3'd2, S_CA = 3'd3, S_CD = 3'd4, S_REQ = 3'd5, S_GNT = 3'd6;
logic  [2:0] st;
logic  [9:0] n;                                     // next sprite to read; bit 9 = past the end
logic  [8:0] n1;                                    // sprite whose word is on lr_q
logic        v1;
logic  [7:0] y;
logic  [3:0] row, clr;
logic  [8:0] sx;
logic [13:0] code;
logic        x8, fx, half, want;

wire   [8:0] dy   = {1'b0, y} - lr_q[15:7];
wire         hit  = v1 && dy[8:4] == 5'd0;
wire   [8:0] hx   = sx + {5'd0, half ^ fx, 3'd0};    // first pixel of this half
wire   [8:0] ox   = fmt ? sx : hx;
wire         on   = !ox[8] || ox[7:4] == 4'hF;        // 0-255, or entering from the left
logic  [2:0] qw, qd, qr;
logic  [3:0] qn, fly;
logic  [7:0] q_got, q_fx, q_r0;
logic  [7:0][8:0]  q_x;
logic  [7:0][3:0]  q_clr;
logic  [7:0][31:0] q_px;
logic        d_pop;
logic  [3:0] d_num;
wire         push = st == S_GNT && rr_gnt;

assign lr_a    = st == S_CA ? {1'b1, n1} : {1'b0, n[8:0]};
assign rr_req  = st == S_REQ && on && !qn[3];
function automatic logic [2:0] wrap(input logic [2:0] c, input logic [3:0] n);
    logic [3:0] t;
    t = {1'b0, c};
    if (t >= n) t = t - n;
    if (t >= n) t = t - n;
    if (t >= n) t = t - n;
    wrap = n[3:1] == 3'd0 ? 3'd0 : t[2:0];
endfunction
assign rr_addr = base + {4'd0, wrap(code[13:11], banks), code[10:0],
                         fmt ? {row[2], half, row[3], row[0]} : {row[3], half, row[2:1]}, 3'd0};

always_ff @(posedge clk) begin
    late <= 1'b0;
    if (rr_rdy && fly != 4'd0) begin
        q_px[qd]  <= q_r0[qd] ? rr_q[63:32] : rr_q[31:0];
        q_got[qd] <= 1'b1;
        qd        <= qd + 3'd1;
    end
    fly <= fly + {3'd0, rr_gnt && want} - {3'd0, rr_rdy && fly != 4'd0};
    qn  <= qn + {3'd0, push} - (d_pop ? d_num : 4'd0);
    if (d_pop) begin
        q_got[qr] <= 1'b0;
        if (fmt) q_got[qr | 3'd1] <= 1'b0;
        qr <= qr + d_num[2:0];
    end
    if (push) begin
        q_x[qw] <= fmt ? sx : hx; q_clr[qw] <= clr; q_fx[qw] <= fx; q_r0[qw] <= fmt ? row[1] : row[0];
        qw <= qw + 3'd1;
    end
    if (rr_req) want <= 1'b1;
    else if (rr_gnt) want <= 1'b0;
    case (st)
        S_SCAN: begin
            v1 <= !n[9];
            n1 <= n[8:0];
            if (!n[9]) n <= n + 10'd1;
            if (hit) begin
                row <= dy[3:0] ^ {4{lr_q[4]}};
                {x8, fx} <= lr_q[6:5];
                clr <= lr_q[3:0];
                n1  <= n1;
                st  <= S_CA;
            end else if (n[9]) st <= S_IDLE;
        end
        S_CA: begin v1 <= 1'b0; st <= S_CD; end
        S_CD: begin                                 // code word and x7-0 are on the list port
            code <= lr_q[13:0];
            sx   <= {x8, lx_q};
            half <= 1'b0;
            st   <= S_REQ;
        end
        S_REQ: if (!on) begin
            half <= 1'b1;
            if (half) begin n <= {1'b0, n1} + 10'd1; st <= S_SCAN; end
        end else if (!qn[3]) st <= S_GNT;
        S_GNT: if (rr_gnt) begin
            half <= 1'b1;
            st   <= S_REQ;
            if (half) begin n <= {1'b0, n1} + 10'd1; st <= S_SCAN; end
        end
        S_DRAIN: if (fly == 4'd0 && !want) begin
            qw <= 3'd0; qd <= 3'd0; qr <= 3'd0; qn <= 4'd0; q_got <= 8'd0;
            n <= 10'd0; v1 <= 1'b0; st <= S_SCAN;
        end
        default: ;
    endcase
    if (ls) begin
        y    <= ly;
        late <= st != S_IDLE || qn != 4'd0;
        st   <= S_DRAIN;
    end
    if (reset) begin
        st <= S_IDLE; qw <= 3'd0; qd <= 3'd0; qr <= 3'd0; qn <= 4'd0; fly <= 4'd0; q_got <= 8'd0; want <= 1'b0; v1 <= 1'b0;
        n <= 10'd0;
    end
end

//--------------------------------------------------------------------------- draw, one pixel per clock
// fmt 0: one entry = 8 pixels. fmt 1: entries come in pairs (even, odd) = 16 pixels
logic  [3:0] px;
wire         d_on = st != S_DRAIN && !ls && (fmt ? qn[3:1] != 3'd0 && q_got[qr] && q_got[qr | 3'd1] : qn != 4'd0 && q_got[qr]);
wire   [3:0] cc   = px ^ {4{q_fx[qr]}};
wire   [2:0] qp   = fmt ? {qr[2:1], cc[1]} : qr;
wire  [31:0] w    = q_px[qp];
wire   [4:0] nib  = fmt ? {cc[2], cc[3], cc[0], 2'b00} : {cc[2:1], ~cc[0], 2'b00};
wire   [3:0] pix  = w[nib +: 4];
wire   [8:0] x    = q_x[qr] + {5'd0, px};
assign lb_a  = x[7:0];
assign lb_d  = {q_clr[qr], pix};
assign lb_we = d_on && !x[8] && pix != 4'd0;
assign d_num = fmt ? 4'd2 : 4'd1;
assign d_pop = d_on && px == (fmt ? 4'd15 : 4'd7);
always_ff @(posedge clk) px <= (d_on && !d_pop) ? px + 4'd1 : 4'd0;

endmodule
