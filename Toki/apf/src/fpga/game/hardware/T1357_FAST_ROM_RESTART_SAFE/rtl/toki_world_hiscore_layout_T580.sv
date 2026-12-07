// T580 1989 TAD World Toki ORIGINAL 68000 high-score layout oracle.
// Source: MAME original World hiscore.dat for "toki", mamedev/mame,
//  maincpu program 66b5e b4 00 03
//  maincpu program 60008 4 00 00
//  maincpu program 6000a 1 20 20
//  => 185 ordered file bytes in three regions. The third is a deliberate
//     overlapping 0x6000a initialization check, not a new distinct RAM byte.
// Original 68000 byte address 0x060000..0x06ffff lives in coherent SDRAM
// donor physical WORD 0x40000..0x47fff (T140 World layout), not in ROM.
// No shadow RAM, ROM bytes or hardware CPU gameplay mutations.
//
// This is a PURE address decoder for the future HPS .hi save/load bridge.
// It does NOT request/accept SDRAM transactions, pause CPU, write hiscores,
// or claim that user highscore persistence is working yet.
module toki_world_hiscore_layout_T580 (
 input wire japan,
 input wire [7:0] byte_index,
 output reg [23:0] cpu_byte_address,
 output wire [19:0] physical_word_address,
 output wire byte_is_upper,
 output reg [1:0] range_id,
 output wire valid,
 output wire [7:0] candidate_byte_from_big_endian_68000_word,
 input wire [15:0] physical_word_data
);
 assign valid = byte_index < (japan?8'd184:8'd185);
 always_comb begin
   cpu_byte_address=24'h060000;
   range_id=2'd3;
   if(byte_index < 8'd180)begin
     cpu_byte_address=(japan?24'h066b66:24'h066b5e)+{16'd0,byte_index};
     range_id=2'd0;
   end else if(byte_index<8'd184)begin
     cpu_byte_address=24'h060008+({16'd0,byte_index}-24'd180);
     range_id=2'd1;
   end else if(!japan && byte_index==8'd184)begin
     cpu_byte_address=24'h06000a;
     range_id=2'd2;
   end
 end
 assign byte_is_upper=~cpu_byte_address[0];
 // Exact T140 coherent memory mapping: physical workRAM base
 // word0x40000 + CPU workRAM low16 bit address>>1.
 // Assert against independent T140 Verilog for ALL 185 bytes.
 assign physical_word_address=20'h40000+{5'd0,cpu_byte_address[15:1]};
 assign candidate_byte_from_big_endian_68000_word =
   byte_is_upper ? physical_word_data[15:8]:physical_word_data[7:0];
endmodule
