// SPDX-License-Identifier: GPL-3.0-only
// Three exclusive original-ROM byte clients, ONE shared SDRAM port9.
// No client receives a response belonging to another; owner held until
// real byte-reader ack. Priority: boot verification, dynamic table scanner,
// streaming decrypted payload. This is a one-transaction switch, NOT an
// extra SDRAM port or a change to game/video/audio clocks.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_port9_byte_arbiter(
 input wire clk,input wire reset,
 input wire boot_req,input wire [16:0] boot_addr,
 output wire boot_ack,output wire [7:0] boot_data,
 input wire scan_req,input wire [16:0] scan_addr,
 output wire scan_ack,output wire [7:0] scan_data,
 input wire stream_req,input wire [16:0] stream_addr,
 output wire stream_ack,output wire [7:0] stream_data,
 output wire byte_req,output wire [16:0] byte_addr,
 input wire byte_ack,input wire [7:0] byte_data,
 output wire active
);
 localparam logic[1:0] IDLE=2'd0,BOOT=2'd1,SCAN=2'd2,STREAM=2'd3;
 logic[1:0] owner=IDLE;
 wire want_boot=boot_req;
 wire want_scan=!want_boot&&scan_req;
 wire want_stream=!want_boot&&!want_scan&&stream_req;
 assign byte_req=(owner==IDLE)&&(want_boot||want_scan||want_stream);
 assign byte_addr=want_boot?boot_addr:want_scan?scan_addr:stream_addr;
 assign active=(owner!=IDLE);
 assign boot_ack=(owner==BOOT)&&byte_ack;
 assign scan_ack=(owner==SCAN)&&byte_ack;
 assign stream_ack=(owner==STREAM)&&byte_ack;
 assign boot_data=byte_data;
 assign scan_data=byte_data;
 assign stream_data=byte_data;
 always_ff @(posedge clk)begin
  if(reset)owner<=IDLE;
  else case(owner)
   IDLE:if(byte_req)begin
    if(want_boot)owner<=BOOT;
    else if(want_scan)owner<=SCAN;
    else owner<=STREAM;
   end
   default:if(byte_ack)owner<=IDLE;
  endcase
 end
endmodule
`default_nettype wire
