`timescale 1ns/1ps
`default_nettype none

// B208 MAME 0.289 original Diamond Run authentic YM2203 prescaler clocks.
 // MAME original first 4 sound CPU writes are 2D to YM0/YM1, 2E to YM0/YM1
 // (DR_B73 original unmodified MAME bus oracle). YM2203 resets to /6 and
 // original game immediately requests FM prescaler /3 (period 1152 SYS48
 // cycles), NOT /6 (period 2304). The previous B207 p=(age*4)/9 fixed /6
 // and never reached full cubic phase during actual game music.
 // Also support potential 2F FM prescaler /2 (period 768 SYS48 cycles)
 // by classifying the ACTUAL native sample-to-sample interval separately
 // on each chip. Therefore no hardcoded game prescaler in output ratio.
 // N=6 => p=round(age*4/9), N=3 => p=round(age*8/9),
 // N=2 => p=round(age*4/3), all calculated with 14-bit exact divider.
// Adapted from the owner's GPLv3 B.Rap Boys MAME 0.289 cubic audio fix.
// JT03 produces FM samples when snd_sample fires (YM2203 clock/72).
// Unlike B.Rap's 2MHz/165 OKI pair, each YM FM chip has an INDEPENDENT
// native sample phase; instantiate once per chip, never share native history.
// Actual SYS48 native interval depends on game 2D/2E/2F commands:
 // /6 = 2304, /3 = 1152, /2 = 768 clocks.
// 192kHz JTFRAME rcmix reads the *previous registered* pcm_out each
// sample event; four-point cubic smoothes source-domain staircase images.
// Fraction Q10 at mixer_ce changes with real native period /6,/3,/2,
// iteratively computed using 14 cycles /9 and 23 cycles /6.
// MAME cubic: 6*y = 6*s1 + p*(A+p*(B+p*C)).
// Here YM FM PCM is already signed-16; there is NO OKI x8 scaling.
// This module is not proof of hardware timbre without owner's playback.
module diamrun_ym2203_mame_cubic_fm_b208 (
    input  wire                    clk,
    input  wire                    rst,
    input  wire                    native_ce,
    input  wire signed [15:0]      native_sum,
    input  wire                    mixer_ce_192k,
    output reg  signed [15:0]      pcm_out,
    output reg                     pcm_ce
);

localparam integer Q = 10;

// JT6295 sound_raw commits on the same edge as native_ce. Delay the strobe one
// clk_sys so native_sum is already the newly committed native sample.
reg native_ce_d;
// JT03's snd_sample comes from jt12_reg.zero, which remains asserted
// between cen_ym enables. Convert it to exactly one 48MHz commit pulse.
reg native_level_prev;
wire native_edge = native_ce && !native_level_prev;

reg signed [15:0] s0, s1, s2, s3;
reg [2:0] history_count;

// 48 MHz / 1000 = exactly 48 kHz. Lock the divider to the first native sample
// so the source/output phase relationship is deterministic.
reg        started;
reg [11:0] age_clk; // elapsed actual 48MHz clock cycles since this JT03 commit
// Native prescale mode (0=/6,1=/3,2=/2) separately latched PER JT03.
// The source's next sample edge measures the previous native period.
reg [1:0] native_div_mode;
wire out_tick = started && mixer_ce_192k;

// If a native commit and mixer launch coincide, use the just-committed sample
// in the four-sample history.
wire signed [15:0] cap0 = native_ce_d ? s1         : s0;
wire signed [15:0] cap1 = native_ce_d ? s2         : s1;
wire signed [15:0] cap2 = native_ce_d ? s3         : s2;
wire signed [15:0] cap3 = native_ce_d ? native_sum : s3;

wire signed [22:0] e0 = {{7{cap0[15]}},cap0};
wire signed [22:0] e1 = {{7{cap1[15]}},cap1};
wire signed [22:0] e2 = {{7{cap2[15]}},cap2};
wire signed [22:0] e3 = {{7{cap3[15]}},cap3};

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

// Per-chip measured /6,/3,/2 native period and exact Q10 phase divider.
reg [13:0] p_div_num, p_div_quot;
reg [3:0]  p_div_rem;
reg [4:0]  p_div_count;
reg [4:0]  p_div_den_latched; // freeze denominator for all 14 divide cycles
wire [4:0] p_div_trial = {p_div_rem,p_div_num[13]};
wire [4:0] p_div_den = p_div_den_latched;
wire       p_div_take = (p_div_trial >= p_div_den);
wire [4:0] p_div_rem_next_w = p_div_take
                              ? (p_div_trial - p_div_den)
                              : p_div_trial;
