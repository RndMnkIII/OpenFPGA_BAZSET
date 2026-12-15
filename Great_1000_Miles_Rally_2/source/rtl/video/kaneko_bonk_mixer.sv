// Bonk/GTMR four-layer + KC002 priority mixer, 15-bit palette index.
`timescale 1ns/1ps
module kaneko_bonk_mixer(
 input wire [3:0] layer_solid,input wire [11:0] layer_cat_f,input wire [23:0] layer_colour_f,input wire [15:0] layer_pix_f,
 input wire [13:0] spr_pix,input wire [1:0] spr_prio,
 output wire [14:0] pen,output wire [2:0] prio_out,output wire sprite_won
);
 // R2-014: the selected pixel must depend EXPLICITLY on layer_pix_f.
 // Old col_of()/pix_of() read module-global inputs from functions whose only
 // formal input was 'win'. Icarus held tpen one pixel stale while win stayed
 // constant: real MAME 0.289 frame1800 x75 y40 expected pen34, old pen33.
 // Direct indexed signal muxes are equivalent hardware with complete
 // combinational dependencies. Preserve layer ordering and tie policy.
 logic [1:0] win;logic any;
 always_comb begin
  win=0;any=0;
  for(int i=0;i<4;i++)if(layer_solid[i])begin
   if(!any||layer_cat_f[i*3+:3]>=layer_cat_f[win*3+:3])win=2'(i);
   any=1;
  end
 end
 wire [2:0] tpri=layer_cat_f[win*3+:3];
 wire [5:0] selected_colour=layer_colour_f[win*6+:6];
 wire [3:0] selected_pixel=layer_pix_f[win*4+:4];
 wire [14:0] tpen={5'd0,selected_colour,4'd0}+{11'd0,selected_pixel};
 wire [3:0] sprcmp=(spr_prio==0)?4'd2:(spr_prio==1)?4'd3:(spr_prio==2)?4'd5:4'd7;
 assign sprite_won=(|spr_pix)&&(sprcmp>{1'b0,(any?tpri:3'd0)});
 // MAME fill_bitmap uses 0x7f00 for KC002/type-1 sprite hardware.
 assign pen=sprite_won?(15'h4000+{1'b0,spr_pix}):(any?tpen:15'h7f00);
 assign prio_out=any?tpri:3'd0;
endmodule
