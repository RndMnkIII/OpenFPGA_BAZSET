// SPDX-License-Identifier: GPL-3.0-or-later
// One outstanding held-level command crossing. Source request persists until ACK.
// Dest pulse is issued once after 2FF; ACK only after actual destination commit.
// Both domains must share cold reset; abort is fail-closed until that reset.
module zt_p005_command_cdc(
 input wire cold_reset, clk_host, clk_sys,
 input wire host_req,
 output wire host_ack, host_fault,
 output reg sys_pulse=0,
 input wire sys_commit,
 output reg sys_fault=0
);
 (* async_reg="true" *) reg [1:0] hrst=2'b11,srst=2'b11;
 always @(posedge clk_host or posedge cold_reset)
  if(cold_reset) hrst<=2'b11; else hrst<={hrst[0],1'b0};
 always @(posedge clk_sys or posedge cold_reset)
  if(cold_reset) srst<=2'b11; else srst<={srst[0],1'b0};
 (* async_reg="true" *) reg [1:0] r_sync=0,a_sync=0,f_sync=0;
 reg sys_ack=0, waiting=0;
 assign host_ack=a_sync[1]&&!hrst[1]&&!cold_reset;
 assign host_fault=f_sync[1]&&!hrst[1]&&!cold_reset;
 always @(posedge clk_host or posedge hrst[1])
  if(hrst[1]) begin a_sync<=0; f_sync<=0; end
  else begin a_sync<={a_sync[0],sys_ack}; f_sync<={f_sync[0],sys_fault}; end
 always @(posedge clk_sys or posedge srst[1])
  if(srst[1]) begin r_sync<=0; sys_pulse<=0; sys_ack<=0; waiting<=0; sys_fault<=0; end
  else begin
   r_sync<={r_sync[0],host_req};
   sys_pulse<=0;
   if(!sys_fault) begin
    if(sys_ack) begin
     if(!r_sync[1]) sys_ack<=0;
     if(sys_commit) sys_fault<=1; // duplicate or late unsolicited commit
    end else if(waiting) begin
     if(!r_sync[1]) begin waiting<=0; sys_fault<=1; end
     else if(sys_commit) begin waiting<=0; sys_ack<=1; end
    end else if(sys_commit) sys_fault<=1; // unsolicited commit
    else if(r_sync[1]) begin sys_pulse<=1; waiting<=1; end
   end
  end
endmodule
