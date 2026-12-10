// Four Toybox COM latches. MAME COMBINE_DATA semantics: command fires only
// when all four 16-bit latches equal FFFF, then all four clear.
`timescale 1ns/1ps
`default_nettype none
module kaneko_toybox_com(
 input wire clk,input wire rst,input wire [3:0] we,input wire [15:0] din,input wire [1:0] be,
 output logic start
);
 // Each byte is observable only through its all-ones predicate. Partial
 // writes overwrite a whole enabled byte; unselected bytes retain theirs.
 logic [7:0] byte_ff, next_ff, fire_ff;
 wire din_hi_ff = &din[15:8];
 wire din_lo_ff = &din[7:0];
 integer i;
 always_comb begin
  next_ff=byte_ff;
  for(i=0;i<4;i=i+1) begin
   // The baseline updates storage with procedural-if, but computes fire
   // using ternary selects. Preserve that distinction for X/Z controls.
   // For unknown selects the original merge is all ones iff BOTH branches
   // are all ones: reducing each byte first preserves this true predicate.
   fire_ff[2*i]=we[i] ? (be[0] ? din_lo_ff : byte_ff[2*i]) : byte_ff[2*i];
   fire_ff[2*i+1]=we[i] ? (be[1] ? din_hi_ff : byte_ff[2*i+1]) : byte_ff[2*i+1];
   if(we[i] && be[0]) next_ff[2*i]=din_lo_ff;
   if(we[i] && be[1]) next_ff[2*i+1]=din_hi_ff;
  end
 end
 always_ff @(posedge clk) begin
  start<=0;
  if(rst) byte_ff<=0;
  else if(&fire_ff) begin
   start<=1;
   byte_ff<=0;
  end else byte_ff<=next_ff;
 end
endmodule
`default_nettype wire
