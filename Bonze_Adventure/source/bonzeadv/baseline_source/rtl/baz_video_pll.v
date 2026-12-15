// Stable output clock for Bonze Adventure transport retimer.
// 54.000 MHz / 8 = 6.750 MHz, slightly above both native 60.05 Hz
// and compatibility 60 Hz source pixel rates. The small surplus is held
// only in horizontal blanking by baz_video_line_retime.
module baz_video_pll(
    input  wire refclk,
    input  wire rst,
    output wire outclk,
    output wire locked
);
altera_pll #(
    .fractional_vco_multiplier("false"),
    .reference_clock_frequency("50.0 MHz"),
    .operation_mode("direct"),
    .number_of_clocks(1),
    .output_clock_frequency0("54.000000 MHz"),
    .phase_shift0("0 ps"),
    .duty_cycle0(50),
    .pll_type("General"),
    .pll_subtype("General")
) pll_i (
    .rst(rst),
    .outclk({outclk}),
    .locked(locked),
    .fboutclk(),
    .fbclk(1'b0),
    .refclk(refclk)
);
endmodule