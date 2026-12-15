// Pixel-boundary stabilizer for MiSTer native/direct video.
// Mirrors the input-register stage used by ppriest/Arcade-Seta_MiSTer
// arcade_video: sample the completed game pixel only at CE and hold it for
// the entire physical pixel interval. This prevents the analog VGA/CRT path
// from exposing 48 MHz renderer/palette pipeline transitions between pixels.
module video_pixel_hold (
    input         clk,
    input         ce_in,
    input  [23:0] rgb_in,
    input         hs_in,
    input         vs_in,
    input         de_in,
    output reg [23:0] rgb_out = 24'd0,
    output reg        hs_out  = 1'b0,
    output reg        vs_out  = 1'b0,
    output reg        de_out  = 1'b0,
    output reg        ce_out  = 1'b0
);

always @(posedge clk) begin
    // Delay CE one clk so downstream sees the newly captured pixel and its
    // sync/DE together. Input pixels remain at the native arcade cadence.
    ce_out <= ce_in;
    if (ce_in) begin
        rgb_out <= rgb_in;
        hs_out  <= hs_in;
        vs_out  <= vs_in;
        de_out  <= de_in;
    end
end

endmodule
