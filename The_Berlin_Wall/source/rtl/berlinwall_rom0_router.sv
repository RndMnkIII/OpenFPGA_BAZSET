// SPDX-License-Identifier: GPL-3.0-only
// BW-002 The Berlin Wall standalone original ROM0 stream region router.
// MAME 0.289 region plan: CPU 0x40000, sprites 0x120000, VIEW2 0x80000,
// 15bpp encrypted bitmap 0x400000, OKI samples 0x40000 = 0x620000 total.
// BRINGUP: produces bounded write strobes; RAM/SRAM/SDRAM targets NOT YET connected.
// ROM bytes pass through unchanged. Nonzero ioctl index is reserved for future metadata.
module berlinwall_rom0_router(
    input  wire        clk_sys,
    input  wire        reset,
    input  wire        ioctl_download,
    input  wire        ioctl_wr,
    input  wire [7:0]  ioctl_index,
    input  wire [24:0] ioctl_addr,
    input  wire [7:0]  ioctl_dout,
    output reg         wr_strobe,
    output reg  [2:0]  wr_region,       // 0 CPU, 1 sprite, 2 VIEW2, 3 BG15, 4 OKI
    output reg  [21:0] wr_byte_offset,  // per-region byte offset
    output reg  [7:0]  wr_data
);
    always @(posedge clk_sys) begin
        wr_strobe <= 1'b0;
        if(reset) begin
            wr_region      <= 3'd0;
            wr_byte_offset <= 22'd0;
            wr_data        <= 8'd0;
        end else if(ioctl_download && ioctl_wr &&
                    ioctl_index == 8'd0 &&
                    ioctl_addr < 25'h0620000) begin
            wr_strobe <= 1'b1;
            wr_data   <= ioctl_dout;
            if(ioctl_addr < 25'h0040000) begin
                wr_region <= 3'd0;
                wr_byte_offset <= ioctl_addr[21:0];
            end else if(ioctl_addr < 25'h0160000) begin
                wr_region <= 3'd1;
                wr_byte_offset <= ioctl_addr - 25'h0040000;
            end else if(ioctl_addr < 25'h01e0000) begin
                wr_region <= 3'd2;
                wr_byte_offset <= ioctl_addr - 25'h0160000;
            end else if(ioctl_addr < 25'h05e0000) begin
                wr_region <= 3'd3;
                wr_byte_offset <= ioctl_addr - 25'h01e0000;
            end else begin
                wr_region <= 3'd4;
                wr_byte_offset <= ioctl_addr - 25'h05e0000;
            end
        end
    end
endmodule
