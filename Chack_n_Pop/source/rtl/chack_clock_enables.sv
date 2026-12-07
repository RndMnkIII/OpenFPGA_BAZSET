// SPDX-License-Identifier: GPL-2.0-or-later
// CANDIDATE clocks only; PCB video raw timing remains unverified.
// clk_sys and CLK_VIDEO are the SAME external 48 MHz clock.
// Fixed even integer pixel divider avoids variable-width CRT pixels.
// Z80/68705 @ 3MHz; AY0/AY1 @ 1.5MHz, all synchronous enables.
module chack_clock_enables (
    input  logic clk_sys,
    input  logic reset,
    output logic ce_pixel,
    output logic ce_z80,
    output logic ce_68705,
    output logic ce_ay
);
    logic [4:0] phase;
    always_ff @(posedge clk_sys) begin
        if (reset) phase <= 5'd0;
        else phase <= phase + 5'd1;
    end
    assign ce_pixel = (phase[2:0] == 3'd7);
    assign ce_z80   = (phase[3:0] == 4'd15);
    assign ce_68705 = ce_z80;
    assign ce_ay    = (phase == 5'd31);
endmodule
