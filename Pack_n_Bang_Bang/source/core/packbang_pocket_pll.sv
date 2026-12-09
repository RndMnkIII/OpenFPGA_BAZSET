// SPDX-License-Identifier: GPL-3.0-only
module packbang_pocket_pll(input wire refclk, reset,
 output wire clk_fast,clk_sys,clk_ps,clk_video90,clk_audio,game_locked,audio_locked);
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("direct"),.number_of_clocks(4),
  .output_clock_frequency0("98.437500 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .output_clock_frequency1("49.218750 MHz"),.phase_shift1("0 ps"),.duty_cycle1(50),
  .output_clock_frequency2("98.437500 MHz"),.phase_shift2("5079 ps"),.duty_cycle2(50),
  .output_clock_frequency3("49.218750 MHz"),.phase_shift3("5079 ps"),.duty_cycle3(50),
  .pll_type("General"),.pll_subtype("General")) game_pll(
   .refclk(refclk),.rst(reset),.outclk({clk_video90,clk_ps,clk_sys,clk_fast}),.locked(game_locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),.operation_mode("direct"),
  .number_of_clocks(1),.output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .pll_type("General"),.pll_subtype("General")) audio_pll(
   .refclk(refclk),.rst(reset),.outclk(clk_audio),.locked(audio_locked),.fboutclk(),.fbclk(1'b0));
endmodule
