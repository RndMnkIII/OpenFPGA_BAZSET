// SPDX-License-Identifier: GPL-3.0-or-later
// Prototype: live CALC3 CPU release after authentic original boot ROM scan.
// MCU command 00ff initializes *after* 68000 begins: do NOT depend on
// init_done here or deadlock the CPU before its first fetch.
// Fatal original-ROM metadata/runtime transfer faults latch fail closed.
// Game/ROM unload/reboot resets authentication and fault state.
// This module is not proof of original 68000 gameplay correctness.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_cpu_boot_permit(
 input wire clk,input wire reset,
 input wire game_active,input wire rom_loaded,
 input wire boot_profile_authenticated,
 input wire runtime_scan_error,input wire stream_error,
 input wire dma_error,input wire pointer_error,
 output wire cpu_protection_ready,output wire fatal_latched
);
 logic fatal=1'b0;
 wire fault=runtime_scan_error||stream_error||dma_error||pointer_error;
 always_ff @(posedge clk)
  if(reset||!rom_loaded||!game_active)fatal<=1'b0;
  else if(fault)fatal<=1'b1;
 assign fatal_latched=fatal;
 assign cpu_protection_ready=!reset&&game_active&&rom_loaded&&
   boot_profile_authenticated&&!fault&&!fatal;
endmodule
`default_nettype wire
