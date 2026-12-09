// SPDX-License-Identifier: GPL-3.0-only
// VU-002 sprite GRAPHICS pixel address/pen only, original Berlin Wall.
// Verified MAME 0.289 kaneko_spr.cpp VU002 gfx_8x8x4_row_2x2_group_packed_msb.
// VERY IMPORTANT: sprites use MSB nibble for left pixel; VIEW2 uses LSB.
// Sprite ROM0 starts at 0x040000: bw001.u84 then bw002.u83 (2 x 512KiB),
// plus 0x20000 MAME/MRA explicitly zero-filled sprite tail.
// Standalone per-tile probe, NOT the multisprite list parser or ordered
// sprite bitmap/mask compositor; MAME set_color_base(0).
module berlinwall_vu002_sprite_pixel_probe(
 input wire [16:0] sprite_code,
 input wire [5:0] sprite_colour,
 input wire [1:0] sprite_priority,
 input wire flip_x,flip_y,
 input wire [3:0] pixel_x,pixel_y,
 input wire [7:0] original_rom_byte,
 output wire [24:0] sprite_rom0_byte_addr,
 output wire sprite_rom_range_valid,
 output wire zero_fill_tail,
 output wire nibble_high,
 output wire [3:0] sprite_pen,
 output wire [9:0] palette_index,
 output wire [1:0] sprite_prio_out,
 output wire opaque
);
 wire [3:0] px=flip_x?~pixel_x:pixel_x;
 wire [3:0] py=flip_y?~pixel_y:pixel_y;
 wire [6:0] offset={py[3],px[3],py[2:0],px[2:1]};
 wire [23:0] src_addr={sprite_code,7'b0}+{17'd0,offset};
 assign sprite_rom0_byte_addr=25'h0040000+{1'b0,src_addr};
 assign sprite_rom_range_valid=(src_addr<24'h120000);
 assign zero_fill_tail=(src_addr>=24'h0c0000 && src_addr<24'h120000);
 assign nibble_high=!px[0];
 wire [3:0] raw_pen=nibble_high?original_rom_byte[7:4]:original_rom_byte[3:0];
 assign sprite_pen=(sprite_rom_range_valid&&!zero_fill_tail)?raw_pen:4'd0;
 assign palette_index={sprite_colour,sprite_pen};
 assign sprite_prio_out=sprite_priority;
 assign opaque=sprite_pen!=0;
endmodule
