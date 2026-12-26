//============================================================================
//  tc_tiles - Twin Cobra / Flying Shark tile layers: background, foreground (64 x 64), text (64 x 32), 8 x 8 tiles
//  Copyright (C) 2026 Rodimus
//  SPDX-License-Identifier: BSD-3-Clause
//  Based on MAME src/mame/toaplan/twincobr_v.cpp (Quench, BSD-3-Clause)
//
//  Video RAM (outside, 16K x 16, one clock): 0000-1FFF background (two banks), 2000-2FFF foreground, 3000-37FF text.
//  Pattern row = 4 bytes at base + code * 32 + y * 4, plane 0 (most significant) first; text has 3 planes. The layers are
//  written over each other in order. lb_d = {priority, palette index 9-0}: background 0xx, foreground 1xx, text 2xx-3xx.
//============================================================================
module tc_tiles
(
    input  logic        clk,
    input  logic        reset,
    input  logic  [2:0][8:0] scx,                   // 0 background, 1 foreground, 2 text
    input  logic  [2:0][8:0] scy,
    input  logic        flip,
    input  logic        bg_bank,
    input  logic        fg_bank,
    input  logic [24:0] b_bg,
    input  logic [24:0] b_fg,
    input  logic [24:0] b_tx,
    output logic [13:0] ra_a,
    input  logic [15:0] ra_q,
    input  logic        ls,
    input  logic  [8:0] ly,
    output logic        rr_req,
    output logic [24:0] rr_addr,
    input  logic        rr_gnt,
    input  logic        rr_rdy,
    input  logic [63:0] rr_q,
    output logic  [8:0] lb_a,
    output logic        lb_we,
    output logic [13:0] lb_d,
    output logic        late                        // one clock: the line was not finished at ls
);
localparam logic [2:0] F_IDLE = 3'd0, F_DRAIN = 3'd1, F_SCR = 3'd2, F_W0 = 3'd3, F_DEC = 3'd4, F_REQ = 3'd5, F_GNT = 3'd6;
logic  [2:0] fst;
logic  [1:0] lay;
logic  [5:0] col;
logic  [8:0] y, sx, sy;
logic [15:0] cw;
logic        want;
logic  [2:0] qw, qd, qr;
logic  [3:0] qn, fly;
logic  [7:0] q_got, q_odd;
logic  [7:0][1:0] q_lay;
logic  [7:0][5:0] q_col;
logic  [7:0][2:0] q_fine;
logic  [7:0][4:0] q_clr;
logic  [7:0][31:0] q_px;
logic        d_pop;

wire  [5:0] tc   = sx[8:3] + col;
wire        last = col == 6'd40;
wire [24:0] base = lay == 2'd0 ? b_bg : lay == 2'd1 ? b_fg : b_tx;
wire [12:0] code = lay == 2'd0 ? {1'b0, cw[11:0]} : lay == 2'd1 ? {fg_bank, cw[11:0]} : {2'd0, cw[10:0]};
assign ra_a    = lay == 2'd0 ? {1'b0, bg_bank, sy[8:3], tc} : lay == 2'd1 ? {2'b10, sy[8:3], tc} : {3'b110, sy[7:3], tc};
assign rr_req  = fst == F_REQ && qn != 4'd8;
assign rr_addr = base + {7'd0, code, sy[2:0], 2'b00};
wire push = fst == F_GNT && rr_gnt;

always_ff @(posedge clk) begin
    if (rr_rdy && fly != 4'd0) begin
        q_px[qd] <= q_odd[qd] ? rr_q[63:32] : rr_q[31:0];
        q_got[qd] <= 1'b1;
        qd <= qd + 3'd1;
    end
    fly <= fly + {3'd0, rr_gnt && want} - {3'd0, rr_rdy && fly != 4'd0};
    qn  <= qn + {3'd0, push} - {3'd0, d_pop};
    if (d_pop) begin q_got[qr] <= 1'b0; qr <= qr + 3'd1; end
    if (push) begin
        q_lay[qw] <= lay; q_col[qw] <= col; q_fine[qw] <= sx[2:0]; q_clr[qw] <= cw[15:11]; q_odd[qw] <= sy[0];
        qw <= qw + 3'd1;
    end
    if (rr_req) want <= 1'b1;
    else if (rr_gnt) want <= 1'b0;
    case (fst)
        F_SCR: begin
            sx  <= scx[lay] + (flip ? 9'd134 : 9'd55);
            sy  <= y + scy[lay] + (flip ? 9'd243 : 9'd30);
            col <= 6'd0;
            fst <= F_W0;
        end
        F_W0:  fst <= F_DEC;
        F_DEC: begin cw <= ra_q; fst <= F_REQ; end
        F_REQ: if (qn != 4'd8) fst <= F_GNT;
        F_GNT: if (rr_gnt) begin
            if (!last) begin col <= col + 6'd1; fst <= F_W0; end
            else if (lay != 2'd2) begin lay <= lay + 2'd1; fst <= F_SCR; end
            else fst <= F_IDLE;
        end
        F_DRAIN: if (fly == 4'd0 && !want) begin
            qw <= 3'd0; qd <= 3'd0; qr <= 3'd0; qn <= 4'd0; q_got <= 8'd0; lay <= 2'd0; fst <= F_SCR;
        end
        default: ;
    endcase
    late <= ls && (fst != F_IDLE || qn != 4'd0);
    if (ls) begin y <= ly; fst <= F_DRAIN; end
    if (reset) begin
        fst <= F_IDLE; qw <= 3'd0; qd <= 3'd0; qr <= 3'd0; qn <= 4'd0; fly <= 4'd0; q_got <= 8'd0; want <= 1'b0;
        lay <= 2'd0; col <= 6'd0;
    end
end

logic  [2:0] px;
wire         d_on = fst != F_DRAIN && !ls && qn != 4'd0 && q_got[qr];
wire  [31:0] w    = q_px[qr];
wire   [2:0] b    = ~px;
wire   [3:0] pix  = {w[{2'd0, b}], w[{2'd1, b}], w[{2'd2, b}], w[{2'd3, b}]};
wire   [9:0] x    = {1'b0, q_col[qr], px} - {7'd0, q_fine[qr]};
wire         vis  = !x[9] && x[8:0] < 9'd320;
assign lb_a  = x[8:0];
assign lb_we = d_on && vis && (q_lay[qr] == 2'd0 || (q_lay[qr] == 2'd1 ? pix != 4'd0 : pix[3:1] != 3'd0));
assign lb_d  = q_lay[qr] == 2'd0 ? {4'd1, 2'b00, q_clr[qr][4:1], pix} :
               q_lay[qr] == 2'd1 ? {4'd5, 2'b01, q_clr[qr][4:1], pix} : {4'd9, 2'b10, q_clr[qr], pix[3:1]};
assign d_pop = d_on && px == 3'd7;
always_ff @(posedge clk) px <= d_on ? px + 3'd1 : 3'd0;
endmodule
