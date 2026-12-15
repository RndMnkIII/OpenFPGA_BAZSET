// SPDX-License-Identifier: GPL-3.0-only
// Registered boot profile authorization ONLY, not a CPU enable.
// MAME-original ROM one-shot valid authenticates initial game boot profile.
// Subsequent runtime table scans may deassert scan_valid without revocation.
// Reset/ROM unload/game change/critical scan fault revoke immediately.
// This output MUST NOT directly enable CPU while command/DMA/STA outstanding.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_boot_auth_lifetime(
 input wire clk,input wire reset,input wire rom_loaded,
 input wire boot_scan_valid,input wire boot_scan_error,
 input wire runtime_critical_error,
 input wire [7:0] game_id,input wire [7:0] count,input wire [7:0] mode,
 input wire [15:0] payload_length,
 output logic profile_authorized
);
 wire profile_valid=(game_id==8'h10&&count==8'd44&&mode==8'h08)||
                   (game_id==8'h11&&count==8'd46&&mode==8'h08)||
                   (game_id==8'h12&&count==8'd144&&mode==8'h07);
 logic [7:0] accepted_game;
 wire revoked=reset||!rom_loaded||boot_scan_error||runtime_critical_error||
              (profile_authorized&&accepted_game!=game_id);
 always_ff @(posedge clk)begin
  if(revoked)begin
   profile_authorized<=0;accepted_game<=0;
  end else if(!profile_authorized&&boot_scan_valid&&profile_valid&&
              payload_length==16'd0)begin
   accepted_game<=game_id;profile_authorized<=1;
  end
 end
endmodule
`default_nettype wire
