from pathlib import Path
import subprocess,os
r=Path(__file__).resolve().parents[1];v=r/'verification';w=v/'p014_lowres_regression';w.mkdir(exist_ok=True)
os.environ['PATH']=r'C:\msys64\ucrt64\bin;C:\msys64\usr\bin;'+os.environ['PATH']
def submodule(name,f):
 s=f.read_text()
 rtl=s[s.index(' reg ce_d=0,hs_d=0,vs_d=0;'):s.index(' wire [15:0] pcm;')]
 return f"module {name}(input board_clk,ce,hb,vb,hs,vs,input [3:0] r,g,b,game_id,input [33:0] controls,output reg [23:0] video_rgb=0,output reg video_de=0,video_skip=0,video_hs=0,video_vs=0);\n"+rtl+"\nendmodule\n"
tb=r'''module tb;
reg board_clk=0;always #5 board_clk=~board_clk;
reg ce=0,hb=1,vb=1,hs=0,vs=0;reg [3:0] r=0,g=0,b=0,game_id=4;reg [33:0] controls=0;
wire [23:0] old_rgb,new_rgb;wire old_de,old_skip,old_hs,old_vs,new_de,new_skip,new_hs,new_vs;
old_glue o(board_clk,ce,hb,vb,hs,vs,r,g,b,game_id,controls,old_rgb,old_de,old_skip,old_hs,old_vs);
new_glue n(board_clk,ce,hb,vb,hs,vs,r,g,b,game_id,controls,new_rgb,new_de,new_skip,new_hs,new_vs);
integer count=0;reg checking=0;reg [31:0] rng=32'h9912ab3f;
always @(posedge board_clk)begin
 #1;
 if(checking)begin
  if(new_de!==old_de||new_vs!==old_vs)$fatal(1,"lowres DE or VS changed");
  if(old_de)begin
   if(new_skip!==old_skip||new_rgb!==old_rgb)$fatal(1,"active lowres pixel changed");
   if(!old_skip)count++;
  end
 end
end
initial begin
 for(integer mode=4;mode<=5;mode++)begin
  checking=0;controls=0;ce=0;hb=1;vb=1;hs=0;vs=0;game_id=mode;
  repeat(8)@(negedge board_clk);
  controls[33]=1;checking=1;count=0;
  for(integer y=0;y<284;y++)for(integer x=0;x<384;x++)begin
   @(negedge board_clk);rng={rng[30:0],rng[31]^rng[21]^rng[1]^rng[0]};
   {r,g,b}=rng[11:0];hb=x<128;vb=y>=256;hs=x==0;vs=y==270;ce=1;
   @(negedge board_clk);ce=0;repeat(3+(x%2))@(negedge board_clk);
  end
  repeat(8)@(negedge board_clk);
  if(count!=65536)$fatal(1,"bad pixel count %0d",count);
  $display("PASS mode %0d: %0d varied active pixels unchanged vs P012",mode,count);
 end
 $finish;
end
endmodule
'''
src=submodule('old_glue',v/'p012_reference_glue.sv')+submodule('new_glue',r/'source/platform/m62_pocket_glue.sv')+tb
(w/'tb.sv').write_text(src)
subprocess.run(['iverilog','-g2012','-s','tb','-o',str(w/'test.vvp'),str(w/'tb.sv')],check=True)
q=subprocess.run(['vvp',str(w/'test.vvp')],capture_output=True,text=True,check=True);print(q.stdout);assert q.stdout.count('PASS mode')==2
(v/'p014_lowres_regression.log').write_text(q.stdout)
