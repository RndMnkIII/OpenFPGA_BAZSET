from pathlib import Path
import subprocess,re
p=Path(__file__).parent;c=p/'candidate_P005/core';v=p/'verification'
s=(c/'taitol_pocket_glue.sv').read_text()
assert '.rst(mc_rst), .pause(pause_active), .vid_rst(mc_rst)' in s
assert 'if(vid_rst)begin video_rgb' in s
pause=s[s.index('wire pause_raw;'):s.index('wire [15:0] p1=')]
reset=s[s.index('reg mc_rst=1;'):s.index('wire        p_req')]
tb=v/'tb_reset_pause_P005.sv'
tb.write_text('''`timescale 1ns/1ps
module tb;
reg clk_sys=0,clk_vid=0;
always #5.208 clk_sys=~clk_sys;
always #18.746 clk_vid=~clk_vid;
reg [33:0] controls=0;
wire run_sys=controls[33];
reg mem_ready=1;
'''+pause+reset+'''
initial begin
 repeat(4)@(posedge clk_sys); #1;
 if(!mc_rst || !vid_rst || pause_active) $fatal(1,"initial reset");
 @(negedge clk_sys);controls[33]=1;
 @(posedge clk_sys);#1;if(mc_rst) $fatal(1,"system reset release");
 repeat(3)@(posedge clk_vid);#1;if(vid_rst) $fatal(1,"raster reset release");
 @(negedge clk_sys); controls[32]=1;
 @(posedge clk_sys);#1;if(!pause_active) $fatal(1,"registered menu pause");
 @(negedge clk_sys); controls[32]=0;
 @(posedge clk_sys);#1;if(pause_active) $fatal(1,"registered menu resume");
 @(negedge clk_sys);controls[9]=1;
 repeat(2)@(posedge clk_sys);#1;if(!pause_active) $fatal(1,"manual pause");
 @(negedge clk_sys);controls[33]=0;
 repeat(2)@(posedge clk_sys);#1;if(!mc_rst || pause_active) $fatal(1,"system reload");
 repeat(3)@(posedge clk_vid);#1;if(!vid_rst) $fatal(1,"raster reload");
 $display("PASS P005 system-domain renderer reset, raster reset synchronizer and registered pause/reload");
 $finish;
end
endmodule
''')
exe=v/'reset_pause_P005.vvp'
subprocess.run(['C:/iverilog/bin/iverilog.exe','-g2012','-s','tb','-o',str(exe),str(tb),str(c/'taitol_pause.sv')],check=True)
q=subprocess.run(['C:/iverilog/bin/vvp.exe',str(exe)],capture_output=True,text=True,check=True)
(v/'reset_pause_P005.log').write_text(q.stdout); print(q.stdout)
