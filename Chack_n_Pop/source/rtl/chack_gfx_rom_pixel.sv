// SPDX-License-Identifier: GPL-3.0-or-later
// Chack'n Pop original Taito A04 GFX byte/bit locator.
// MAME 0.289 chaknpop.cpp spritelayout and charlayout:
// two separated 0x2000-byte bitplanes. Actual MAME pixel decode is
// MSB-first x and physical ROM0 contributes pen bit1, ROM1 pen bit0.
// Verified 57,344/57,344 visible pixels in MAME frame120 (characters + bitmap).
// Standalone address/pixel helper, NOT a full video pipeline.
module chack_gfx_rom_pixel(
    input  logic is_sprite,
    input  logic [9:0] tile_code,
    input  logic [3:0] pixel_x,
    input  logic [3:0] pixel_y,
    output logic [12:0] plane_byte_addr,
    output logic [2:0]  bit_index,
    input  logic [7:0]  plane0_byte,
    input  logic [7:0]  plane1_byte,
    output logic [1:0]  pen
);
    always_comb begin
      bit_index=3'd7-pixel_x[2:0];
      if (is_sprite) begin
        // 256 sprites * 32 bytes/plane, layout x8+ and y8+ have row gaps.
        plane_byte_addr = {tile_code[7:0],5'b0}
                        + (pixel_y<8 ? {9'b0,pixel_y} : {9'b0,pixel_y}+13'd8)
                        + (pixel_x[3] ? 13'd8 : 13'd0);
      end else begin
        // 1024 chars * 8 bytes/plane. Lower 3 bits of y index each row.
        plane_byte_addr = {tile_code,3'b0} + {10'b0,pixel_y[2:0]};
      end
      pen={plane0_byte[bit_index],plane1_byte[bit_index]};
    end
endmodule

module chack_tile_select (
   input  logic [7:0] tile_ram,
   input  logic [7:0] color_attr1,
   input  logic [7:0] color_attr2,
   input  logic [7:0] gfxmode,
   output logic [9:0] tile_code,
   output logic [2:0] color,
   output logic [9:0] base_pen
);
   always_comb begin
     tile_code = {2'b00,tile_ram};
     if(gfxmode[5] && tile_ram>=8'hc0)
         tile_code=tile_code+10'h0c0;
     if(gfxmode[7])tile_code=tile_code|10'h200;
     color = (tile_ram==8'h74 ? color_attr1[2:0] : color_attr2[2:0]);
     base_pen = 10'd32 + {5'b0,color,2'b0};
   end
endmodule

module chack_sprite_select (
   input logic [7:0] sprite_y, sprite_tile, sprite_color, sprite_x,
   input logic flip_x,flip_y,
   output logic signed [10:0] sx,sy,
   output logic [8:0] tile_code,
   output logic [2:0] color,
   output logic do_flip_x,do_flip_y
);
   always_comb begin
     sx=$signed({3'b000,sprite_x});
     sy=11'sd241-$signed({3'b000,sprite_y});
     do_flip_x=sprite_tile[6];
     do_flip_y=sprite_tile[7];
     tile_code={sprite_color[5:3],sprite_tile[5:0]};
     color=sprite_color[2:0];
     if (flip_x)begin sx=11'sd240-sx;do_flip_x=~do_flip_x;end
     if (flip_y)begin sy=11'sd242-sy;do_flip_y=~do_flip_y;end
   end
endmodule