wire [3:0] p_div_rem_next = p_div_rem_next_w[3:0];
wire [13:0] p_div_quot_next = {p_div_quot[12:0],p_div_take};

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
wire signed [26:0] scaled_pcm = {{3{interp_signed[23]}},interp_signed};

// FSM:
// 0 wait/launch
// 1 /99 phase conversion (17 cycles)
// 2..4 cubic Horner multiply stages
// 5 initialize rounded /6
// 6 /6 magnitude division (23 cycles)
// 7 scale/saturate/commit
reg [2:0] state;

always @(posedge clk) begin
    native_level_prev <= native_ce;
    native_ce_d <= native_edge;
    pcm_ce <= 1'b0;

    if (rst) begin
        native_level_prev <= 1'b0;
        native_ce_d <= 1'b0;
        s0 <= 16'sd0;
        s1 <= 16'sd0;
        s2 <= 16'sd0;
        s3 <= 16'sd0;
        history_count <= 3'd0;
        started <= 1'b0;
        age_clk <= 12'd0;
        native_div_mode <= 2'd0; // YM2203 reset default prescaler /6
        a_reg <= 23'sd0;
        b_reg <= 23'sd0;
        op <= 23'sd0;
        s1_reg <= 16'sd0;
        p_reg <= 11'd0;
        p_div_num <= 14'd0;
        p_div_quot <= 14'd0;
        p_div_rem <= 4'd0;
        p_div_count <= 5'd0;
        p_div_den_latched <= 5'd9;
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
            // Measure interval since prior native FM commit. The two
            // chips' sample edges are NOT necessarily synchronous.
            if(started) begin
                if(age_clk < 12'd960)
                    native_div_mode <= 2'd2; // /2: nominal 768 SYS48
                else if(age_clk < 12'd1728)
                    native_div_mode <= 2'd1; // /3: nominal 1152 SYS48
                else
                    native_div_mode <= 2'd0; // /6: nominal 2304 SYS48
            end
            age_clk <= 12'd0;
            if (!started)
                started <= 1'b1;
        end

        // Must count physical cycles, not assume a common phase for the two
        // YM2203 chips. Clocked at 48MHz, 2304 ticks per native FM sample.
        if (started && !native_ce_d && age_clk < 12'd2303)
            age_clk <= age_clk + 12'd1;
        if (out_tick) begin
                if ((history_count >= 3'd4) && (state == 3'd0)) begin
                    a_reg <= a_comb;
                    b_reg <= b_comb;
                    op <= c_comb;
                    s1_reg <= cap1;

                    // Match MAME native-rate cubic reconstruction for the
                    // PRESCALER actually used by this independent YM2203.
                    // Each mode uses exact 14-bit long division with
                    // denominator3 (/2 mode) or9 (/3 and /6 modes).
                    case(native_div_mode)
                      2'd2: p_div_num <= {age_clk,2'b00} + 14'd1; // 4*age/3
                      2'd1: p_div_num <= {age_clk,3'b000} + 14'd4; // 8*age/9
                      default: p_div_num <= {age_clk,2'b00} + 14'd4; // 4*age/9
                    endcase
                    p_div_quot <= 14'd0;
                    p_div_rem <= 4'd0;
                    p_div_count <= 5'd14;
                    // Native FM can commit while the phase divider is busy.
                    // Keep numerator and denominator from the SAME mode/edge.
                    p_div_den_latched <= native_div_mode==2'd2 ? 5'd3 : 5'd9;
                    // GPT6 2026-10-24: Never extrapolate a 4-tap cubic beyond
                    // p=1 on a lengthened YM sample interval (/3 -> /6
                    // or /2 -> /6). The previous mode remains latched until
                    // the next native commit; without this guard, p>1024
                    // and the 14-bit numerator can wrap when age>=2048.
                    // This guard is unreachable for correctly paced native
                    // intervals, so steady /6,/3,/2 interpolation is intact.
                    if ((native_div_mode==2'd2 && age_clk>=12'd768) ||
                        (native_div_mode==2'd1 && age_clk>=12'd1152) ||
                        (native_div_mode==2'd0 && age_clk>=12'd2304)) begin
                        p_reg <= 11'd1024;
                        state <= 3'd2;
                    end else begin
                        state <= 3'd1;
                    end
                end
        end

        case (state)
            3'd0: begin end

            3'd1: begin
                p_div_num <= {p_div_num[12:0],1'b0};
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
