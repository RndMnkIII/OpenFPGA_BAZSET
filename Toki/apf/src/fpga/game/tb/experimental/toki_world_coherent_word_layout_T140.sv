// Copyright (c) 2026 BAZSET. Independent original World TAD
// single backing-memory word layout for MiSTer SDRAM.
//
// Existing T106 four-owner test address namespace is VIRTUAL
// and originally carries separately modeled original game CPU RAM:
//   00000..2ffff  original 384 KiB 68000 program ROM
//   30000..3ffff  original 9.m1 OKI sample ROM, 16bit packed
//   A0000..A0fff  CPU A0040 4096-word palette/tile RAM DMA
//   A1000..A13ff  CPU A0048 1024-word sprite/OAM DMA
// Existing 68000 external byte address 060000..06ffff is
// 32768 16bit words of CPU original TAD World working RAM.
// Map all of these onto NONOVERLAPPING physical SDRAM words:
//   00000..2ffff  68000 program ROM  (read only, 384 KiB)
//   30000..3ffff  original Seibu sample ROM (read only,128 KiB)
//   40000..47fff  ONE coherent 68000 RAM image, 64 KiB
//   46c00..46fff  within above physical RAM: sprite OAM
//   47000..47fff  within above physical RAM: palette/tile
// CPU original work RAM writes and source DMA reads thus hit
// EXACT SAME physical word address, no duplicated memories.
//
// NOTE: This is a pure address converter, NOT a SDRAM
// controller, boot ROM loader, 60-to-96 MHz CDC or cache
// invalidator. No original-ROM address translation on HPS yet.
// Backend READ length1..16 must stay within its source region;
// invalid ranges are flagged, never silently wrapped.
module toki_world_coherent_word_layout_T140 (
 input wire [19:0] burst_virtual_address,
 input wire [4:0] burst_length,
 output reg [19:0] burst_physical_address,
 output wire burst_region_valid,
 input wire [23:1] cpu_68k_word_address,
 output wire [19:0] cpu_physical_word_address,
 output wire cpu_workram_selected
);
 localparam [19:0] PROGRAM_END=20'h2ffff;
 localparam [19:0] SAMPLE_FIRST=20'h30000;
 localparam [19:0] SAMPLE_END=20'h3ffff;
 localparam [19:0] WORK_FIRST=20'h40000;
 localparam [19:0] TILE_DMA_FIRST=20'ha0000;
 localparam [19:0] TILE_DMA_END=20'ha0fff;
 localparam [19:0] OAM_DMA_FIRST=20'ha1000;
 localparam [19:0] OAM_DMA_END=20'ha13ff;
 wire [20:0] burst_end=
       {1'b0,burst_virtual_address}+
       {16'd0,burst_length}-21'd1;
 wire legal_length=(burst_length>=5'd1 && burst_length<=5'd16);
 wire rom_region=(burst_virtual_address<=PROGRAM_END &&
    burst_end<=21'(PROGRAM_END));
 wire sample_region=(burst_virtual_address>=SAMPLE_FIRST &&
    burst_end<=21'(SAMPLE_END));
 wire tile_region=(burst_virtual_address>=TILE_DMA_FIRST &&
    burst_end<=21'(TILE_DMA_END));
 wire sprite_region=(burst_virtual_address>=OAM_DMA_FIRST &&
    burst_end<=21'(OAM_DMA_END));
 assign burst_region_valid=legal_length && !burst_end[20] &&
     (rom_region || sample_region || tile_region || sprite_region);
 always @* begin
  burst_physical_address=20'h00000;
  if(rom_region || sample_region)
    burst_physical_address=burst_virtual_address;
  else if(tile_region)
    burst_physical_address=20'h47000+
                   (burst_virtual_address-TILE_DMA_FIRST);
  else if(sprite_region)
    burst_physical_address=20'h46c00+
                   (burst_virtual_address-OAM_DMA_FIRST);
 end
 wire [23:0] cpu_byte_address={cpu_68k_word_address,1'b0};
 assign cpu_workram_selected=
   cpu_byte_address>=24'h060000 &&
   cpu_byte_address<=24'h06ffff;
 assign cpu_physical_word_address=
     WORK_FIRST+20'(cpu_68k_word_address[15:1]);
endmodule
