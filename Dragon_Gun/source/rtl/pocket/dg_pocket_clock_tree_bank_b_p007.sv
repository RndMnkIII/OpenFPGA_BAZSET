`timescale 1ns/1ps
// P007 alternative: bank+capture PLL uses the independent 74.25MHz Pocket B pin.
// Q003 showed A can reach only two occupied fractional PLL sites.
// Same A reference for CPU/SYS and audio preserves nominal audio rate relationship.
// B routing still requires future physical fit; frequency/phase demands unchanged.
// The 28MHz CPU posedge is +8.929ns after the corresponding 56MHz SYS
// edge, as required by the pre-CPU qualified Donor GFX/CPU timing.
// Memory is an independent 96MHz + 7.6ns capture clock pair (Q199 previous-word aperture).
module dg_pocket_clock_tree(
 input wire clk_74a,clk_74b,
 output wire clk_cpu,clk_sys,clk_bank,clk_capture,clk_audio,
 output wire hard_reset,cpu_reset,sys_reset,bank_reset,audio_reset,pad_reset
);
 wire l_game,l_bank,l_audio;
 `ifdef DG_POCKET_BEHAVIORAL_PLL
 // Source-only simulation, never enable in synthesis.
 reg c28=0,c56=0,c96=0,c96q=0,c12=0,locked=0;
 initial begin #17.858;c28=1;forever #17.858 c28=~c28;end
 always #8.929 c56=~c56;
 always #5.208333 c96=~c96;
 initial begin #7.600;forever #5.208333 c96q=~c96q;end
 always #40.690104 c12=~c12;
 initial begin #500;locked=1;end
 assign clk_cpu=c28;assign clk_sys=c56;assign clk_bank=c96;assign clk_capture=c96q;assign clk_audio=c12;
 assign l_game=locked;assign l_bank=locked;assign l_audio=locked;
 `else
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("direct"),.number_of_clocks(2),
  .output_clock_frequency0("56.000000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .output_clock_frequency1("28.000000 MHz"),.phase_shift1("8929 ps"),.duty_cycle1(50),
  .pll_type("General"),.pll_subtype("General")) pll_game(
   .rst(1'b0),.refclk(clk_74a),.outclk({clk_cpu,clk_sys}),.locked(l_game),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("direct"),.number_of_clocks(2),
  .output_clock_frequency0("96.000000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .output_clock_frequency1("96.000000 MHz"),.phase_shift1("7600 ps"),.duty_cycle1(50),
  .pll_type("General"),.pll_subtype("General")) pll_bank(
   .rst(1'b0),.refclk(clk_74b),.outclk({clk_capture,clk_bank}),.locked(l_bank),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("direct"),.number_of_clocks(1),
  .output_clock_frequency0("12.288000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .pll_type("General"),.pll_subtype("General")) pll_sound(
   .rst(1'b0),.refclk(clk_74a),.outclk(clk_audio),.locked(l_audio),.fboutclk(),.fbclk(1'b0));
 `endif
 assign hard_reset=!(l_game&&l_bank&&l_audio);
 dg_pocket_clock_reset_sync rs_cpu(.clk(clk_cpu),.hard_reset,.reset(cpu_reset));
 dg_pocket_clock_reset_sync rs_sys(.clk(clk_sys),.hard_reset,.reset(sys_reset));
 dg_pocket_clock_reset_sync rs_bank(.clk(clk_bank),.hard_reset,.reset(bank_reset));
 dg_pocket_clock_reset_sync rs_audio(.clk(clk_audio),.hard_reset,.reset(audio_reset));
 dg_pocket_clock_reset_sync rs_pad(.clk(clk_74a),.hard_reset,.reset(pad_reset));
endmodule
module dg_pocket_clock_reset_sync(input wire clk,hard_reset,output wire reset);
 (* ASYNC_REG="TRUE" *) reg [3:0] pipe=4'hf;
 always @(posedge clk or posedge hard_reset)
  if(hard_reset)pipe<=4'hf;else pipe<={pipe[2:0],1'b0};
 assign reset=pipe[3];
endmodule
