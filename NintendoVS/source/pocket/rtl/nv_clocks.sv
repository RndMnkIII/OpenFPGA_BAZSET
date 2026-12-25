module nv_clocks(
    input wire ref_a, board_cold_arst_n,
    output wire game_clk, vid_clk, vid_clk_90, audio_mclk,
    output wire video_pll_locked, audio_pll_locked
);
    // Both diagnostic PLLs use ref_a; ref_b's interface is retained.
    wire a_reset_n;
    wire [2:0] video_pair;
    wire [0:0] audio_pair;
    // Local synchronous release only; no PLL-lock feedback into cold reset.
    bf_reset_sync #(.STAGES(4)) release_a(.clk(ref_a),
        .arst_n(board_cold_arst_n), .rst_n(a_reset_n));

    // Real device primitive. Relative quarter period is a nominal request.
    altera_pll #(
        .reference_clock_frequency("74.25 MHz"),
        .fractional_vco_multiplier("true"),
        .operation_mode("normal"), .number_of_clocks(3),
        .output_clock_frequency0("42.954545 MHz"), .phase_shift0("0 ps"), .duty_cycle0(50),
        .output_clock_frequency1("10.738636 MHz"), .phase_shift1("0 ps"), .duty_cycle1(50),
        .output_clock_frequency2("10.738636 MHz"), .phase_shift2("23280 ps"), .duty_cycle2(50),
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
    assign game_clk = video_pair[0];
    assign vid_clk = video_pair[1];
    assign vid_clk_90 = video_pair[2];
    assign audio_mclk = audio_pair[0];
endmodule
