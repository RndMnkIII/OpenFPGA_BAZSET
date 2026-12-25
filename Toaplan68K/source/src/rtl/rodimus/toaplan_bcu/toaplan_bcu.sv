//============================================================================
//  toaplan_bcu - Toaplan BCU / BCU-2 tile generator (4 layers of 64 x 64 tiles, 8 x 8 x 4 bpp, per-tile priority)
//  Copyright (C) 2026 Rodimus
//
//  SPDX-License-Identifier: BSD-3-Clause
//  Based on MAME src/mame/toaplan/toaplan_bcu.cpp (Darren Olafson, Quench, BSD-3-Clause)
//  No schematic: bus and drawing timing are ours.
//
//  Host (word address h_a = A4-A1; h_stb = one clock per access, address / data held around it):
//    0 low byte bit 0 = flip   1 = tile RAM pointer   2 / 3 = tile RAM data (2 = attribute, 3 = code)
//    8-15 = scroll x0 y0 x1 y1 x2 y2 x3 y3. h_q is valid two clocks after h_a.
//  Tile RAM (outside, 32K x 16, one clock to q): {layer, tile, 0} = {priority 15-12, colour 5-0}; {.., 1} = {hidden, code}.
//  Pattern ROM row = 4 bytes at base + code * 32 + y * 4: planes 0, 2, 1, 3 (bit 7 = left pixel).
//  A line is composed after ls into an outside line buffer (one clock to q): lb_d = {priority, colour, pixel}. Highest
//  priority wins, the lower layer number on a tie; layer 0 also gives the opaque background with priority 0.
//  Always drawn unflipped: the caller mirrors x / y (ly) when flip is set; only the scroll constants differ.
//============================================================================
module toaplan_bcu
(
    input  logic        clk,
    input  logic        reset,

    input  logic        h_stb,
    input  logic        h_we,
    input  logic  [4:1] h_a,
    input  logic  [1:0] h_be,                       // [1] = D15-8, [0] = D7-0
    input  logic [15:0] h_d,
    output logic [15:0] h_q,
    input  logic        ofs_stb,                    // tile offset registers (board decode): ofs_a 0 = x, 1 = y
    input  logic        ofs_a,
    output logic        flip,

    output logic [14:0] ha_a,                       // tile RAM, host side
    output logic  [1:0] ha_we,
    output logic [15:0] ha_d,
    input  logic [15:0] ha_q,
    output logic [14:0] ra_a,                       // tile RAM, drawing side
    input  logic [15:0] ra_q,

    input  logic  [8:0] kx, ky, kxf, kyf,           // scroll constants (= minus MAME's dx, dy, dx_flip, dy_flip)
    input  logic        big,                        // 1 = 32768 tiles, 0 = 16384
    input  logic [24:0] base,

    input  logic        ls,                         // start the line ly
    input  logic  [8:0] ly,

    output logic        rr_req,                     // rom_rows client
    output logic [24:0] rr_addr,
    input  logic        rr_gnt,
    input  logic        rr_rdy,
    input  logic [63:0] rr_q,

    output logic  [8:0] lb_a,
    output logic        lb_we,
    output logic [13:0] lb_d,
    input  logic  [3:0] lb_q,                       // priority held at lb_a (bits 13-10)
    output logic        late                        // one clock: the line was not finished at ls
);

//--------------------------------------------------------------------------- registers
logic [15:0] ptr, ofx, ofy;
logic [7:0][15:0] scr;

function automatic logic [15:0] wr16(input logic [15:0] o, input logic [15:0] d, input logic [1:0] be);
    wr16 = {be[1] ? d[15:8] : o[15:8], be[0] ? d[7:0] : o[7:0]};
endfunction

