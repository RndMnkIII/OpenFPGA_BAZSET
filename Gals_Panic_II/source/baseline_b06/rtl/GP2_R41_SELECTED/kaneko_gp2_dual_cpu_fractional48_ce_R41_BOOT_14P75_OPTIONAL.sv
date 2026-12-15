// SPDX-License-Identifier: GPL-3.0-only
// U647 GP2 true two independent 13.5MHz fx68k CEs on existing 48MHz SYS VIDEO.
// 13.5/48=9/32 exactly, intervals are 3 or 4 SYS cycles, always >=3.
// Phi2 trails Phi1 ONE sys tick; both CPUs use the same board crystal cadence.
// Avoid adding async CPU-only 54MHz domain to unified 48/96MHz 2:1 fabric.
// SDRAM96 is exactly 2x SYS48. Full PCB pixel clock and complete gameplay
// not established; this is a mathematically exact CPU-CE candidate.
`timescale 1ns/1ps
module kaneko_gp2_dual_cpu_fractional48_ce(
 input wire clk48,reset,gp2_mode,pause,
 // GP2 only, opt-in at OSD, stop on first REAL original NMI2.
 input wire boot_turbo,
 output wire main_phi1,main_phi2,sub_phi1,sub_phi2
);
 reg [7:0] acc=0;
 reg phi2_delay=0;
 // HPS status changes do not reset CPU or the phase accumulator.
 // Two-flop synchronize external OSD bit into the SYS48 CPU CE.
 // Both 54/192 (original 13.5MHz) and 59/192 (MAME-calibrated
 // boot-only experimental 14.75MHz) preserve >=3 SYS ticks between Phi1s.
 // 54/192 equals 9/32 bit-for-bit after reset. No hidden clock-domain crossing.
 reg turbo_meta=0,turbo_q=0;
 always @(posedge clk48)begin
  if(reset||!gp2_mode)begin turbo_meta<=0;turbo_q<=0;end
  else begin turbo_meta<=boot_turbo;turbo_q<=turbo_meta;end
 end
 wire [8:0] next_acc={1'b0,acc}+(turbo_q?9'd59:9'd54);
 wire pulse=next_acc>=9'd192;
 assign main_phi1=gp2_mode&&!reset&&!pause&&pulse;
 assign main_phi2=gp2_mode&&!reset&&!pause&&phi2_delay;
 assign sub_phi1=main_phi1;
 assign sub_phi2=main_phi2;
 always @(posedge clk48)begin
  if(reset||!gp2_mode)begin
   acc<=0;phi2_delay<=0;
  end else if(!pause)begin
   acc<=pulse?(next_acc-9'd192):next_acc[7:0];
   phi2_delay<=pulse;
  end
 end
endmodule
