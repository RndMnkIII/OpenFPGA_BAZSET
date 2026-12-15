"""Generate a generic two-slot variant of the independently tested APF harness."""
from pathlib import Path
p = Path(__file__).resolve().parent
source = (p / "tb_apf_command_asset_integration.sv").read_text()
def change(old, new):
    global source
    assert source.count(old) == 1, old
    source = source.replace(old, new)
change("module tb_apf_command_asset_integration;", "module tb_apf_two_slot_command_integration;")
change("wire [31:0] response,cdata;", "wire [31:0] response,cdata,cdata1; wire cvalid1;")
change("""apf_external_asset_adapter adapter(bc,cc,rst,req,sid,size,ack,ok,
  wr,addr,data,LITTLE!=0,complete,host_reset_n,setup,active,cread,cindex,cdata,cvalid);""",
"""apf_two_asset_barrier #(.WORDS0(8),.WORDS1(5)) adapter(
  bc,cc,rst,req,sid,size,ack,ok,wr,addr,data,LITTLE!=0,complete,
  host_reset_n,setup,active,cread,cread,cindex,cindex,cdata,cdata1,cvalid,cvalid1);""")
change("task verify_pattern(input [31:0] pattern);", "task verify_pattern(input [31:0] pattern);")
change('if(!active || !cvalid || cdata!==(pattern+i)) $fatal(1,"bad read %0d %h",i,cdata);',
'''if(!active || !cvalid || cdata!==(pattern+i)) $fatal(1,"bad read %0d %h",i,cdata);
   if(i<5 && (!cvalid1 || cdata1!==(32'h50607080+i))) $fatal(1,"second slot bad read %0d %h",i,cdata1);
   if(i>=5 && cvalid1) $fatal(1,"second slot bounds failure");''')
change('slot(17,32,1);slot(16,31,1);slot(32\'h00010010,32,1);',
       'slot(17,32,1);slot(16,31,1);slot(32\'h00010010,32,1);')
change("""command(16'h008f,0);command(0,3);check_ready;""",
"""command(16'h008f,0);command(0,2);
  if(setup || active) $fatal(1,"missing second asset released setup");
  command(16'h0011,0);command(0,2);
  if(active) $fatal(1,"missing second asset released runtime");
  command(16'h0010,0);
  slot(17,20,0);
  for(integer j=0;j<5;j=j+1)
   write_raw(32'h20000000+4*j,LITTLE ? 32'h50607080+j:swap(32'h50607080+j));
  command(16'h008f,0);command(0,3);check_ready;""")
change("PASS: actual APF host command handler with synthetic asset, LITTLE=%0d",
       "PASS: actual APF host command handler with TWO synthetic assets, LITTLE=%0d")
(p / "tb_apf_two_slot_command_integration.sv").write_text(source, encoding="utf-8", newline="\n")
