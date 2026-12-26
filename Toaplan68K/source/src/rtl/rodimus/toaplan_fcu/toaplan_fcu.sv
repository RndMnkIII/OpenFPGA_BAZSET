//============================================================================
//  toaplan_fcu - Toaplan FCU / FCU-2 sprite generator (256 sprites, 8 x 8 to 120 x 120 pixels, 4 bpp)
//  Copyright (C) 2026 Rodimus
//
//  SPDX-License-Identifier: BSD-3-Clause
//  Based on MAME src/mame/toaplan/toaplan_fcu.cpp (Darren Olafson, Quench, BSD-3-Clause)
//  No schematic: a line ends when its time is up (late); the chip's own per-line limit is unknown.
//
//  Host (word address h_a = A2-A1; h_stb = one clock per access; hold it off while busy):
//    1 = RAM pointer   2 = sprite RAM data   3 = size RAM data (a write steps the pointer). Register 0 (frame done) is
//    the board's. h_q is valid two clocks after h_a.
//  Sprite RAM (outside, 4K x 16, one clock to q): 000-3FF live, 400-7FF the copy drawn, 800-83F size, C00-C3F its copy.
//  copy = start of vblank: live -> drawn copy (2,176 clocks, busy).
//  Sprite: 0 {hidden, code}, 1 {priority 15-12, size index 11-6, colour 5-0}, 2 x 15-7, 3 y 15-7. Size: {height, width} tiles.
//  Pattern rows as toaplan_bcu. The highest sprite number owns a pixel. lb_d = {1, priority, colour, pixel}; the caller
//  clears the line buffer as it shows it. Always drawn unflipped (the caller mirrors).
//============================================================================
module toaplan_fcu
(
    input  logic        clk,
    input  logic        reset,

    input  logic        h_stb,
    input  logic        h_we,
    input  logic  [2:1] h_a,
    input  logic  [1:0] h_be,
    input  logic [15:0] h_d,
    output logic [15:0] h_q,
    input  logic        copy,
    output logic        busy,

    output logic [11:0] ha_a,                       // sprite RAM: host and copy
    output logic  [1:0] ha_we,
    output logic [15:0] ha_d,
    input  logic [15:0] ha_q,
    output logic [11:0] ra_a,                       // sprite RAM: drawing
    input  logic [15:0] ra_q,

    input  logic        big,                        // 1 = 32768 tiles, 0 = 16384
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
    input  logic        lb_q,                       // the pixel is taken (bit 14 of the line buffer)
    output logic        late
);

