`timescale 1ns/1ps
`default_nettype none

// Kaneko shared dual-OKI MAME-style reconstruction stage.
//
// MAME 0.289's default audio_resampler_lofi uses a four-point cubic
// interpolator. The two MSM6295s are linear sources with the same clock and
// phase, so sum first and interpolate once. This preserves the arcade's exact
// 2 MHz / 165 native cadence while presenting a stable 48 kHz signed-16 stream.
//
// Source/output ratio:
//      (2,000,000 / 165) / 48,000 = 25 / 99
//
// phase_num therefore advances by 25 modulo 99 on each 48 kHz output. Q10
// phase arithmetic was checked over the captured Kaneko stream: every tested
// fixed-point result was within one native decoder count of the floating MAME
// cubic.
//
// Cubic polynomial, equivalent to MAME's four-table form:
//   6*y = 6*s1 + p*(A + p*(B + p*C))
//   A = -2*s0 - 3*s1 + 6*s2 - s3
//   B =  3*s0 - 6*s1 + 3*s2
//   C =   -s0 + 3*s1 - 3*s2 + s3
//
// Both constant divisions are iterative. There are 1000 clk_sys cycles
// between output samples, so using 17 cycles for /99 and 23 cycles for /6
// removes the large combinational divider networks with no throughput penalty.
module kaneko_mame_cubic_resampler (
    input  wire                    clk,
    input  wire                    rst,
    input  wire                    native_ce,
    input  wire signed [14:0]      native_sum,
    output reg  signed [15:0]      pcm_out,
    output reg                     pcm_ce
);

localparam integer Q = 10;

// JT6295 sound_raw commits on the same edge as native_ce. Delay the strobe one
// clk_sys so native_sum is already the newly committed native sample.
reg native_ce_d;

reg signed [14:0] s0, s1, s2, s3;
reg [2:0] history_count;

