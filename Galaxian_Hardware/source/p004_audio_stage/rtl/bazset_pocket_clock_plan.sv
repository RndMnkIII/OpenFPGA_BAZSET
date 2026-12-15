// Original application clock configuration. Intel PLL primitive is a toolchain
// dependency, not copied IP. Frequencies/phase request must be checked by
// Quartus and TimeQuest before physical use.
module bazset_pocket_clock_plan(
 input wire ref_clk,
 output wire sys_clk,video_phase_clk,audio_clk,locked
);
 // FPGA power-up initialized register holds PLL reset through 1024 ref edges.
 reg [10:0] startup=0;
 always @(posedge ref_clk)if(!startup[10])startup<=startup+1'b1;
 altera_pll #(
   .fractional_vco_multiplier("true"),
   .reference_clock_frequency("74.25 MHz"),
   .operation_mode("direct"),
   .number_of_clocks(3),
   .output_clock_frequency0("24.576 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
   .output_clock_frequency1("24.576 MHz"),.phase_shift1("10173 ps"),.duty_cycle1(50),
   .output_clock_frequency2("12.288 MHz"),.phase_shift2("0 ps"),.duty_cycle2(50),
   .pll_type("General"),.pll_subtype("General")
 ) pll_i(.rst(!startup[10]),.refclk(ref_clk),.outclk({audio_clk,video_phase_clk,sys_clk}),
   .locked(locked),.fboutclk(),.fbclk(1'b0));
endmodule
