// Pocket platform clocks, independent of any board internals.
// Requested PLL parameters are not a measured hardware realization.
module pocket_clock_bank(
 input wire refclk,
 output wire sys_clk,sys_clk_90,mclk,clock_ok,config_reset
);
 wire [1:0] sys_clocks;
 wire [0:0] audio_clocks;
 wire sys_locked,audio_locked;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(2),
 .output_clock_frequency0("49.14772 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("49.14772 MHz"),.phase_shift1("5087 ps"),.duty_cycle1(50),
 .pll_type("General"),.pll_subtype("General"))
 sys_pll(.refclk(refclk),.rst(1'b0),.outclk(sys_clocks),.locked(sys_locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),
 .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .pll_type("General"),.pll_subtype("General"))
 aud_pll(.refclk(refclk),.rst(1'b0),.outclk(audio_clocks),.locked(audio_locked),.fboutclk(),.fbclk(1'b0));
 assign sys_clk=sys_clocks[0];
 assign sys_clk_90=sys_clocks[1];
 assign mclk=audio_clocks[0];
 assign clock_ok=sys_locked&&audio_locked;
 // Configuration POR is intentionally distinct from PLL loss. Reasserting
 // configuration reset on a transient lock loss would erase the sticky session
 // fault and could permit an unsafe auto-restart. No generated clock resets POR.
 reg [15:0] por=16'hffff;
 always @(posedge refclk) por<={por[14:0],1'b0};
 assign config_reset=por[15];
endmodule
