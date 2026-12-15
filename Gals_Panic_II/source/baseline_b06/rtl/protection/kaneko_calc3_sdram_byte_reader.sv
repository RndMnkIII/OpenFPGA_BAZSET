// SPDX-License-Identifier: GPL-3.0-only
// Original user ROM index0: 68000 0x40000 bytes, CALC3 chip follows at
// byte 0x40000. One outstanding byte-to-64bit-SDRAM-burst transaction.
// SDRAM s_addr indexes 16-bit words; low two bits align 4-word burst.
// MRA raw 8bit ROM file packs first byte into word[7:0], second into [15:8].
// U34 physical top uses the previously unused port9 read-only.
 // U35 one 64bit burst cache reuses adjacent original ROM metadata bytes.
 // Reset invalidates the cached beat. No game data is generated or embedded.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_sdram_byte_reader #(
 parameter int AW=25,
 parameter logic [AW:0] BASE_BYTE=26'h0040000
)(
 input wire clk,input wire reset,
 input wire byte_req,input wire [16:0] byte_offset,
 output logic byte_ack,output logic [7:0] byte_data,
 output logic s_req,output logic [AW:1] s_addr,
 input wire s_ack,input wire [63:0] s_data
);
 logic waiting=0;
 logic [2:0] lane=0;
 logic cache_valid=0;
 logic [AW:1] cache_addr=0;
 logic [63:0] cache_word=0;
 wire [AW:0] abs_byte=BASE_BYTE+{{(AW+1-17){1'b0}},byte_offset};
 wire [AW:1] requested_burst={abs_byte[AW:3],2'b00};
 always_ff @(posedge clk)begin
   if(reset)begin
     waiting<=0;s_req<=0;s_addr<=0;lane<=0;
     byte_ack<=0;byte_data<=0;
     cache_valid<=0;cache_addr<=0;cache_word<=0;
   end else begin
     byte_ack<=0;
     if(!waiting&&byte_req)begin
       if(cache_valid&&cache_addr==requested_burst)begin
         byte_data<=cache_word[{abs_byte[2:0],3'b000}+:8];
         byte_ack<=1;
       end else begin
         s_addr<=requested_burst;
         lane<=abs_byte[2:0];
         waiting<=1;
         s_req<=1;
       end
     end else if(waiting&&s_ack)begin
       cache_word<=s_data;
       cache_addr<=s_addr;
       cache_valid<=1;
       byte_data<=s_data[{lane,3'b000}+:8];
       byte_ack<=1;
       waiting<=0;
       s_req<=0;
     end
   end
 end
endmodule
`default_nettype wire
