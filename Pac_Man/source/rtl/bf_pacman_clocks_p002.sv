// Original neutral non-pin clock-provider candidate for Cyclone V.
// External board cold reset must be supplied and qualified by the shell.
// This source does not qualify PLL configuration, phase delivery or POR.
module bf_pacman_clocks_p002(
    input wire ref_a, ref_b, board_cold_arst_n,
    output wire video_clk, video_clk_90, audio_mclk,
    output wire video_pll_locked, audio_pll_locked
);
    // Both diagnostic PLLs use ref_a; ref_b's interface is retained.
    wire a_reset_n;
    wire [1:0] video_pair;
    wire [0:0] audio_pair;
    // Local synchronous release only; no PLL-lock feedback into cold reset.
    bf_reset_sync #(.STAGES(4)) release_a(.clk(ref_a),
        .arst_n(board_cold_arst_n), .rst_n(a_reset_n));

    // Real device primitive. Relative quarter period is a nominal request.
    altera_pll #(
        .reference_clock_frequency("74.25 MHz"),
        .fractional_vco_multiplier("true"),
        .operation_mode("normal"), .number_of_clocks(2),
        .output_clock_frequency0("49.152 MHz"), .phase_shift0("0 ps"), .duty_cycle0(50),
        .output_clock_frequency1("49.152 MHz"), .phase_shift1("5086 ps"), .duty_cycle1(50),
        .pll_type("General"), .pll_subtype("General")
    ) video_pll(
        .refclk(ref_a), .rst(!a_reset_n), .fbclk(1'b0), .fboutclk(),
        .outclk(video_pair), .locked(video_pll_locked)
    );

    altera_pll #(
        .reference_clock_frequency("74.25 MHz"),
        .fractional_vco_multiplier("true"),
        .operation_mode("normal"), .number_of_clocks(1),
        .output_clock_frequency0("12.288 MHz"), .phase_shift0("0 ps"), .duty_cycle0(50),
        .pll_type("General"), .pll_subtype("General")
    ) audio_pll(
        .refclk(ref_a), .rst(!a_reset_n), .fbclk(1'b0), .fboutclk(),
        .outclk(audio_pair), .locked(audio_pll_locked)
    );
    assign video_clk = video_pair[0];
    assign video_clk_90 = video_pair[1];
    assign audio_mclk = audio_pair[0];
endmodule
