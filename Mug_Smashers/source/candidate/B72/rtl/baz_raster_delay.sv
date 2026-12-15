// Fixed two-clock presentation delay matching a registered compositor + palette.
module baz_raster_delay(
 input logic clk,rst,ce,active,hs,vs,hblank,vblank,
 output logic out_ce,out_active,out_hs,out_vs,out_hblank,out_vblank
);
 logic c0,c1;
 logic [4:0] f0,f1;
 always_ff @(posedge clk)begin
  if(rst)begin c0<=0;c1<=0;out_ce<=0;f0<=5'b01111;f1<=5'b01111;
   {out_active,out_hs,out_vs,out_hblank,out_vblank}<=5'b01111;end
  else begin
   c0<=ce;c1<=c0;out_ce<=c1;
   if(ce)f0<={active,hs,vs,hblank,vblank};
   if(c0)f1<=f0;
   if(c1){out_active,out_hs,out_vs,out_hblank,out_vblank}<=f1;
  end
 end
endmodule
