// SPDX-License-Identifier: GPL-3.0-only
// APF 32-bit big-endian words -> original MiSTer-format 16-bit ROM writes.
// The host has no per-word backpressure. Strict sequential slot/address/size
// admission; FIFO overflow or malformed stream fails closed. Separate resets.
module packbang_pocket_loader #(parameter integer BYTES=32'h620000, AW=10)(
 input wire host_clk,sys_clk,config_reset,
 input wire boot_ready,host_running,request_write,
 input wire [15:0] slot_id,input wire [31:0] slot_size,
 input wire host_wr,input wire [31:0] host_addr,host_data,
 input wire allcomplete,
 output wire request_ack,request_ok,
 output reg admitted=0,host_error=0,
 input wire ioctl_wait,
 output reg download=0,output wire ioctl_wr,
 output wire [26:0] ioctl_addr,output wire [15:0] ioctl_dout,
 output reg drained=0,output wire sys_error,
 output reg [23:0] host_bytes=0,sys_bytes=0
);
 localparam DEPTH=1<<AW;
 (* async_reg="true" *) reg [1:0] hr=3,sr=3;
 always @(posedge host_clk or posedge config_reset)
  if(config_reset)hr<=3;else hr<={hr[0],1'b0};
 always @(posedge sys_clk or posedge config_reset)
  if(config_reset)sr<=3;else sr<={sr[0],1'b0};
 reg [31:0] fifo[0:DEPTH-1];
 reg [AW:0] wp=0,rp=0,wg=0,rg=0;
 (* async_reg="true" *) reg [AW:0] r1=0,r2=0,w1=0,w2=0;
 wire [AW:0] wn=wp+1'b1,rn=rp+1'b1,wgn=(wn>>1)^wn,rgn=(rn>>1)^rn;
 wire full=(wgn=={~r2[AW:AW-1],r2[AW-2:0]});
 wire empty=(rg==w2);
 reg closed=0,request_seen=0;
 // APF repeated request while held keeps a stable result through ACK.
 assign request_ack=request_write;
 assign request_ok=request_write&&boot_ready&&!host_running&&!host_error&&
  slot_id==0&&slot_size==BYTES&&!closed&&(!admitted||request_seen);
 wire payload=host_wr&&host_addr<32'h01000000;
 always @(posedge host_clk)begin
  if(hr[1])begin
   wp<=0;wg<=0;r1<=0;r2<=0;admitted<=0;host_error<=0;
   host_bytes<=0;closed<=0;request_seen<=0;
  end else begin
   r1<=rg;r2<=r1;
   request_seen<=request_write;
   if(request_ok)admitted<=1;
   if(payload)begin
    if(!admitted||closed||host_running||host_error||full||
       host_addr!={8'd0,host_bytes}||host_addr[1:0]!=0||host_addr>=BYTES)
     host_error<=1;
    else begin
     fifo[wp[AW-1:0]]<=host_data;wp<=wn;wg<=wgn;
     host_bytes<=host_bytes+24'd4;
    end
   end
   if(allcomplete)begin
    closed<=1;
    if(!admitted||host_bytes!=BYTES)host_error<=1;
   end
  end
 end
 (* async_reg="true" *) reg close1=0,close2=0,err1=0,err2=0;
 assign sys_error=err2;
 reg [31:0] data=0;
 reg have=0,half=0;
 assign ioctl_addr={3'b000,sys_bytes};
 // bridge [31:24] is first byte, loader low byte is lowest address.
 assign ioctl_dout=half?{data[7:0],data[15:8]}:{data[23:16],data[31:24]};
 assign ioctl_wr=download&&have&&!ioctl_wait&&!err2&&!sr[1];
 always @(posedge sys_clk)begin
  if(sr[1])begin
   rp<=0;rg<=0;w1<=0;w2<=0;close1<=0;close2<=0;err1<=0;err2<=0;
   sys_bytes<=0;data<=0;have<=0;half<=0;download<=0;drained<=0;
  end else begin
   w1<=wg;w2<=w1;close1<=closed;close2<=close1;err1<=host_error;err2<=err1;
   if(err2)begin download<=0;have<=0;drained<=0;end
   else if(!drained)begin
    if(!empty&&!have)begin
     data<=fifo[rp[AW-1:0]];rp<=rn;rg<=rgn;have<=1;half<=0;download<=1;
    end
    if(ioctl_wr)begin
     sys_bytes<=sys_bytes+24'd2;
     half<=1;
     if(half)have<=0;
    end
    if(close2&&empty&&!have&&sys_bytes==BYTES)begin download<=0;drained<=1;end
   end
  end
 end
endmodule
