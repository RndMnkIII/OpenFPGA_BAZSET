// KH Video Diamond Run/GnG MAME 8x8 character pixel, 2bpp, ROM d1.
// Pinned gng.cpp charlayout: {plane:4,0}; x:{0,1,2,3,8,9,10,11};
// y:{0,16,32,...112}; charincrement=16*8 bits.
// MAME native-rendered pen significance is reversed versus the B15 enumerated-plane convention.
// Screenshot calibration DR-B60; validate every native pixel before claiming parity.
// Produces a ROM BYTE address+bit selection, not a full video raster/palette.
module diamrun_char_pixel (
    input wire [9:0] char_index,
    input wire [2:0] char_x,
    input wire [2:0] char_y,
    input wire [7:0] rom_byte,
    output wire [13:0] rom_byte_addr,
    output wire [1:0] pixel_index
);
    assign rom_byte_addr = {char_index,4'b0} + {char_y,1'b0} + {13'b0,char_x[2]};
    wire [2:0] bit_hi = 3'd7 - {1'b0,char_x[1:0]};
    wire [2:0] bit_lo = 3'd3 - {1'b0,char_x[1:0]};
    assign pixel_index = {rom_byte[bit_lo],rom_byte[bit_hi]};
endmodule
