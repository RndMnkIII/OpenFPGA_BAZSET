// QA-only standalone source candidate from preexisting M472; original source untouched.
// M472 simultaneous P1/P2-edge fix based on selected M368, source-only, REAL MAME GP2 P1/P2 START host-edge stabilization.
// MiSTer keyboard/gamepad Start can be one frame, while original GP2 main CPU
// is stalled by SDRAM, so hold rising event through six COMPLETE video frames.
// Never modifies coin/other-game controls; disabled outside GP2 game mode.
// Active-high output goes to original active-low MAME 0x780000[14] / [0x780002].
module gp2_start_edge_hold_m368(
 input wire clk,reset,active,
 input wire frame_tick,
 input wire[1:0]host_start,
 output wire[1:0]pulsed_start,
 output reg[15:0]host_start_edges
);
reg[1:0]host_d=0;
wire[1:0]new_edges=host_start & ~host_d;
reg[2:0]left0=0,left1=0;
always @(posedge clk)begin
 if(reset||!active)begin
  host_d<=0;left0<=0;left1<=0;host_start_edges<=0;
 end else begin
  host_d<=host_start;
  // Each independently rising P1/P2 Start must be counted, including
  // concurrent inputs; saturate rather than wrap a 16-bit diagnostic.
  if(new_edges==2'b11)
   host_start_edges<=host_start_edges>=16'hfffe ? 16'hffff :
                     host_start_edges+16'd2;
  else if((|new_edges)&&host_start_edges!=16'hffff)
   host_start_edges<=host_start_edges+16'd1;
  if(host_start[0]&&!host_d[0])begin
   left0<=3'd6;
  end else if(frame_tick&&left0!=0)left0<=left0-1'b1;
  if(host_start[1]&&!host_d[1])begin
   left1<=3'd6;
  end else if(frame_tick&&left1!=0)left1<=left1-1'b1;
 end
end
assign pulsed_start=active ? (host_start|{left1!=0,left0!=0}) : host_start;
endmodule
