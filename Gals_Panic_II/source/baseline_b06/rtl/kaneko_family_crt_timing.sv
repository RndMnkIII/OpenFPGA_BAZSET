// Output-only sync phase/width. No framebuffer resampling or gameplay changes.
module kaneko_family_crt_timing(
 input wire clk,reset,ce,input wire [9:0] hcnt,vcnt,vtotal,
 input wire native_hs,native_vs,
 input wire signed [5:0] hpos,input wire [3:0] vpos,
 input wire signed [3:0] hwidth,vwidth,
 output wire hs,vs
);
 reg signed [5:0] hp=0;reg signed [4:0] vp=0,hw=0,vw=0;
 always @(posedge clk)begin
  if(reset)begin hp<=0;vp<=0;hw<=0;vw<=0;end
  else if(ce&&hcnt==0&&vcnt==0)begin
   hp<=hpos;vp<=(vpos<=4'd8)?$signed({1'b0,vpos}):$signed({1'b1,vpos});
   hw<=$signed(hwidth);vw<=$signed(vwidth);
  end
 end
 integer hs_start,vs_start,hs_width,vs_width,vs_limit;
 always @*begin
  hs_width=32+$signed(hw);vs_width=8+$signed(vw);
  if(vs_width<1)vs_width=1;
  hs_start=336+$signed(hp);vs_start=248+$signed(vp);
  // Keep each complete pulse inside blanking: no wrap or zero-width VS.
  if(hs_start<320)hs_start=320;
  if(hs_start>384-hs_width)hs_start=384-hs_width;
  if(vs_start<240)vs_start=240;
  vs_limit=$signed({1'b0,vtotal})-vs_width;
  if(vs_start>vs_limit)vs_start=vs_limit;
 end
 reg [1:0] hs_pipe=0,vs_pipe=0;
 always @(posedge clk)begin
  hs_pipe<={hs_pipe[0],hcnt>=hs_start&&hcnt<hs_start+hs_width};
  vs_pipe<={vs_pipe[0],vcnt>=vs_start&&vcnt<vs_start+vs_width};
 end
 // The production RGB/DE/native-sync pipeline already delays two clocks.
 assign hs=(hp==0&&hw==0)?native_hs:hs_pipe[1];
 assign vs=(vp==0&&vw==0)?native_vs:vs_pipe[1];
endmodule
