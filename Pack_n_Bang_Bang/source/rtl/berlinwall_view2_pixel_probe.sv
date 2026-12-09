// SPDX-License-Identifier: GPL-3.0-only
// Berlin Wall exact VIEW2 one-layer TILE PIXEL ADDRESS & PALETTE INDEX.
// Uses unmodified alphanu1 GPL-3.0-or-later Kaneko tilemap engine from
// B.Rap Boys V3 b05 Native as credited in rtl/video/kaneko_tmap.sv.
// Original game has ONE VIEW2 with two distinct layers.
// Set dx=11'sd91 for layer0, dx=11'sd93 for layer1,
// dy=-11'sd8, per MAME kaneko16.cpp VIEW2 set_offset(0x5b,-0x8).
// Inputs attr/code must be supplied from game-written VIEW2 VRAM;
// linescroll from the right scroll RAM bank at map_y. GFX ROM data
// is original bw003.u77 (512 KiB, 4096 x 16x16 x4bpp tiles).
// Output is TILE SOURCE/PEN ONLY; priority compositor/palette RGB
// and 1-clock sync RAM fetcher are still OPEN.
module berlinwall_view2_pixel_probe(
 input wire [8:0] screen_x,screen_y,
 input wire signed[10:0] dx,dy,
 input wire [15:0] scroll_x,scroll_y,linescroll,
 input wire linescroll_en,
 input wire [15:0] attr,code,
 input wire [7:0] tile_rom_byte,
 output wire [8:0] map_x,map_y,
 output wire [10:0] vram_attr_word,vram_code_word,
 output wire [23:0] tile_rom_addr,
 output wire [24:0] rom0_byte_addr,
 output wire nibble_hi,
 output wire [3:0] tile_pen,
 output wire [5:0] tile_colour,
 output wire [2:0] tile_priority,
 output wire [10:0] palette_index,
 output wire opaque
);
 wire [23:0] raw_rom_offset;
 kaneko_tmap_layer u_mame_view2(
   .screen_x(screen_x),.screen_y(screen_y),.dx(dx),.dy(dy),
   .scroll_x(scroll_x),.scroll_y(scroll_y),
   .linescroll(linescroll),.linescroll_en(linescroll_en),
   .attr(attr),.code(code),.map_x(map_x),.map_y(map_y),
   .vram_attr_addr(vram_attr_word),.vram_code_addr(vram_code_word),
   .rom_addr(raw_rom_offset),.nibble_hi(nibble_hi),
   .colour(tile_colour),.prio(tile_priority));
 assign tile_rom_addr=raw_rom_offset;
 // MAME 0.289 ROM0/MRA14: cpu[0..3FFFF], sprites[4..15FFFF],
 // VIEW2[160000..1DFFFF], BG15[1E0000..5DFFFF], OKI[5E0000..61FFFF].
 // Graphics core indexes modulo native 512KiB if tile code exceeds 0x0FFF.
 assign rom0_byte_addr=25'h0160000+{6'd0,tile_rom_addr[18:0]};
 assign tile_pen=nibble_hi?tile_rom_byte[7:4]:tile_rom_byte[3:0];
 assign opaque=tile_pen!=0;
 // MAME set_colbase(0x40 * 16): VIEW2 pen palettes 0x400..0x7ff.
 assign palette_index=11'h400+{1'b0,tile_colour,tile_pen};
endmodule
