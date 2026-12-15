// ISOLATED common-clock 40MHz memory candidate. PLL/IO timing requires fit.
module pocket_sega_clock_targets(input wire refclk,output wire sys,mem,vid90,aud,locked,mem_fwd);
 wire [2:0] clocks; wire [0:0] audio_clk; wire sys_locked,aud_locked;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(3),
 .output_clock_frequency0("40.0 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("40.0 MHz"),.phase_shift1("6250 ps"),.duty_cycle1(50),
 .output_clock_frequency2("40.0 MHz"),.phase_shift2("6800 ps"),.duty_cycle2(50),
 .pll_type("General"),.pll_subtype("General"))
 main_pll(.refclk(refclk),.rst(1'b0),.outclk(clocks),.locked(sys_locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),
 .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .pll_type("General"),.pll_subtype("General"))
 audio_pll(.refclk(refclk),.rst(1'b0),.outclk(audio_clk),.locked(aud_locked),.fboutclk(),.fbclk(1'b0));
 assign {mem_fwd,vid90,sys}=clocks;
 assign mem=sys; // one shared physical PLL output, not a second nominal-frequency clock
 assign aud=audio_clk[0]; assign locked=sys_locked&&aud_locked;
endmodule
