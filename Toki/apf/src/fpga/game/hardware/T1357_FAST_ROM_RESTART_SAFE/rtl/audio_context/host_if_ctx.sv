/*******************************************************************************
#   +html+<pre>
#
#   FILENAME: host_if.sv
#   AUTHOR: Greg Taylor     CREATION DATE: 1 April 2024
#
#   DESCRIPTION:
#
#   CHANGE HISTORY:
#   1 April 2024    Greg Taylor
#       Initial version
#
#   Copyright (C) 2014 Greg Taylor <gtaylor@sonic.net>
#
#   This file is part of OPL3 FPGA.
#
#   OPL3 FPGA is free software: you can redistribute it and/or modify
#   it under the terms of the GNU Lesser General Public License as published by
#   the Free Software Foundation, either version 3 of the License, or
#   (at your option) any later version.
#
#   OPL3 FPGA is distributed in the hope that it will be useful,
#   but WITHOUT ANY WARRANTY; without even the implied warranty of
#   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#   GNU Lesser General Public License for more details.
#
#   You should have received a copy of the GNU Lesser General Public License
#   along with OPL3 FPGA.  If not, see <http://www.gnu.org/licenses/>.
#
#   Original Java Code:
#   Copyright (C) 2008 Robson Cozendey <robson@cozendey.com>
#
#   Original C++ Code:
#   Copyright (C) 2012  Steffen Ohrendorf <steffen.ohrendorf@gmx.de>
#
#   Some code based on forum posts in:
#   http://forums.submarine.org.uk/phpBB/viewforum.php?f=9,
#   Copyright (C) 2010-2013 by carbon14 and opl3
#
#******************************************************************************/
`timescale 1ns / 1ps
`default_nettype none

module host_if_T985_ctx
    import opl2_pkg::*;
(input wire context_capture,context_restore,context_reset,

    input wire toki_step_en,
    input wire clk, // opl3 clk
    input wire reset,
    input wire clk_host,
    input wire ic_n, // clk_host reset
    input wire cs_n,
    input wire rd_n,
    input wire wr_n,
    input wire address,
    input wire [REG_FILE_DATA_WIDTH-1:0] din,
    output logic [REG_FILE_DATA_WIDTH-1:0] dout,
    output opl2_reg_wr_t opl2_reg_wr = 0,
    input wire [REG_FILE_DATA_WIDTH-1:0] status,
    output logic force_timer_overflow
);
    logic cs_p1_n = 1;
    logic wr_p1_n = 1;
    logic address_p1 = 0;
    logic [REG_FILE_DATA_WIDTH-1:0] din_p1 = 0;
    logic opl3_fifo_empty;
    logic opl3_wr_pulse;
    logic opl3_address;
    logic [REG_FILE_DATA_WIDTH-1:0] opl3_data;
    logic wr_p1;
    logic wr_p2 = 0;
    logic [REG_FILE_DATA_WIDTH-1:0] host_status;

    // relax timing on clk_host
    always_ff @(posedge clk_host) begin : ctx_save_block_2372
 logic [$bits(address_p1)-1:0] ctx_saved_address_p1;
 logic [$bits(cs_p1_n)-1:0] ctx_saved_cs_p1_n;
 logic [$bits(din_p1)-1:0] ctx_saved_din_p1;
 logic [$bits(wr_p1_n)-1:0] ctx_saved_wr_p1_n;
 logic [$bits(wr_p2)-1:0] ctx_saved_wr_p2;
 if(context_capture&&!context_reset)begin
 ctx_saved_address_p1 <= address_p1;
 ctx_saved_cs_p1_n <= cs_p1_n;
 ctx_saved_din_p1 <= din_p1;
 ctx_saved_wr_p1_n <= wr_p1_n;
 ctx_saved_wr_p2 <= wr_p2;
 end else if(context_restore&&!context_reset)begin
 address_p1 <= ctx_saved_address_p1;
 cs_p1_n <= ctx_saved_cs_p1_n;
 din_p1 <= ctx_saved_din_p1;
 wr_p1_n <= ctx_saved_wr_p1_n;
 wr_p2 <= ctx_saved_wr_p2;
 end else begin
if (toki_step_en) begin
        cs_p1_n <= cs_n;
        wr_p1_n <= wr_n;
        address_p1 <= address;
        din_p1 <= din;
        wr_p2 <= wr_p1;
    end
 end
end


    always_comb wr_p1 = !cs_p1_n && !wr_p1_n;

    generate
    if (INSTANTIATE_MASTER_HOST_CDC) begin
        afifo #(
            .LGFIFO(6), // use at least 6 to get inferred into BRAM. Increase in ALMs at lower depths
            .WIDTH(1 + REG_FILE_DATA_WIDTH) // address + data
        ) afifo (
            .i_wclk(clk_host),
            .i_wr_reset_n(ic_n),
            .i_wr(wr_p1 && !wr_p2),
            .i_wr_data({address_p1, din_p1}),
            .o_wr_full(),
            .i_rclk(clk),
            .i_rd_reset_n(!reset),
            .i_rd(!opl3_fifo_empty),
            .o_rd_data({opl3_address, opl3_data}),
            .o_rd_empty(opl3_fifo_empty)
        );

        always_comb opl3_wr_pulse = !opl3_fifo_empty;
    end
    else
        always_comb begin
            opl3_wr_pulse = wr_p1 && !wr_p2;
            opl3_address = address_p1;
            opl3_data = din_p1;
        end
    endgenerate

    always_ff @(posedge clk) begin : ctx_save_block_3485
 opl2_reg_wr_t ctx_saved_opl2_reg_wr;
 if(context_capture&&!context_reset)begin
 ctx_saved_opl2_reg_wr <= opl2_reg_wr;
 end else if(context_restore&&!context_reset)begin
 opl2_reg_wr <= ctx_saved_opl2_reg_wr;
 end else begin
if (toki_step_en) begin
        opl2_reg_wr.valid <= 0;

        if (opl3_wr_pulse)
            if (!opl3_address) // address write mode
                opl2_reg_wr.address <= opl3_data;
            else begin                  // data write mode
                opl2_reg_wr.data <= opl3_data;
                opl2_reg_wr.valid <= 1;
            end

        if (reset)
            opl2_reg_wr <= 0;
    end
 end
end


    generate
    if (INSTANTIATE_MASTER_HOST_CDC)
        // bits do not need to be coherant, can use synchronizers
        synchronizer_T985 #(
            .DATA_WIDTH(REG_FILE_DATA_WIDTH)
        ) dout_sync (
            .toki_step_en(toki_step_en),
            .clk(clk_host),
            .in(status),
            .out(host_status)
        );
    else
        always_comb host_status = status;
    endgenerate

    always_ff @(posedge clk_host) begin : ctx_save_block_4337
 logic [$bits(dout)-1:0] ctx_saved_dout;
 if(context_capture&&!context_reset)begin
 ctx_saved_dout <= dout;
 end else if(context_restore&&!context_reset)begin
 dout <= ctx_saved_dout;
 end else begin
if (toki_step_en)
        dout <= host_status;
 end
end


    generate
    if (INSTANTIATE_TRICK_SW_DETECTION)
        trick_sw_detection_T985 trick_sw_detection (
            .toki_step_en(toki_step_en),
            .clk,
            .clk_host,
            .ic_n,
            .cs_n,
            .rd_n,
            .wr_n,
            .address,
            .din, // T262 source typo fix: actual trick_sw_detection port is din
            .force_timer_overflow
        );
    else
        always_comb force_timer_overflow = 0;
    endgenerate

endmodule
`default_nettype wire
