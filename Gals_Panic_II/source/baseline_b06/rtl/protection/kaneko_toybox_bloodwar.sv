// SPDX-License-Identifier: GPL-3.0-or-later
// Blood Warrior / Kaneko TBSOP01 generic TOYBOX command engine.
// Pinned MAME 0.289 kaneko_toybox.cpp:409-564; no Bonk-specific 04 hardcodes.
// Compatible with Bonk kaneko_toybox_frontend interface; still NOT wired to top.
// External ROM interface reads RAW, MAME word-swapped MCU region upper 64KiB:
//   rom_addr = romstart + idx, then upstream Bonk tilerom applies addr^1 to
//   recover the physical ROM byte lane, as it does for Bonk.
// Add decryption_table[(romstart+idx ^ 1) & 0xff] to raw byte.
// Descriptor words are generated from MAME and authentic ROM by
// scripts/generate_bloodwar_toybox_tables.py, no full decrypted ROM duplicated.
// MAME's little_endian_cast<uint8_t> write requires destination byte XOR 1.
// Caveats: this standalone engine is not an integrated/boot-verified TOYBOX;
// EEPROM command responses delegated to existing Bonk EEPROM DMA.
`timescale 1ns/1ps
`default_nettype none
module kaneko_toybox_bloodwar (
 input logic clk,input logic reset,input logic start,input logic [2:0] game_id,
 input logic [15:0] command,input logic [15:0] dest_byte,input logic [15:0] subcmd,
 input logic [15:0] dsw,
 output logic busy,output logic done,
 output logic ram_we,output logic [15:0] ram_byte_addr,output logic [7:0] ram_wdata,
 output logic eeprom_load_req,output logic eeprom_save_req,output logic eeprom_default_req,
 output logic rom_req,output logic [15:0] rom_addr,input logic rom_ready,input logic [7:0] rom_rdata, output wire [383:0] debug_engine
);
 logic [7:0] dec_key[0:255],dec_key_alt[0:255];
 logic [15:0] gtmr_start[0:63],gtmr_count[0:63];
 logic [15:0] gtmre_start[0:63],gtmre_count[0:63];
 logic [15:0] gtmrusa_start[0:63],gtmrusa_count[0:63];
 logic [15:0] gtmr2a_start[0:63],gtmr2a_count[0:63];
 logic [15:0] bonkadv_start[0:63],bonkadv_count[0:63];
 logic [15:0] desc_start[0:63],desc_count[0:63];
 initial begin
  $readmemh("rtl/protection/bloodwar_toybox_key.hex",dec_key);
  $readmemh("rtl/protection/bloodwar_desc_start.hex",desc_start);
  $readmemh("rtl/protection/bloodwar_desc_count.hex",desc_count);
  $readmemh("rtl/protection/family_alt_toybox_key.hex",dec_key_alt);
  $readmemh("rtl/protection/family_gtmr_desc_start.hex",gtmr_start);
  $readmemh("rtl/protection/family_gtmr_desc_count.hex",gtmr_count);
  $readmemh("rtl/protection/family_gtmre_desc_start.hex",gtmre_start);
  $readmemh("rtl/protection/family_gtmre_desc_count.hex",gtmre_count);
  $readmemh("rtl/protection/family_gtmrusa_desc_start.hex",gtmrusa_start);
  $readmemh("rtl/protection/family_gtmrusa_desc_count.hex",gtmrusa_count);
  $readmemh("rtl/protection/family_gtmr2a_desc_start.hex",gtmr2a_start);
  $readmemh("rtl/protection/family_gtmr2a_desc_count.hex",gtmr2a_count);
  $readmemh("rtl/protection/family_bonkadv_desc_start.hex",bonkadv_start);
  $readmemh("rtl/protection/family_bonkadv_desc_count.hex",bonkadv_count);
 end
 typedef enum logic[1:0] {IDLE=2'd0,GENERIC=2'd1,DSW_HI=2'd2,DSW_LO=2'd3} state_t;
 state_t st;
 logic [15:0] idx,count,base,romstart;
 wire alt_key=(game_id==3'd2||game_id==3'd3||game_id==3'd4);
 wire [7:0] active_key=alt_key?dec_key_alt[raw_off[7:0]^8'h01]:dec_key[raw_off[7:0]^8'h01];
 logic [15:0] active_start,active_count;
 always_comb begin
  case(game_id)
   3'd1:begin active_start=gtmr_start[subcmd[5:0]];active_count=gtmr_count[subcmd[5:0]];end
   3'd2:begin active_start=gtmre_start[subcmd[5:0]];active_count=gtmre_count[subcmd[5:0]];end
   3'd3:begin active_start=gtmrusa_start[subcmd[5:0]];active_count=gtmrusa_count[subcmd[5:0]];end
   3'd4:begin active_start=gtmr2a_start[subcmd[5:0]];active_count=gtmr2a_count[subcmd[5:0]];end
   3'd5:begin active_start=bonkadv_start[subcmd[5:0]];active_count=bonkadv_count[subcmd[5:0]];end
   default:begin active_start=desc_start[subcmd[5:0]];active_count=desc_count[subcmd[5:0]];end
  endcase
 end
 wire [15:0] raw_off=romstart+idx;
 assign debug_engine[0+:32]={30'd0,st};
 assign debug_engine[32+:32]={idx,count};
 assign debug_engine[64+:32]={base,romstart};
 assign debug_engine[96+:32]={raw_off,active_start};
 assign debug_engine[128+:32]={active_count,subcmd};
 assign debug_engine[160+:32]={command,dest_byte};
 assign debug_engine[192+:32]={24'd0,active_key};
 assign debug_engine[224+:32]={28'd0,alt_key,rom_req,rom_ready,busy};
 assign debug_engine[256+:32]={rom_addr,8'd0,rom_rdata};
 assign debug_engine[288+:32]={ram_byte_addr,8'd0,ram_wdata};
 assign debug_engine[320+:32]={24'd0,ram_we,done,start,reset,eeprom_load_req,eeprom_save_req,eeprom_default_req,1'b0};
 assign debug_engine[352+:32]={dsw,idx};
 assign rom_req=(st==GENERIC)&&(count!=0);
 assign rom_addr=raw_off;
 always_ff @(posedge clk) begin
  done<=0; ram_we<=0;
  eeprom_load_req<=0;eeprom_save_req<=0;eeprom_default_req<=0;
  if(reset)begin
   st<=IDLE; busy<=0; idx<=0;count<=0;base<=0;romstart<=0;
   ram_byte_addr<=0;ram_wdata<=0;
  end else case(st)
   IDLE:if(start)begin
    base<=dest_byte;idx<=0;
    case(command[15:8])
     8'h02:begin eeprom_load_req<=1;done<=1;end
     8'h42:begin eeprom_save_req<=1;done<=1;end
     // 0x43 is BONK-specific in MAME, and deliberately not implemented here.
     8'h03:begin busy<=1;st<=DSW_HI;end
     8'h04:begin busy<=1;romstart<=active_start;
       count<=active_count;st<=GENERIC;end
     default:done<=1;
    endcase
   end
   DSW_HI:begin ram_we<=1;ram_byte_addr<=base;
    ram_wdata<=dsw[15:8];st<=DSW_LO;end
   DSW_LO:begin ram_we<=1;ram_byte_addr<=base+16'd1;
    ram_wdata<=dsw[7:0];busy<=0;done<=1;st<=IDLE;end
   GENERIC:begin
    if(count==0)begin busy<=0;done<=1;st<=IDLE;end
    else if(rom_ready)begin
     ram_we<=1;ram_byte_addr<=(base+idx)^16'h0001;
     ram_wdata<=rom_rdata+active_key;
     idx<=idx+16'd1;
     if(idx+16'd1>=count)begin busy<=0;done<=1;st<=IDLE;end
    end
   end
   default:st<=IDLE;
  endcase
 end
endmodule
`default_nettype wire
