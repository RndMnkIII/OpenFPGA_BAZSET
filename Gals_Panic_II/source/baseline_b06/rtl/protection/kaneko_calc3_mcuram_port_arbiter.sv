// SPDX-License-Identifier: GPL-3.0-only
// Single true 64KiB CALC3 MCU RAM port-B owner. Save has priority over
// authenticated decrypted-DMA, then the command parser. Command ack only
// after its actual physical memory request is granted.
// DMA WANT is separate from DMA read/write enable: future U44 producer
// computes memory access AFTER receiving grant, without combinational loop.
// Original U45 CPU failclosed control and game clocks remain untouched.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_mcuram_port_arbiter(
 input wire clk,input wire reset,
 input wire save_busy,input wire save_en,input wire [15:0] save_addr,
 input wire cmd_en,input wire cmd_we,input wire [15:0] cmd_addr,
 input wire [7:0] cmd_data,
 input wire dma_want,input wire dma_en,input wire dma_we,
 input wire [15:0] dma_addr,input wire [7:0] dma_data,
 output wire save_owner,output wire dma_grant,output wire cmd_grant,
 output logic cmd_ready,
 output wire mcu_en,output wire mcu_we,
 output wire [15:0] mcu_addr,output wire [7:0] mcu_data
);
 assign save_owner=save_busy;
 assign dma_grant=!save_busy&&dma_want;
 assign cmd_grant=!save_busy&&!dma_want&&cmd_en;
 assign mcu_en=save_busy?save_en:
               dma_want?dma_en:cmd_en;
 assign mcu_we=save_busy?1'b0:
               dma_want?dma_we:cmd_we;
 assign mcu_addr=save_busy?save_addr:
                dma_want?dma_addr:cmd_addr;
 assign mcu_data=save_busy?8'd0:
                dma_want?dma_data:cmd_data;
 always_ff @(posedge clk)begin
   if(reset) cmd_ready<=0;
   else cmd_ready<=cmd_grant && mcu_en && !cmd_ready;
 end
endmodule
`default_nettype wire
