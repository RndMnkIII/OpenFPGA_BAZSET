// SPDX-License-Identifier: GPL-3.0-or-later
// Logical port map only. All requests, ACKs, DATA and beat signals belong to
// the SAME synchronous clk_sys domain. No PHY, PLL, APF or ROM data here.
// Native ports: 0 graphics/loader, 1 main, 2 COP, 3 OKI.
// Donor ports: 0/1 single-word, 2 read burst/write, 3 read burst only.
module zt_pocket_sdram_portmap (
    input  wire [23:0] sd_addr [0:3],
    input  wire [15:0] sd_write_data,
    input  wire [3:0]  sd_req,
    input  wire        sd_write,
    input  wire [1:0]  sd_len0,
    output wire [3:0]  sd_ack,
    output wire [15:0] sd_data [0:3],
    output wire        sd_beat0,

    output wire [23:0] phy_addr [0:3],
    output wire [15:0] phy_din [0:2],
    output wire [3:0]  phy_req,
    output wire [2:0]  phy_wrl, phy_wrh,
    output wire [3:0]  phy_len2, phy_len3,
    input  wire [3:0]  phy_ack,
    input  wire [15:0] phy_dout [0:2],
    input  wire [15:0] phy_burst_dout,
    input  wire        phy_burst_valid, phy_burst_owner
);
    // Both interfaces are word addressed. Never shift or truncate.
    assign phy_addr[0] = sd_addr[1];
    assign phy_addr[1] = sd_addr[2];
    assign phy_addr[2] = sd_addr[0];
    assign phy_addr[3] = sd_addr[3];
    assign phy_req = {sd_req[3], sd_req[0], sd_req[2], sd_req[1]};
    assign sd_ack = {phy_ack[3], phy_ack[1], phy_ack[0], phy_ack[2]};

    assign phy_wrl = {sd_write, 2'b00};
    assign phy_wrh = {sd_write, 2'b00};
    assign phy_din[0] = 16'h0000;
    assign phy_din[1] = 16'h0000;
    assign phy_din[2] = sd_write_data;
    // Native stores N-1; donor expects N. Writes are single-word.
    assign phy_len2 = sd_write ? 4'd1 : {2'b00, sd_len0} + 4'd1;
    assign phy_len3 = 4'd1;

    assign sd_data[0] = phy_burst_dout;
    assign sd_data[1] = phy_dout[0];
    assign sd_data[2] = phy_dout[1];
    // Donor port3 is streamed even for len3=1. Its ACK changes on the last
    // owner3 beat, and the native consumer samples data with that ACK.
    assign sd_data[3] = phy_burst_dout;
    // Last beat and ACK may occur together; do NOT gate beat on req!=ack.
    // Filter donor port3 traffic, and never create graphics beats on writes.
    assign sd_beat0 = phy_burst_valid && !phy_burst_owner && !sd_write;
endmodule