// 48 MHz / 1000 = exactly 48 kHz. Lock the divider to the first native sample
// so the source/output phase relationship is deterministic.
reg        started;
reg [9:0]  out_div;
reg [6:0]  phase_num; // 0..98
wire out_tick = started && (out_div == 10'd999);

// If a native commit and output launch coincide, use the just-committed sample
// in the four-sample history.
wire signed [14:0] cap0 = native_ce_d ? s1         : s0;
wire signed [14:0] cap1 = native_ce_d ? s2         : s1;
wire signed [14:0] cap2 = native_ce_d ? s3         : s2;
wire signed [14:0] cap3 = native_ce_d ? native_sum : s3;

wire signed [22:0] e0 = {{8{cap0[14]}},cap0};
wire signed [22:0] e1 = {{8{cap1[14]}},cap1};
wire signed [22:0] e2 = {{8{cap2[14]}},cap2};
wire signed [22:0] e3 = {{8{cap3[14]}},cap3};

wire signed [22:0] a_comb = -(e0 <<< 1) - e1 - (e1 <<< 1)
                            + (e2 <<< 2) + (e2 <<< 1) - e3;
wire signed [22:0] b_comb =  e0 + (e0 <<< 1)
                            - (e1 <<< 2) - (e1 <<< 1)
                            + e2 + (e2 <<< 1);
wire signed [22:0] c_comb = -e0 + e1 + (e1 <<< 1)
                            - e2 - (e2 <<< 1) + e3;

function automatic signed [22:0] round_q10;
    input signed [34:0] v;
    reg signed [34:0] mag;
    reg signed [34:0] shifted;
    begin
        if (v >= 0) begin
            shifted = (v + 35'sd512) >>> Q;
            round_q10 = shifted[22:0];
        end else begin
            mag = -v;
            shifted = (mag + 35'sd512) >>> Q;
            round_q10 = -$signed(shifted[22:0]);
        end
    end
endfunction

// One shared multiplier is reused for all three Horner stages.
reg signed [22:0] a_reg, b_reg, op;
reg signed [15:0] s1_reg;
reg [10:0] p_reg;
wire signed [11:0] p_signed = $signed({1'b0,p_reg});
wire signed [34:0] product = op * p_signed;
wire signed [22:0] s1_ext = {{7{s1_reg[15]}},s1_reg};
wire signed [22:0] s1_times6 = (s1_ext <<< 2) + (s1_ext <<< 1);

// Exact iterative division for p_q = floor((phase_num*1024 + 49)/99).
reg [16:0] p_div_num, p_div_quot;
reg [6:0]  p_div_rem;
reg [4:0]  p_div_count;
wire [7:0] p_div_trial = {p_div_rem,p_div_num[16]};
wire       p_div_take = (p_div_trial >= 8'd99);
wire [7:0] p_div_rem_next_w = p_div_take
                              ? (p_div_trial - 8'd99)
                              : p_div_trial;
wire [6:0] p_div_rem_next = p_div_rem_next_w[6:0];
wire [16:0] p_div_quot_next = {p_div_quot[15:0],p_div_take};

// Exact iterative signed round-to-nearest division by 6.
// For negative values the magnitude is rounded first, then the sign restored,
// matching the software oracle and the previous round_div6 helper exactly.
reg [22:0] d6_num, d6_quot;
reg [2:0]  d6_rem;
reg [4:0]  d6_count;
reg        d6_neg;
wire [22:0] op_mag_plus3 = op[22]
                          ? ((~op[22:0]) + 23'd4)
                          : (op[22:0] + 23'd3);
wire [3:0] d6_trial = {d6_rem,d6_num[22]};
wire       d6_take = (d6_trial >= 4'd6);
wire [3:0] d6_rem_next_w = d6_take
                           ? (d6_trial - 4'd6)
                           : d6_trial;
wire [2:0] d6_rem_next = d6_rem_next_w[2:0];
wire [22:0] d6_quot_next = {d6_quot[21:0],d6_take};

reg [22:0] interp_mag;
reg        interp_neg;
wire signed [23:0] interp_signed = interp_neg
                                  ? -$signed({1'b0,interp_mag})
                                  :  $signed({1'b0,interp_mag});
wire signed [26:0] scaled_pcm = {{3{interp_signed[23]}},interp_signed} <<< 3;

// FSM:
// 0 wait/launch
// 1 /99 phase conversion (17 cycles)
// 2..4 cubic Horner multiply stages
// 5 initialize rounded /6
// 6 /6 magnitude division (23 cycles)
// 7 scale/saturate/commit
reg [2:0] state;

always @(posedge clk) begin
    native_ce_d <= native_ce;
    pcm_ce <= 1'b0;

    if (rst) begin
        native_ce_d <= 1'b0;
        s0 <= 15'sd0;
        s1 <= 15'sd0;
        s2 <= 15'sd0;
        s3 <= 15'sd0;
        history_count <= 3'd0;
        started <= 1'b0;
        out_div <= 10'd0;
        phase_num <= 7'd25;
        a_reg <= 23'sd0;
        b_reg <= 23'sd0;
        op <= 23'sd0;
        s1_reg <= 16'sd0;
        p_reg <= 11'd0;
        p_div_num <= 17'd0;
        p_div_quot <= 17'd0;
        p_div_rem <= 7'd0;
        p_div_count <= 5'd0;
        d6_num <= 23'd0;
        d6_quot <= 23'd0;
        d6_rem <= 3'd0;
        d6_count <= 5'd0;
        d6_neg <= 1'b0;
        interp_mag <= 23'd0;
        interp_neg <= 1'b0;
        state <= 3'd0;
        pcm_out <= 16'sd0;
    end else begin
        if (native_ce_d) begin
            s0 <= s1;
            s1 <= s2;
            s2 <= s3;
            s3 <= native_sum;
            if (history_count != 3'd4)
                history_count <= history_count + 3'd1;
            if (!started) begin
                started <= 1'b1;
                out_div <= 10'd0;
                phase_num <= 7'd25;
            end
        end

        if (started) begin
            if (out_tick) begin
                out_div <= 10'd0;
                if (phase_num >= 7'd74)
                    phase_num <= phase_num - 7'd74; // +25 -99
                else
                    phase_num <= phase_num + 7'd25;

                if ((history_count >= 3'd4) && (state == 3'd0)) begin
                    a_reg <= a_comb;
                    b_reg <= b_comb;
                    op <= c_comb;
                    s1_reg <= {{1{cap1[14]}},cap1};

                    p_div_num <= {phase_num,10'd0} + 17'd49;
                    p_div_quot <= 17'd0;
                    p_div_rem <= 7'd0;
                    p_div_count <= 5'd17;
                    state <= 3'd1;
                end
            end else begin
                out_div <= out_div + 10'd1;
            end
        end

        case (state)
            3'd0: begin end

            3'd1: begin
                p_div_num <= {p_div_num[15:0],1'b0};
                p_div_quot <= p_div_quot_next;
                p_div_rem <= p_div_rem_next;
                if (p_div_count == 5'd1) begin
                    p_reg <= p_div_quot_next[10:0];
                    p_div_count <= 5'd0;
                    state <= 3'd2;
                end else begin
                    p_div_count <= p_div_count - 5'd1;
                end
            end

            3'd2: begin
                op <= b_reg + round_q10(product);
                state <= 3'd3;
            end

            3'd3: begin
                op <= a_reg + round_q10(product);
                state <= 3'd4;
            end

            3'd4: begin
                op <= s1_times6 + round_q10(product);
                state <= 3'd5;
            end

            3'd5: begin
                d6_num <= op_mag_plus3;
                d6_quot <= 23'd0;
                d6_rem <= 3'd0;
                d6_count <= 5'd23;
                d6_neg <= op[22];
                state <= 3'd6;
            end

            3'd6: begin
                d6_num <= {d6_num[21:0],1'b0};
                d6_quot <= d6_quot_next;
                d6_rem <= d6_rem_next;
                if (d6_count == 5'd1) begin
                    interp_mag <= d6_quot_next;
                    interp_neg <= d6_neg;
                    d6_count <= 5'd0;
                    state <= 3'd7;
                end else begin
                    d6_count <= d6_count - 5'd1;
                end
            end

            3'd7: begin
                if (scaled_pcm > 27'sd32767)
                    pcm_out <= 16'sh7fff;
                else if (scaled_pcm < -27'sd32768)
                    pcm_out <= -16'sh8000;
                else
                    pcm_out <= scaled_pcm[15:0];
                pcm_ce <= 1'b1;
                state <= 3'd0;
            end

            default: state <= 3'd0;
        endcase
    end
end

endmodule
`default_nettype wire
