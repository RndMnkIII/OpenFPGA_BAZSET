// SPDX-License-Identifier: GPL-3.0-or-later
// P005 isolated native memory-link candidate, not an APF shell.
// transport_epoch_reset is a synchronous shared cold epoch for this PHY and
// client/ROM-bridge toggle state. Never use menu/game reset; don't attempt hot
// epoch restart after a lost clock without the independent host interlock.
module zt_pocket_sdram_link_safe_p005 (
    input wire clk_sys, clk_fwd, clk_cap, transport_epoch_reset,
    // Independently held sticky pin clamp, no clock needed for assertion.
    // Parent MUST also cold-reset both transport endpoints before restart.
    input wire independent_host_fault,
    output wire storage_ready,
    input wire [23:0] sd_addr [0:3],
    input wire [15:0] sd_write_data,
    input wire [3:0] sd_req,
    input wire sd_write,
    input wire [1:0] sd_len0,
    output wire [3:0] sd_ack,
    output wire [15:0] sd_data [0:3],
    output wire sd_beat0,
    inout wire [15:0] dram_dq,
    output wire [12:0] dram_a,
    output wire [1:0] dram_ba, dram_dqm,
    output wire dram_ras_n, dram_cas_n, dram_we_n, dram_clk, dram_cke
);
    wire phy_ready;
    wire [23:0] phy_addr [0:3];
    wire [15:0] phy_din [0:2], phy_dout [0:2];
    wire [3:0] mapped_req, phy_req, phy_ack, mapped_ack;
    wire [2:0] phy_wrl, phy_wrh;
    wire [3:0] phy_len2, phy_len3;
    wire [15:0] phy_burst_dout;
    wire phy_burst_valid,phy_burst_owner,mapped_beat0;
    // Sticky async assertion, release only with common cold reset and
    // two running sys edges. A transient external deassertion cannot
    // unmask a frozen/stale transaction. Raw fault still asserts pins.
    (* async_reg="true", altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *)
    reg [1:0] fault_hold=2'b11; // fail-safe power-up, matching async preset hardware
    always @(posedge clk_sys or posedge independent_host_fault)
        if(independent_host_fault) fault_hold<=2'b11;
        else if(transport_epoch_reset) fault_hold<={fault_hold[0],1'b0};
    // The sticky synchronizer asserts without any clk_sys edge. Local release
    // is the only recovery/removal path to the downstream pin FFs.
    wire pin_fault=fault_hold[1];
    assign storage_ready=phy_ready && !transport_epoch_reset && !fault_hold[1];
    // The client resets ALL request toggles on the same reset edge as PHY.
    // During init mask the link so a not-ready endpoint cannot report data or
    // issue a command; after readiness, retain the raw toggle protocol.
    assign phy_req=storage_ready ? mapped_req : 4'b0;
    assign sd_ack=storage_ready ? mapped_ack : 4'b0;
    assign sd_beat0=storage_ready && mapped_beat0;
    // Data is don't-care when unavailable. Avoid a wide gating/mux bank;
    // only validity and ACK are admission-controlled, with clients in reset.
    zt_pocket_sdram_portmap mapper(
        .sd_addr(sd_addr),.sd_write_data(sd_write_data),.sd_req(sd_req),
        .sd_write(sd_write),.sd_len0(sd_len0),.sd_ack(mapped_ack),
        .sd_data(sd_data),.sd_beat0(mapped_beat0),.phy_addr(phy_addr),
        .phy_din(phy_din),.phy_req(mapped_req),.phy_wrl(phy_wrl),.phy_wrh(phy_wrh),
        .phy_len2(phy_len2),.phy_len3(phy_len3),.phy_ack(phy_ack),
        .phy_dout(phy_dout),.phy_burst_dout(phy_burst_dout),
        .phy_burst_valid(phy_burst_valid),.phy_burst_owner(phy_burst_owner)
    );
    zt_pocket_sdram_phy_safe_p005 phy(
        .clk_sys(clk_sys),.clk_fwd(clk_fwd),.clk_cap(clk_cap),
        .cold_init(transport_epoch_reset),.independent_host_fault(pin_fault),.phy_ready(phy_ready),
        .phy_addr(phy_addr),.phy_din(phy_din),.phy_req(phy_req),.phy_wrl(phy_wrl),.phy_wrh(phy_wrh),
        .phy_len2(phy_len2),.phy_len3(phy_len3),.phy_ack(phy_ack),.phy_dout(phy_dout),
        .phy_burst_dout(phy_burst_dout),.phy_burst_valid(phy_burst_valid),
        .phy_burst_owner(phy_burst_owner),.dram_dq(dram_dq),.dram_a(dram_a),
        .dram_ba(dram_ba),.dram_dqm(dram_dqm),.dram_ras_n(dram_ras_n),
        .dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n),.dram_clk(dram_clk),.dram_cke(dram_cke)
    );
    // synthesis translate_off
    // This is an integration contract, not a replacement for a safe reset.
    always @(posedge clk_sys) if(!transport_epoch_reset && !phy_ready) begin
        if(sd_req!==4'b0) $fatal(1,"native toggles not reset at cold epoch boundary");
    end
    // synthesis translate_on
endmodule
