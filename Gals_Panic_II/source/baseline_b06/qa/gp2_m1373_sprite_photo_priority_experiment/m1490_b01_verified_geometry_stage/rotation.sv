// SPDX-License-Identifier: GPL-3.0-only
// One unified V3 output-only rotation decoder.
// MAME: Explosive Breaker ROT90, Wing Force ROT270; remaining Tier1 ROT0.
// Physical raster, native arcade pixel clocks and game CPU never rotated.
module kaneko_unified_rotation_config(
 input wire [7:0] game_id,
 input wire tier_active,
 input wire [2:0] osd_mode,
 input wire direct_video,
 output wire rotate_ccw,
 output wire no_rotate,
 output wire flip_180,
 output wire extra_scaler
);
 wire [2:0] mode=direct_video?3'd0:osd_mode;
 // Pack'n Bang and its prototype are native ROT90, Berlin Wall is ROT0.
 wire auto_enabled=(game_id==8'h40 || game_id==8'h41 || game_id==8'h42) || (tier_active &&
   (game_id==8'h00 || game_id==8'h03 ||
    game_id==8'h23 || game_id==8'h24));
 assign rotate_ccw=(mode==3'd1)?(tier_active && game_id==8'h03):
                    (mode==3'd3);
 assign flip_180=(mode==3'd4);
 assign no_rotate=(mode==3'd0)||(mode>=3'd5)||flip_180||
                  ((mode==3'd1)&&!auto_enabled);
 assign extra_scaler=(!no_rotate||flip_180)&&!direct_video;
endmodule
