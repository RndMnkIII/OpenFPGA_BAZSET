// Dedicated Bonze Adventure serializer clock.
// 53.750000 MHz / 8 = 6.718750 MHz, within ~0.0073% of Bonze's native
// 6.719238 MHz pixel rate while giving every serialized pixel equal width.
module crt_video_pll(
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
    .output_clock_frequency0("53.750000 MHz"),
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
