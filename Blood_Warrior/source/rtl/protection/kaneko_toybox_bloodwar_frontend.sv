// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from Bonk proven TOYBOX frontend, replacing Bonk-only engine.
// Front-end between Toybox COM trigger and shared RAM.
// MAME reads command/destination/subcommand from shared RAM byte offsets 10/12/14.
`timescale 1ns/1ps
`default_nettype none
module kaneko_toybox_bloodwar_frontend(
 input wire clk,input wire rst,input wire com_start,input wire [15:0] dsw,
 output logic mcu_en,output logic mcu_we,output logic [15:0] mcu_addr,
 output logic [7:0] mcu_din,input wire [7:0] mcu_dout,
 output wire eeprom_load_req,output wire eeprom_save_req,output wire eeprom_default_req,
 output wire busy,output wire done,output wire [15:0] param_dest,
 output wire rom_req,output wire [15:0] rom_addr,input wire rom_ready,input wire [7:0] rom_rdata
);
 assign param_dest=dest;
 typedef enum logic[3:0]{IDLE,R0,W0,R1,W1,R2,W2,R3,W3,R4,W4,R5,W5,FIRE,RUN} st_t;
 st_t st; logic [15:0] command,dest,subcmd; logic eng_start;
 wire eng_we;wire [15:0] eng_addr;wire [7:0] eng_data;wire eng_busy,eng_done;
 assign busy=(st!=IDLE);assign done=eng_done;
 kaneko_toybox_bloodwar u_engine(.clk(clk),.reset(rst),.start(eng_start),.command(command),.dest_byte(dest),.subcmd(subcmd),.dsw(dsw),
  .busy(eng_busy),.done(eng_done),.ram_we(eng_we),.ram_byte_addr(eng_addr),.ram_wdata(eng_data),
  .eeprom_load_req(eeprom_load_req),.eeprom_save_req(eeprom_save_req),.eeprom_default_req(eeprom_default_req),
  .rom_req(rom_req),.rom_addr(rom_addr),.rom_ready(rom_ready),.rom_rdata(rom_rdata));
 always_comb begin
  mcu_en=0;mcu_we=0;mcu_addr=0;mcu_din=0;
  if(st==R0||st==W0)begin mcu_en=1;mcu_addr=16'h0010;end
  if(st==R1||st==W1)begin mcu_en=1;mcu_addr=16'h0011;end
  if(st==R2||st==W2)begin mcu_en=1;mcu_addr=16'h0012;end
  if(st==R3||st==W3)begin mcu_en=1;mcu_addr=16'h0013;end
  if(st==R4||st==W4)begin mcu_en=1;mcu_addr=16'h0014;end
  if(st==R5||st==W5)begin mcu_en=1;mcu_addr=16'h0015;end
  if(st==RUN&&eng_we)begin mcu_en=1;mcu_we=1;mcu_addr=eng_addr;mcu_din=eng_data;end
 end
 always_ff @(posedge clk) begin
  eng_start<=0;
  if(rst)begin st<=IDLE;command<=0;dest<=0;subcmd<=0;end else case(st)
   IDLE:if(com_start)st<=R0;
   R0:st<=W0; W0:begin command[15:8]<=mcu_dout;st<=R1;end
   R1:st<=W1; W1:begin command[7:0]<=mcu_dout;st<=R2;end
   R2:st<=W2; W2:begin dest[15:8]<=mcu_dout;st<=R3;end
   R3:st<=W3; W3:begin dest[7:0]<=mcu_dout;st<=R4;end
   R4:st<=W4; W4:begin subcmd[15:8]<=mcu_dout;st<=R5;end
   R5:st<=W5; W5:begin subcmd[7:0]<=mcu_dout;st<=FIRE;end
   FIRE:begin eng_start<=1;st<=RUN;end
   RUN:if(eng_done)st<=IDLE;
   default:st<=IDLE;
  endcase
 end
endmodule
`default_nettype wire
