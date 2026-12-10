// SPDX-License-Identifier: GPL-3.0-or-later
// Blood Warrior / Kaneko TBSOP01 generic TOYBOX command engine.
// Pinned MAME 0.289 kaneko_toybox.cpp:409-564; no Bonk-specific 04 hardcodes.
// Compatible with Bonk kaneko_toybox_frontend interface; still NOT wired to top.
// External ROM interface reads RAW, MAME word-swapped MCU region upper 64KiB:
//   rom_addr = romstart + idx, then upstream Bonk tilerom applies addr^1 to
//   recover the physical ROM byte lane, as it does for Bonk.
// Add decryption_table[(romstart+idx ^ 1) & 0xff] to raw byte.
// Read each descriptor directly from the user-provided raw MCU ROM.
// The MAME decryption algorithm table is logic, not game ROM data.
// MAME's little_endian_cast<uint8_t> write requires destination byte XOR 1.
// Caveats: this standalone engine is not an integrated/boot-verified TOYBOX;
// EEPROM command responses delegated to existing Bonk EEPROM DMA.
`timescale 1ns/1ps
`default_nettype none
module kaneko_toybox_bloodwar (
 input logic clk,input logic reset,input logic start,
 input logic [15:0] command,input logic [15:0] dest_byte,input logic [15:0] subcmd,
 input logic [15:0] dsw,
 output logic busy,output logic done,
 output logic ram_we,output logic [15:0] ram_byte_addr,output logic [7:0] ram_wdata,
 output logic eeprom_load_req,output logic eeprom_save_req,output logic eeprom_default_req,
 output logic rom_req,output logic [15:0] rom_addr,input logic rom_ready,input logic [7:0] rom_rdata
);
 logic [7:0] dec_key[0:255];
 initial $readmemh("rtl/protection/bloodwar_toybox_key.hex",dec_key);
 typedef enum logic [2:0] {IDLE,GENERIC,DSW_HI,DSW_LO,DESC} state_t;
 state_t st;
 logic [15:0] src_addr,dest_addr,start_addr;
 logic [11:0] remaining;
 logic [1:0] desc_byte_idx;
 wire [7:0] decoded_byte = rom_rdata+dec_key[src_addr[7:0]^8'h01];
 assign rom_req=(st==DESC)||((st==GENERIC)&&(remaining!=0));
 assign rom_addr=src_addr;
 always_ff @(posedge clk) begin
  done<=0; ram_we<=0;
  eeprom_load_req<=0;eeprom_save_req<=0;eeprom_default_req<=0;
  if(reset)begin
   st<=IDLE; busy<=0; remaining<=0;desc_byte_idx<=0;dest_addr<=0;src_addr<=0;start_addr<=0;
   ram_byte_addr<=0;ram_wdata<=0;
  end else case(st)
   IDLE:if(start)begin
    dest_addr<=dest_byte;src_addr<=start_addr;
    case(command[15:8])
     8'h02:begin eeprom_load_req<=1;done<=1;end
     8'h42:begin eeprom_save_req<=1;done<=1;end
     // 0x43 is BONK-specific in MAME, and deliberately not implemented here.
     8'h03:begin busy<=1;st<=DSW_HI;end
     // Upper MCU bank descriptor at 8*selector+2: start low/high,
     // length low/high. All four bytes use the existing raw-ROM port.
     8'h04:begin busy<=1;src_addr<={7'b0,subcmd[5:0],3'b010};
       desc_byte_idx<=0;remaining<=0;st<=DESC;end
     default:done<=1;
    endcase
   end
   DSW_HI:begin ram_we<=1;ram_byte_addr<=dest_addr;
    ram_wdata<=dsw[15:8];st<=DSW_LO;end
   DSW_LO:begin ram_we<=1;ram_byte_addr<=dest_addr+16'd1;
    ram_wdata<=dsw[7:0];busy<=0;done<=1;st<=IDLE;end
   DESC: if(rom_ready) begin
    src_addr<=src_addr+16'd1;
    desc_byte_idx<=desc_byte_idx+2'd1;
    case(desc_byte_idx)
     2'd0:start_addr[7:0]<=decoded_byte;
     2'd1:start_addr[15:8]<=decoded_byte;
     2'd2:remaining[7:0]<=decoded_byte;
     2'd3:begin
      remaining[11:8]<=decoded_byte[3:0];
      src_addr<=start_addr;st<=GENERIC;
     end
    endcase
   end
   GENERIC:begin
    if(remaining==0)begin busy<=0;done<=1;st<=IDLE;end
    else if(rom_ready)begin
     ram_we<=1;ram_byte_addr<=dest_addr^16'h0001;
     ram_wdata<=decoded_byte;
     src_addr<=src_addr+16'd1;dest_addr<=dest_addr+16'd1;remaining<=remaining-12'd1;
     if(remaining==12'd1)begin busy<=0;done<=1;st<=IDLE;end
    end
   end
   default:st<=IDLE;
  endcase
 end
endmodule
`default_nettype wire