// Blood Warrior fixed-index, balanced priority tournament.
`timescale 1ns/1ps
module kaneko_bonk_mixer(
 input wire [3:0] layer_solid,input wire [11:0] layer_cat_f,input wire [23:0] layer_colour_f,input wire [15:0] layer_pix_f,
 input wire [13:0] spr_pix,input wire [1:0] spr_prio,
 output wire [14:0] pen,output wire [2:0] prio_out,output wire sprite_won
);
 wire [2:0] c0=layer_cat_f[2:0],c1=layer_cat_f[5:3],c2=layer_cat_f[8:6],c3=layer_cat_f[11:9];
 wire a01=|layer_solid[1:0],a23=|layer_solid[3:2],any=a01||a23;
 // On equal categories, later layer wins, exactly as the original loop.
 wire w01=layer_solid[1]&&(!layer_solid[0]||c1>=c0);
 wire w23=layer_solid[3]&&(!layer_solid[2]||c3>=c2);
 wire [2:0] p01=w01?c1:c0,p23=w23?c3:c2;
 wire psel=a23&&(!a01||p23>=p01);
 wire [2:0] tpri=psel?p23:p01;
 wire [9:0] t01=w01?{layer_colour_f[11:6],layer_pix_f[7:4]}:{layer_colour_f[5:0],layer_pix_f[3:0]};
 wire [9:0] t23=w23?{layer_colour_f[23:18],layer_pix_f[15:12]}:{layer_colour_f[17:12],layer_pix_f[11:8]};
 wire [9:0] tpen=psel?t23:t01;
 // thresholds 2,3,5,7, encoded directly.
 wire [2:0] sprcmp={spr_prio[1],(~spr_prio[1]|spr_prio[0]),(|spr_prio)};
 assign sprite_won=(|spr_pix)&&(sprcmp>(any?tpri:3'd0));
 assign pen=sprite_won?{1'b1,spr_pix}:(any?{5'd0,tpen}:15'h7f00);
 assign prio_out=any?tpri:3'd0;
endmodule
