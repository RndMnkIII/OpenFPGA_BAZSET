// D007 isolated physical bank candidate; adapter integration pending.
// Keep every logical word-address bit in unchanged low21 bits. Bank choice
// adds only region routing, never compresses or aliases a logical address.
// Selected main/sound RAM banks are parameterized for trace-based optimization.
module sdram_bank_map #(
 parameter [1:0] MAIN_RAM_BANK=2'd3,
 parameter [1:0] SOUND_RAM_BANK=2'd1
)(
 input wire [20:0] logical_addr,
 output wire [23:0] physical_addr
);
 wire [10:0] page=logical_addr[20:10];
 // Each bank bit is a union of disjoint page ranges. Constants select
 // a closed form at elaboration; the default needs no 0x4d0 threshold.
 wire in_sound_rom=page[10:4]==7'h08;
 wire ge_gfx_a=page[10:4]>=7'h09;
 wire ge_gfx_b=page[10:4]>=7'h39;
 wire ge_main_ram=page[10:4]>=7'h4d;
 wire ge_sound_ram=page>=11'h4f9;
 wire [1:0] bank;
 generate
  if(MAIN_RAM_BANK[1] && SOUND_RAM_BANK[1])
   assign bank[1]=ge_gfx_a;
  else if(MAIN_RAM_BANK[1] && !SOUND_RAM_BANK[1])
   assign bank[1]=ge_gfx_a&&!ge_sound_ram;
  else if(!MAIN_RAM_BANK[1] && SOUND_RAM_BANK[1])
   assign bank[1]=(ge_gfx_a&&!ge_main_ram)||ge_sound_ram;
  else
   assign bank[1]=ge_gfx_a&&!ge_main_ram;
  if(MAIN_RAM_BANK[0] && SOUND_RAM_BANK[0])
   assign bank[0]=in_sound_rom||ge_gfx_b;
  else if(MAIN_RAM_BANK[0] && !SOUND_RAM_BANK[0])
   assign bank[0]=in_sound_rom||(ge_gfx_b&&!ge_sound_ram);
  else if(!MAIN_RAM_BANK[0] && SOUND_RAM_BANK[0])
   assign bank[0]=in_sound_rom||(ge_gfx_b&&!ge_main_ram)||ge_sound_ram;
  else
   assign bank[0]=in_sound_rom||(ge_gfx_b&&!ge_main_ram);
 endgenerate
 assign physical_addr={bank,1'b0,logical_addr};
endmodule

