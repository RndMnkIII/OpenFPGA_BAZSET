// Pocket game clocks and independent audio master. Physical phase verification pending.
module gp2_pocket_pll_p012(input wire refclk,output wire clk_sys,clk_video90,
 output wire clk_sdram,clk_capture,output wire locked,
 output wire audio_mclk,audio_locked);
 wire [3:0] gc;
 assign {clk_capture,clk_sdram,clk_video90,clk_sys}=gc;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
   .operation_mode("normal"),.number_of_clocks(4),
   .output_clock_frequency0("48.0 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
   .output_clock_frequency1("48.0 MHz"),.phase_shift1("5208 ps"),.duty_cycle1(50),
   .output_clock_frequency2("96.0 MHz"),.phase_shift2("0 ps"),.duty_cycle2(50),
   .output_clock_frequency3("96.0 MHz"),.phase_shift3("7957 ps"),.duty_cycle3(50),
   .pll_type("General"),.pll_subtype("General")) game_pll(
   .rst(1'b0),.refclk(refclk),.outclk(gc),.locked(locked),.fbclk(1'b0),.fboutclk());
 wire [0:0] ac;
 assign audio_mclk=ac[0];
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
   .operation_mode("normal"),.number_of_clocks(1),
   .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
   .pll_type("General"),.pll_subtype("General")) audio_pll(
   .rst(1'b0),.refclk(refclk),.outclk(ac),.locked(audio_locked),.fbclk(1'b0),.fboutclk());
endmodule


