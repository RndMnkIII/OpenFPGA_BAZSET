// SPDX-License-Identifier: GPL-3.0-only
// GP2 M733: one MiSTer COIN rising edge -> one original CPU1 0x780000
// or 0x780002 active-low coin read, even when SDRAM stalls the 68K.
// No synthetic CPU DTACK or credits, no other games affected.
// A host edge stays pending until the REAL selected GP2 input register
// has physically ACKed its corresponding MAIN 68K coin-port read.
// Once seen, the ONE original video-frame impulse expires at the next
// native frame tick. Holding the host button never retriggers.
module gp2_m733_coin_until_real_main_input_ack(
 input wire clk,reset,active,game_ready,frame_tick,
 input wire[1:0] host_coin,
 input wire main_as_n,main_rw_n,main_dtack_n,
 input wire[2:0] main_fc,
 input wire[23:1] main_addr,
 input wire[15:0] main_rdata,
 output wire[1:0] coin_to_gp2_68000,
 output reg[1:0] real_cpu_ack_seen=0,
 output reg[15:0] host_coin_edges=0,
 output reg[15:0] acknowledged_coin_events=0
);
reg[1:0] host_d=0,pending=0,sampled=0;
wire[1:0] new_edge=host_coin&~host_d;
wire enabled=active&&game_ready&&!reset;
wire qualified_read=enabled&&!main_as_n&&main_rw_n&&!main_dtack_n&&
 main_fc!=3'b111;
wire p1_read=qualified_read&&main_addr==23'h3c0000;
wire p2_read=qualified_read&&main_addr==23'h3c0001;
// Original selected GP2 input register actually returned COIN=0 in bit15;
// do not consume an event from the wrong port, stale RDATA or unACKed AS.
wire[1:0] real_coin_seen={
 p2_read&&!main_rdata[15]&&pending[1]&&!sampled[1],
 p1_read&&!main_rdata[15]&&pending[0]&&!sampled[0]};
assign coin_to_gp2_68000=enabled?pending:2'b00;
always @(posedge clk)begin
 if(!enabled)begin
  host_d<=0;pending<=0;sampled<=0;real_cpu_ack_seen<=0;
  host_coin_edges<=0;acknowledged_coin_events<=0;
 end else begin
  host_d<=host_coin;
  real_cpu_ack_seen<=real_cpu_ack_seen|real_coin_seen;
  if(new_edge==2'b11)
   host_coin_edges<=host_coin_edges>=16'hfffe ? 16'hffff :
      host_coin_edges+16'd2;
  else if((|new_edge)&&host_coin_edges!=16'hffff)
   host_coin_edges<=host_coin_edges+16'd1;
  if(real_coin_seen==2'b11)
   acknowledged_coin_events<=acknowledged_coin_events>=16'hfffe ? 16'hffff :
     acknowledged_coin_events+16'd2;
  else if((|real_coin_seen)&&acknowledged_coin_events!=16'hffff)
   acknowledged_coin_events<=acknowledged_coin_events+16'd1;
  if(new_edge[0])begin pending[0]<=1;sampled[0]<=0;end
  else if(frame_tick&&sampled[0])begin pending[0]<=0;sampled[0]<=0;end
  else if(real_coin_seen[0])sampled[0]<=1;
  if(new_edge[1])begin pending[1]<=1;sampled[1]<=0;end
  else if(frame_tick&&sampled[1])begin pending[1]<=0;sampled[1]<=0;end
  else if(real_coin_seen[1])sampled[1]<=1;
 end
end
endmodule
