// P005 PROPOSED Intel Cyclone V PLL source parameter configuration.
// Target 5CEBA4F23C8, 74.25MHz nominal ref. NOT generated/fitted/signed off.
// Must use actual Intel altera_pll library IP and verify generated clocks,
// VCO, phase rounding, counter legality, PLL locks and multicorner STA.
// Never combine with the simulation/lint-only zt_p005_pll_contract stub.
// Derived parameter style from local Toki_P024 and Mr_Do_Castle_Family_P005
// generated/fit-compatible project PLL instantiation patterns, not their clocks.
module zt_pocket_pll_p005(
 input wire refclk,cold_reset,
 output wire clk_sys,clk_fwd,clk_cap,clk_video,clk_video_90,mclk_12m288,
 output wire game_locked_async,audio_locked_async
);
 wire [4:0] game_clocks;
 altera_pll #(
  .fractional_vco_multiplier("true"),
  .reference_clock_frequency("74.25 MHz"),
  .operation_mode("normal"),.number_of_clocks(5),
  .output_clock_frequency0("96.000000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .output_clock_frequency1("96.000000 MHz"),.phase_shift1("4991 ps"),.duty_cycle1(50),
  .output_clock_frequency2("96.000000 MHz"),.phase_shift2("8355 ps"),.duty_cycle2(50),
  .output_clock_frequency3("48.000000 MHz"),.phase_shift3("0 ps"),.duty_cycle3(50),
  .output_clock_frequency4("48.000000 MHz"),.phase_shift4("5208 ps"),.duty_cycle4(50),
  .pll_type("General"),.pll_subtype("General")
 ) game_pll(
  .refclk(refclk),.rst(cold_reset),.outclk(game_clocks),
  .locked(game_locked_async),.fboutclk(),.fbclk(1'b0)
 );
 assign clk_sys=game_clocks[0];
 assign clk_fwd=game_clocks[1];
 assign clk_cap=game_clocks[2];
 assign clk_video=game_clocks[3];
 assign clk_video_90=game_clocks[4];
 altera_pll #(
  .fractional_vco_multiplier("true"),
  .reference_clock_frequency("74.25 MHz"),
  .operation_mode("normal"),.number_of_clocks(1),
  .output_clock_frequency0("12.288000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .pll_type("General"),.pll_subtype("General")
 ) audio_pll(
  .refclk(refclk),.rst(cold_reset),.outclk(mclk_12m288),
  .locked(audio_locked_async),.fboutclk(),.fbclk(1'b0)
 );
endmodule

// Physical core_top interface adapter. Candidate only; do not add this
// file to a graph containing verification/p005_pll_contract_lint_only.sv.
module zt_p005_pll_contract(
 input wire refclk,cold_reset,
 output wire clk_sys,clk_fwd,clk_cap,clk_video,clk_video_90,mclk_12m288,
 output wire game_locked_async,audio_locked_async
);
 zt_pocket_pll_p005 candidate(
  .refclk(refclk),.cold_reset(cold_reset),.clk_sys(clk_sys),.clk_fwd(clk_fwd),
  .clk_cap(clk_cap),.clk_video(clk_video),.clk_video_90(clk_video_90),
  .mclk_12m288(mclk_12m288),.game_locked_async(game_locked_async),
  .audio_locked_async(audio_locked_async)
 );
endmodule
