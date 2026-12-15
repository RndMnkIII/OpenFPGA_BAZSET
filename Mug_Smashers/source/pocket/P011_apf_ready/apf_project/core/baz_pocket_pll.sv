
// Fractional PLL hypothesis, physical phase and legality require vendor validation.
// 62.88MHz system and SDR controller; source-identical B202 native 6.288MHz pixel.
// 90 degree SDR clock forward phase and separate 90 degree APF pixel clock.
module baz_pocket_pll_game(input wire refclk,output wire sys_clk,pix_clk,pix_90,mem_fwd,read_clk,locked);
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),.operation_mode("normal"),.number_of_clocks(5),
 .output_clock_frequency0("62.88 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("62.88 MHz"),.phase_shift1("4771 ps"),.duty_cycle1(50),
 .output_clock_frequency2("6.288 MHz"),.phase_shift2("0 ps"),.duty_cycle2(50),
 .output_clock_frequency3("6.288 MHz"),.phase_shift3("39758 ps"),.duty_cycle3(50),
 .output_clock_frequency4("62.88 MHz"),.phase_shift4("3976 ps"),.duty_cycle4(50),
 .pll_type("General"),.pll_subtype("General")) pll(.rst(1'b0),.outclk({read_clk,pix_90,pix_clk,mem_fwd,sys_clk}),.locked(locked),.fboutclk(),.fbclk(1'b0),.refclk(refclk));
endmodule
module baz_pocket_pll_audio(input wire refclk,output wire mclk,locked);
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),.operation_mode("normal"),.number_of_clocks(1),
 .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),.pll_type("General"),.pll_subtype("General")) pll(.rst(1'b0),.outclk(mclk),.locked(locked),.fboutclk(),.fbclk(1'b0),.refclk(refclk));
endmodule


