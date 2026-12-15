// SPDX-License-Identifier: GPL-3.0-only
// HPS-loaded encrypted upper 64 KiB of the TOYBOX MCU ROM.
// All Family MRAs place the raw 128 KiB MCU image at byte 0x2900000.
// Command04 consumes mcudata+0x10000 after MAME's ROM_LOAD16_WORD_SWAP.
`timescale 1ns/1ps
`default_nettype none
module kaneko_toybox_rom (
    input wire clk, rst,
    input wire ioctl_download, ioctl_wr,
    input wire [15:0] ioctl_index, ioctl_dout,
    input wire [26:0] ioctl_addr,
    input wire req,
    input wire [15:0] addr,
    output wire ready,
    output wire [7:0] data
);
    // Read a whole word synchronously; select the byte outside the M10K.
    // Reset validity, not storage, to preserve RAM inference and warm resets.
    (* ramstyle = "M10K, no_rw_check" *) logic [15:0] mem [0:32767];
    logic [15:0] word_q, addr_q;
    logic valid_q;
    wire load_we = ioctl_download && ioctl_wr && ioctl_index==16'd0 &&
                   ioctl_addr>=27'h2910000 && ioctl_addr<27'h2920000;
    always_ff @(posedge clk) begin
        if(load_we) mem[ioctl_addr[15:1]] <= ioctl_dout;
        word_q <= mem[addr[15:1]];
    end
    always_ff @(posedge clk) begin
        addr_q <= addr;
        valid_q <= !(rst || ioctl_download);
    end
    // A changed address must never accept the previous word's registered data.
    assign ready = req && valid_q && addr_q==addr && !rst && !ioctl_download;
    // Raw even file byte is in word[7:0]. MAME swaps A0 on MCU ROM reads.
    assign data = addr_q[0] ? word_q[7:0] : word_q[15:8];
endmodule
`default_nettype wire
