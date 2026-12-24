// Neutral system-clock boundary, not APF vendor integration.
// Memory adapter must assert memory_ready only when initialization is complete.
module bf_boot_guard (
    input wire clk, arst_n,
    input wire memory_ready, image_verified, change_pending,
    output wire board_rst_n
);
    // The three qualifications originate in the system clock domain.
    // Assert reset on loss of qualification, release it after synchronized delay.
    wire safe_n = arst_n && memory_ready && image_verified && !change_pending;
    bf_reset_sync #(.STAGES(2)) u_release(.clk(clk),.arst_n(safe_n),.rst_n(board_rst_n));
endmodule
