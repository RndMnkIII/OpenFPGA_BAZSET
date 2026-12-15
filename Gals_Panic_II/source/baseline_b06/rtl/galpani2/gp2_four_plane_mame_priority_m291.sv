// M291 SOURCE ONLY: priority/valid selection from original MAME four BG15
// pixels. Upstream needs FOUR real 512x256 read ports and scroll-reg snoops.
// MAME: for priority 0..3 then for layer 0..3, later valid pixels overwrite.
// To match priority/overdraw, choose highest priority, then highest layer index.
// Sprite BG8 alpha/field mask compositing is NOT implemented in this module.
// No selected QIP/RBF until integrated native hardware video oracle complete.
module gp2_four_plane_mame_priority_m291(
 input wire[3:0][15:0] plane_pixel,
 input wire[3:0] plane_enabled,
 input wire[3:0][1:0] plane_priority,
 input wire[3:0][7:0] plane_brightness,
 input wire[8:0] screen_x,
 input wire[8:0] field_origin_x,
 output reg selected_valid,
 output reg[1:0] selected_layer,
 output reg[1:0] selected_priority,
 output reg[15:0] selected_pixel,
 output reg[7:0] selected_brightness
);
 integer i;
 reg in_field;
 reg valid_now;
 always @*begin
  selected_valid=0;selected_layer=0;selected_priority=0;
  selected_pixel=0;selected_brightness=0;in_field=0;valid_now=0;
  for(i=0;i<4;i=i+1)begin
   in_field=(i!=3)||({1'b0,screen_x}>={1'b0,field_origin_x}
             &&{1'b0,screen_x}<({1'b0,field_origin_x}+10'd256));
   valid_now=plane_enabled[i]&&plane_brightness[i]!=8'd0
             &&((plane_pixel[i] & 16'h8000)!=0) &&((plane_pixel[i] & 16'h7fff)!=0)&&in_field;
   if(valid_now&&(!selected_valid
         ||plane_priority[i]>selected_priority
         ||(plane_priority[i]==selected_priority&&i>selected_layer)))begin
    selected_valid=1;
    selected_layer=i[1:0];
    selected_priority=plane_priority[i];
    selected_pixel=plane_pixel[i];
    selected_brightness=plane_brightness[i];
   end
  end
 end
endmodule
