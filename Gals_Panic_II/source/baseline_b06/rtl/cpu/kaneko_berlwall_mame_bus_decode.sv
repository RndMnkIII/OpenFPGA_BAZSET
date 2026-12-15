// Kaneko BW002 "The Berlin Wall" MAME0.289-original game bus windows.
// STAGED DECODER DONOR ONLY. NOT a playable Berlin Wall implementation.
// 12MHz M68000 original, sprite 16-bit offset permutation and 0x800 xor.
// User merged original ROM is NEVER patched/rewritten.
// Protection not emulated here; MAME's in-memory branch workaround MUST
// not be misrepresented as original hardware behaviour.
`timescale 1ns/1ps
`default_nettype none
module kaneko_berlwall_mame_bus_decode(
 input wire [23:0] cpu_byte_addr,input wire as_n,uds_n,lds_n,rw_n,
 output wire sel_rom,sel_wram,sel_sprite_ram,sel_palette,
 output wire sel_bg_scroll,sel_bg_bright,sel_bg_select,
 output wire sel_sprite_regs,sel_sprite_regs_hole,
 output wire sel_controls,sel_coin_lockout,sel_watchdog,
 output wire sel_ym0,sel_ym1,sel_oki,
 output wire sel_view2_tiles,sel_view2_regs,sel_unmapped,
 output wire [11:0] scrambled_sprite_word_addr,
 output wire [7:0] scrambled_sprite_reg_addr,
 output wire [1:0] control_index
);
 wire cycle=!as_n && (!uds_n||!lds_n);
 wire [23:0] a={cpu_byte_addr[23:1],1'b0};
 assign sel_rom=cycle&&a<=24'h03fffe;
 assign sel_wram=cycle&&a>=24'h200000&&a<=24'h20fffe;
 assign sel_sprite_ram=cycle&&a>=24'h30e000&&a<=24'h30fffe;
 assign sel_palette=cycle&&a>=24'h400000&&a<=24'h400ffe;
 assign sel_bg_scroll=cycle&&a==24'h480000;
 assign sel_bg_bright=cycle&&a==24'h500000&&!lds_n;
 assign sel_bg_select=cycle&&a==24'h580000&&!lds_n;
 wire sprreg_window=cycle&&a>=24'h600000&&a<=24'h60003e;
 wire [7:0] sprreg_original_offset=(a-24'h600000)>>1;
 assign scrambled_sprite_reg_addr={sprreg_original_offset[7:5],
   sprreg_original_offset[2],sprreg_original_offset[4:3],
   sprreg_original_offset[1:0]};
 assign sel_sprite_regs=sprreg_window&&!sprreg_original_offset[2];
 assign sel_sprite_regs_hole=sprreg_window&&sprreg_original_offset[2];
 assign sel_controls=cycle&&a>=24'h680000&&a<=24'h680004;
 assign control_index=(a-24'h680000)>>1;
 assign sel_coin_lockout=cycle&&a==24'h700000&&!rw_n;
 assign sel_watchdog=cycle&&a==24'h780000&&rw_n;
 assign sel_ym0=cycle&&a>=24'h800000&&a<=24'h80001e;
 assign sel_ym1=cycle&&a>=24'h800200&&a<=24'h80021e;
 // MAME: 16-bit writes/upper lane mirrored into OKI's lower lane.
 assign sel_oki=cycle&&a==24'h800400;
 assign sel_view2_tiles=cycle&&a>=24'hc00000&&a<=24'hc03ffe;
 assign sel_view2_regs=cycle&&a>=24'hd00000&&a<=24'hd0001e;
 wire [11:0] original_sprite_offset=(a-24'h30e000)>>1;
 // EXACT MAME bitswap16(orig,15,14,13,12,2,11..3,1,0)^0x800.
 assign scrambled_sprite_word_addr={~original_sprite_offset[2],
   original_sprite_offset[11:3],original_sprite_offset[1:0]};
 assign sel_unmapped=cycle && !(sel_rom||sel_wram||sel_sprite_ram||
   sel_palette||sel_bg_scroll||sel_bg_bright||sel_bg_select||
   sel_sprite_regs||sel_sprite_regs_hole||sel_controls||
   sel_coin_lockout||sel_watchdog||sel_ym0||sel_ym1||
   sel_oki||sel_view2_tiles||sel_view2_regs);
endmodule
`default_nettype wire
