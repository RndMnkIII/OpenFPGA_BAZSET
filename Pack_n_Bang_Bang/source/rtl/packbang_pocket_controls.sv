// SPDX-License-Identifier: GPL-3.0-only
// Coherent stable-held word crossing (one outstanding request), no combinational
// async data usage. Each reset released only when its own clock is running.
module packbang_pocket_mailbox #(parameter W=32)(
 input wire src_clk,dst_clk,reset,input wire [W-1:0] src_data,
 output reg [W-1:0] dst_data=0
);
 (* async_reg="true" *) reg [1:0] rs=3,rd=3;
 always @(posedge src_clk or posedge reset)if(reset)rs<=3;else rs<={rs[0],1'b0};
 always @(posedge dst_clk or posedge reset)if(reset)rd<=3;else rd<={rd[0],1'b0};
 reg [W-1:0] held=0;
 reg req=0,ack=0;
 (* async_reg="true" *) reg [1:0] req_sync=0,ack_sync=0;
 always @(posedge src_clk)begin
  if(rs[1])begin req<=0;held<=0;ack_sync<=0;end
  else begin
   ack_sync<={ack_sync[0],ack};
   if(req==ack_sync[1])begin held<=src_data;req<=~req;end
  end
 end
 always @(posedge dst_clk)begin
  if(rd[1])begin req_sync<=0;ack<=0;dst_data<=0;end
  else begin
   req_sync<={req_sync[0],req};
   if(ack!=req_sync[1])begin dst_data<=held;ack<=req_sync[1];end
  end
 end
endmodule

// APF pad bits already U,D,L,R, unlike MiSTer R,L,D,U. No rotation
// dependency whatsoever; physical button semantics match PB100.
module packbang_pocket_controls(
 input wire host_clk,sys_clk,config_reset,game_reset,
 input wire [31:0] pad1,pad2,
 output wire [6:0] p1,p2,
 output wire start1,start2,coin1,coin2,service1,
 output reg paused=0
);
 wire valid1=pad1[31:28]>=1&&pad1[31:28]<=3;
 wire valid2=pad2[31:28]>=1&&pad2[31:28]<=3;
 wire [10:0] raw1=valid1?{pad1[9:8],pad1[14],pad1[15],1'b0,pad1[5],pad1[4],pad1[3:0]}:11'd0;
 wire [10:0] raw2=valid2?{pad2[9:8],pad2[14],pad2[15],1'b0,pad2[5],pad2[4],pad2[3:0]}:11'd0;
 wire [21:0] joy;
 packbang_pocket_mailbox #(.W(22)) pads(.src_clk(host_clk),.dst_clk(sys_clk),.reset(config_reset),.src_data({raw2,raw1}),.dst_data(joy));
 assign p1=joy[6:0]; assign p2=joy[17:11];
 assign start1=joy[7];assign coin1=joy[8];
 assign start2=joy[18];assign coin2=joy[19];
 assign service1=joy[10];
 wire pause_reset;
 packbang_pocket_reset_sync rst_pause(sys_clk,config_reset,pause_reset);
 wire pause_pressed=joy[9]||joy[20];
 reg pause_prev=0;
 always @(posedge sys_clk)begin
  pause_prev<=pause_pressed;
  if(pause_reset||game_reset)paused<=0;
  else if(pause_pressed&&!pause_prev)paused<=~paused;
 end
endmodule

// Common reset conditioner. Async assertion works when a domain clock is stopped;
// release is synchronous after three full local rising edges.
module packbang_pocket_reset_sync(input wire clk,raw_reset,output wire reset_out);
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [2:0] pipe=3'b111;
 always @(posedge clk or posedge raw_reset)
  if(raw_reset)pipe<=3'b111;else pipe<={pipe[1:0],1'b0};
 assign reset_out=pipe[2];
endmodule
