// SPDX-License-Identifier: GPL-3.0-or-later
// Continuous coherent low-rate control snapshots. Bundle held until ACK;
// no per-bit synchronizers or combinational sampling of an unstable bus.
// Constrain bundle max delay, toggle synchronizers and local reset in STA.
module zt_p005_control_mailbox #(parameter integer WIDTH=163)(
 input wire cold_reset,clk_host,clk_sys,
 input wire [WIDTH-1:0] host_control,
 output reg [WIDTH-1:0] sys_control=0
);
 (* async_reg="true" *) reg [1:0] hrst=2'b11,srst=2'b11;
 always @(posedge clk_host or posedge cold_reset)
  if(cold_reset) hrst<=2'b11;else hrst<={hrst[0],1'b0};
 always @(posedge clk_sys or posedge cold_reset)
  if(cold_reset) srst<=2'b11;else srst<={srst[0],1'b0};
 wire host_reset=hrst[1],sys_reset=srst[1];
 reg [WIDTH-1:0] held=0;
 reg req=0,ack=0;
 (* async_reg="true" *) reg [1:0] req_sync=0,ack_sync=0;
 always @(posedge clk_host or posedge host_reset)
  if(host_reset) begin held<=0;req<=0;ack_sync<=0;end
  else begin
   ack_sync<={ack_sync[0],ack};
   if(ack_sync[1]==req) begin held<=host_control;req<=~req;end
  end
 always @(posedge clk_sys or posedge sys_reset)
  if(sys_reset) begin sys_control<=0;ack<=0;req_sync<=0;end
  else begin
   req_sync<={req_sync[0],req};
   if(req_sync[1]!=ack) begin sys_control<=held;ack<=req_sync[1];end
  end
endmodule
