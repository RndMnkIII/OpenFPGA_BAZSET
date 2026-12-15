module tb_m77_av;
 reg clk=0; always #5 clk=~clk;
 reg reset=1,run=0,menu=0;
 reg [15:0] p1=0,p2=0;
 wire [5:0] p1n,p2n; wire [3:0] startn,coinn; wire servicen,pausen;
 m77_controls ctrl(clk,reset,run,menu,p1,p2,p1n,p2n,startn,coinn,servicen,pausen);
 reg [2:0] phase=0;
 always @(posedge clk) if(phase==5)phase<=0;else phase<=phase+1;
 wire ce=phase==0;wire hactive,vactive,hs,vs;
 wire [8:0] x,y;
 jtframe_vtimer #(.HB_END(9'd64),.HB_START(9'd448),.HS_START(9'd472),.HS_END(9'd504),
 .HCNT_END(9'd511),.V_START(9'd0),.VB_START(9'd256),.VS_START(9'd264),.VS_END(9'd270),.VB_END(9'd283))
 timing(.clk(clk),.pxl_cen(ce),.H(x),.vdump(y),.LHBL(hactive),.LVBL(vactive),.HS(hs),.VS(vs));
 wire cropped; m77_active_window crop(vactive,y,cropped); wire [23:0] rgb; wire de,skip,ohs,ovs;
 m77_video_out outvid(clk,reset,run,ce,hactive,cropped,hs,vs,5'h1f,5'h10,5'h01,rgb,de,skip,ohs,ovs);
 task step;begin @(posedge clk); @(negedge clk);end endtask
 initial begin
  repeat(3)step();reset=0;run=1;step();
  if(p1n!==6'h3f||p2n!==6'h3f||!pausen)$fatal(1,"idle");
  p1=16'hc131;p2=16'h8012;step();
  if(p1n!==~6'b111000||p2n!==~6'b010100||startn!==4'b1100||coinn!==4'b1110||servicen)$fatal(1,"mapping got %h %h %h %h %b",p1n,p2n,startn,coinn,servicen);
  p1=16'h0200;p2=0;step();if(pausen||p1n!=6'h3f)$fatal(1,"pause");
  repeat(20)step();if(pausen)$fatal(1,"held");
  p1=0;step();p1=16'h0200;step();if(!pausen)$fatal(1,"resume toggle");
  p1=0;menu=1;step();if(pausen||p1n!=6'h3f)$fatal(1,"menu");
  menu=0;step();if(!pausen)$fatal(1,"menu exit");
  $display("PASS controls: idle, dual pads, start/credit/service, pause edge, menu"); 
 end
 integer frames=0,pixels=0,lines=0,linepixels=0,active_lines=0,ticks=0,lastvs=0;
 always @(negedge clk)if(run&&!reset)begin
  ticks=ticks+1;
  if(de&&!skip)begin pixels=pixels+1;linepixels=linepixels+1;if(rgb!==24'hff8408)$fatal(1,"RGB expansion %h",rgb);end
  if(ohs&&ovs)$fatal(1,"simultaneous APF sync");
  if(ovs)begin
   if(frames>0)begin
    if(pixels!=98304||active_lines!=256||lines!=284||ticks-lastvs!=872448)$fatal(1,"frame %0d pixels=%0d active=%0d total=%0d ticks=%0d",frames,pixels,active_lines,lines,ticks-lastvs);
    $display("PASS native frame %0d: %0d pixels, %0d active lines, %0d total lines, %0d board ticks",frames,pixels,active_lines,lines,ticks-lastvs);
   end
   frames=frames+1;pixels=0;lines=0;active_lines=0;lastvs=ticks;
   if(frames==3)$finish;
  end
  if(ohs)begin
   lines=lines+1;
   if(linepixels!=0)begin if(frames>0&&linepixels!=384)$fatal(1,"active line %0d",linepixels);active_lines=active_lines+1;end
   linepixels=0;
  end
 end
 initial begin #40000000;$fatal(1,"timeout");end
endmodule


