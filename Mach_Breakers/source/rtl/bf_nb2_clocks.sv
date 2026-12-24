// 96.768000 MHz game/SDRAM, 6.048000 MHz (game/16) pixel pair, 12.288 MHz audio.
// All three game-side clocks share one PLL, so their crossings are timed.
module bf_nb2_clocks(
 input wire ref_a,board_cold_arst_n,
 output wire game_clk,pixel_clk,pixel_clk_90,audio_mclk,game_pll_locked,audio_pll_locked
);
 wire a_reset_n;wire [2:0] vo;wire [0:0] ao;
 bf_reset_sync #(.STAGES(4)) release_a(.clk(ref_a),.arst_n(board_cold_arst_n),.rst_n(a_reset_n));
 altera_pll #(
  .reference_clock_frequency("74.25 MHz"),.fractional_vco_multiplier("true"),
  .operation_mode("normal"),.number_of_clocks(3),
  .output_clock_frequency0("96.768000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .output_clock_frequency1("6.048000 MHz"),.phase_shift1("0 ps"),.duty_cycle1(50),
  .output_clock_frequency2("6.048000 MHz"),.phase_shift2("41336 ps"),.duty_cycle2(50),
  .pll_type("General"),.pll_subtype("General")
 ) video_pll(.refclk(ref_a),.rst(!a_reset_n),.fbclk(1'b0),.fboutclk(),.outclk(vo),.locked(game_pll_locked));
 altera_pll #(
  .reference_clock_frequency("74.25 MHz"),.fractional_vco_multiplier("true"),
  .operation_mode("normal"),.number_of_clocks(1),
  .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .pll_type("General"),.pll_subtype("General")
 ) audio_pll(.refclk(ref_a),.rst(!a_reset_n),.fbclk(1'b0),.fboutclk(),.outclk(ao),.locked(audio_pll_locked));
 assign game_clk=vo[0];assign pixel_clk=vo[1];assign pixel_clk_90=vo[2];assign audio_mclk=ao[0];
endmodule
