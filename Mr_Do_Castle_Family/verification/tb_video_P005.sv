module tb;
 reg clk=0;always #5 clk=~clk;
 reg reset=1,enable=0;reg [3:0] div=0;wire ce=div==9;
 always @(posedge clk)if(reset||ce)div<=0;else div<=div+1;
 wire [8:0] h,v;wire hs,vs,hb,vb;
 docastle_crtc c(.clk(clk),.reset(reset),.ce_pix(ce),.cursor_irq_mode(1'b0),.reg_sel(5'd0),.reg_data(8'd0),.reg_we(1'b0),.h_count(h),.v_count(v),.hs(hs),.vs(vs),.hblank(hb),.vblank(vb));
 wire [23:0] data={h[7:0],v[7:0],8'ha7};wire [23:0] rgb,oldrgb;wire de,skip,oh,ov,ode,oskip,ohs,ovs;
 family_video_p004 old(.clk(clk),.enable(enable),.ce_pix(ce),.hs(hs),.vs(vs),.hblank(hb),.vblank(vb),.scaler_slot(3'd1),.rgb(data),.video_rgb(oldrgb),.video_de(ode),.video_skip(oskip),.video_hs(ohs),.video_vs(ovs));
 family_video dut(.clk(clk),.enable(enable),.ce_pix(ce),.hs(hs),.vs(vs),.hblank(hb),.vblank(vb),.scaler_slot(3'd1),.rgb(data),.video_rgb(rgb),.video_de(de),.video_skip(skip),.video_hs(oh),.video_vs(ov));
 integer suppressed=0,pixels=0,lines=0,ends=0,frames=0;reg seen=0,pd=0;
 initial begin
  repeat(5)@(negedge clk);reset=0;enable=1;
  while(frames<3)begin
   @(negedge clk);
   if(!seen&&!ov)begin if(de||skip||oh||rgb)$fatal(1,"pre-VS output");if(ode&&!oskip)suppressed=suppressed+1;end
   if(ov)begin
    if(rgb||de)$fatal(1,"VS protocol");
    if(seen)begin if(pixels!=46080||lines!=264||ends!=192)$fatal(1,"raster");frames=frames+1;end
    seen=1;pixels=0;lines=0;ends=0;
   end
   if(seen)begin
    if({de,skip,oh,ov}!=={ode,oskip,ohs,ovs})$fatal(1,"sync");
    if(rgb!==oldrgb)$fatal(1,"post-sync data");
    if(de&&!skip)pixels=pixels+1;if(oh)lines=lines+1;if(!de&&pd)begin ends=ends+1;if(rgb!=24'h2000)$fatal(1,"slot");end
   end
   pd=de;
  end
  if(suppressed!=46080)$fatal(1,"suppressed %d",suppressed);
  $display("PASS first-frame gate: %0d pre-VS pixels suppressed; %0d full frames protocol/pixels identical P004",suppressed,frames);
  enable=0;repeat(3)@(negedge clk);if(rgb||de||oh||ov)$fatal(1,"disable");
  $finish;
 end
endmodule
