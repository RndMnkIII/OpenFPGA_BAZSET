// SPDX-License-Identifier: GPL-3.0-or-later
// ISOLATED CANDIDATE, not part of the active Pocket subsystem or QSF.
// Pocket mobile AS4C32M16MSA-6BIN at 96MHz needs CL3.
// clk_fwd (+5ns) and clk_cap (+2.5ns) are nominal related PLL clocks;
// those phases and real I/O timing remain UNQUALIFIED.
// Assert cold_init across configuration/PLL stabilization; synchronize it to
// clk_sys, hold clients at req=0 while cold_init is active. Do not assert it
// for menu/gameplay reset. Readiness is the actual donor init state.
module zt_pocket_sdram_phy_safe_p005 (
    input wire clk_sys, clk_fwd, clk_cap, cold_init, independent_host_fault,
    output wire phy_ready,
    input wire [23:0] phy_addr [0:3],
    input wire [15:0] phy_din [0:2],
    input wire [3:0] phy_req,
    input wire [2:0] phy_wrl, phy_wrh,
    input wire [3:0] phy_len2, phy_len3,
    output wire [3:0] phy_ack,
    output wire [15:0] phy_dout [0:2],
    output wire [15:0] phy_burst_dout,
    output wire phy_burst_valid, phy_burst_owner,

    inout wire [15:0] dram_dq,
    output wire [12:0] dram_a,
    output wire [1:0] dram_ba, dram_dqm,
    output wire dram_ras_n, dram_cas_n, dram_we_n, dram_clk, dram_cke
);
    wire unused_ncs;
    // Fault is a host-domain STICKY level, independent of this game clock.
    // Clamp pins, not the DDR forwarded clock. This can interrupt an access:
    // the whole asset epoch must be invalidated and cold-reinitialized.
    // Keep fault asserted until common cold reset is active before clearing.
    wire [1:0] raw_dqm;
    wire raw_ras_n, raw_cas_n, raw_we_n, raw_cke;
    // P010: command/mask/enable outputs are directly driven by
    // async-safe pin registers inside the controller, no LUT on the data path.
    assign dram_dqm=raw_dqm;
    assign dram_ras_n=raw_ras_n;
    assign dram_cas_n=raw_cas_n;
    assign dram_we_n=raw_we_n;
    assign dram_cke=raw_cke;
    // Native mapper produces N=1..4, with writes and port3 fixed at N=1.
    // Donor's four-bit state counter cannot support N=8 at CL3.
    // Invalid request lengths fail closed (no invented ACK or truncated
    // transfer); valid requests retain the original toggled req/ack.
    wire legal2 = phy_len2 >= 4'd1 && phy_len2 <= 4'd4 &&
                  (!(phy_wrl[2] || phy_wrh[2]) || phy_len2 == 4'd1);
    wire req2 = legal2 ? phy_req[2] : phy_ack[2];
    wire req3 = phy_len3 == 4'd1 ? phy_req[3] : phy_ack[3];

    zt_sdram_toki_p024_cl3_96_safe_p005 #(
        .LINEAR_MAP(1'b1),
        .CTRL_CLK_HZ(96_000_000),
        .FAIR_ARBITRATION(1'b1),
        .RT_PRIORITY(1'b0),
        .CALIBRATE_READS(1'b0)
    ) controller (
        .SDRAM_DQ(dram_dq), .SDRAM_A(dram_a),
        .SDRAM_BA(dram_ba), .SDRAM_DQML(raw_dqm[0]), .SDRAM_DQMH(raw_dqm[1]),
        .SDRAM_nCS(unused_ncs), .SDRAM_nRAS(raw_ras_n),
        .SDRAM_nCAS(raw_cas_n), .SDRAM_nWE(raw_we_n),
        .SDRAM_CLK(dram_clk), .SDRAM_CKE(raw_cke), .ready(phy_ready), .independent_host_fault(independent_host_fault),
        .init(cold_init), .clk(clk_sys), .clk_fwd(clk_fwd),
        .clk_input_capture_T265(clk_cap),
        .addr0(phy_addr[0]), .din0(phy_din[0]), .dout0(phy_dout[0]),
        .req0(phy_req[0]), .ack0(phy_ack[0]), .wrl0(phy_wrl[0]), .wrh0(phy_wrh[0]),
        .addr1(phy_addr[1]), .din1(phy_din[1]), .dout1(phy_dout[1]),
        .req1(phy_req[1]), .ack1(phy_ack[1]), .wrl1(phy_wrl[1]), .wrh1(phy_wrh[1]),
        .addr2(phy_addr[2]), .din2(phy_din[2]), .dout2(phy_dout[2]),
        .req2(req2), .ack2(phy_ack[2]), .wrl2(phy_wrl[2]), .wrh2(phy_wrh[2]),
        .len2(phy_len2), .addr3(phy_addr[3]), .len3(4'd1),
        .req3(req3), .ack3(phy_ack[3]),
        .burst_dout(phy_burst_dout), .burst_dout_valid(phy_burst_valid),
        .burst_owner(phy_burst_owner)
    );

    // synthesis translate_off
    always @(posedge clk_sys) if (!cold_init && phy_ready) begin
        if (phy_req[2] != phy_ack[2] && !legal2)
            $fatal(1, "unsupported port2 length %0d", phy_len2);
        if (phy_req[3] != phy_ack[3] && phy_len3 != 4'd1)
            $fatal(1, "unsupported port3 length %0d", phy_len3);
    end
    `ifdef ZT_TOKI_P024_PHASE_CAPTURE_UNSUPPORTED
    initial $fatal(1, "Unqualified half-cycle SDRAM capture path");
    `endif
    // synthesis translate_on
endmodule
