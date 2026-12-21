from pathlib import Path
P=Path.home()/'Desktop/MisterCores/BAZSET/EXPRO02_Pocket/P001'
s=(P/'rtl/expro02_pocket_bitmap_cache.sv').read_text()
s=s.replace('module expro02_pocket_bitmap_cache(', 'module expro02_pocket_bitmap_burst_cache(')
s=s.replace('output logic mem_req,mem_write,output logic [15:0] mem_addr,','output logic mem_req,mem_write,output logic [15:0] mem_addr,\n output logic [4:0] mem_count,')
s=s.replace('logic doing_cpu,last_cpu;', 'logic doing_cpu,last_cpu;\n logic [4:0] burst_left;')
s=s.replace('mem_wdata<=0;mem_be<=0;', 'mem_wdata<=0;mem_be<=0;mem_count<=0;burst_left<=0;',1)
s=s.replace('mem_be<=write_mask;mem_wdata<=write_pair;st<=ISSUE;', 'mem_be<=write_mask;mem_wdata<=write_pair;mem_count<=1;burst_left<=1;st<=ISSUE;')
s=s.replace("mem_be<=4'b0;mem_wdata<=0;st<=ISSUE;", "mem_be<=4'b0;mem_wdata<=0;mem_count<=8;burst_left<=8;st<=ISSUE;")
s=s.replace('last_cpu<=doing_cpu;st<=IDLE;', 'if(burst_left==1)begin last_cpu<=doing_cpu;st<=IDLE;end\n     else burst_left<=burst_left-1;')
s=s.replace('External transactions are strictly ordered.', 'External transactions are strictly ordered; each 8-pair fill chunk emits 8 ordered responses.')
assert 'mem_count<=8' in s and 'burst_left<=burst_left-1' in s
dest=P/'rtl/expro02_pocket_bitmap_burst_cache.sv';assert not dest.exists();dest.write_text(s,encoding='utf-8')
# Use the same test, with an abstract PSRAM burst endpoint (16-bit physical beats,
# four-cycle command latency, two cycles per returned pair).
tb=(P/'verification/tb_bitmap_cache.sv').read_text()
tb=tb.replace('wire mr,mw;wire [15:0] ma;', 'wire mr,mw;wire [4:0] mc;wire [15:0] ma;')
tb=tb.replace('expro02_pocket_bitmap_cache dut(clk,reset,pf,pf_y,pf_ready,fill,pix,pd,pv,cv,ca,cw,be,cd,cr,ack,cq,mr,mw,ma,md,mb,ready,rsp,mq);','expro02_pocket_bitmap_burst_cache dut(clk,reset,pf,pf_y,pf_ready,fill,pix,pd,pv,cv,ca,cw,be,cd,cr,ack,cq,mr,mw,ma,mc,md,mb,ready,rsp,mq);')
a=tb.index('reg [31:0] mem[0:65535]');b=tb.index('task automatic prefetch',a)
tb=tb[:a]+'''reg [31:0] mem[0:65535];reg pending=0;
reg [15:0] lat_addr;reg [31:0] lat_data;reg [3:0] lat_be;reg lat_wr;
integer remaining=0,left=0,cycles=0,txns=0,pairs=0,checks=0;
integer j;
always @(posedge clk)begin
 cycles<=cycles+1;rsp<=0;ready<=!pending;
 if(reset)begin pending<=0;rsp<=0;ready<=0;end
 else if(mr&&ready)begin
  if(pending||mc==0||mc>8||(mw&&mc!=1))$fatal(1,"illegal burst");
  lat_addr<=ma;lat_data<=md;lat_be<=mb;lat_wr<=mw;
  pending<=1;ready<=0;remaining<=4;left<=mc;txns<=txns+1;
 end else if(pending)begin
  if(remaining==0)begin
   if(lat_wr)for(j=0;j<4;j=j+1)if(lat_be[j])mem[lat_addr][j*8+:8]<=lat_data[j*8+:8];
   mq<=mem[lat_addr];rsp<=1;pairs<=pairs+1;
   if(left==1)pending<=0;
   else begin lat_addr<=lat_addr+1'b1;left<=left-1;remaining<=1;end
  end else remaining<=remaining-1;
 end
end
'''+tb[b:]
tb=tb.replace('PASS bitmap cache:', 'PASS segmented burst bitmap cache:')
tb=tb.replace('$finish;', '$display("BURST COMMANDS %d, PAIR RESPONSES %d",txns,pairs);\n if(t2>3069)$fatal(1,"burst deadline failure");\n $finish;')
dest=P/'verification/tb_bitmap_burst.sv';assert not dest.exists();dest.write_text(tb,encoding='utf-8')
