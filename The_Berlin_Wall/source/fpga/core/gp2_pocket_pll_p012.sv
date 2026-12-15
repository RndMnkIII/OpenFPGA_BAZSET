// Pocket game clocks and independent audio master. Physical phase verification pending.
module gp2_pocket_pll_p012(input wire refclk,output wire clk_sys,clk_video90,
 output wire clk_sdram,clk_capture,clk_sdram_read,output wire locked,
 output wire audio_mclk,audio_locked);
 wire [4:0] gc;
 assign {clk_sdram_read,clk_capture,clk_sdram,clk_video90,clk_sys}=gc;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
   .operation_mode("normal"),.number_of_clocks(5),
   .output_clock_frequency0("49.218750 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
   .output_clock_frequency1("49.218750 MHz"),.phase_shift1("5079 ps"),.duty_cycle1(50),
   .output_clock_frequency2("98.437500 MHz"),.phase_shift2("0 ps"),.duty_cycle2(50),
   .output_clock_frequency3("98.437500 MHz"),.phase_shift3("5079 ps"),.duty_cycle3(50),
   .output_clock_frequency4("98.437500 MHz"),.phase_shift4("8886 ps"),.duty_cycle4(50),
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
