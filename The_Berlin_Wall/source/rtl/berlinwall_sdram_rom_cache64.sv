// SPDX-License-Identifier: GPL-3.0-only
// The Berlin Wall BW-002 ROM0 8-byte SDRAM line cache.
// Same-byte transparent one-stage STALL/ACK contract as working B.Rap Boys.
// MAME CPU ROM uses 68000 BIG-ENDIAN fetch, HPS ROM0 stream SDRAM holds
// file byte 2n in LOW byte of each memory word; swap for 68000 read.
// OKI ROM is byte address (no swap). Full original MRA streaming, no patches.
// Four x16bit words or eight 8bit bytes per SDRAM read request.
// Single outstanding miss; request held until ack; tag captured on dispatch.
module berlinwall_sdram_rom_cache64 #(
 parameter integer SDR_AW=25,
 parameter [SDR_AW:1] BYTE_BASE_WORD='0,
 parameter integer ADDR_BITS=18,
 parameter integer BIG_ENDIAN16=1
)(
 input wire clk_sys,reset,
 input wire req,
 input wire [ADDR_BITS-1:0] request_byte_offset,
 output wire ready,
 output wire [15:0] data_word,
 output wire [7:0] data_byte,
 output reg sdr_req,
 output reg [SDR_AW:1] sdr_addr,
 input wire sdr_ack,
 input wire [63:0] sdr_data
);
 reg [ADDR_BITS-1:3] cache_tag=0,flight_tag=0;
 reg valid=0;
 reg [63:0]data64=0;
 reg waiting=0;
 wire [ADDR_BITS-1:3] want_tag=request_byte_offset[ADDR_BITS-1:3];
 wire hit=valid && cache_tag==want_tag;
 assign ready=hit;
 wire[2:0]off=request_byte_offset[2:0];
 wire[7:0]byte0=data64[{off,3'd0}+:8];
 wire[7:0]byte1=data64[{(off+3'd1),3'd0}+:8];
 assign data_byte=byte0;
 assign data_word=BIG_ENDIAN16?{byte0,byte1}:{byte1,byte0};
 always @(posedge clk_sys)begin
    if(reset)begin
      valid<=0;waiting<=0;sdr_req<=0;sdr_addr<='0;
      cache_tag<='0;flight_tag<='0;data64<='0;
    end else if(!waiting)begin
      if(req&&!hit)begin
        flight_tag<=want_tag;
        sdr_addr<=BYTE_BASE_WORD+SDR_AW'({request_byte_offset[ADDR_BITS-1:3],2'b0});
        sdr_req<=1;
        waiting<=1;
      end
    end else if(sdr_ack)begin
      data64<=sdr_data;
      cache_tag<=flight_tag;
      valid<=1;
      waiting<=0;sdr_req<=0;
    end
 end
endmodule
