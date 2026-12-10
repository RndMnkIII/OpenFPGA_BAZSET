// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from Bonk's Adventure EEPROM DMA, donor source preserved.
// Blood Warrior MAME TOYBOX supports EEPROM 02/42, not Bonk factory 43.
// Command 43 is safe no-op. No Bonk EEPROM image is loaded or written.
`timescale 1ns/1ps
module kaneko_toybox_eeprom_dma(
 input wire clk,input wire rst,input wire load_req,input wire save_req,input wire default_req,input wire [15:0] dest,
 output logic mcu_en,output logic mcu_we,output logic [15:0] mcu_addr,output logic [7:0] mcu_din,input wire [7:0] mcu_dout,
 output logic [5:0] bk_addr,input wire [15:0] bk_q,output logic int_we,output logic [5:0] int_addr,output logic [15:0] int_din,
 output logic busy,output logic done
);
 // Blood Warrior has no command-43 factory data table.
 typedef enum logic[3:0]{IDLE,LREAD,LHI,LLO,SRE,SWHI,SRDLO,SWEEP,NEXT} st_t;
 st_t st;logic [5:0] idx;logic [7:0] hi;logic save_mode;
 // A word's low-byte selection is part of the index, not a second
 // adder plus address mux. Preserve mcu_addr even during disabled cycles.
 wire low_byte=(st==LLO)||(st==SRDLO)||(st==SWEEP);
 always_comb begin
  mcu_en=0;mcu_we=0;mcu_addr=dest+{9'd0,idx,low_byte};mcu_din=0;
  bk_addr=idx;int_we=0;int_addr=idx;int_din=0;
  case(st)
   LHI:begin mcu_en=1;mcu_we=1;mcu_din=bk_q[15:8];end
   LLO:begin mcu_en=1;mcu_we=1;mcu_din=bk_q[7:0];end
   SRE,SWHI:begin mcu_en=1;end
   SRDLO,SWEEP:begin mcu_en=1;end

   NEXT:if(save_mode)begin int_we=1;int_din={hi,mcu_dout};end
   default:;
  endcase
 end
 always_ff @(posedge clk) begin
  done<=0;
  if(rst)begin st<=IDLE;idx<=0;hi<=0;busy<=0;save_mode<=0;end else case(st)
   IDLE:begin busy<=0;if(load_req)begin busy<=1;idx<=0;save_mode<=0;st<=LREAD;end else if(save_req)begin busy<=1;idx<=0;save_mode<=1;st<=SRE;end else if(default_req)begin done<=1;end end
   LREAD:st<=LHI; LHI:st<=LLO; LLO:st<=NEXT;
   SRE:st<=SWHI; SWHI:begin hi<=mcu_dout;st<=SRDLO;end SRDLO:st<=SWEEP; SWEEP:st<=NEXT;

   NEXT:begin
    if(idx==6'd63)begin busy<=0;done<=1;st<=IDLE;end
    else begin idx<=idx+1'b1;if(save_mode)st<=SRE;else st<=LREAD;end
   end
   default:st<=IDLE;
  endcase
 end
endmodule
