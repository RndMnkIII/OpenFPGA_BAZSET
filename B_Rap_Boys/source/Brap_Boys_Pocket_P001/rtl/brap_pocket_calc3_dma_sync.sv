// SPDX-License-Identifier: GPL-3.0-only
// CALC3 table DMA. Runtime-loaded user-provided data; no game data in synthesis.
`timescale 1ns/1ps
`default_nettype none
module brap_pocket_calc3_dma_sync #(
 parameter integer DATA_BYTES=34474,
 parameter integer TABLES=44
)(
 input wire clk,input wire reset,input wire pause,input wire init_load,input wire [31:0] init_write_addr,
 input wire init_we,input wire [15:0] init_addr,input wire [15:0] init_data,
 input wire desc_valid,output logic desc_ready,input wire [7:0] table_id,input wire [7:0] unk,
 input wire [15:0] command_addr,
 output logic ram_en,output logic ram_we,output logic [15:0] ram_addr,output logic [7:0] ram_wdata,
 output logic ee_save_start,input wire ee_save_done,
 output logic [31:0] write_addr_current
);
 // Asset words are little endian: first byte in init_data[7:0].
 // The ADC/DMA byte-read latency remains exactly one registered RAM read.
 localparam integer DATA_WORDS=(DATA_BYTES+1)/2;
 localparam integer WORD_AW=$clog2(DATA_WORDS);
 localparam integer META_AW=$clog2(TABLES);
 localparam integer META_WORD_AW=$clog2(TABLES*3);
 (* ramstyle="M10K" *) logic [15:0] data_rom[0:DATA_WORDS-1];
 logic [43:0] meta_rom[0:TABLES-1]; // start[43:24], len[23:8], mode[7:0]
 // Decode only the small metadata region (three little-endian words/entry).
 wire [15:0] meta_byte_offset = init_addr-16'(DATA_BYTES);
 wire [META_WORD_AW-1:0] meta_word_offset = META_WORD_AW'(meta_byte_offset[15:1]);
 wire [META_AW-1:0] meta_load_index = META_AW'(meta_word_offset/3);
 wire [1:0] meta_load_lane = 2'(meta_word_offset%3);
 always_ff @(posedge clk) begin
  if(init_we && !init_addr[0]) begin
   if(init_addr < DATA_BYTES) data_rom[WORD_AW'(init_addr[15:1])] <= init_data;
   else if(init_addr < DATA_BYTES+TABLES*6) begin
    case(meta_load_lane)
     2'd0: meta_rom[meta_load_index][15:0] <= init_data;
     2'd1: meta_rom[meta_load_index][31:16] <= init_data;
     2'd2: meta_rom[meta_load_index][43:32] <= init_data[11:0];
     default:;
    endcase
   end
  end
 end
 typedef enum logic [3:0] {D_IDLE,D_HDR0,D_HDR1,D_PTR0,D_PTR1,D_PTR2,D_PTR3,D_PAY,D_EEWAIT,D_DONE} st_t;
 st_t st; logic [16:0] base; logic [15:0] len,idx; logic [7:0] mode;
 logic [15:0] ptrloc;
 // The generated B.Rap directory contains TABLES entries (currently 0x00..0x2b).
 // Do not let an unexpected 8-bit command index beyond the synthesized ROM.
 // An unknown table is treated as a zero-length/no-op descriptor.
 wire table_valid = (table_id < TABLES);
 wire [5:0] meta_index = table_id[5:0];
 wire [43:0] meta = table_valid ? meta_rom[meta_index] : 44'd0;
 wire [19:0] mbase=meta[43:24]; wire [15:0] mlen=meta[23:8]; wire [7:0] mmode=meta[7:0];
 // Prefetch the first header on descriptor acceptance, second on HDR0,
 // first payload on PTR3, and the next payload on every accepted payload.
 // Pausing freezes both the state machine and ROM output. No added write cycle.
 localparam integer DATA_AW=$clog2(DATA_BYTES);
 logic [DATA_AW-1:0] read_addr;
 logic read_en;
 logic [15:0] data_word_q;
 logic data_lane_q;
 wire [7:0] data_q = data_lane_q ? data_word_q[15:8] : data_word_q[7:0];
 always_comb begin
  read_addr='0;read_en=0;
  if(!reset&&!pause)case(st)
   D_IDLE:if(desc_valid&&mlen!=0)begin read_addr=DATA_AW'(mbase);read_en=1;end
   D_HDR0:begin read_addr=DATA_AW'(base+1);read_en=1;end
   D_PTR3:if(len>2)begin read_addr=DATA_AW'(base+2);read_en=1;end
   D_PAY:if(idx+1<len)begin read_addr=DATA_AW'(base+idx+1);read_en=1;end
   default:;
  endcase
 end
 always_ff @(posedge clk) if(read_en) begin
  data_word_q<=data_rom[WORD_AW'(read_addr>>1)];
  data_lane_q<=read_addr[0];
 end
 always_comb begin
  ram_en=0;ram_we=0;ram_addr=0;ram_wdata=0;desc_ready=0;ee_save_start=0;
  if(!pause) case(st)
   D_IDLE:if(desc_valid && mlen==0 && mmode==8'h08)ee_save_start=1;
   D_HDR0:begin ram_en=1;ram_we=1;ram_addr=command_addr;ram_wdata=data_q;end
   D_HDR1:begin ram_en=1;ram_we=1;ram_addr=command_addr+1;ram_wdata=data_q;end
   D_PTR0:begin ram_en=1;ram_we=1;ram_addr=ptrloc;ram_wdata=write_addr_current[31:24];end
   D_PTR1:begin ram_en=1;ram_we=1;ram_addr=ptrloc+1;ram_wdata=write_addr_current[23:16];end
   D_PTR2:begin ram_en=1;ram_we=1;ram_addr=ptrloc+2;ram_wdata=write_addr_current[15:8];end
   D_PTR3:begin ram_en=1;ram_we=1;ram_addr=ptrloc+3;ram_wdata=write_addr_current[7:0];end
   D_PAY:begin ram_en=1;ram_we=1;ram_addr=write_addr_current[15:0]+idx-2;ram_wdata=data_q;end
   D_EEWAIT:if(ee_save_done)desc_ready=1;
   D_DONE:desc_ready=1;
   default:;
  endcase
 end
 always_ff @(posedge clk) begin
  if(reset)begin st<=D_IDLE;write_addr_current<=0;base<=0;len<=0;idx<=0;mode<=0;ptrloc<=0;end
  else if(!pause) begin
   if(init_load)write_addr_current<=init_write_addr;
   case(st)
    D_IDLE:if(desc_valid)begin
      base<=mbase;len<=mlen;mode<=mmode;idx<=2;
      ptrloc<=command_addr+{{8{unk[7]}},unk};
      if(mlen==0)begin
       if(mmode==8'h06)begin write_addr_current<=32'h00202000;st<=D_DONE;end
       else if(mmode==8'h08)st<=D_EEWAIT;
       else st<=D_DONE;
      end
      else st<=D_HDR0;
    end
    D_HDR0:st<=D_HDR1; D_HDR1:st<=D_PTR0; D_PTR0:st<=D_PTR1;
    D_PTR1:st<=D_PTR2; D_PTR2:st<=D_PTR3;
    D_PTR3:st<=(len>2)?D_PAY:D_DONE;
    D_PAY:if(idx+1>=len)begin write_addr_current<=write_addr_current+((len+3)&16'hfffe);st<=D_DONE;end
          else idx<=idx+1'b1;
    D_EEWAIT:if(ee_save_done)st<=D_DONE;
    D_DONE:if(!desc_valid)st<=D_IDLE;
    default:st<=D_IDLE;
   endcase
  end
 end
endmodule
`default_nettype wire
