// SPDX-License-Identifier: GPL-3.0-only
// CALC3 raw encrypted user-ROM table metadata scanner.
// Based on local pinned MAME 0.289 kaneko_calc3.cpp decompress_table format.
// No embedded game ROM, no decrypt-table payload, no fake DMA completion.
// Memory client supplies bytes of ORIGINAL 128KiB CALC3 ROM using req/ack.
// Tables indexed 0..(ROM[0]-1), blocksize_offset at entry position;
// block header mode/flags/key; variable inline key and little-endian length.
// Check address bounds; hold descriptor valid until next start/reset.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_rawrom_table_scan(
 input wire clk,input wire reset,input wire start,
 input wire [7:0] target,
 output wire rom_req,output logic [16:0] rom_addr,
 input wire rom_ack,input wire [7:0] rom_byte,
 output wire busy,output logic valid,output logic error,
 output logic [7:0] count,output logic [7:0] mode,
 output logic [7:0] flags,output logic [7:0] key,
 output logic [7:0] inline_size,
 output logic [16:0] inline_start,
 output logic [16:0] payload_start,
 output logic [15:0] payload_length
);
 typedef enum logic [3:0] {
  S_IDLE,S_COUNT,S_OFF,S_MODE,S_FLAGS,S_KEY,S_LENLO,S_LENHI,
  S_NEXT,S_OK,S_ERROR
 } st_t;
 st_t st=S_IDLE;
 logic [16:0] entry=17'd1;
 logic [7:0] index,off,lenlo,latched_target;
 logic issued=0;
 wire read_phase=(st==S_COUNT||st==S_OFF||st==S_MODE||
    st==S_FLAGS||st==S_KEY||st==S_LENLO||st==S_LENHI);
 logic [17:0] end_ptr;
 assign busy=(st!=S_IDLE&&st!=S_OK&&st!=S_ERROR);
 assign rom_req=read_phase&&!issued;
 always_comb begin
  rom_addr=0;
  case(st)
   S_OFF:rom_addr=entry;
   S_MODE:rom_addr=entry+17'd1;
   S_FLAGS:rom_addr=entry+17'd2;
   S_KEY:rom_addr=entry+17'd3;
   S_LENLO:rom_addr=entry+{9'd0,off}+17'd1;
   S_LENHI:rom_addr=entry+{9'd0,off}+17'd2;
   default:rom_addr=0;
  endcase
 end
 always_ff @(posedge clk)begin
  if(reset)begin
   st<=S_IDLE;valid<=0;error<=0;count<=0;index<=0;
   entry<=17'd1;off<=0;lenlo<=0;mode<=0;flags<=0;key<=0;
   issued<=0;latched_target<=0;
   inline_size<=0;inline_start<=0;payload_start<=0;
   payload_length<=0;end_ptr<=0;
  end else if(start)begin
   st<=S_COUNT;valid<=0;error<=0;count<=0;index<=0;
   entry<=17'd1;off<=0;lenlo<=0;mode<=0;flags<=0;key<=0;
   issued<=0;latched_target<=target;
   inline_size<=0;inline_start<=0;payload_start<=0;
   payload_length<=0;end_ptr<=0;
  end else begin
  if(rom_req)issued<=1;
  else if(issued&&rom_ack)issued<=0;
  case(st)
   S_COUNT:if(issued&&rom_ack)begin
    count<=rom_byte;
    if(rom_byte==0||latched_target>=rom_byte)st<=S_ERROR;
    else st<=S_OFF;
   end
   S_OFF:if(issued&&rom_ack)begin
    off<=rom_byte;
    if(rom_byte<3||({1'b0,entry}+{10'd0,rom_byte}+18'd2)>=18'h20000)
      st<=S_ERROR;
    else begin
     inline_size<=rom_byte-8'd3;
     inline_start<=entry+17'd4;
     st<=S_MODE;
    end
   end
   S_MODE:if(issued&&rom_ack)begin mode<=rom_byte;st<=S_FLAGS;end
   S_FLAGS:if(issued&&rom_ack)begin flags<=rom_byte;st<=S_KEY;end
   S_KEY:if(issued&&rom_ack)begin key<=rom_byte;st<=S_LENLO;end
   S_LENLO:if(issued&&rom_ack)begin lenlo<=rom_byte;st<=S_LENHI;end
   S_LENHI:if(issued&&rom_ack)begin
    payload_length<={rom_byte,lenlo};
    payload_start<=entry+{9'd0,off}+17'd3;
    end_ptr<={1'b0,entry}+{10'd0,off}+18'd3+{2'd0,rom_byte,lenlo};
    if(({1'b0,entry}+{10'd0,off}+18'd3+{2'd0,rom_byte,lenlo})>18'h20000)
      st<=S_ERROR;
    else st<=S_NEXT;
   end
   S_NEXT:begin
    if(index==latched_target)st<=S_OK;
    else if(end_ptr>=18'h20000)st<=S_ERROR;
    else begin
      entry<=end_ptr[16:0];index<=index+8'd1;st<=S_OFF;
    end
   end
   S_OK:valid<=1;
   S_ERROR:error<=1;
   default:;
  endcase
 end
 end
endmodule
`default_nettype wire
