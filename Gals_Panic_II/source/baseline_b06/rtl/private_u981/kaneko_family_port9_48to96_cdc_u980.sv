// U980 PRIVATE: 48 MHz Family TOYBOX -> 96 MHz port9.
 // Reuse proven GP2 toggle mailbox; no unsynchronized multi-bit address transfer.
 // Asynchronous kill on game change must be paired with U979 physical ACK draining.
`timescale 1ns/1ps
`default_nettype none
module kaneko_family_port9_48to96_cdc_u980 #(parameter integer AW=25)(
 input wire clk48,clk96,reset,family_active,rom_loaded,
 input wire cpu_s_req,input wire [AW:1] cpu_s_word_addr,
 output wire cpu_s_ack,output wire [63:0] cpu_s_burst,
 output wire port_s_req,output wire [AW:1] port_s_word_addr,
 input wire port_s_ack,input wire [63:0] port_s_burst,
 output wire busy
);
 wire [26:0] cpu_byte={1'b0,cpu_s_word_addr,1'b0};
 wire [26:0] port_byte;
 kaneko_gp2_sdram_cdc_bridge u_48to96(
  .clk_cpu(clk48),.clk_sdram(clk96),.reset(reset),
  .gp2_active(family_active),.rom_loaded(rom_loaded),
  .cpu_req(cpu_s_req),.cpu_aligned_addr(cpu_byte),
  .cpu_ack(cpu_s_ack),.cpu_data(cpu_s_burst),.cpu_busy(busy),
  .sdram_req(port_s_req),.sdram_addr(port_byte),
  .sdram_ack(port_s_ack),.sdram_data(port_s_burst)
 );
 assign port_s_word_addr=port_byte[AW:1];
endmodule
`default_nettype wire
