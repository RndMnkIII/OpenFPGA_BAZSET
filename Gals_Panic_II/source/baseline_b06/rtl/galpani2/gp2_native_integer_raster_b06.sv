// B06 R2/R8 source correction: GP2 constant 48MHz/8 pixel CE, not fractional.
// 390x256 gives 60.0961538Hz (0.16026% above MAME's 60Hz target).
// 320x240 original visible; 70 porch pixels. PCB pixel/totals still unverified.
// All other Kaneko profiles must keep their original 384x260 /Tier264.
module gp2_mame_frame60_raster #(
 parameter BAD_VTOTAL260=0
)(
 input wire clk48,reset,gp2_active,
 output wire ce_pix,
 output reg[9:0]hcnt,vcnt,
 output wire hs,vs,de,line_start,frame_start,irq128,irq240,
 output reg[31:0]line_count,frame_count
);
reg[2:0]pixel_div=0;
initial begin hcnt=0;vcnt=0;line_count=0;frame_count=0;end
assign ce_pix=gp2_active&&!reset&&(pixel_div==3'd7);
wire[9:0]vtotal=BAD_VTOTAL260?10'd260:10'd256;
assign de=gp2_active&&hcnt<10'd320&&vcnt<10'd240;
assign hs=hcnt>=10'd336&&hcnt<10'd368;
assign vs=vcnt>=10'd248&&vcnt<10'd256;
assign line_start=ce_pix&&hcnt==0;
assign frame_start=line_start&&vcnt==0;
assign irq128=line_start&&vcnt==10'd128;
assign irq240=line_start&&vcnt==10'd240;
always @(posedge clk48)begin
 if(reset||!gp2_active)begin
  pixel_div<=0;hcnt<=0;vcnt<=0;line_count<=0;frame_count<=0;
 end else begin
  pixel_div<=pixel_div+1'b1;
  if(ce_pix)begin
   if(hcnt==10'd389)begin
    hcnt<=0;line_count<=line_count+1;
    if(vcnt==vtotal-1'b1)begin
     vcnt<=0;frame_count<=frame_count+1;
    end else vcnt<=vcnt+1'b1;
   end else hcnt<=hcnt+1'b1;
  end
 end
end
endmodule
