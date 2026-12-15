// SPDX-License-Identifier: GPL-3.0-only
// Kaneko CALC3/TOYBOX 64 KiB shared RAM.
`timescale 1ns/1ps
`default_nettype none
module kaneko_mcuram_packed_round2 (
    input wire clk,
    input wire cpu_en,input wire cpu_we,input wire [1:0] cpu_be,
    input wire [14:0] cpu_addr,input wire [15:0] cpu_din,output logic [15:0] cpu_dout,
    input wire mcu_en,input wire mcu_we,input wire [15:0] mcu_addr,
    input wire [7:0] mcu_din,output logic [7:0] mcu_dout
);
    wire [7:0] ce,co,me,mo;
    bw_tdp_lane_packed ram_even(.clk(clk),.a_en(cpu_en),.a_addr(cpu_addr),.a_din(cpu_din[15:8]),
      .a_we(cpu_en & cpu_we & cpu_be[1]),.a_q(ce),.b_en(mcu_en&~mcu_addr[0]),.b_addr(mcu_addr[15:1]),
      .b_din(mcu_din),.b_we(mcu_en&mcu_we&~mcu_addr[0]),.b_q(me));
    bw_tdp_lane_packed ram_odd(.clk(clk),.a_en(cpu_en),.a_addr(cpu_addr),.a_din(cpu_din[7:0]),
      .a_we(cpu_en & cpu_we & cpu_be[0]),.a_q(co),.b_en(mcu_en&mcu_addr[0]),.b_addr(mcu_addr[15:1]),
      .b_din(mcu_din),.b_we(mcu_en&mcu_we&mcu_addr[0]),.b_q(mo));
    always_comb cpu_dout={ce,co};
`ifndef VERILATOR
    always_comb mcu_dout=mcu_addr[0] ? mo : me;
`else
    logic mcu_lane_d;
    always_ff @(posedge clk)if(mcu_en)mcu_lane_d<=mcu_addr[0];
    always_comb mcu_dout=mcu_lane_d ? mo : me;
`endif
endmodule
`default_nettype wire
