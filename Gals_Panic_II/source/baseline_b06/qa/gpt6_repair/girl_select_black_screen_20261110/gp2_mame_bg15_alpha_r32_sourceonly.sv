// GP2 GIRL SELECT video stage: MAME alpha_blend_r32 for a valid BG15
// photo over an already composited BACKDROP pixel, plus full opacity
// bypass. SOURCE-ONLY: do not select into QIP until full BG8/sprites,
// priority, pipeline alignment and physical original-ROM proof.
// MAME pinned: galpani2_v.cpp::copybg15 calls
// alpha_blend_r32(backdrop,photo,opacity) for 0<opacity<255,
// direct photo at 255 and no write for opacity==0 or missing pixel.
// drawgfx.h alpha_blend_r32: (src*a+dst*(256-a)) >> 8 per 8-bit lane.
// BAD_DIV255 is deliberate negative oracle mutation; never synthesize.
module gp2_mame_bg15_alpha_r32_sourceonly #(
 parameter BAD_DIV255=0
)(
 input wire photo_valid,
 input wire [7:0] brightness,
 input wire [23:0] backdrop_rgb,
 input wire [23:0] photo_rgb,
 output wire [23:0] pixel_rgb,
 output wire photo_contributes
);
function automatic [7:0] blend8(
 input [7:0] dst,src,alpha
);
reg [16:0] acc;
begin
 if(alpha==8'd0)blend8=dst;
 else if(alpha==8'hff)blend8=src;
 else begin
  if(BAD_DIV255)
   acc = (17'(src)*17'(alpha)+17'(dst)*(17'd255-17'(alpha)));
  else
   acc = (17'(src)*17'(alpha)+17'(dst)*(17'd256-17'(alpha)));
  blend8=acc[15:8];
 end
end
endfunction
assign photo_contributes=photo_valid&&(brightness!=0);
assign pixel_rgb=!photo_contributes?backdrop_rgb:
{blend8(backdrop_rgb[23:16],photo_rgb[23:16],brightness),
 blend8(backdrop_rgb[15:8],photo_rgb[15:8],brightness),
 blend8(backdrop_rgb[7:0],photo_rgb[7:0],brightness)};
endmodule
