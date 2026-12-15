// SPDX-License-Identifier: GPL-3.0-only
// Berlin Wall genuine MAME 0.289 GRB555 sprite/VIEW2/BG15 mixer.
// MAME kaneko16_v.cpp screen_update_common: tile cat passes 0..7, layer0
// before layer1; kaneko_spr.cpp copybitmap_common overlays VU002 sprite
// if m_priority.sprite[priority] > screen.priority()[pixel].
// Sprite thresholds {1,2,3,8}, the final tile category is 0..7.
// Bitmap is the opaque 15bpp underlay. Palette is xGRB555 with colbase=0
// sprites; VIEW2 begins at 0x400. Synchronous BRAM palette read 1 sys clk.
// Sprite read and linebuffer outputs must be aligned to BG15 coordinate.
module berlinwall_final_rgb_mixer(
 input wire clk_sys,reset,pixel_ce,display_enable,video_de,
 input wire [7:0] x,y,
 input wire [23:0] bg15_rgb,
 input wire [1:0] tile_enable,
 input wire [18:0] tile_layer0,tile_layer1,
 input wire [13:0] sprite_pixel,
 input wire [1:0] sprite_priority,
 output wire [10:0] palette_bram_addr,
 input wire [15:0] palette_bram_q,
 output reg rgb_valid,rgb_de,
 output reg [7:0] rgb_x,rgb_y,
 output reg [23:0] rgb888,
 output wire [1:0] pixel_source,
 output wire sprite_wins
);
 wire [1:0] tile_winner;
 wire [10:0] tile_palette;
 wire [23:0] pass_bg_rgb;
 wire tile_has_colour;
 wire [2:0] final_category;
 berlinwall_view2_priority_mixer u_verified_mame_tile_priority(
 .display_enable(display_enable),.layer_enable(tile_enable),
 .layer0_sample(tile_layer0),.layer1_sample(tile_layer1),
 .original_bg15_rgb(bg15_rgb),
 .selected_source(tile_winner),.palette_index(tile_palette),
 .base_rgb(pass_bg_rgb),.needs_palette(tile_has_colour),
 .output_category(final_category));
 wire [3:0] threshold=(sprite_priority==2'd0)?4'd1:
                     (sprite_priority==2'd1)?4'd2:
                     (sprite_priority==2'd2)?4'd3:4'd8;
 assign sprite_wins=display_enable && (sprite_pixel!=0) &&
                    threshold>{1'b0,(tile_has_colour?final_category:3'd0)};
 assign pixel_source=sprite_wins?2'd3:tile_winner;
 wire take_palette=sprite_wins||tile_has_colour;
 // 2048 words of palette; original VU002 uses colour*16+pen, <1024.
 assign palette_bram_addr=sprite_wins?sprite_pixel[10:0]:tile_palette;
 reg pending_pixel=0,pending_palette=0,pending_de=0;
 reg [7:0] pending_x=0,pending_y=0;
 reg [23:0] pending_bg=0;
 wire [4:0] r5=palette_bram_q[9:5];
 wire [4:0] g5=palette_bram_q[14:10];
 wire [4:0] b5=palette_bram_q[4:0];
 wire [23:0] palette_rgb={r5,r5[4:2],g5,g5[4:2],b5,b5[4:2]};
 always @(posedge clk_sys)begin
  if(reset)begin
    pending_pixel<=0;pending_palette<=0;pending_de<=0;
    pending_x<=0;pending_y<=0;pending_bg<=0;
    rgb_valid<=0;rgb_de<=0;rgb_x<=0;rgb_y<=0;rgb888<=0;
  end else begin
    pending_pixel<=pixel_ce;
    if(pixel_ce)begin
      pending_palette<=take_palette;
      pending_de<=video_de;
      pending_x<=x;pending_y<=y;
      pending_bg<=bg15_rgb;
    end
    rgb_valid<=pending_pixel;
    if(pending_pixel)begin
      rgb_de<=pending_de;
      rgb_x<=pending_x;rgb_y<=pending_y;
      rgb888<=!pending_de?24'd0:(pending_palette?palette_rgb:pending_bg);
    end
  end
 end
endmodule
