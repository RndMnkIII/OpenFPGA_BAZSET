from pathlib import Path
import hashlib
P=Path.home()/'Desktop/MisterCores/BAZSET/EXPRO02_Pocket/P001'
p=P/'rtl/expro02_pocket_bitmap_pair_bridge.sv'
orig=p.read_text()
assert 'assign phy_req=(st==ISSUE);' in orig
(P/'verification/bitmap_pair_serial_original.sv').write_text(orig)
a=orig.index(' assign phy_req=(st==ISSUE);')
b=orig.index(' always_ff @(posedge clk)begin',a)
new=orig[:a]+''' // Bypass idle dispatch and chain the second halfword on the first
 // completion edge if the PHY is ready. Commands and mask remain stable.
 wire opening=(st==IDLE)&&req&&!reset&&(!wr||be!=0);
 wire opening_bank=wr&&be[1:0]==0;
 wire chaining=(st==WAIT_RSP)&&phy_rsp&&!bank&&(!write_q||mask_q[3:2]!=0);
 assign phy_req=(st==ISSUE)||opening||chaining;
 assign phy_wr=opening?wr:write_q;
 assign phy_addr=opening?{addr,opening_bank}:{address_q,(chaining?1'b1:bank)};
 assign phy_wdata=opening?(opening_bank?wdata[31:16]:wdata[15:0]):((chaining||bank)?data_q[31:16]:data_q[15:0]);
 assign phy_be=opening?(wr?(opening_bank?be[3:2]:be[1:0]):2'b11):
                       (write_q?((chaining||bank)?mask_q[3:2]:mask_q[1:0]):2'b11);
'''+orig[b:]
new=new.replace('else st<=ISSUE;\n   end\n   ISSUE:', 'else st<=phy_ready?WAIT_RSP:ISSUE;\n   end\n   ISSUE:')
new=new.replace('low_q<=phy_rdata;bank<=1;st<=ISSUE;','low_q<=phy_rdata;bank<=1;st<=phy_ready?WAIT_RSP:ISSUE;')
assert new!=orig and 'chaining' in new
p.write_text(new,encoding='utf-8')
print('optimized pair bridge',hashlib.sha256(p.read_bytes()).hexdigest())
