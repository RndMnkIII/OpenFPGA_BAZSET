// GP2 Girl Select photo fade GATE-ONE source-only integration stage.
// Input is ALREADY chosen (U1702) native layer. Never re-order BG8, do
// not override KC002 sprite. Full MAME BG8 window masks and 4plane
// per-priority fades still need source+ROM pixel oracle before release.
// Only native GP2 photo chosen (layer==0) is blended over the MAME
// initial black backdrop. Other layers and transparent pixels passthrough.
// 8bit fade must be pipelined in the caller alongside U743 source pixels.
module gp2_girl_select_native_bg15_alpha_stage_sourceonly (
 input wire bg_valid,
 input wire[1:0]chosen_layer,
 input wire[7:0]aligned_photo_brightness,
 input wire[23:0]chosen_rgb,
 output wire[23:0]faded_bg_rgb,
 output wire is_faded_photo
);
wire photo_active=bg_valid && chosen_layer==2'd0;
wire [23:0]source_alpha_rgb;
wire source_alpha_contributes;
gp2_mame_bg15_alpha_r32_sourceonly u_exact_mame_r32 (
 .photo_valid(photo_active),
 .brightness(aligned_photo_brightness),
 .backdrop_rgb(24'h000000),
 .photo_rgb(chosen_rgb),
 .pixel_rgb(source_alpha_rgb),
 .photo_contributes(source_alpha_contributes));
assign faded_bg_rgb=photo_active?source_alpha_rgb:chosen_rgb;
assign is_faded_photo=source_alpha_contributes;
endmodule
