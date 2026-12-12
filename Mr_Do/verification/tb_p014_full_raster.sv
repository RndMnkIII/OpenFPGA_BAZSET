module tb_crop;
reg master=0,reset=1;
wire c0,pixel,c2,c3,po,p90;
wire [7:0] h,v;
wire hb,hbn,vb,vbn,hff,hx,hxn,vbs,vbsn,hs,vs;
wire raw_de=!hx&&!vb;
wire [23:0] ro;
wire de,ho,vo;
integer width=0,lines=0,frames=0,raw_width=0,last_frame=0,i=0,content=0,content_lines=0;
reg pde=0,pr=0,pv=0,ph=0,sample_raw; reg [7:0] sample_h,sample_v;
integer last_h=-1000,last_v=-1000,last_de_end=-1000;
always #1 master=~master;
arcade_clock_divider div(master,reset,c0,pixel,c2,c3);
video_timing timing(~pixel,reset,4'b0,v,h,hb,hbn,hff,hx,hxn,vb,vbn,vbs,vbsn,hs,vs);
arcade_apf_video_phase #(.ACTIVE_LIMIT(272),.FRAME_INSET(1)) dut(master,pixel,reset,{8'hA5,h,v},raw_de,hs,vs,po,p90,ro,de,ho,vo);
initial begin
 repeat(3)@(negedge master);reset=0;
 while(frames<3)begin
  @(negedge pixel);sample_raw=raw_de;sample_h=h;sample_v=v;#1;i=i+1;
  if(sample_raw)raw_width=raw_width+1;
  if(!sample_raw&&pr)begin if(frames>=1&&raw_width!=256)$fatal(1,"raw width %d",raw_width);raw_width=0;end
  if(ho)begin
    if(ph||vo||de||i-last_v<3||i-last_de_end<2)$fatal(1,"invalid APF HS timing");
    if(frames>=1&&i-last_h!=312)$fatal(1,"HS cadence %d",i-last_h);
    last_h=i;
  end
  if(vo)begin if(pv||ho||de)$fatal(1,"invalid APF VS timing");last_v=i;end
  if(de&&!pde&&i-last_h<2)$fatal(1,"HS to DE gap");
  if(de)begin width=width+1;if(frames>=1&&ro[23:16]===8'hA5&&(width<9||width>264||lines<8||lines>199))$fatal(1,"off-center content at %d %d",width,lines);if(ro[23:16]===8'hA5)begin content=content+1;if(frames>=1&&sample_h!==(content-1))$fatal(1,"native column lost or reordered: %d != %d",sample_h,content-1);if(frames>=1&&(sample_v<32||sample_v>223||ro[15:0]!=={sample_h,sample_v}))$fatal(1,"wrong native source coordinate h=%d v=%d",sample_h,sample_v);end else if(ro!==0)$fatal(1,"data mismatch");end
  else if(ro!==0)$fatal(1,"nonzero blank");
  if(!de&&pde)begin last_de_end=i;if(frames>=1&&width!=272)$fatal(1,"crop width %d",width);if(frames>=1&&content!=0&&content!=256)$fatal(1,"content width %d",content);if(content>0)content_lines=content_lines+1;content=0;width=0;lines=lines+1;end
  if(vo&&!pv)begin frames=frames+1;
   if(frames>1)begin if(lines!=208||content_lines!=192||i-last_frame!=81744)$fatal(1,"frame lines %d period %d",lines,i-last_frame);$display("PASS: frame %d, 272 x %d inset 256x192, period %d pixels",frames,lines,i-last_frame);end
   last_frame=i;lines=0;content_lines=0;
  end
  pde=de;pr=sample_raw;pv=vo;ph=ho;
  if(i>350000)$fatal(1,"timeout");
 end
 $finish;
end
endmodule






