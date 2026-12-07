// Copyright (c) 2026 BAZSET. T194 World original native ROM physical layout.
// Pure combinational translation of owner-local BYTE address to T178 full-HPS
// physical SDRAM WORD address. This is NOT an SDRAM controller.
// 68000 program words are big-endian (no byte swap). Original tile and
// sprite ROM 16-bit words use LOW byte FIRST in the native T173 renderer;
// their physical big-endian HPS word MUST be swapped on read.
// Text / OKI / palette PROM are original 8-bit files packed MSB-first in HPS
// and select upper byte for even address, lower byte for odd address.
// Do not substitute a byte-swap for main CPU ROM or sample ROM.
module toki_world_rom_phys_decode_T194 (
 input wire [2:0] owner,
 input wire [19:0] source_byte_address,
 input wire [15:0] physical_sdram_word,
 output reg [24:1] physical_word_address,
 output reg valid,
 output wire [15:0] native_word,
 output wire [7:0] native_byte,
 output wire gfx_word_byte_swap
);
 localparam [2:0] MAIN=0,BG=1,FG=2,SPRITE=3,
                   CHAR_LO=4,CHAR_HI=5,OKI=6,PROM=7;
 localparam [23:0] BASE_PROGRAM=24'h000000;
 localparam [23:0] BASE_OKI    =24'h030000;
 localparam [23:0] BASE_BG     =24'h048000;
 localparam [23:0] BASE_FG     =24'h088000;
 localparam [23:0] BASE_SPRITE =24'h0c8000;
 localparam [23:0] BASE_CHAR_LO=24'h148000;
 localparam [23:0] BASE_CHAR_HI=24'h150000;
 localparam [23:0] BASE_PROM   =24'h168000;
 reg [23:0] word_base;
 reg [19:0] byte_limit;
 reg word_only;
 always @* begin
  word_base=24'h000000;
  byte_limit=20'h00000;
  word_only=1'b0;
  case(owner)
   MAIN:begin word_base=BASE_PROGRAM;byte_limit=20'h60000;word_only=1;end
   BG:begin word_base=BASE_BG;byte_limit=20'h80000;word_only=1;end
   FG:begin word_base=BASE_FG;byte_limit=20'h80000;word_only=1;end
   SPRITE:begin word_base=BASE_SPRITE;byte_limit=20'hfffff;word_only=1;end
   CHAR_LO:begin word_base=BASE_CHAR_LO;byte_limit=20'h10000;end
   CHAR_HI:begin word_base=BASE_CHAR_HI;byte_limit=20'h10000;end
   OKI:begin word_base=BASE_OKI;byte_limit=20'h20000;end
   PROM:begin word_base=BASE_PROM;byte_limit=20'h00200;end
   default: ;
  endcase
  // Sprite byte range includes 0xFFFFF (1 MiB-1), unlike a 20-bit
  // exclusive end bound. Word-aligned reads permit 0xFFFFE.
  valid=(owner==SPRITE ? (source_byte_address<=20'hffffe) :
                          (source_byte_address<byte_limit));
  if(word_only && source_byte_address[0]) valid=0;
  physical_word_address=valid ?
         24'(word_base+{5'd0,source_byte_address[19:1]}) : 24'd0;
 end
 assign gfx_word_byte_swap=
       (owner==BG || owner==FG || owner==SPRITE);
 assign native_word=valid ?
      (gfx_word_byte_swap ? {physical_sdram_word[7:0],
                            physical_sdram_word[15:8]} :
                            physical_sdram_word) : 16'hffff;
 assign native_byte=valid ?
       (source_byte_address[0] ? physical_sdram_word[7:0] :
                                 physical_sdram_word[15:8]) : 8'hff;
endmodule
