// Generic active-low arcade input and native RGB/signed PCM boundary.
// Platform adapter only; no game logic or content.
module arcade_native_boundary(
 input wire [3:0] p1_pressed,p2_pressed,
 input wire [1:0] coin_pressed,start_pressed,
 input wire [1:0] p1_actions,p2_actions,
 input wire [3:0] service_pressed,
 input wire [7:0] r,g,b,
 input wire hblank,vblank,video_enabled,audio_enabled,
 input wire signed [15:0] pcm_l,pcm_r,
 output wire [3:0] p1_n,p2_n,service_n,
 output wire [1:0] coin_n,start_n,p1_actions_n,p2_actions_n,
 output wire de,
 output wire [23:0] rgb,
 output wire signed [15:0] audio_l,audio_r
);
 assign p1_n=~p1_pressed;
 assign p2_n=~p2_pressed;
 assign coin_n=~coin_pressed;
 assign start_n=~start_pressed;
 assign p1_actions_n=~p1_actions;
 assign p2_actions_n=~p2_actions;
 assign service_n=~service_pressed;
 assign de=video_enabled && !hblank && !vblank;
 assign rgb=de ? {r,g,b}:24'b0;
 assign audio_l=audio_enabled ? pcm_l:16'sd0;
 assign audio_r=audio_enabled ? pcm_r:16'sd0;
endmodule
