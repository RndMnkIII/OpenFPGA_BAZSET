// SPDX-License-Identifier: GPL-3.0-only
// M963 Gals Panic II source-only candidate.
// Derives the physically accepted host-input event protocol of M733
// (GP2_M733_COIN_EDGE_UNTIL_REAL_CPU1_ACK_SOURCEONLY.sv).
// NEVER fake 68000 DTACK, grant DDR, edit ROM, change clocks or other games.
// M962 full original 44MB ROM: START host edge readyframe695, NO
// original MAIN 68K input PHY ACK until readyframe783 (+88 frames).
// Old fixed-six-frame M350 expires before the actual CPU can sample it.
// Keep one P1/P2 START edge pending until ORIGINAL MC68000 P1/P2 read
// physically acknowledges low active START bit14 at 780000/780002.
// After one real acceptance, retain through remaining current video
// frame, then clear. One host press cannot generate multiple edges.
module gp2_m963_start_until_real_main_input_ack(
 input wire clk,reset,active,game_ready,frame_tick,
 input wire[1:0] host_start,
 input wire main_as_n,main_rw_n,main_dtack_n,
 input wire[2:0] main_fc,
 input wire[23:1] main_addr,
 input wire[15:0] main_rdata,
 output wire[1:0] start_to_gp2_68000,
 output reg[1:0] real_cpu_ack_seen=0,
 output reg[15:0] host_start_edges=0,
 output reg[15:0] acknowledged_start_events=0
);
 reg[1:0] host_d=0,pending=0,sampled=0;
 wire enabled=active&&game_ready&&!reset;
 wire[1:0] new_edge=host_start&~host_d;
 wire main_read=enabled&&!main_as_n&&main_rw_n&&!main_dtack_n&&
    main_fc!=3'b111;
 wire p1_read=main_read&&(main_addr==23'h3c0000);
 wire p2_read=main_read&&(main_addr==23'h3c0001);
 // The original selected MAME GP2 input reg returns active-low
 // START on bit14, NOT merely a local ack nor a host start press.
 wire[1:0] accepted={
    p2_read&&!main_rdata[14]&&pending[1]&&!sampled[1],
    p1_read&&!main_rdata[14]&&pending[0]&&!sampled[0]};
 assign start_to_gp2_68000=enabled?pending:2'b00;
 always @(posedge clk)begin
  if(!enabled)begin
   host_d<=0;pending<=0;sampled<=0;real_cpu_ack_seen<=0;
   host_start_edges<=0;acknowledged_start_events<=0;
  end else begin
   host_d<=host_start;
   real_cpu_ack_seen<=real_cpu_ack_seen|accepted;
   if(new_edge==2'b11)
    host_start_edges<=host_start_edges>=16'hfffe ? 16'hffff :
      host_start_edges+16'd2;
   else if((|new_edge)&&host_start_edges!=16'hffff)
    host_start_edges<=host_start_edges+16'd1;
   if(accepted==2'b11)
    acknowledged_start_events<=acknowledged_start_events>=16'hfffe ?
      16'hffff:acknowledged_start_events+16'd2;
   else if((|accepted)&&acknowledged_start_events!=16'hffff)
    acknowledged_start_events<=acknowledged_start_events+16'd1;
   // New host edge wins over a simultaneous stale software read.
   if(new_edge[0])begin pending[0]<=1;sampled[0]<=0;end
   else if(frame_tick&&sampled[0])begin pending[0]<=0;sampled[0]<=0;end
   else if(accepted[0])sampled[0]<=1;
   if(new_edge[1])begin pending[1]<=1;sampled[1]<=0;end
   else if(frame_tick&&sampled[1])begin pending[1]<=0;sampled[1]<=0;end
   else if(accepted[1])sampled[1]<=1;
  end
 end
endmodule
