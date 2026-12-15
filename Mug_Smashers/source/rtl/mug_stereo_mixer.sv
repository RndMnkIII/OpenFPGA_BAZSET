// Original generic fixed-gain stereo PCM mixer. No source ROM or audio samples.
// OKI sums four signed 12-bit voices. MAME normalizes each voice by 2048,
// routes at 0.50, and converts to signed16; total contribution = raw x8.
module mug_stereo_mixer (
    input  logic               clk,
    input  logic               rst,
    input  logic               sample_ce,
    input  logic               mute,
    input  logic               pause,
    input  logic signed [15:0] fm_l,
    input  logic signed [15:0] fm_r,
    input  logic signed [13:0] adpcm,
    output logic signed [15:0] audio_l,
    output logic signed [15:0] audio_r
);
    logic signed [17:0] adpcm_scaled, mix_l, mix_r;
    // Explicit sign extension, then shift. Avoid unsigned expression promotion.
    assign adpcm_scaled = $signed({{4{adpcm[13]}},adpcm}) <<< 3;
    assign mix_l = $signed({{2{fm_l[15]}},fm_l}) + adpcm_scaled;
    assign mix_r = $signed({{2{fm_r[15]}},fm_r}) + adpcm_scaled;

    function automatic logic signed [15:0] saturate(input logic signed [17:0] sum);
        if (sum > 18'sd32767) saturate = 16'sh7fff;
        else if (sum < -18'sd32768) saturate = 16'sh8000;
        else saturate = sum[15:0];
    endfunction

    always_ff @(posedge clk) begin
        // Pause/mute takes precedence even when audio sample CE is stopped;
        // no nonzero PCM held across pause. Resume only on fresh sample CE.
        if (rst || mute || pause) begin
            audio_l <= 16'sd0;
            audio_r <= 16'sd0;
        end else if (sample_ce) begin
            audio_l <= saturate(mix_l);
            audio_r <= saturate(mix_r);
        end
    end
endmodule
