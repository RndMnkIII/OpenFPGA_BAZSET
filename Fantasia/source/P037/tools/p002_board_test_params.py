from pathlib import Path
import re
p=Path.cwd()
f=p/'rtl/expro02_pocket_board.sv'
s=f.read_text(encoding='utf-8')
s=s.replace('module expro02_pocket_board(','''module expro02_pocket_board #(
 parameter logic [22:0] IMAGE_WORDS=fantasia_pkg::FAMILY_IMAGE_WORDS,
 parameter logic [22:0] CLEAR_FIRST=fantasia_pkg::MR_FGFB,
 parameter logic [22:0] CLEAR_LAST=fantasia_pkg::MR_END-23'd1
)(''')
s=s.replace("{9'd0,FAMILY_IMAGE_WORDS}","{9'd0,IMAGE_WORDS}")
s=s.replace("expro02_pocket_asset_parser parser(","expro02_pocket_asset_parser #(.BODY_BYTES({8'd0,IMAGE_WORDS,1'b0})) parser(")
s=s.replace(".EXPECTED_WORDS(FAMILY_IMAGE_WORDS)",".EXPECTED_WORDS({9'd0,IMAGE_WORDS})")
s=s.replace('fantasia_fb_init clear(','fantasia_fb_init #(.FIRST_ADDR(CLEAR_FIRST),.LAST_ADDR(CLEAR_LAST)) clear(')
f.write_text(s,encoding='utf-8')
source=(p/'rtl/fantasia_core_pocket.sv').read_text(encoding='utf-8-sig')
ports=source.split('module fantasia_core',1)[1].split(');',1)[0]
ports=ports.replace('  import fantasia_pkg::*;','')
out=[]
for line in ports.splitlines():
 line=line.split('//',1)[0].strip()
 m=re.match(r'output\s+logic\s+(?:signed\s+)?(?:\[[^\]]+\]\s+)?(.*)',line)
 if m:
  out.extend(x.strip() for x in m.group(1).split(',') if x.strip())
skip={'mr_req','mr_new'}
assign='\n'.join(f" assign {x}='0;" for x in out if x not in skip)
stub='''// Simulation ONLY. Minimal protocol client, not the M68000 or game.
// Never include this file in production QSF or physical file list.
module fantasia_core'''+ports+''');
 logic observed;
 logic [15:0] observed_data;
 always @(posedge clk)begin
  if(reset||cpu_hold_reset)begin observed<=0;observed_data<=0;mr_req<=0;mr_new<=0;end
  else begin
   mr_new<=0;
   if(!observed&&!mr_req)begin mr_req<=1;mr_new<=1;end
   if(mr_req&&mr_ack)begin observed<=1;observed_data<=mr_q;mr_req<=0;end
  end
 end
'''+assign+'\nendmodule\n'
(p/'verification/board_protocol_client_stub.sv').write_text(stub,encoding='utf-8')
print('parameterized test dimensions; production defaults unchanged; generated',len(out),'stub outputs')
