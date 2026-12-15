from pathlib import Path
import subprocess,os,json,re
r=Path(__file__).resolve().parents[1];v=r/'verification';w=v/'p014_video_unit';w.mkdir(exist_ok=True)
os.environ['PATH']=r'C:\msys64\ucrt64\bin;C:\msys64\usr\bin;'+os.environ['PATH']
s=(r/'source/platform/m62_pocket_glue.sv').read_text()
rtl=s[s.index(' reg ce_d=0,hs_d=0,vs_d=0;'):s.index(' wire [15:0] pcm;')]
tb=r'''`timescale 1ns/1ps
module tb;
reg board_clk=0;always #12.5 board_clk=~board_clk;
reg ce=0,hb=1,vb=1,hs=0,vs=0;
reg [3:0] r=4'h1,g=4'h2,b=4'h3,game_id=0;
reg [33:0] controls=0;
reg [23:0] video_rgb=0;reg video_de=0,video_skip=0,video_hs=0,video_vs=0;
'''+rtl+r'''
integer expected_width,expected_slot,active_count,lines,hs_count,vs_count;
reg last_de=0,last_hs=0,last_vs=0,checking=0;
always @(posedge board_clk)begin
 #1;
 if(checking)begin
  if(video_skip&&!video_de)$fatal(1,"SKIP outside DE");
  if(video_de && !video_skip)begin
   active_count++;
   if(video_rgb!==24'h112233)$fatal(1,"active RGB changed");
  end
  if(last_de&&!video_de)begin
   if(active_count!=expected_width)$fatal(1,"mode %d width %d expected %d",game_id,active_count,expected_width);
   if(video_rgb!==(expected_slot<<13))$fatal(1,"mode %d slot cmd %h expected %h",game_id,video_rgb,expected_slot<<13);
   lines++;active_count=0;
  end else if(!video_de&&video_rgb!==0)$fatal(1,"nonzero idle RGB");
  if(video_hs)begin if(last_hs)$fatal(1,"HS pulse too long");hs_count++;end
  if(video_vs)begin if(last_vs)$fatal(1,"VS pulse too long");vs_count++;end
 end
 last_de=video_de;last_hs=video_hs;last_vs=video_vs;
end
task pixel(input integer x,y,total,left,width,cycles);
 begin
 @(negedge board_clk);
 hb=x<left||x>=left+width;vb=y>=256;hs=x==0;vs=y==270&&x==total-1;ce=1;
 @(negedge board_clk);ce=0;
 repeat(cycles-2)@(negedge board_clk);
 end
endtask
task run_mode(input integer mode);
 integer total,left,cycles;
 begin
 checking=0;controls=0;ce=0;hb=1;vb=1;hs=0;vs=0;game_id=mode;
 repeat(8)@(negedge board_clk);
 expected_width=(mode==4||mode==5||mode==6||mode==11)?256:384;
 expected_slot=mode==6?2:mode==11?3:(mode==4||mode==5)?0:1;
 total=expected_width+128;left=expected_width==256?128:64;cycles=expected_width==256?6:5;
 active_count=0;lines=0;hs_count=0;vs_count=0;
 controls[33]=1;checking=1;
 for(int y=0;y<284;y++)for(int x=0;x<total;x++)pixel(x,y,total,left,expected_width,cycles);
 @(negedge board_clk);hb=1;vb=1;hs=0;vs=0;ce=1;
 @(negedge board_clk);ce=0;repeat(4)@(negedge board_clk);
 if(lines!=256||hs_count!=284||vs_count!=1)$fatal(1,"mode %d lines %d hs %d vs %d",mode,lines,hs_count,vs_count);
 $display("PASS MODE=%0d WIDTH=%0d HEIGHT=%0d SLOT=%0d",mode,expected_width,lines,expected_slot);
 checking=0;
 end
endtask
initial begin
 for(int m=0;m<12;m++)if(m!=8)run_mode(m);
 $display("PASS all 11 native APF geometry and scaler slots");$finish;
end
endmodule
'''
(w/'tb.sv').write_text(tb)
q=subprocess.run(['iverilog','-g2012','-s','tb','-o',str(w/'test.vvp'),str(w/'tb.sv')],cwd=r,capture_output=True,text=True);assert q.returncode==0,q.stderr
with (v/'p014_video_unit.log').open('w') as out:q=subprocess.run(['vvp',str(w/'test.vvp')],stdout=out,stderr=subprocess.STDOUT,cwd=r,timeout=300)
log=(v/'p014_video_unit.log').read_text();print(log,flush=True)
assert q.returncode==0 and log.count('PASS MODE=')==11
modes=[dict(mode=int(a),width=int(b),height=int(c),slot=int(d)) for a,b,c,d in re.findall(r'PASS MODE=(\d+) WIDTH=(\d+) HEIGHT=(\d+) SLOT=(\d+)',log)]
metadata=json.loads((r/'metadata/Cores/bazset.IremM62/video.json').read_text())['video']['scaler_modes']
mame=json.loads((v/'mame_display.json').read_text())
for m in modes:
 x=next(x for x in mame if x['hwsel']==m['mode'])['display'];slot=metadata[m['slot']]
 assert (m['width'],m['height'],slot['rotation'])==(int(x['width']),int(x['height']),int(x['rotate']))
 assert (slot['width'],slot['height'])==(m['width'],m['height'])
(v/'p014_video_receipt.json').write_text(json.dumps(dict(passed=len(modes),modes=modes,scope='actual extracted APF glue, full synthetic raster and metadata match MAME'),indent=2))
