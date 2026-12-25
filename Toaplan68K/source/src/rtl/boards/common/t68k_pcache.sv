//============================================================================
//  t68k_pcache - Toaplan68K 68000 program ROM cache (ROM in DDR3, cache in pool blocks 13 / 14)
//  Copyright (C) 2026 Rodimus
//
//  Permission is hereby granted, free of charge, to any person obtaining a
//  copy of this software and associated documentation files (the "Software"),
//  to deal in the Software without restriction, including without limitation
//  the rights to use, copy, modify, merge, publish, distribute, sublicense,
//  and/or sell copies of the Software, and to permit persons to whom the
//  Software is furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
//  FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
//  DEALINGS IN THE SOFTWARE.
//
//============================================================================
//
//  Direct mapped, 1024 lines of one 8-byte DDR3 row. DDR3 byte k = 68000 address k (even = D15-8).
//  Block 13 = data {line, byte}, block 14 = tags {valid, A19-13}, cleared for 1024 clocks after reset.
//  req: one-clock pulse with wa; done pulses with q (hit: 2 clocks; miss: one row read + 8 clocks).
//
//============================================================================

module t68k_pcache
(
    input  logic        clk,
    input  logic        reset,
    input  logic [24:0] base,                       // index-0 byte address of the program

    input  logic        req,
    input  logic [19:1] wa,
    output logic        done,
    output logic [15:0] q,

    output logic        dr_req,                     // rom_rows client (req = one-clock pulse, addr held until gnt)
    output logic [24:0] dr_addr,
    input  logic        dr_gnt,
    input  logic        dr_rdy,
    input  logic [63:0] dr_q,

    output ram_pool_pkg::pram_i_t [1:0] pr_i,       // [0] = 13 data, [1] = 14 tags
    input  ram_pool_pkg::pram_o_t [1:0] pr_o
);

localparam logic [2:0] S_IDLE = 3'd0, S_LOOK = 3'd1, S_REQ = 3'd2, S_GNT = 3'd3, S_WAIT = 3'd4, S_FILL = 3'd5;
logic  [2:0] st;

logic [19:1] a;
logic [63:0] row;
logic        pend;                                  // a request waits (arrived during the tag clear)
logic  [2:0] fi;
logic        clr;
logic  [9:0] ci;

wire  [7:0] tag_q = pr_o[1].a_q;
wire        hit   = tag_q == {1'b1, a[19:13]};

always_comb begin
    pr_i = '0;
    pr_i[0].a_addr = {3'd0, a[12:1], 1'b0};
    pr_i[0].b_addr = {3'd0, a[12:1], 1'b1};
    pr_i[1].a_addr = {6'd0, a[12:3]};
    if (st == S_IDLE && req && !clr) begin
        pr_i[0].a_addr = {3'd0, wa[12:1], 1'b0};
        pr_i[0].b_addr = {3'd0, wa[12:1], 1'b1};
        pr_i[1].a_addr = {6'd0, wa[12:3]};
    end
    if (st == S_FILL) begin
        pr_i[0].a_addr = {3'd0, a[12:3], fi};
        pr_i[0].a_d    = row[{fi, 3'b000} +: 8];
        pr_i[0].a_we   = 1'b1;
        pr_i[1].a_d    = {1'b1, a[19:13]};
        pr_i[1].a_we   = fi == 3'd7;
    end
    if (clr) begin
        pr_i[1].a_addr = {6'd0, ci};
        pr_i[1].a_d    = 8'd0;
        pr_i[1].a_we   = 1'b1;
    end
end

assign dr_req  = st == S_REQ;
assign dr_addr = base + {5'd0, a[19:3], 3'd0};

always_ff @(posedge clk) begin
    done <= 1'b0;
    if (reset) begin
        st <= S_IDLE; clr <= 1'b1; ci <= 10'd0; fi <= 3'd0; pend <= 1'b0;
    end else if (clr) begin
        ci <= ci + 10'd1;
        if (ci == 10'h3FF) clr <= 1'b0;
        if (req) begin a <= wa; pend <= 1'b1; end
    end else begin
        case (st)
            S_IDLE: if (req) begin a <= wa; st <= S_LOOK; end
                    else if (pend) begin pend <= 1'b0; st <= S_LOOK; end
            S_LOOK: if (hit) begin
                        q <= {pr_o[0].a_q, pr_o[0].b_q}; done <= 1'b1; st <= S_IDLE;
                    end else st <= S_REQ;
            S_REQ:  st <= S_GNT;
            S_GNT:  if (dr_gnt) st <= S_WAIT;
            S_WAIT: if (dr_rdy) begin row <= dr_q; fi <= 3'd0; st <= S_FILL; end
            S_FILL: begin
                        fi <= fi + 3'd1;
                        if (fi == 3'd7) begin
                            q <= {row[{a[2:1], 1'b0, 3'b000} +: 8], row[{a[2:1], 1'b1, 3'b000} +: 8]};
                            done <= 1'b1; st <= S_IDLE;
                        end
                    end
            default: st <= S_IDLE;
        endcase
    end
end

endmodule
