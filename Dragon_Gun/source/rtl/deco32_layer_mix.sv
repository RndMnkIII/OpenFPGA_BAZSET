// Dragon Gun MAME-reference layer priority (sprite callback currently maps
// all enabled sprite priorities to 7; actual PCB priority is unverified).
// Each input opacity is explicit; palette index zero is not transparency.
module deco32_layer_mix(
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
 always @* palette_index=({11{s0}}&tile0)|({11{ss}}&{2'b0,sprite_pen})|
 ({11{s1}}&tile1)|({11{s2}}&tile2)|({11{s3}}&tile3)|({11{bg}}&11'h400);
endmodule
