// Unqualified Pocket PLL candidate. Original board 96MHz + exact phase intent;
// actual generated target parameters, lock, phase, SDRAM timing require final vendor validation.
module spacegun_pocket_syspll(input wire refclk, rst,output wire clk_sys,clk_mem,clk_cap,clk_mid,locked);
altera_pll #(
 .fractional_vco_multiplier("false"),
 .reference_clock_frequency("74.25 MHz"),
 .operation_mode("direct"),.number_of_clocks(4),
 .output_clock_frequency0("96.000000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("96.000000 MHz"),.phase_shift1("5208 ps"),.duty_cycle1(50),
 .output_clock_frequency2("96.000000 MHz"),.phase_shift2("8970 ps"),.duty_cycle2(50),
 .output_clock_frequency3("96.000000 MHz"),.phase_shift3("6800 ps"),.duty_cycle3(50),
 .pll_type("General"),.pll_subtype("General")
) ip(.rst(rst),.outclk({clk_mid,clk_cap,clk_mem,clk_sys}),.locked(locked),
 .fboutclk(),.fbclk(1'b0),.refclk(refclk));
endmodule
