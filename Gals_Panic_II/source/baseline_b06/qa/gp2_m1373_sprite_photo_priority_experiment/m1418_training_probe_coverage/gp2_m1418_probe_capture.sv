module gp2_m1418_probe_capture(input wire clk,reset,ioctl_download,ioctl_wr,input wire[15:0]ioctl_index,input wire[26:0]ioctl_addr,input wire[15:0]ioctl_dout,output wire[639:0]expected,output wire[249:0]probe_addrs,output wire all_seen);
reg last_rom0,large_q;
wire compact=ioctl_index>=16'd64&&ioctl_index<=16'd67;
wire large_gap_mode=compact&&ioctl_index[1];
wire rom0=ioctl_download&&(ioctl_index==0||compact);
wire fresh=rom0&&!last_rom0;
wire large_epoch=fresh?large_gap_mode:large_q;
wire [26:0] gap_start=large_gap_mode?27'h0940000:27'h1640000;
wire [26:0] gap_size=large_gap_mode?27'h1800000:27'h0b00000;
wire [26:0] physical_addr=ioctl_addr+((compact&&ioctl_addr>=gap_start)?gap_size:27'd0);
always @(posedge clk)begin
 if(reset)begin last_rom0<=0;large_q<=0;end
 else begin last_rom0<=rom0;if(fresh)large_q<=large_gap_mode;end
end
wire [9:0]complete;
reg[63:0] data0;reg[3:0] seen0;
 assign expected[0+:64]=data0;
 assign probe_addrs[0+:25]=25'h0000000;
 assign complete[0]=&seen0;
 always @(posedge clk)begin
  if(reset)seen0<=0;
  else begin
   if(fresh)seen0<=0;
   if(rom0&&ioctl_wr&&physical_addr[26:3]==24'h000000&& !ioctl_addr[0])begin
    data0[16*ioctl_addr[2:1]+:16]<=ioctl_dout;
    seen0[ioctl_addr[2:1]]<=1'b1;
   end
  end
 end
reg[63:0] data1;reg[3:0] seen1;
 assign expected[64+:64]=data1;
 assign probe_addrs[25+:25]=25'h0000004;
 assign complete[1]=&seen1;
 always @(posedge clk)begin
  if(reset)seen1<=0;
  else begin
   if(fresh)seen1<=0;
   if(rom0&&ioctl_wr&&physical_addr[26:3]==24'h000001&& !ioctl_addr[0])begin
    data1[16*ioctl_addr[2:1]+:16]<=ioctl_dout;
    seen1[ioctl_addr[2:1]]<=1'b1;
   end
  end
 end
reg[63:0] data2;reg[3:0] seen2;
 assign expected[128+:64]=data2;
 assign probe_addrs[50+:25]=25'h0000008;
 assign complete[2]=&seen2;
 always @(posedge clk)begin
  if(reset)seen2<=0;
  else begin
   if(fresh)seen2<=0;
   if(rom0&&ioctl_wr&&physical_addr[26:3]==24'h000002&& !ioctl_addr[0])begin
    data2[16*ioctl_addr[2:1]+:16]<=ioctl_dout;
    seen2[ioctl_addr[2:1]]<=1'b1;
   end
  end
 end
reg[63:0] data3;reg[3:0] seen3;
 assign expected[192+:64]=data3;
 assign probe_addrs[75+:25]=25'h000000c;
 assign complete[3]=&seen3;
 always @(posedge clk)begin
  if(reset)seen3<=0;
  else begin
   if(fresh)seen3<=0;
   if(rom0&&ioctl_wr&&physical_addr[26:3]==24'h000003&& !ioctl_addr[0])begin
    data3[16*ioctl_addr[2:1]+:16]<=ioctl_dout;
    seen3[ioctl_addr[2:1]]<=1'b1;
   end
  end
 end
reg[63:0] data4;reg[3:0] seen4;
 assign expected[256+:64]=data4;
 assign probe_addrs[100+:25]=25'h006fab4;
 assign complete[4]=&seen4;
 always @(posedge clk)begin
  if(reset)seen4<=0;
  else begin
   if(fresh)seen4<=0;
   if(rom0&&ioctl_wr&&physical_addr[26:3]==24'h01bead&& !ioctl_addr[0])begin
    data4[16*ioctl_addr[2:1]+:16]<=ioctl_dout;
    seen4[ioctl_addr[2:1]]<=1'b1;
   end
  end
 end
reg[63:0] data5;reg[3:0] seen5;
 assign expected[320+:64]=data5;
 assign probe_addrs[125+:25]=25'h00f35d0;
 assign complete[5]=&seen5;
 always @(posedge clk)begin
  if(reset)seen5<=0;
  else begin
   if(fresh)seen5<=0;
   if(rom0&&ioctl_wr&&physical_addr[26:3]==24'h03cd74&& !ioctl_addr[0])begin
    data5[16*ioctl_addr[2:1]+:16]<=ioctl_dout;
    seen5[ioctl_addr[2:1]]<=1'b1;
   end
  end
 end
reg[63:0] data6;reg[3:0] seen6;
 assign expected[384+:64]=data6;
 assign probe_addrs[150+:25]=25'h030a5bc;
 assign complete[6]=&seen6;
 always @(posedge clk)begin
  if(reset)seen6<=0;
  else begin
   if(fresh)seen6<=0;
   if(rom0&&ioctl_wr&&physical_addr[26:3]==24'h0c296f&& !ioctl_addr[0])begin
    data6[16*ioctl_addr[2:1]+:16]<=ioctl_dout;
    seen6[ioctl_addr[2:1]]<=1'b1;
   end
  end
 end
reg[63:0] data7;reg[3:0] seen7;
 assign expected[448+:64]=data7;
 assign probe_addrs[175+:25]=large_epoch?25'h1280894:25'h0511378;
 assign complete[7]=&seen7;
 always @(posedge clk)begin
  if(reset)seen7<=0;
  else begin
   if(fresh)seen7<=0;
   if(rom0&&ioctl_wr&&physical_addr[26:3]==(large_epoch?24'h4a0225:24'h1444de)&& !ioctl_addr[0])begin
    data7[16*ioctl_addr[2:1]+:16]<=ioctl_dout;
    seen7[ioctl_addr[2:1]]<=1'b1;
   end
  end
 end
reg[63:0] data8;reg[3:0] seen8;
 assign expected[512+:64]=data8;
 assign probe_addrs[200+:25]=large_epoch?25'h140091c:25'h0823b58;
 assign complete[8]=&seen8;
 always @(posedge clk)begin
  if(reset)seen8<=0;
  else begin
   if(fresh)seen8<=0;
   if(rom0&&ioctl_wr&&physical_addr[26:3]==(large_epoch?24'h500247:24'h208ed6)&& !ioctl_addr[0])begin
    data8[16*ioctl_addr[2:1]+:16]<=ioctl_dout;
    seen8[ioctl_addr[2:1]]<=1'b1;
   end
  end
 end
reg[63:0] data9;reg[3:0] seen9;
 assign expected[576+:64]=data9;
 assign probe_addrs[225+:25]=25'h10a4c94;
 assign complete[9]=&seen9;
 always @(posedge clk)begin
  if(reset)seen9<=0;
  else begin
   if(fresh)seen9<=0;
   if(rom0&&ioctl_wr&&physical_addr[26:3]==24'h429325&& !ioctl_addr[0])begin
    data9[16*ioctl_addr[2:1]+:16]<=ioctl_dout;
    seen9[ioctl_addr[2:1]]<=1'b1;
   end
  end
 end
assign all_seen=&complete;
endmodule
