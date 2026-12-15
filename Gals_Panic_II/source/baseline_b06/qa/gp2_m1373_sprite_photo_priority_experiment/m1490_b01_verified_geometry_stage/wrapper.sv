// GP2 source-only wrapper around the Rainbow TV2287 CRT linebuffer.
// Native 390x256, fixed 8 cycles/pixel. Changes are output-only.
// Restrict enlargement to +4; preserve complete active pixels and porch.
// Frame-latch settings, neutral mode remains an exact wire bypass.
module gp2_b01_crt_geometry(
 input wire clk,reset,enable,
 input wire signed[4:0] size_req,
 input wire signed[5:0] hpos_req,
 input wire signed[4:0] vpos_req,
 input wire native_ce,native_hs,native_vs,native_hb,native_vb,
 input wire[23:0] native_rgb,
 output wire ce,hs,vs,de,
 output wire[23:0] rgb,
 output wire active
);
reg vb_d=1,hb_d=1,committed=0,enabled=0;
reg signed[4:0] size=0,vpos=0;
reg signed[5:0] hpos=0;
always @(posedge clk)begin
 if(reset)begin vb_d<=1;hb_d<=1;committed<=0;enabled<=0;size<=0;vpos<=0;hpos<=0;end
 else if(native_ce)begin
  vb_d<=native_vb;hb_d<=native_hb;
  if(!native_vb) committed<=0;
  // Wait until one complete native blank line has elapsed: the
  // previous buffered row 239 has then finished. Still before the
  // earliest supported shifted VS rise. Both paths are blank.
  if(native_vb && vb_d && hb_d && !native_hb && !committed)begin
   committed<=1;
   enabled<=enable;
   size <= (size_req > 5'sd4) ? 5'sd4 : ((size_req < -5'sd8) ? -5'sd8 : size_req);
   vpos<=vpos_req;hpos<=hpos_req;
  end
 end
end
assign active=enabled&&(size!=0||hpos!=0||vpos!=0);
// M1485: 13 legal frame-latched modes. Precompute exact old integer
// rate and porch bounds; eliminates two constant multipliers and shift-add.
reg [15:0] inc;
reg signed[10:0] low,high;
reg signed[8:0] center;
always_comb begin
 case(size)
  -5'sd8:begin inc=16'd9176;low=-11'sd10;high=11'sd57;center=9'sd26;end
  -5'sd7:begin inc=16'd9053;low=-11'sd11;high=11'sd51;center=9'sd22;end
  -5'sd6:begin inc=16'd8930;low=-11'sd11;high=11'sd45;center=9'sd19;end
  -5'sd5:begin inc=16'd8807;low=-11'sd12;high=11'sd39;center=9'sd16;end
  -5'sd4:begin inc=16'd8684;low=-11'sd12;high=11'sd34;center=9'sd13;end
  -5'sd3:begin inc=16'd8561;low=-11'sd13;high=11'sd28;center=9'sd10;end
  -5'sd2:begin inc=16'd8438;low=-11'sd13;high=11'sd22;center=9'sd6;end
  -5'sd1:begin inc=16'd8315;low=-11'sd14;high=11'sd16;center=9'sd3;end
  5'sd0:begin inc=16'd8192;low=-11'sd15;high=11'sd11;center=9'sd0;end
  5'sd1:begin inc=16'd8069;low=-11'sd15;high=11'sd5;center=-9'sd3;end
  5'sd2:begin inc=16'd7946;low=-11'sd16;high=-11'sd1;center=-9'sd6;end
  5'sd3:begin inc=16'd7823;low=-11'sd16;high=-11'sd7;center=-9'sd10;end
  5'sd4:begin inc=16'd7700;low=-11'sd17;high=-11'sd13;center=-9'sd13;end
  default:begin inc=16'd8192;low=-11'sd15;high=11'sd11;center=9'sd0;end
 endcase
end
wire signed[10:0] want=$signed(center)+$signed(hpos);
wire signed[10:0] limited=want<low?low:want>high?high:want;
wire signed[8:0] hoff=limited[8:0];
wire rh,rv,rhb,rvb,refhs;
wire[23:0] adjusted;
reg refd=0;reg[16:0] acc=0;reg rdq=0;
wire rdce=acc[16];
always @(posedge clk)begin
 refd<=refhs;rdq<=rdce;
 if(reset||refhs&&!refd)acc<=0;
 else acc<={1'b0,acc[15:0]}+inc;
end
crt_adjust #(.HTOTAL(390),.VTOTAL(256),.HPOS_MODE(1)) u(
 .clk(clk),.pxl_cen(native_ce),.pxl2_cen(rdce),.active(active),
 .hsize(size),.hoffset(hoff),.voffset({vpos[4],vpos}),
 .r_in(native_rgb[23:16]),.g_in(native_rgb[15:8]),.b_in(native_rgb[7:0]),
 .hs_in(native_hs),.vs_in(native_vs),.hb_in(native_hb),.vb_in(native_vb),
 .r_out(adjusted[23:16]),.g_out(adjusted[15:8]),.b_out(adjusted[7:0]),
 .hs_out(rh),.vs_out(rv),.hb_out(rhb),.vb_out(rvb),.hs_ref_out(refhs));
assign ce=active?rdq:native_ce;
assign hs=active?rh:native_hs;
assign vs=active?rv:native_vs;
assign de=active?!(rhb||rvb):!(native_hb||native_vb);
assign rgb=active?adjusted:native_rgb;
endmodule
