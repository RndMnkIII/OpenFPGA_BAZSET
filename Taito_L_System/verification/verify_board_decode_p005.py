from pathlib import Path
import re,subprocess
p=Path(__file__).parent;c=p/'candidate_P005/core';v=p/'verification'
s=(c/'taitol_board.sv').read_text()
names=['is3cpu','two','ram_hi','raim','direct']
blocks=[]
for n in names:
    m=re.search(r'logic '+n+r'=0;\s+always_ff @\(posedge clk\) '+n+r' <= [^;]+;',s)
    assert m,n
    blocks.append(m.group(0))
tri=(c/'taitol_tri.sv').read_text()
m=re.search(r'logic fhawk=0,champ=0,raim=0;\s+always_ff @\(posedge clk\) begin\s+.*?end',tri,re.S)
assert m
blocks.append(m.group(0).replace('raim','tri_raim'))
tb=v/'tb_board_decode_P005.sv'
tb.write_text('''`timescale 1ns/1ps
module tb;
reg clk=0; always #5 clk=~clk;
reg [3:0] board=0;
'''+ '\n'.join(blocks)+'''
integer i;
initial begin
 for(i=0;i<16;i=i+1) begin
  @(negedge clk);board=i;
  @(posedge clk);#1;
  if(is3cpu!==(i==7||i==8||i==9) ||
     two!==(i==5||i==6) || ram_hi!==(i==7||i==9) ||
     raim!==(i==9) || direct!==(i==3) ||
     fhawk!==(i==7) || champ!==(i==8) || tri_raim!==(i==9))
     $fatal(1,"board decode mismatch %d",i);
 end
 $display("PASS all 16 board IDs match original predicates one system cycle after config change");
 $finish;
end
endmodule
''')
exe=v/'board_decode_P005.vvp'
subprocess.run(['C:/iverilog/bin/iverilog.exe','-g2012','-s','tb','-o',str(exe),str(tb)],check=True)
q=subprocess.run(['C:/iverilog/bin/vvp.exe',str(exe)],capture_output=True,text=True,check=True)
(v/'board_decode_P005.log').write_text(q.stdout);print(q.stdout)
