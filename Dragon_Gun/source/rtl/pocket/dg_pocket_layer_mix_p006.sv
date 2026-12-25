// Dragon Gun MAME-reference layer priority (sprite callback currently maps
// all enabled sprite priorities to 7; actual PCB priority is unverified).
// Each input opacity is explicit; palette index zero is not transparency.
module dg_pocket_layer_mix_p006(
 input wire [3:0] tile_valid,
 input wire [10:0] tile0,tile1,tile2,tile3,
 input wire sprite_valid,
 input wire [8:0] sprite_pen,
 output reg [10:0] palette_index
);
 // Decode priority once; all palette bits share the same one-hot enables.
 wire s0=tile_valid[0];
 wire ss=!s0&&sprite_valid;
 wire s1=!s0&&!sprite_valid&&tile_valid[1];
 wire s2=!s0&&!sprite_valid&&!tile_valid[1]&&tile_valid[2];
 wire s3=!s0&&!sprite_valid&&!tile_valid[1]&&!tile_valid[2]&&tile_valid[3];
 wire bg=!(|tile_valid)&&!sprite_valid;
 // Only active tile0/tile1 pixels reach this mux. Their 3-bit palette
 // prefixes are fixed by chip0's packed buffers: 010 / 011.
 // Keep full width for chip1; both 4bpp and 8bpp supported.
 always @* begin
  palette_index[7:0]=({8{s0}}&tile0[7:0])|({8{ss}}&sprite_pen[7:0])|
    ({8{s1}}&tile1[7:0])|({8{s2}}&tile2[7:0])|({8{s3}}&tile3[7:0]);
  palette_index[8]=s1|(ss&sprite_pen[8])|(s2&tile2[8])|(s3&tile3[8]);
  palette_index[9]=s0|s1|(s2&tile2[9])|(s3&tile3[9]);
  palette_index[10]=bg|(s2&tile2[10])|(s3&tile3[10]);
 end
endmodule
