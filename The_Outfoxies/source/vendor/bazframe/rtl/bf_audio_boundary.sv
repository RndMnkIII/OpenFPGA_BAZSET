// No sample-rate conversion. Board-specific producer must present signed PCM.
module bf_audio_boundary (
    input wire sample_valid, input wire signed [15:0] left,right,
    input wire mute,
    output wire pcm_valid, output wire signed [15:0] pcm_l,pcm_r
);
    assign pcm_valid=sample_valid;
    assign pcm_l=mute ? 16'sd0 : left;
    assign pcm_r=mute ? 16'sd0 : right;
endmodule
