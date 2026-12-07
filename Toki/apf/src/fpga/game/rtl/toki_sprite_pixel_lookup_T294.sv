// T294 original 1989 TAD World MAME sprite descriptor parity.
 // Replaces wrong legacy word0[9] vertical-flip interpretation; source
 // isolated from running T264/T284/T292 fitters.
// Copyright (c) 2026 BAZSET. Toki World sprite-to-pixel lookup.
// Independently composed from attribute parser and actual 16x16 graphics ROM.
// For a preselected sprite descriptor and raster coordinate, determines whether
// a nontransparent sprite pixel should be written into the line buffer.
// This is not the OAM scanner, DMA arbiter or original PCB sprite comparator.
module toki_sprite_pixel_lookup_T294 #(
    // MAME original toki_tilelayout is shared by sprites, BG and FG.
    // Set both to1 for MAME-compatible native sprite pens.
    parameter integer SWAP_PLANE_PAIRS=0,
    parameter integer REVERSE_NIBBLE_BITS=0
)(
    input  wire [15:0] word0,word1,word2,word3,
    input  wire [7:0]  scan_x,scan_y,
    input  wire        screen_flip,
    output wire [19:0] sprite_rom_byte_addr,
    input  wire [15:0] sprite_rom_word,
    output wire        sprite_valid,
    output wire [3:0]  sprite_pen,sprite_bank
);
    wire attribute_valid;
    wire [12:0] tile_index;
    wire [3:0] bank;
    wire signed [9:0] sx,sy;
    wire flipx,flipy;
    toki_sprite_attributes_T277 attributes(
        .w0(word0),.w1(word1),.w2(word2),.w3(word3),
        .screen_flip(screen_flip),.valid(attribute_valid),
        .tile_index(tile_index),.palette_bank(bank),
        .sprite_x(sx),.sprite_y(sy),.flip_x(flipx),.flip_y(flipy)
    );
    wire signed [10:0] dx=$signed({3'b000,scan_x})-$signed({sx[9],sx});
    wire signed [10:0] dy=$signed({3'b000,scan_y})-$signed({sy[9],sy});
    wire pixel_in_bounds=attribute_valid && dx>=0 && dx<11'sd16 &&
                  dy>=0 && dy<11'sd16;
    wire [3:0] local_x=pixel_in_bounds ? (flipx ? (4'd15-dx[3:0]) : dx[3:0]) : 4'd0;
    wire [3:0] local_y=pixel_in_bounds ? (flipy ? (4'd15-dy[3:0]) : dy[3:0]) : 4'd0;
    wire [3:0] rom_pixel;
    toki_tile_rom_fetch #(
        .SWAP_PLANE_PAIRS(SWAP_PLANE_PAIRS),
        .REVERSE_NIBBLE_BITS(REVERSE_NIBBLE_BITS)
    ) decode(
        .tile(tile_index),.x(local_x),.y(local_y),
        .rom16(sprite_rom_word),
        .rom_byte_addr(sprite_rom_byte_addr),.pixel(rom_pixel)
    );
    assign sprite_valid=pixel_in_bounds && (rom_pixel!=4'hf);
    assign sprite_pen=sprite_valid ? rom_pixel : 4'hf;
    assign sprite_bank=bank;
endmodule

