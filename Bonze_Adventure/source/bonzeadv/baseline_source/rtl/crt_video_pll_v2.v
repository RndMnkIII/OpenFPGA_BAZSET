// Dedicated Bonze Adventure serializer clock (experimental Direct Video v2).
// 54.000000 MHz / 8 = 6.750000 MHz.  This is deliberately ~0.46% faster
// than Bonze's ~6.719 MHz native dot cadence so a complete serialized line
// always finishes before the next source line; the small surplus is absorbed
// only in horizontal back porch while visible pixels remain equal-width.
module crt_video_pll_v2(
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
