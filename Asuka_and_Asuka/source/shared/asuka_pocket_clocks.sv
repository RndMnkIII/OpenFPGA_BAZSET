// Candidate Pocket clock profile. Fractional PLL legality and exact phase must be checked in target fitter/STA.
module asuka_pocket_clocks(input wire refclk,output wire clk_sys,clk_video90,clk_audio,locked);
 wire sys_locked,audio_locked;
 wire [1:0] sys_clocks;
 wire [0:0] audio_clocks;
 assign clk_sys=sys_clocks[0];
 assign clk_video90=sys_clocks[1];
 assign clk_audio=audio_clocks[0];
 assign locked=sys_locked&&audio_locked;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("normal"),.number_of_clocks(2),
  .output_clock_frequency0("48.0 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .output_clock_frequency1("48.0 MHz"),.phase_shift1("5208 ps"),.duty_cycle1(50),
  .pll_type("General"),.pll_subtype("General"))
  game_pll(.refclk(refclk),.rst(1'b0),.outclk(sys_clocks),.locked(sys_locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("normal"),.number_of_clocks(1),
  .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .pll_type("General"),.pll_subtype("General"))
  audio_pll(.refclk(refclk),.rst(1'b0),.outclk(audio_clocks),.locked(audio_locked),.fboutclk(),.fbclk(1'b0));
endmodule