//--------------------------------------------------------------------------- host, copy
logic [15:0] ptr;
logic [10:0] ci;                                    // copy index: 0-3FF sprites, 400-43F sizes
logic        cph;
wire  [11:0] c_src = {ci[10], 1'b0, ci[9:0]};
wire         h_spr = h_a == 2'd2;
wire         h_siz = h_a == 2'd3;
wire         in_rng = h_spr ? ptr < 16'h0400 : ptr < 16'h0040;

always_comb begin
    ha_a  = h_siz ? {6'b100000, ptr[5:0]} : {2'b00, ptr[9:0]};
    ha_d  = h_d;
    ha_we = (h_stb && h_we && (h_spr || h_siz)) ? h_be : 2'b00;
    if (busy) begin
        ha_a  = c_src | {1'b0, cph, 10'd0};
        ha_d  = ha_q;
        ha_we = {2{cph}};
    end
end
assign h_q = h_a == 2'd1 ? ptr : ha_q;

always_ff @(posedge clk) begin
    if (h_stb && h_we && !busy) begin
        if (h_a == 2'd1) ptr <= {h_be[1] ? h_d[15:8] : ptr[15:8], h_be[0] ? h_d[7:0] : ptr[7:0]};
        else if ((h_spr || h_siz) && in_rng) ptr <= ptr + 16'd1;
    end
    if (busy) begin
        cph <= !cph;
        if (cph) begin
            ci <= ci + 11'd1;
            if (ci == 11'h43F) busy <= 1'b0;
        end
    end else if (copy) begin busy <= 1'b1; ci <= 11'd0; cph <= 1'b0; end
    if (reset) begin ptr <= 16'd0; busy <= 1'b0; ci <= 11'd0; cph <= 1'b0; end
end

//--------------------------------------------------------------------------- scan 255 -> 0, request the rows on this line
localparam logic [3:0] S_IDLE = 4'd0, S_DRAIN = 4'd1, S_W0 = 4'd2, S_W3 = 4'd3, S_W1 = 4'd4, S_SZ = 4'd5, S_W2 = 4'd6,
                       S_X = 4'd7, S_REQ = 4'd8, S_GNT = 4'd9, S_MUL = 4'd10;
logic  [3:0] st;
logic  [7:0] n;
logic  [8:0] y;
logic [14:0] code;
logic  [3:0] pri, wid, col;
logic  [5:0] clr;
logic  [9:0] dy, sx;
logic        want;

logic  [2:0] qw, qd, qr;
logic  [3:0] qn, fly;
logic  [7:0] q_got, q_odd;
logic  [7:0][9:0] q_x;
logic  [7:0][5:0] q_clr;
logic  [7:0][3:0] q_pri;
logic  [7:0][31:0] q_px;
logic        d_pop;

function automatic logic [9:0] pos(input logic [8:0] p);        // 180-1FF = -80..-1
    pos = {p[8] & p[7], p};
endfunction

always_comb begin
    case (st)
        S_W0:    ra_a = {2'b01, n, 2'd0};
        S_W3:    ra_a = {2'b01, n, 2'd3};
        S_W1:    ra_a = {2'b01, n, 2'd1};
        S_SZ:    ra_a = {6'b110000, ra_q[11:6]};
        default: ra_a = {2'b01, n, 2'd2};
    endcase
end

wire  [9:0] dyn   = {1'b0, y} - pos(ra_q[15:7]);
wire        on_y  = !dy[9] && dy[8:3] < {2'd0, ra_q[7:4]} && ra_q[3:0] != 4'd0;       // in S_W2: ra_q = size
wire  [9:0] tx    = sx + {3'd0, col, 3'd0};
wire        on_x  = tx[9] ? tx > 10'h3F8 : tx < 10'd320;                              // any of its 8 pixels visible
wire        lastc = col == wid - 4'd1;
wire        push  = st == S_GNT && rr_gnt;
wire [14:0] tn    = code + {11'd0, col};

assign rr_req  = st == S_REQ && on_x && qn != 4'd8;
assign rr_addr = base + {5'd0, tn[14] & big, tn[13:0], dy[2:0], 2'b00};

always_ff @(posedge clk) begin
    late <= 1'b0;
    if (rr_rdy && fly != 4'd0) begin
        q_px[qd]  <= q_odd[qd] ? rr_q[63:32] : rr_q[31:0];
        q_got[qd] <= 1'b1;
        qd        <= qd + 3'd1;
    end
    fly <= fly + {3'd0, rr_gnt && want} - {3'd0, rr_rdy && fly != 4'd0};
    qn  <= qn + {3'd0, push} - {3'd0, d_pop};
    if (d_pop) begin q_got[qr] <= 1'b0; qr <= qr + 3'd1; end
    if (push) begin
        q_x[qw] <= tx; q_clr[qw] <= clr; q_pri[qw] <= pri; q_odd[qw] <= dy[0];
        qw <= qw + 3'd1;
    end
    if (rr_req) want <= 1'b1;
    else if (rr_gnt) want <= 1'b0;
    case (st)
        S_W0: st <= S_W3;
        S_W3: begin
            code <= ra_q[14:0];
            if (ra_q[15]) begin n <= n - 8'd1; st <= n == 8'd0 ? S_IDLE : S_W0; end
            else st <= S_W1;
        end
        S_W1: begin dy <= dyn; st <= S_SZ; end
        S_SZ: begin pri <= ra_q[15:12]; clr <= ra_q[5:0]; st <= S_W2; end
        S_W2: begin
            wid <= ra_q[3:0];
            col <= 4'd0;
            if (on_y) st <= S_X;
            else begin n <= n - 8'd1; st <= n == 8'd0 ? S_IDLE : S_W0; end
        end
        S_X:   begin sx <= pos(ra_q[15:7]); st <= S_MUL; end
        S_MUL: begin code <= code + {7'd0, dy[6:3] * {4'd0, wid}}; st <= S_REQ; end
        S_REQ: if (!on_x) begin
            col <= col + 4'd1;
            if (lastc) begin n <= n - 8'd1; st <= n == 8'd0 ? S_IDLE : S_W0; end
        end else if (qn != 4'd8) st <= S_GNT;
        S_GNT: if (rr_gnt) begin
            col <= col + 4'd1;
            st  <= S_REQ;
            if (lastc) begin n <= n - 8'd1; st <= n == 8'd0 ? S_IDLE : S_W0; end
        end
        S_DRAIN: if (fly == 4'd0 && !want) begin
            qw <= 3'd0; qd <= 3'd0; qr <= 3'd0; qn <= 4'd0; q_got <= 8'd0;
            n <= 8'd255; st <= S_W0;
        end
        default: ;
    endcase
    if (ls) begin
        y    <= ly;
        late <= st != S_IDLE || qn != 4'd0;
        st   <= S_DRAIN;
    end
    if (reset) begin
        st <= S_IDLE; qw <= 3'd0; qd <= 3'd0; qr <= 3'd0; qn <= 4'd0; fly <= 4'd0; q_got <= 8'd0; want <= 1'b0; n <= 8'd0;
    end
end

//--------------------------------------------------------------------------- draw: read "taken", then write
logic  [2:0] px;
logic        ph;
wire         d_on = st != S_DRAIN && !ls && qn != 4'd0 && q_got[qr];
wire  [31:0] w    = q_px[qr];
wire   [2:0] b    = ~px;
wire   [3:0] pix  = {w[{2'd3, b}], w[{2'd1, b}], w[{2'd2, b}], w[{2'd0, b}]};
wire   [9:0] x    = q_x[qr] + {7'd0, px};
wire         rmw  = !x[9] && x[8:0] < 9'd320 && pix != 4'd0;
wire         step = !rmw || ph;
assign lb_a  = x[8:0];
assign lb_d  = {1'b1, q_pri[qr], q_clr[qr], pix};
assign lb_we = d_on && rmw && ph && !lb_q;
assign d_pop = d_on && step && px == 3'd7;
always_ff @(posedge clk) begin
    if (!d_on) begin px <= 3'd0; ph <= 1'b0; end
    else begin
        ph <= rmw && !ph;
        if (step) px <= px + 3'd1;
    end
end

endmodule
