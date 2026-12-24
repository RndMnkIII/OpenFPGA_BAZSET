//============================================================================
//
//  pacman_wsg.sv - Pac-Man board waveform sound generator (3 voices, registers 5040-505F)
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
//  The board circuit: two 16 x 4 register files, a 4-bit adder and the 3M timing PROM stepping all three voices
//  through every 64 pixel clocks (hcnt[5:0]).
//    regs A (5040-504F): voice accumulators (nibble 0 = lowest) and wave select; the CPU and the adder write it
//    regs B (5050-505F): voice frequencies and volume; only the CPU writes it
//  hcnt[1] = 0: the CPU's address / data reach the register files; hcnt[1] = 1: the sequencer's (register hcnt[5:2],
//  data = the adder result in acc[4:1]). Per pixel clock the timing PROM gives four strobes (masks below, bit n =
//  hcnt[5:0] = n): ADD acc <= {carry, sum, acc[4]} (sum = A + B + carry), A_WE regs A <= sum, SMP the voice of
//  group hcnt[5:4] (1-3) takes its sample, CLR acc <= 0. A CPU write to regs A (wr0) uses the slots hcnt[1:0] = 1.
//  Wave PROM address = {wave select[2:0], acc[4:0]}; sample = (wave - 8) x volume.
//
//============================================================================

module pacman_wsg
(
    input               clk,
    input               ce6,
    input         [8:0] hcnt,

    input         [3:0] ab,
    input         [3:0] db,
    input               wr0,                // CPU write, 5040-504F
    input               wr1,                // CPU write, 5050-505F
    input               sound_on,

    output        [7:0] wave_a,
    input         [7:0] wave_q,
    output ram_pool_pkg::pram_i_t [1:0] pr_i,   // [0] regs B, [1] regs A
    input  ram_pool_pkg::pram_o_t [1:0] pr_o,

    output reg signed [15:0] audio = 16'sd0
);

localparam [63:0] SEQ_ADD  = 64'h0444404444044444;
localparam [63:0] SEQ_A_WE = 64'h0888808888088888;
localparam [63:0] SEQ_SMP  = 64'h8000080000800000;
localparam [63:0] SEQ_CLR  = 64'h0000100001000001;

wire [5:0] step   = hcnt[5:0];
wire       seq_on = hcnt[1];
wire       s_add  = ~wr0 & SEQ_ADD[step];
wire       s_a_we =  wr0 ? (hcnt[1:0] == 2'b01) : SEQ_A_WE[step];
wire       s_smp  = ~wr0 & SEQ_SMP[step];
wire       s_clr  = ~wr0 & SEQ_CLR[step];

reg  [5:0] acc = 6'd0;                      // [5] carry, [4:1] last sum, [0] previous sum's top bit

wire [3:0] reg_sel = seq_on ? hcnt[5:2] : ab;
wire [3:0] reg_din = seq_on ? acc[4:1]  : db;

assign pr_i[0].a_addr = {12'd0, reg_sel};
assign pr_i[0].a_d    = {4'd0, reg_din};
assign pr_i[0].a_we   = ce6 & wr1;
assign pr_i[0].b_addr = {12'd0, reg_sel};
assign pr_i[0].b_d    = 8'd0;
assign pr_i[0].b_we   = 1'b0;

assign pr_i[1].a_addr = {12'd0, reg_sel};
assign pr_i[1].a_d    = {4'd0, reg_din};
assign pr_i[1].a_we   = ce6 & s_a_we;
assign pr_i[1].b_addr = {12'd0, reg_sel};
assign pr_i[1].b_d    = 8'd0;
assign pr_i[1].b_we   = 1'b0;

/* verilator lint_off UNUSED */
wire [7:0] reg_b_q = pr_o[0].b_q;
wire [7:0] reg_a_q = pr_o[1].b_q;
/* verilator lint_on UNUSED */
wire [3:0] reg_b = reg_b_q[3:0];
wire [3:0] reg_a = reg_a_q[3:0];

wire [4:0] sum = {1'b0, reg_a} + {1'b0, reg_b} + {4'd0, acc[5]};

always @(posedge clk) begin
    if (ce6) begin
        if (s_clr)      acc <= 6'd0;
        else if (s_add) acc <= {sum, acc[4]};
    end
end

assign wave_a = {reg_a[2:0], acc[4:0]};

wire signed [8:0] sample = ($signed({5'd0, wave_q[3:0]}) - 9'sd8) * $signed({5'd0, reg_b});
reg  signed [8:0] voice1 = 9'sd0, voice2 = 9'sd0, voice3 = 9'sd0;

always @(posedge clk) begin
    if (ce6) begin
        if (!sound_on) begin
            voice1 <= 9'sd0;
            voice2 <= 9'sd0;
            voice3 <= 9'sd0;
        end
        else if (s_smp) begin
            case (hcnt[5:4])
                2'd1:    voice1 <= sample;
                2'd2:    voice2 <= sample;
                2'd3:    voice3 <= sample;
                default: ;
            endcase
        end
        audio <= (voice1 + voice2 + voice3) * 16'sd80;
    end
end

endmodule
