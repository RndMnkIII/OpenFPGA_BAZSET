// SPDX-License-Identifier: GPL-3.0-only
// Original CALC3 ROM port9 request is from 48MHz clk_sys and sdram_x2
// port9 lives in 96MHz clk_sdram. This adapter preserves the existing
// 16-bit-word addresses and 64-bit response byte ordering while reusing
// U66 tested toggle-based GP2 SDRAM bridge under CALC3 profile gating.
// Inputs to U69 shared port9 MUST be in its 96MHz clock domain.
// Never connect bare 48MHz request/addr directly to the 96MHz mux.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_port9_48to96_cdc #(parameter int AW=25)(
 input wire clk48,input wire clk96,input wire reset,
 input wire calc3_active,input wire rom_loaded,
 input wire cpu_s_req,input wire [AW:1] cpu_s_word_addr,
 output wire cpu_s_ack,output wire [63:0] cpu_s_burst,
 output wire port_s_req,output wire [AW:1] port_s_word_addr,
 input wire port_s_ack,input wire [63:0] port_s_burst,
 output wire busy
);
 wire[26:0] requested_byte_addr={1'b0,cpu_s_word_addr,1'b0};
 wire[26:0] port_byte_addr;
 // Only original user's game-ROM bytes are moved, never modified.
 // The shared bridge is mode-agnostic: gp2_active here is the
 // CALC3 board profile's enable, not a GP2 game selection.
 kaneko_gp2_sdram_cdc_bridge u48_96_original_calc3(
 .clk_cpu(clk48),.clk_sdram(clk96),.reset(reset),
 .gp2_active(calc3_active),.rom_loaded(rom_loaded),
 .cpu_req(cpu_s_req),.cpu_aligned_addr(requested_byte_addr),
 .cpu_ack(cpu_s_ack),.cpu_data(cpu_s_burst),.cpu_busy(busy),
 .sdram_req(port_s_req),.sdram_addr(port_byte_addr),
 .sdram_ack(port_s_ack),.sdram_data(port_s_burst));
 assign port_s_word_addr=port_byte_addr[AW:1];
endmodule
`default_nettype wire
