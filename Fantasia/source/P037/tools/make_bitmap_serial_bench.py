from pathlib import Path
P=Path.home()/'Desktop/MisterCores/BAZSET/EXPRO02_Pocket/P001'
p=P/'verification/tb_bitmap_cache.sv'; s=p.read_text()
# Replace the ideal 32-bit memory model with the actual physical 16-bit pair adapter.
a=s.index('reg [31:0] mem[0:65535]'); b=s.index('task automatic prefetch',a)
s=s[:a]+'''reg [31:0] mem[0:65535];
wire phy_req,phy_wr;wire [16:0] phy_addr;wire [15:0] phy_data;wire [1:0] phy_be;
wire phy_ready;reg phy_rsp=0;reg [15:0] phy_rdata;
wire bridge_ready,bridge_rsp;wire [31:0] bridge_rdata;
expro02_pocket_bitmap_pair_bridge pair(clk,reset,mr,mw,ma,md,mb,bridge_ready,bridge_rsp,bridge_rdata,phy_req,phy_wr,phy_addr,phy_data,phy_be,phy_ready,phy_rsp,phy_rdata);
always @* begin ready=bridge_ready;rsp=bridge_rsp;mq=bridge_rdata;end
reg pending=0;reg [16:0] lat_addr;reg [15:0] lat_data;reg [1:0] lat_be;reg lat_wr;
integer remaining=0,cycles=0,txns=0,checks=0,j;
assign phy_ready=!pending&&!reset;
always @(posedge clk)begin
 cycles<=cycles+1;phy_rsp<=0;
 if(reset)begin pending<=0;phy_rsp<=0;end
 else if(phy_req&&phy_ready)begin
  lat_addr<=phy_addr;lat_data<=phy_data;lat_be<=phy_be;lat_wr<=phy_wr;
  pending<=1;remaining<=1;txns<=txns+1;
 end else if(pending)begin
  if(remaining==0)begin
   if(lat_wr)for(j=0;j<2;j=j+1)if(lat_be[j])begin
    if(lat_addr[0])mem[lat_addr[16:1]][16+j*8+:8]<=lat_data[j*8+:8];
    else mem[lat_addr[16:1]][j*8+:8]<=lat_data[j*8+:8];
   end
   phy_rdata<=lat_addr[0]?mem[lat_addr[16:1]][31:16]:mem[lat_addr[16:1]][15:0];
   phy_rsp<=1;pending<=0;
  end else remaining<=remaining-1;
 end
end
'''+s[b:]
s=s.replace('PASS bitmap cache:', 'PASS bitmap cache + serial 16-bit bridge:')
s=s.replace('$finish;','if(t2>3069)$display("DEADLINE FAIL: serial word-transaction bridge exceeds native line budget by %d clocks",t2-3069);else $display("DEADLINE PASS in abstract model only");\n $finish;')
# Avoid multiple procedural drivers: only bridge owns these nets, not registers.
s=s.replace('reg ready=0,rsp=0;reg [31:0] mq=0;','logic ready,rsp;logic [31:0] mq;')
dest=P/'verification/tb_bitmap_serial_integration.sv';assert not dest.exists();dest.write_text(s,encoding='utf-8')
