// SPDX-License-Identifier: GPL-3.0-or-later
// Board-neutral fractional enable generator. One master clock, no derived clocks.
module m77_clock_en #(
 parameter integer SYS_HZ=48000000, PIX_HZ=8000000, CPU_HZ=3579545
)(input wire clk, reset, output reg pixel_ce, pixel2_ce, cpu_ce, fm_ce);
 localparam AW=$clog2(SYS_HZ+1);
 reg [AW-1:0] pix_acc, cpu_acc;
 reg phase,fm_phase;
 localparam [AW:0] LIMIT=(AW+1)'(SYS_HZ), P_INC=(AW+1)'(2*PIX_HZ), C_INC=(AW+1)'(CPU_HZ);
 wire [AW:0] pix_sum={1'b0,pix_acc}+P_INC;
 wire [AW:0] cpu_sum={1'b0,cpu_acc}+C_INC;
 always @(posedge clk) begin
  if(reset) begin pix_acc<=0; cpu_acc<=0; phase<=0; fm_phase<=0;
   pixel_ce<=0; pixel2_ce<=0; cpu_ce<=0; fm_ce<=0;
  end else begin
   pixel_ce<=0; pixel2_ce<=0; cpu_ce<=0; fm_ce<=0;
   if(pix_sum>=LIMIT) begin
    pix_acc<=AW'(pix_sum-LIMIT); pixel2_ce<=1;
    phase<=~phase; pixel_ce<=phase;
   end else pix_acc<=pix_sum[AW-1:0];
   if(cpu_sum>=LIMIT) begin
    cpu_acc<=AW'(cpu_sum-LIMIT); cpu_ce<=1; fm_ce<=fm_phase; fm_phase<=~fm_phase;
   end else cpu_acc<=cpu_sum[AW-1:0];
  end
 end
endmodule


