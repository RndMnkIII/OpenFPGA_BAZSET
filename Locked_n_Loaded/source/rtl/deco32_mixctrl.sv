// SPDX-License-Identifier: GPL-3.0-or-later
// MAME dragngun mixctrl_w: byte-masked 32-bit latch, reset zero.
// Only bit 1's display gate has reference support; other bits retained verbatim.
module deco32_mixctrl(
 input wire clk,reset,wr,
 input wire [31:0] wdata,
 input wire [3:0] mask,
 output reg [31:0] value,
 output wire dvi_enable
);
 assign dvi_enable=value[1];
 always @(posedge clk) begin
   if(reset) value<=0;
   else if(wr) begin
     for(integer i=0;i<4;i=i+1) if(mask[i]) value[i*8+:8]<=wdata[i*8+:8];
   end
 end
endmodule
