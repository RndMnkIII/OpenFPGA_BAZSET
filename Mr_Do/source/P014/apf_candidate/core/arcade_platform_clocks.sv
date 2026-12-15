// Target-frequency candidate, not a physically qualified PLL configuration.
module arcade_platform_clocks(input wire refclk,output wire master,sys,aud,locked);
 wire [1:0] clocks;
 wire [0:0] audio_clk;
 wire sys_lock,aud_lock;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(2),
 .output_clock_frequency0("98.0 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("49.0 MHz"),.phase_shift1("0 ps"),.duty_cycle1(50),
 .pll_type("General"),.pll_subtype("General"))
 sys_pll(.refclk(refclk),.rst(1'b0),.outclk(clocks),.locked(sys_lock),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),
 .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .pll_type("General"),.pll_subtype("General"))
 aud_pll(.refclk(refclk),.rst(1'b0),.outclk(audio_clk),.locked(aud_lock),.fboutclk(),.fbclk(1'b0));
 assign {sys,master}=clocks;
 assign aud=audio_clk[0];
 assign locked=sys_lock&&aud_lock;
endmodule

