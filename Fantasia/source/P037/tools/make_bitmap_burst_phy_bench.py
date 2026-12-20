from pathlib import Path
P=Path.home()/'Desktop/MisterCores/BAZSET/EXPRO02_Pocket/P001'
s=(P/'verification/tb_bitmap_burst.sv').read_text()
a=s.index('reg [31:0] mem[0:65535]');b=s.index('task automatic prefetch',a)
s=s[:a]+'''reg [31:0] mem[0:65535];
wire pr,pw;wire [16:0] pa;wire [4:0] pc;wire [15:0] pwd;wire [1:0] pb;
wire p_ready;reg p_rsp=0;reg [15:0] p_rd=0;wire fault;
wire br_ready,br_rsp;wire [31:0] br_rd;
expro02_pocket_bitmap_burst_bridge bridge(clk,reset,mr,mw,ma,mc,md,mb,br_ready,br_rsp,br_rd,pr,pw,pa,pc,pwd,pb,p_ready,p_rsp,p_rd,fault);
always @* begin ready=br_ready;rsp=br_rsp;mq=br_rd;end
reg pending=0;reg [16:0] lat_addr;reg [15:0] lat_data;reg [1:0] lat_be;reg lat_wr;
integer remaining=0,left=0,cycles=0,txns=0,pairs=0,checks=0,j;
assign p_ready=!pending&&!reset;
always @(posedge clk)begin
 cycles<=cycles+1;p_rsp<=0;
 if(reset)begin pending<=0;p_rsp<=0;end
 else if(pr&&p_ready)begin
  if(pending||pc==0||pc>16||(pw&&pc!=1))$fatal(1,"illegal physical burst");
  lat_addr<=pa;lat_data<=pwd;lat_be<=pb;lat_wr<=pw;
  pending<=1;remaining<=4;left<=pc;txns<=txns+1;
 end else if(pending)begin
  if(remaining==0)begin
   if(lat_wr)for(j=0;j<2;j=j+1)if(lat_be[j])begin
     if(lat_addr[0])mem[lat_addr[16:1]][16+j*8+:8]<=lat_data[j*8+:8];
     else mem[lat_addr[16:1]][j*8+:8]<=lat_data[j*8+:8];
   end
   p_rd<=lat_addr[0]?mem[lat_addr[16:1]][31:16]:mem[lat_addr[16:1]][15:0];
   p_rsp<=1;pairs<=pairs+1;
   if(left==1)pending<=0;
   else begin lat_addr<=lat_addr+1'b1;left<=left-1;remaining<=0;end
  end else remaining<=remaining-1;
 end
end
'''+s[b:]
s=s.replace('reg ready=0,rsp=0;reg [31:0] mq=0;','logic ready,rsp;logic [31:0] mq;')
s=s.replace('PASS segmented burst bitmap cache:', 'PASS segmented 16-bit physical-burst model:')
s=s.replace('PAIR RESPONSES', 'PHYSICAL HALFWORD RESPONSES')
s=s.replace('if(t2>3069)', 'if(fault)$fatal(1,"unexpected bridge fault");\n if(t2>3069)')
dest=P/'verification/tb_bitmap_burst_phy.sv';assert not dest.exists();dest.write_text(s,encoding='utf-8')
