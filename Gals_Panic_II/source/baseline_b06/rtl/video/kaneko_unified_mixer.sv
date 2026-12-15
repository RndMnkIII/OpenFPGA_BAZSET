// SPDX-License-Identifier: GPL-3.0-only
// One physical combinational layer/sprite comparator for BOTH Kaneko16
// TOYBOX/GTMR KC002 and Tier1 VU002 4-layer VIEW2 boards.
// The winning tile comparator is identical in both donor mixers, so do not
// instantiate two separate copies in the single unified RBF.
// Family: 15-bit palette, default 0x7f00, sprites at 0x4000+14bit index.
// Tier1: 11-bit palette, default 0, MAME board-class palette bases and
// per-game sprite priority table and VIEW2 chip1 priority-zero behavior.
module kaneko_unified_mixer(
 input wire tier_mode,
 input wire [3:0] layer_solid,
 input wire [11:0] layer_cat_f,
 input wire [23:0] layer_colour_f,
 input wire [15:0] layer_pix_f,
 input wire [13:0] spr_pix,
 input wire [1:0] spr_prio,
 input wire tier_view2_2_pri,
 input wire [15:0] tier_spr_pri_f,
 input wire [10:0] tier_tile_colbase,tier_spr_colbase,
 output wire [14:0] pen,
 output wire [2:0] prio_out,
 output wire sprite_won
);
 function automatic [2:0] cat_of(input [11:0] cats,input [1:0] x);
   cat_of=cats[x*3+:3];
 endfunction
 function automatic [5:0] col_of(input [23:0] cols,input [1:0] x);
   col_of=cols[x*6+:6];
 endfunction
 function automatic [3:0] pix_of(input [15:0] pixels,input [1:0] x);
   pix_of=pixels[x*4+:4];
 endfunction
 wire [3:0] per_game_sprite_cmp=tier_spr_pri_f[spr_prio*4+:4];
 reg [1:0] winner;
 reg any_solid;
 integer i;
 always_comb begin
   winner=2'd0;any_solid=1'b0;
   for(i=0;i<4;i=i+1) begin
      if(layer_solid[i])begin
         if(!any_solid || cat_of(layer_cat_f,2'(i))>=cat_of(layer_cat_f,winner))
           winner=2'(i);
         any_solid=1'b1;
      end
   end
 end
 wire [2:0] cat=cat_of(layer_cat_f,winner);
 wire [2:0] tier_cat=((winner[1]&&!tier_view2_2_pri)?3'd0:cat);
 wire [2:0] tile_prio=any_solid ? (tier_mode?tier_cat:cat) : 3'd0;
 wire [3:0] family_sprite_cmp=(spr_prio==0)?4'd2:
                 (spr_prio==1)?4'd3:(spr_prio==2)?4'd5:4'd7;
 wire [3:0] compare_priority=tier_mode?per_game_sprite_cmp:family_sprite_cmp;
 assign sprite_won=(|spr_pix) && (compare_priority>{1'b0,tile_prio});
 wire [10:0] tier_tile_pen=tier_tile_colbase+
                  {1'b0,col_of(layer_colour_f,winner),4'd0}+{7'd0,pix_of(layer_pix_f,winner)};
 wire [14:0] family_tile_pen={5'd0,col_of(layer_colour_f,winner),4'd0}
                          +{11'd0,pix_of(layer_pix_f,winner)};
 wire [10:0] tier_spr_pen=tier_spr_colbase+spr_pix[10:0];
 assign pen=tier_mode ?
                 (sprite_won?{4'd0,tier_spr_pen}:
                  any_solid?{4'd0,tier_tile_pen}:15'd0) :
                 (sprite_won?(15'h4000+{1'b0,spr_pix}):
                  any_solid?family_tile_pen:15'h7f00);
 assign prio_out=tile_prio;
endmodule
