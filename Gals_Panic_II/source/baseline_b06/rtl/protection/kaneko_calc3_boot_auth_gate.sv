// SPDX-License-Identifier: GPL-3.0-only
// Candidate strict CALC3 CPU bootstrap gate, original user-ROM
// table15 metadata only. This output is INTENTIONALLY NOT wired to
// calc3_protection_ready until full real 68000 command lifetime passes.
// Prevent deadlock once proven; never assert for unmatched ROM metadata.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_boot_auth_gate(
 input wire reset,input wire rom_loaded,input wire scan_valid,
 input wire scan_error,input wire [7:0] game_id,
 input wire [7:0] count,input wire [7:0] mode,
 input wire [15:0] payload_length,
 output wire boot_candidate
);
 wire exact_profile=(game_id==8'h10&&count==8'd44&&mode==8'h08)||
                    (game_id==8'h11&&count==8'd46&&mode==8'h08)||
                    (game_id==8'h12&&count==8'd144&&mode==8'h07);
 assign boot_candidate=!reset&&rom_loaded&&scan_valid&&!scan_error&&
                        payload_length==16'd0&&exact_profile;
endmodule
`default_nettype wire
