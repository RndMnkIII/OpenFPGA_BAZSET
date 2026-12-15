// Dedicated CRT serializer clock: 53.333333 MHz / 8 = 6.666667 MHz.
// This is within 0.08% of the measured Rainbow Islands dot rate, but unlike
// the 48 MHz fractional CE it gives every visible analog pixel equal width.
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
    .output_clock_frequency0("53.333333 MHz"),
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
