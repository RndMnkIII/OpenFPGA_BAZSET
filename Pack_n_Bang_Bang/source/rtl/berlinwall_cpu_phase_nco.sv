// SPDX-License-Identifier: GPL-3.0-only
// Original 12MHz 68000 receives two non-overlapping fx68k phase enables
// per emulated CPU clock. Fractional clock enables allowed on CPU/IO ONLY.
// This never drives the fixed V3.3 physical video clock or CE_PIXEL.
`timescale 1ns/1ps
module berlinwall_cpu_phase_nco #(
    parameter integer CLK_SYS_HZ = 47185920,
    parameter integer M68K_HZ    = 12000000
)(
    input wire clk_sys,
    input wire reset,
    input wire step_enable,
    output wire cpu_phi1,
    output wire cpu_phi2
);
    // Require system frequency at least 2x CPU for two distinct phase pulses.
    localparam integer TWO_CPU_HZ = M68K_HZ*2;
    reg [31:0] acc = 0;
    reg next_phi = 0;
    wire [32:0] incremented = {1'b0,acc} + TWO_CPU_HZ;
    wire pulse = !reset && step_enable && (incremented >= CLK_SYS_HZ);
    assign cpu_phi1 = pulse && !next_phi;
    assign cpu_phi2 = pulse && next_phi;
    always @(posedge clk_sys) begin
        if(reset) begin
            acc<=32'd0;
            next_phi<=1'b0;
        end else if(step_enable)begin
            if(pulse) begin
                acc<=incremented-CLK_SYS_HZ;
                next_phi<=~next_phi;
            end else acc<=incremented;
        end
    end
endmodule
