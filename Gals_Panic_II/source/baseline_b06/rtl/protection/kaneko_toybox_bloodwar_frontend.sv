// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from Bonk proven TOYBOX frontend, replacing Bonk-only engine.
// Front-end between Toybox COM trigger and shared RAM.
// MAME reads command/destination/subcommand from shared RAM byte offsets 10/12/14.
`timescale 1ns/1ps
`default_nettype none
module kaneko_toybox_bloodwar_frontend(
 input wire clk,input wire rst,input wire com_start,input wire [15:0] dsw,input wire [2:0] game_id,
 output logic mcu_en,output logic mcu_we,output logic [15:0] mcu_addr,
 output logic [7:0] mcu_din,input wire [7:0] mcu_dout,
 output wire eeprom_load_req,output wire eeprom_save_req,output wire eeprom_default_req,
 output wire busy,output wire done,output wire [15:0] param_dest,
 output wire rom_req,output wire [15:0] rom_addr,input wire rom_ready,input wire [7:0] rom_rdata,
 output wire [255:0] debug_frontend,output wire [383:0] debug_engine
);
 assign param_dest=dest;
 assign debug_frontend[0+:32]={28'd0,st};
 assign debug_frontend[32+:32]={command,dest};
 assign debug_frontend[64+:32]={subcmd,16'd0};
 assign debug_frontend[96+:32]={23'd0,game_id,is_bonk,eng_start,eng_we,eng_busy,eng_done,com_start};
 assign debug_frontend[128+:32]={eng_addr,8'd0,eng_data};
 assign debug_frontend[160+:32]={24'd0,rom_req,rom_ready,mcu_en,mcu_we,busy,done,generic_busy,bonk_busy};
 assign debug_frontend[192+:32]={rom_addr,8'd0,rom_rdata};
 assign debug_frontend[224+:32]={mcu_addr,8'd0,mcu_din};
 typedef enum logic[3:0]{IDLE,R0,W0,R1,W1,R2,W2,R3,W3,R4,W4,R5,W5,FIRE,RUN} st_t;
 st_t st; logic [15:0] command,dest,subcmd; logic eng_start;
 wire eng_we,eng_busy,eng_done;
 wire [15:0] eng_addr;wire [7:0] eng_data;
 wire generic_we,generic_busy,generic_done,bonk_we,bonk_busy,bonk_done;
 wire [15:0] generic_addr,bonk_addr;wire [7:0] generic_data,bonk_data;
 wire generic_load,generic_save,generic_default,bonk_load,bonk_save,bonk_default;
 wire generic_rom_req,bonk_rom_req;wire [15:0] generic_rom_addr,bonk_rom_addr;
 wire is_bonk=(game_id==3'd5);
 assign busy=(st!=IDLE);
 assign eng_we=is_bonk?bonk_we:generic_we;
 assign eng_addr=is_bonk?bonk_addr:generic_addr;
 assign eng_data=is_bonk?bonk_data:generic_data;
 assign eng_busy=is_bonk?bonk_busy:generic_busy;
 assign eng_done=is_bonk?bonk_done:generic_done;
 assign done=eng_done;
 assign eeprom_load_req=is_bonk?bonk_load:generic_load;
 assign eeprom_save_req=is_bonk?bonk_save:generic_save;
 assign eeprom_default_req=is_bonk?bonk_default:generic_default;
 assign rom_req=is_bonk?bonk_rom_req:generic_rom_req;
 assign rom_addr=is_bonk?bonk_rom_addr:generic_rom_addr;
 kaneko_toybox_bloodwar u_engine(.clk(clk),.reset(rst),.start(eng_start&&!is_bonk),.game_id(game_id),.command(command),.dest_byte(dest),.subcmd(subcmd),.dsw(dsw),
  .busy(generic_busy),.done(generic_done),.ram_we(generic_we),.ram_byte_addr(generic_addr),.ram_wdata(generic_data),
  .eeprom_load_req(generic_load),.eeprom_save_req(generic_save),.eeprom_default_req(generic_default),
  .rom_req(generic_rom_req),.rom_addr(generic_rom_addr),.rom_ready(rom_ready&&!is_bonk),.rom_rdata(rom_rdata),.debug_engine(debug_engine));
 kaneko_toybox_bonk u_bonk_engine(.clk(clk),.reset(rst),.start(eng_start&&is_bonk),.command(command),.dest_byte(dest),.subcmd(subcmd),.dsw(dsw),
  .busy(bonk_busy),.done(bonk_done),.ram_we(bonk_we),.ram_byte_addr(bonk_addr),.ram_wdata(bonk_data),
  .eeprom_load_req(bonk_load),.eeprom_save_req(bonk_save),.eeprom_default_req(bonk_default),
  .rom_req(bonk_rom_req),.rom_addr(bonk_rom_addr),.rom_ready(rom_ready&&is_bonk),.rom_rdata(rom_rdata));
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
