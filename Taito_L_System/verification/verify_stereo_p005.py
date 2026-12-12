from pathlib import Path
import sys,subprocess
p=Path(__file__).parent;c=p/'candidate_P005/core';v=p/'verification'
s=(c/'taitol_pocket_glue.sv').read_text()
rtl=s[s.index('reg [31:0] audio_hold=0;'):s.rindex('endmodule')]
tb=v/'tb_stereo_P005.sv'
tb.write_text('''`timescale 1ns/1ps
module tb;
reg clk_sys=0,audio_mclk=0;
always #5.208 clk_sys=~clk_sys;always #40.69 audio_mclk=~audio_mclk;
reg mc_rst=1,pause_active=0,boot_done=0,lock_audio=0,snd_valid=1;
reg signed [15:0] snd_l=16'h1234,snd_r=16'h9876;
wire audio_lrck,audio_dac;
'''+rtl+'''
reg [15:0] left_word,right_word;
task frame(input [15:0] l,r);
 integer i;
 begin
   // Wait for the next serializer start, sample data after its update.
   wait(count==0);@(posedge audio_mclk);
   left_word=0;right_word=0;
   for(i=0;i<256;i++)begin
    @(negedge audio_mclk);#1;
    if(i%4==3)begin
      if(i<128)begin
       if(audio_lrck!==0)$fatal(1,"left LRCK");
       if(i/4>=1&&i/4<=16)left_word={left_word[14:0],audio_dac};
      end else begin
       if(audio_lrck!==1)$fatal(1,"right LRCK");
       if((i-128)/4>=1&&(i-128)/4<=16)right_word={right_word[14:0],audio_dac};
      end
    end
   end
   if(left_word!==l||right_word!==r)$fatal(1,"stereo %h %h expected %h %h",left_word,right_word,l,r);
 end
endtask
initial begin
 repeat(20)@(posedge clk_sys);boot_done=1;lock_audio=1;
 repeat(800)@(posedge audio_mclk);frame(0,0);
 mc_rst=0;repeat(800)@(posedge audio_mclk);frame(16'h1234,16'h9876);
 pause_active=1;repeat(800)@(posedge audio_mclk);frame(0,0);
 pause_active=0;repeat(800)@(posedge audio_mclk);frame(16'h1234,16'h9876);
 mc_rst=1;repeat(800)@(posedge audio_mclk);frame(0,0);
 $display("PASS signed stereo serialization, running clock, reset/pause mute and resume");
 $finish;
end
initial begin #2000000;$fatal(1,"timeout");end
endmodule
''')
exe=v/'stereo_P005.vvp'
q=subprocess.run(['C:/iverilog/bin/iverilog.exe','-g2012','-s','tb','-o',str(exe),str(tb),str(c/'m62_apf_util.sv')],capture_output=True,text=True)
if q.returncode:print(q.stderr);sys.exit(q.returncode)
with (v/'stereo_P005.log').open('w') as f:q=subprocess.run(['C:/iverilog/bin/vvp.exe',str(exe)],stdout=f,stderr=subprocess.STDOUT,timeout=60)
print((v/'stereo_P005.log').read_text());sys.exit(q.returncode)
