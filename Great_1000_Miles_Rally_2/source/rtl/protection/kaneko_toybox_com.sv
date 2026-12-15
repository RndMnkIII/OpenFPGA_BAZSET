// Four Toybox COM latches. MAME COMBINE_DATA semantics: command fires only
// when all four 16-bit latches equal FFFF, then all four clear.
`timescale 1ns/1ps
`default_nettype none
module kaneko_toybox_com(
 input wire clk,input wire rst,input wire [3:0] we,input wire [15:0] din,input wire [1:0] be,
 output logic start, output wire [63:0] debug_latches
);
 logic [15:0] c[0:3]; integer i; logic [15:0] nv;
 assign debug_latches={c[3],c[2],c[1],c[0]};
 always_ff @(posedge clk) begin
  start<=0;
  if(rst)for(i=0;i<4;i=i+1)c[i]<=0;
  else begin
   for(i=0;i<4;i=i+1)if(we[i])begin
    nv=c[i];if(be[1])nv[15:8]=din[15:8];if(be[0])nv[7:0]=din[7:0];c[i]<=nv;
   end
   // Include writes from this cycle in the all-FFFF test.
   if(((we[0]?{be[1]?din[15:8]:c[0][15:8],be[0]?din[7:0]:c[0][7:0]}:c[0])==16'hffff)&&
      ((we[1]?{be[1]?din[15:8]:c[1][15:8],be[0]?din[7:0]:c[1][7:0]}:c[1])==16'hffff)&&
      ((we[2]?{be[1]?din[15:8]:c[2][15:8],be[0]?din[7:0]:c[2][7:0]}:c[2])==16'hffff)&&
      ((we[3]?{be[1]?din[15:8]:c[3][15:8],be[0]?din[7:0]:c[3][7:0]}:c[3])==16'hffff)) begin
    start<=1;for(i=0;i<4;i=i+1)c[i]<=0;
   end
  end
 end
endmodule
`default_nettype wire
