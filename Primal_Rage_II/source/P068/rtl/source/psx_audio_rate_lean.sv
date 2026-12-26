// Same servo as psx_audio_rate.sv (prepare --audio-rate-lean), with the
// position update rearranged: s = position + correction, then a wrap test
// and the +147 / -13 step act on s[25:16] only, because 147<<16 (nominal)
// and 13<<16 (160<<16 minus nominal) have zero low halves. Every output
// equals the original's on every clock (run_pocket_audio_rate_lean.py).
// Rational 147/160 nominal rate with bounded FIFO-occupancy feedback.
// Fraction units are 1/(160*65536) source samples.
module psx_audio_rate (
    input wire clk, reset, advance,
    input wire [6:0] level,
    output wire [7:0] phase_coarse,
    output wire [15:0] phase_fine,
    output reg need_input = 1'b1,
    output reg signed [15:0] correction = 0
);
    reg [23:0] position = 0;
    reg signed [13:0] integral = 0; // +/-4933 fits signed 14
    reg [7:0] servo_count = 0;
    wire signed [7:0] raw_error = $signed({1'b0,level}) - 8'sd32; // -32..95
    // A two-frame dead band avoids correcting normal FIFO/clock jitter.
    wire signed [7:0] error = raw_error > 2 ? raw_error-8'sd2 :
                              raw_error < -2 ? raw_error+8'sd2 : 8'sd0;
    wire signed [16:0] proportional = {error,9'b0}; // shift, signed range -15360..47616
    wire signed [16:0] control = proportional + integral; // -20293..52549
    function automatic signed [13:0] bounded(input signed [16:0] value);
        if (value > 17'sd4933) bounded = 14'sd4933;
        else if (value < -17'sd4933) bounded = -14'sd4933;
        else bounded = value[13:0];
    endfunction
    wire signed [13:0] next_correction = bounded(control);
    // -4933 <= s < 10485760 + 4933; the original's next_position is
    // s + (147 << 16), and it wraps when that reaches 160 << 16.
    wire signed [24:0] s = $signed({1'b0,position}) + next_correction;
    wire wrap = !s[24] && s[23:16] >= 8'd13;
    // Consumers use only the low eight high-phase bits; modulo addition is exact.
    wire [7:0] high = s[23:16] + (wrap ? -8'sd13 : 8'd147);
    assign phase_coarse = position[23:16];
    assign phase_fine = position[15:0];
    always @(posedge clk) begin
        if (reset) begin
            position <= 0;
            need_input <= 1;
            integral <= 0;
            correction <= 0;
            servo_count <= 0;
        end else if (advance) begin
            need_input <= wrap;
            position <= {high, s[15:0]};
            correction <= next_correction;
            servo_count <= servo_count + 8'd1;
            if (&servo_count) integral <= bounded($signed(integral) + $signed(error));
        end
    end
endmodule
