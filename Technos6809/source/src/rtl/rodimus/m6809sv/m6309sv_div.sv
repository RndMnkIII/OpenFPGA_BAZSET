// m6309sv_div.sv -- HD6309 signed divider: DIVD (D / 8 bits) and DIVQ (Q / 16 bits).  Copyright (C) 2026 Rodimus.
// Results, flags and overflow cases as MAME hd6309 (Nathan Woods, Tim Lindner, BSD-3-Clause), whose divide was fitted to
// real parts: the two manuals disagree on the overflow flags.
// start: one clk with num / den valid; busy falls when the results are stable (<= 18 clk later) and they hold.
// {r, lo} holds |dividend|, then the remainder with the quotient shifted in behind it; a range overflow does not run the
// steps, so |dividend| (what the part leaves in D / Q) is still there.

module m6309sv_div (
    input  logic        clk,
    input  logic        start,
    input  logic        is_q,               // 1 DIVQ: num = Q, den = 16 bits; 0 DIVD: num[31:16] = D, den[7:0]
    input  logic [31:0] num,
    input  logic [15:0] den,
    output logic        busy,
    output logic        zero,               // divide by zero: nothing else is valid
    output logic        ov_range,           // range overflow
    output logic        ov_twos,            // two's complement overflow
    output logic [15:0] res_d,              // new D: DIVD {remainder, quotient}, DIVQ remainder; range overflow: |dividend|
    output logic [15:0] res_w,              // new W (DIVQ)
    output logic  [3:0] nzvc,
    output logic        neg_num,            // one more cycle each
    output logic        neg_den
);
    logic        q_r;
    logic [15:0] d_r, r, lo;                // the running remainder stays below the divisor: 16 bits
    logic  [4:0] n;

    wire         s_den = is_q ? den[15] : den[7];
    wire  [31:0] a_num = num[31] ? {~num[31:16], is_q ? ~num[15:0] : 16'd0} + {15'd0, ~is_q, 15'd0, is_q} : {num[31:16], is_q ? num[15:0] : 16'd0};
    wire  [15:0] a_den = (den ^ {16{s_den}}) + {15'd0, s_den};
    wire  [15:0] den_a = is_q ? a_den : {8'd0, a_den[7:0]};
    wire  [15:0] a_hi  = is_q ? a_num[31:16] : {8'd0, a_num[31:24]};
    wire         over  = (a_hi >= den_a);

    wire  [16:0] sh    = {r, lo[15]};
    wire  [16:0] df    = sh - {1'b0, d_r};

    always_ff @(posedge clk) begin
        if (start) begin
            q_r <= is_q; d_r <= den_a; neg_num <= num[31]; neg_den <= s_den;
            zero <= (den_a == 16'd0); ov_range <= over;
            r    <= a_hi;
            lo   <= is_q ? a_num[15:0] : {a_num[23:16], 8'd0};
            n    <= over ? 5'd0 : is_q ? 5'd16 : 5'd8;
        end else if (n != 5'd0) begin
            r  <= df[16] ? sh[15:0] : df[15:0];
            lo <= {lo[14:0], ~df[16]};
            n  <= n - 5'd1;
        end
    end
    assign busy = (n != 5'd0);

    wire         sd   = (neg_num ^ neg_den) & ~ov_range;
    wire  [15:0] nq   = 16'd0 - lo;
    wire         flip = sd & (q_r ? nq[15] : nq[7]);
    wire  [15:0] qw   = flip ? nq : lo;
    wire  [15:0] rw   = (r ^ {16{neg_num & ~ov_range}}) + {15'd0, neg_num & ~ov_range};
    assign res_w   = qw;
    assign res_d   = q_r ? rw : {rw[7:0], ov_range ? lo[15:8] : qw[7:0]};
    assign ov_twos = ~ov_range & (q_r ? lo[15] : lo[7]);
    assign nzvc = ov_range ? {neg_num, 3'b010} :
                  ov_twos  ? {3'b101, lo[0]} : {flip, (q_r ? lo == 16'd0 : lo[7:0] == 8'd0), 1'b0, lo[0]};
endmodule