wire h_ram = h_a[4:2] == 3'b001;
always_ff @(posedge clk) begin
    if (h_stb && h_we) begin
        if (h_a == 4'd0 && h_be[0]) flip <= h_d[0];
        if (h_a == 4'd1) ptr <= wr16(ptr, h_d, h_be);
        if (h_a[4]) scr[h_a[3:1]] <= wr16(scr[h_a[3:1]], h_d, h_be);
    end
    if (ofs_stb && !ofs_a) ofx <= wr16(ofx, h_d, h_be);
    if (ofs_stb &&  ofs_a) ofy <= wr16(ofy, h_d, h_be);
    if (reset) begin
        flip <= 1'b0; ptr <= 16'd0; ofx <= 16'd0; ofy <= 16'd0; scr <= '0;
    end
end

assign ha_a  = {ptr[13:0], h_a[1]};
assign ha_d  = h_d;
assign ha_we = (h_stb && h_we && h_ram && ptr[15:14] == 2'd0) ? h_be : 2'b00;
always_comb begin
    if (h_a[4])              h_q = scr[h_a[3:1]];
    else if (h_a == 4'd1)    h_q = ptr;
    else if (h_ram)          h_q = ptr[15:14] == 2'd0 ? ha_q : 16'd0;
    else                     h_q = 16'd0;
end

//--------------------------------------------------------------------------- fetch: tile words, then the pattern row
localparam logic [2:0] F_IDLE = 3'd0, F_DRAIN = 3'd1, F_SCR = 3'd2, F_W0 = 3'd3, F_W1 = 3'd4, F_DEC = 3'd5, F_REQ = 3'd6,
                       F_GNT = 3'd7;
logic  [2:0] fst;
logic  [1:0] lay;
logic  [5:0] col;                                   // 0-40
logic  [8:0] y, sx, sy;
logic  [9:0] att;                                   // {priority, colour}
logic        want;                                  // a request waits for its grant
logic  [3:0] pri_q;

// queue of requested rows: descriptor at the grant, data in request order
logic  [2:0] qw, qd, qr;
logic  [3:0] qn;                                    // descriptors held
logic  [3:0] fly;                                   // rows requested, not answered
logic  [7:0] q_l0, q_got, q_odd;
logic  [7:0][5:0] q_col, q_clr;
logic  [7:0][2:0] q_fine;
logic  [7:0][3:0] q_pri;
logic  [7:0][31:0] q_px;

wire  [8:0] lx  = {6'd0, 2'd3 - lay, 1'b0};         // layers sit 6 / 4 / 2 / 0 pixels apart
wire  [8:0] sxn = scr[{lay, 1'b0}][15:7] - ofx[8:0] + (flip ? kxf - lx : kx + lx);
wire  [8:0] syn = scr[{lay, 1'b1}][15:7] - ofy[8:0] + (flip ? kyf : ky);
wire  [5:0] tc  = sx[8:3] + col;
wire        hid = ra_q[15];
wire  [3:0] pri = hid ? 4'd0 : att[9:6];
wire        use_t = lay == 2'd0 || pri != 4'd0;
wire        last  = col == 6'd40;
logic       d_pop;

assign ra_a = {lay, sy[8:3], tc, fst != F_W0};
assign rr_req = fst == F_REQ && qn != 4'd8;

logic [14:0] code_q;
assign rr_addr = base + {5'd0, code_q[14] & big, code_q[13:0], sy[2:0], 2'b00};

wire push = fst == F_GNT && rr_gnt;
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
        q_l0[qw]   <= lay == 2'd0;
        q_col[qw]  <= col;
        q_fine[qw] <= sx[2:0];
        q_clr[qw]  <= att[5:0];
        q_pri[qw]  <= pri_q;
        q_odd[qw]  <= sy[0];
        qw         <= qw + 3'd1;
    end
    case (fst)
        F_SCR: begin sx <= sxn; sy <= y + syn; col <= 6'd0; fst <= F_W0; end
        F_W0:  fst <= F_W1;
        F_W1:  begin att <= {ra_q[15:12], ra_q[5:0]}; fst <= F_DEC; end
        F_DEC: begin
            code_q <= ra_q[14:0];
            pri_q  <= pri;
            if (use_t) fst <= F_REQ;
            else if (!last) begin col <= col + 6'd1; fst <= F_W0; end
            else if (lay != 2'd3) begin lay <= lay + 2'd1; fst <= F_SCR; end
            else fst <= F_IDLE;
        end
        F_REQ: if (qn != 4'd8) fst <= F_GNT;
        F_GNT: if (rr_gnt) begin
            if (!last) begin col <= col + 6'd1; fst <= F_W0; end
            else if (lay != 2'd3) begin lay <= lay + 2'd1; fst <= F_SCR; end
            else fst <= F_IDLE;
        end
        F_DRAIN: if (fly == 4'd0 && !want) begin
            qw <= 3'd0; qd <= 3'd0; qr <= 3'd0; qn <= 4'd0; q_got <= 8'd0;
            lay <= 2'd0; fst <= F_SCR;
        end
        default: ;
    endcase
    // a request already sent must be granted and answered before its queue can be cleared
    if (rr_req) want <= 1'b1;
    else if (rr_gnt) want <= 1'b0;
    if (ls) begin
        y    <= ly;
        late <= fst != F_IDLE || qn != 4'd0;
        fst  <= F_DRAIN;
    end
    if (reset) begin
        fst <= F_IDLE; qw <= 3'd0; qd <= 3'd0; qr <= 3'd0; qn <= 4'd0; fly <= 4'd0; q_got <= 8'd0; want <= 1'b0;
        lay <= 2'd0; col <= 6'd0;
    end
end

//--------------------------------------------------------------------------- draw: 1 clock per pixel (layer 0), else read + write
logic  [2:0] px;
logic        ph;
wire         d_on  = fst != F_DRAIN && !ls && qn != 4'd0 && q_got[qr];
wire  [31:0] w     = q_px[qr];
wire   [2:0] b     = ~px;
wire   [3:0] pix   = {w[{2'd3, b}], w[{2'd1, b}], w[{2'd2, b}], w[{2'd0, b}]};
wire   [9:0] x     = {1'b0, q_col[qr], px} - {7'd0, q_fine[qr]};
wire         vis   = !x[9] && x[8:0] < 9'd320;
wire         l0    = q_l0[qr];
wire         rmw   = !l0 && vis && pix != 4'd0;
wire         step  = !rmw || ph;
wire         win   = q_pri[qr] > lb_q;
assign lb_a  = x[8:0];
assign lb_d  = {(l0 && pix == 4'd0) ? 4'd0 : q_pri[qr], q_clr[qr], pix};
assign lb_we = d_on && vis && (l0 || (rmw && ph && win));
assign d_pop = d_on && step && px == 3'd7;
always_ff @(posedge clk) begin
    if (!d_on) begin px <= 3'd0; ph <= 1'b0; end
    else begin
        ph <= rmw && !ph;
        if (step) px <= px + 3'd1;
    end
end

endmodule
