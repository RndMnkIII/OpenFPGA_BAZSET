// Generic signed-position, clipped 16x16 sprite row geometry.
// Clip bounds inclusive. Inputs/outputs contain no image data.
module sprite_scanline_geometry(
 input wire signed [17:0] x_origin,y_origin,
 input wire [8:0] scan_y,clip_left,clip_right,
 input wire enabled,
 output reg hit,
 output reg [3:0] row_index,first_col,last_col,
 output reg [8:0] first_x
);
 reg signed [17:0] dy,from_left,from_right;
 always_comb begin
  dy=$signed({9'b0,scan_y})-y_origin;
  from_left=$signed({9'b0,clip_left})-x_origin;
  from_right=$signed({9'b0,clip_right})-x_origin;
  hit=enabled&&(clip_left<=clip_right)&&(dy>=0)&&(dy<18'sd16)&&(from_left<18'sd16)&&(from_right>=0);
  row_index=0;first_col=0;last_col=0;first_x=0;
  if(hit) begin
   row_index=dy[3:0];
   first_col=(from_left>0)?from_left[3:0]:4'd0;
   last_col=(from_right<18'sd15)?from_right[3:0]:4'd15;
   first_x=(from_left>0)?clip_left:x_origin[8:0];
  end
 end
endmodule

// Descriptor adapter for the documented two-bank 16x16 packed-4bpp hardware.
// Only the live descriptor fields are needed. The raw graphics data is external.
// gfx1 = 1 MiB / 8192 tiles; gfx2 declares 12,288 tiles, only first 4096 populated.
// Signed 16-bit X; Y origin is 256 - signed descriptor Y.
module sprite_descriptor_decode(
 input wire [15:0] desc_x,desc_attr,desc_tile,desc_y,
 input wire frame_odd,
 input wire [8:0] scan_y,clip_left,clip_right,
 output wire hit,
 output wire [3:0] row_index,first_col,last_col,
 output wire [8:0] first_x,
 output wire [5:0] palette_group,
 output wire opaque,row_zero,
 output wire [20:0] row_word_addr
);
 // Any visible descriptor must have both X and raw Y representable as
 // signed 10-bit values. Out-of-range descriptors cannot intersect the
 // inclusive 9-bit clip bounds, so no wide subtract is required.
 wire x_reach=desc_x[15:10]=={6{desc_x[9]}};
 wire y_reach=desc_y[15:10]=={6{desc_y[9]}};
 wire signed [10:0] x_origin=$signed({desc_x[9],desc_x[9:0]});
 wire signed [10:0] dy=$signed({desc_y[9],desc_y[9:0]})+
                       $signed({{2{~scan_y[8]}},~scan_y[8],scan_y[7:0]});
 wire signed [10:0] from_left=$signed({2'b0,clip_left})-x_origin;
 wire signed [10:0] from_right=$signed({2'b0,clip_right})-x_origin;
 assign hit=x_reach&&y_reach&&(!desc_attr[12]||frame_odd)&&
            (clip_left<=clip_right)&&(dy>=0)&&(dy<11'sd16)&&
            (from_left<11'sd16)&&(from_right>=0);
 assign row_index=hit?dy[3:0]:4'd0;
 assign first_col=hit&&from_left>0?from_left[3:0]:4'd0;
 assign last_col=hit?((from_right<11'sd15)?from_right[3:0]:4'd15):4'd0;
 assign first_x=hit?((from_left>0)?clip_left:desc_x[8:0]):9'd0;
 wire bank=desc_attr[1];
 wire [12:0] tile_index=bank?{1'b0,desc_tile[11:0]}:desc_tile[12:0];
 // 12K tile modulo: a 4K group with index divisible by three wraps
 // to the populated group. All other groups are sparse zero-fill candidate.
 wire [3:0] tile_group=desc_tile[15:12];
 assign row_zero=bank&&!(tile_group==0||tile_group==3||tile_group==6||tile_group==9||tile_group==12||tile_group==15);
 // Base addresses differ by bit19 and have identical low 14 zero
 // bits. Only the six-bit tile page needs to add the fixed base.
 wire [5:0] tile_page={bank,tile_index[12:8]}+6'd9;
 assign palette_group={desc_attr[3:2],desc_attr[7:4]};
 assign opaque=desc_attr[3];
 assign row_word_addr={1'b0,tile_page,tile_index[7:0],row_index,2'b0};
endmodule
