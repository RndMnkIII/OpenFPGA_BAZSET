// SPDX-License-Identifier: GPL-3.0-only
// Shared Family + Tier1 VIEW2 and VU002 register file.
// One physical 16x16 flip-flop bank per original chip. Same read latency
// and lane-select behavior as donor kaneko_regs16, but reset bank on mode swap
// so another title never inherits previous scroll, flip or sprite state.
module kaneko_unified_regs16(
 input wire clk,
 input wire reset,
 input wire we,
 input wire [3:0] addr,
 input wire [15:0] din,
 input wire uds,lds,
 input wire [3:0] rd_addr,
 output wire [15:0] rd_q,
 output wire [255:0] regs_flat
);
 reg [15:0] words[0:15];
 integer i;
 always @(posedge clk)begin
  if(reset)begin
    for(i=0;i<16;i=i+1)words[i]<=16'd0;
  end else if(we)begin
    if(uds)words[addr][15:8]<=din[15:8];
    if(lds)words[addr][7:0]<=din[7:0];
  end
 end
 assign rd_q=words[rd_addr];
 genvar j;
 generate for(j=0;j<16;j=j+1)begin:g
   assign regs_flat[j*16+:16]=words[j];
 end endgenerate
endmodule
