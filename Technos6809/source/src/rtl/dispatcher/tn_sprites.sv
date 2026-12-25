//============================================================================
//  tn_sprites - 16x16 sprites (up to 2x2) of the Technos boards, graphics in DDR3, two line buffers
//  Copyright (C) 2026 Rodimus
//
//  start = first clock of a line: the whole list is searched for line `line`, hits are drawn into buffer `wbank`, later
//  entries on top. The display side reads and clears the other buffer.
//============================================================================
module tn_sprites
(
    input  logic        clk,
    input  logic        reset,
    input  logic        en,
    input  logic        xain,           // 4-byte entries, double height only
    input  logic        hw2,            // 13-bit code, 3-bit colour (Double Dragon II)
    input  logic        wrap,           // positions just left of / above the screen come back on the other side (China Gate)
    input  logic        d10,            // graphics data lines 0 and 1 swapped (toffy)
    input  logic [12:0] mask,           // code mask
    input  logic        blank512,       // codes 512-1023 are empty
    input  logic [10:0] last,           // address of the first byte of the last entry
    input  logic [24:0] base,

    input  logic        start,
    input  logic  [7:0] line,
    input  logic        wbank,
    input  logic        dslot,
    input  logic  [7:0] dx,
    output logic  [6:0] dpix,
    output logic        late,

    output logic        rr_req,
    output logic [24:0] rr_addr,
    input  logic        rr_gnt,
    input  logic        rr_rdy,
    input  logic [63:0] rr_q,

    output logic [10:0] la,             // sprite list
    input  logic  [7:0] lq,
    output logic  [8:0] wa,             // line buffer write
    output logic  [7:0] wd,
    output logic        wwe,
    output logic  [8:0] da,             // line buffer read / clear
    output logic        dwe,
    input  logic  [7:0] dq
);

// ------------------------------------------------------------------ list search
typedef enum logic [3:0] { S_IDLE, S_A, S_Y, S_W, S_ATTR, S_YQ, S_HI, S_LO, S_X, S_P0, S_P1, S_NEXT } sc_t;
sc_t        sc;
logic [10:0] ent;
logic  [7:0] attr, y, hi, lo, x;
logic  [8:0] sy_q, sx_q;

wire         dblx = !xain && attr[5];
wire         dbly = xain ? attr[7] : attr[4];
wire   [8:0] sy_r = 9'd240 - {1'b0, y} + {xain ? 1'b0 : attr[0], 8'd0};
wire   [8:0] sx_r = (xain ? 9'd238 : 9'd240) - {1'b0, x} + {xain ? 1'b0 : attr[1], 8'd0};
// xain: at -7 and below; China Gate: -8..-15 of the picture (its first line is 8)
wire         wy = xain ? sy_r >= 9'd495 && sy_r <= 9'd505 : wrap && (sy_r == 9'd0 || sy_r >= 9'd505);
wire         wx = xain ? sx_r >= 9'd490 && sx_r <= 9'd505 : wrap && sx_r >= 9'd497 && sx_r <= 9'd504;
wire   [8:0] sy = wy ? sy_r + 9'd256 : sy_r;
wire   [8:0] sx = wx ? sx_r + 9'd256 : sx_r;
wire   [8:0] dy = {1'b0, line} - sy;
wire         in_lo = dy[8:4] == 5'd0;
wire         in_hi = dbly && dy[8:4] == 5'h1F;
wire         flipy = !xain && attr[2];
wire  [12:0] code0 = {hw2 ? hi[4] : 1'b0, hi[3:0], lo};
wire  [12:0] codex = {2'b00, attr[2:0], lo};
wire  [12:0] codeb = xain ? codex + {12'd0, in_lo & dbly}
                          : {code0[12:2], code0[1] & ~dblx, code0[0] & ~dbly} | {12'd0, in_lo & dbly};
wire   [2:0] colour = xain ? attr[5:3] : hw2 ? hi[7:5] : hi[6:4];

// pieces: {code, line in tile, x, flip, colour}
localparam int PW = 13 + 4 + 9 + 1 + 3;
logic [PW-1:0] pf [0:7];
logic  [2:0] pw, pr;
logic  [3:0] pn;
wire         pfull = pn[3];
logic        ppush, ppop;
wire         ledge = sc == S_P0 && dblx;
wire  [12:0] pcode = (codeb | {11'd0, sc == S_P1, 1'b0}) & mask;
wire         empty = blank512 && pcode[9];
wire  [PW-1:0] pin = {pcode, dy[3:0] ^ {4{flipy}}, ledge ? sx - 9'd16 : sx, xain ? attr[6] : attr[3], colour};
// a piece equal to the last one drawn on this line changes nothing (Xain'd Sleena parks its unused sprites on one spot)
logic [PW-1:0] plast;
logic          plast_v;
assign ppush = (sc == S_P0 || sc == S_P1) && !pfull && !empty && !(plast_v && plast == pin);

always_ff @(posedge clk) begin
    case (sc)
        S_A:    begin la <= ent + 11'd1; sc <= S_Y; end
        S_Y:    begin la <= ent;         sc <= S_W; end
        S_W:    begin la <= ent + 11'd2; sc <= S_ATTR; attr <= lq; end
        S_ATTR: begin
            y  <= lq;
            la <= ent + 11'd3;
            sc <= !xain && !attr[7] ? S_NEXT : S_YQ;
        end
        S_YQ:   begin
            if (xain) lo <= lq; else hi <= lq;
            la <= ent + 11'd4;
            sc <= in_lo || in_hi ? S_HI : S_NEXT;
        end
        S_HI:   begin
            if (xain) x <= lq; else lo <= lq;
            sc <= S_LO;
        end
        S_LO:   begin
            if (!xain) x <= lq;
            sc <= S_X;
        end
        S_X:    sc <= S_P0;
        S_P0:   if (!pfull) sc <= dblx ? S_P1 : S_NEXT;
        S_P1:   if (!pfull) sc <= S_NEXT;
        S_NEXT: begin
            ent <= ent + (xain ? 11'd4 : 11'd5);
            la  <= ent + (xain ? 11'd5 : 11'd6);
            sc  <= ent == last ? S_IDLE : S_Y;
        end
        default: ;
    endcase
    if (start) begin
        ent <= '0;
        sc  <= en ? S_A : S_IDLE;
    end
    if (reset) sc <= S_IDLE;
end

// ------------------------------------------------------------------ graphics rows, 4 pixels each
wire [PW-1:0] ph = pf[pr];
wire  [12:0] h_code = ph[29:17];
wire   [3:0] h_fy   = ph[16:13];
wire   [8:0] h_x    = ph[12:4];
wire         h_fx   = ph[3];
logic  [1:0] col;
logic        waitg;
wire   [8:0] cx     = h_x + {5'd0, h_fx ? ~col : col, 2'b00};
wire   [8:0] cx3    = cx + 9'd3;
wire         off    = cx[8] && cx3[8];
// {live, x, flip, line, colour} per read in flight; results wait for the writer
logic [15:0] mf [0:3];
logic  [1:0] mw, mr;
logic [15:0] rf_d [0:3];
logic [12:0] rf_m [0:3];
logic  [1:0] rw, rr;
logic  [2:0] rn, credit;                // results waiting; reads and results together
logic        live;
wire         ask    = pn != 4'd0 && !waitg && !rr_req && (off || credit != 3'd4);
wire  [15:0] mh     = mf[mr];
wire  [15:0] rsel   = rr_q[{mh[4:3], 4'b0000} +: 16];
wire         rpush  = rr_rdy && mh[15] && live;
logic  [1:0] pc;
wire  [12:0] wm     = rf_m[rr];
wire  [15:0] wrow   = rf_d[rr];
wire   [1:0] pb     = wm[3] ? ~pc : pc;
wire   [7:0] w0     = d10 ? {wrow[7:2], wrow[0], wrow[1]} : wrow[7:0];
wire   [7:0] w1     = d10 ? {wrow[15:10], wrow[8], wrow[9]} : wrow[15:8];
wire   [3:0] pix    = {w1[{1'b1, pb}], w1[{1'b0, pb}], w0[{1'b1, pb}], w0[{1'b0, pb}]};
wire   [8:0] wpx    = wm[12:4] + {7'd0, pc};
wire         wbusy  = rn != 3'd0;
wire         rpop   = wbusy && pc == 2'd3;
assign ppop = ask && col == 2'd3;
assign wa   = {wbank, wpx[7:0]};
assign wd   = {1'b0, wm[2:0], pix};
assign wwe  = wbusy && !wpx[8] && pix != 4'd0;

always_ff @(posedge clk) begin
    rr_req <= 1'b0;
    late   <= 1'b0;
    if (rr_gnt) waitg <= 1'b0;
    if (ppush) begin
        pf[pw]  <= pin;
        plast   <= pin;
        plast_v <= 1'b1;
        pw     <= pw + 3'd1;
    end
    if (ppop) pr <= pr + 3'd1;
    pn <= pn + 4'(ppush) - 4'(ppop);
    if (ask) begin
        col <= col + 2'd1;
        if (!off) begin
            rr_req  <= 1'b1;
            waitg   <= 1'b1;
            rr_addr <= base + {5'd0, h_code, col, h_fy[3:2], 3'b000};
            mf[mw]  <= {1'b1, cx, h_fx, h_fy[1:0], h_colour(ph)};
            mw      <= mw + 2'd1;
        end
    end
    if (rr_rdy) mr <= mr + 2'd1;
    if (rpush) begin
        rf_d[rw] <= rsel;
        rf_m[rw] <= {mh[14:6], mh[5], mh[2:0]};
        rw       <= rw + 2'd1;
    end
    rn     <= rn + 3'(rpush) - 3'(rpop);
    credit <= credit + 3'(ask && !off) - 3'(rpop) - 3'(rr_rdy && !rpush);
    if (wbusy) pc <= pc + 2'd1;
    if (rpop) rr <= rr + 2'd1;

    if (start) begin
        late <= sc != S_IDLE || pn != 4'd0 || credit != 3'd0;
        pn   <= '0;
        plast_v <= 1'b0;
        pr   <= '0;
        pw   <= '0;
        col  <= '0;
        pc   <= '0;
        rn   <= '0;
        rw   <= '0;
        rr   <= '0;
        for (int i = 0; i < 4; i = i + 1) mf[i][15] <= 1'b0;
        // reads still in flight come back dead
        credit <= credit - rn - 3'(rr_rdy) + 3'(ask && !off);
    end
    if (reset) begin
        {pn, pr, pw, col, pc, rn, rw, rr, mw, mr, credit} <= '0;
        waitg <= 1'b0;
    end
end
assign live = !start;

function automatic logic [2:0] h_colour(input logic [PW-1:0] p);
    h_colour = p[2:0];
endfunction

// ------------------------------------------------------------------ display: read, then clear
logic dv1;
assign da  = {~wbank, dx};
assign dwe = dv1;
always_ff @(posedge clk) begin
    dv1 <= dslot;
    if (dv1) dpix <= dq[6:0];
end

endmodule
