// SPDX-License-Identifier: GPL-3.0-or-later
// DECO16 64x32 playfield addressing. Row/column RAM external, with separate
// address/data phases so the production renderer can use synchronous BRAM.
// Reference: MAME deco16ic.cpp (custom rasterizer and 64x32 standard maps).
module deco32_tile_coordinates #(parameter bit HALF_WIDTH=0)(
 input wire [9:0] x,y,
 input wire [15:0] scroll_x,scroll_y,row_data,col_data,
 input wire [7:0] ctrl0,ctrl1,
 output wire [10:0] row_addr,col_addr,tile_addr,
 output wire [3:0] px,py,
 output wire enabled
);
 wire small_tiles=ctrl1[7];
 wire [9:0] sx0=x+scroll_x[9:0],sy0=y+scroll_y[9:0];
 wire [9:0] sy=small_tiles?{2'b0,sy0[7:0]}:{1'b0,sy0[8:0]};
 wire [9:0] sx1=sx0+(ctrl1[6]?row_data[9:0]:10'b0);
 wire [9:0] sx=HALF_WIDTH?(small_tiles?{2'b0,sx1[7:0]}:{1'b0,sx1[8:0]}):(small_tiles?{1'b0,sx1[8:0]}:sx1);
 wire [8:0] sy1=sy[8:0]+(ctrl1[5]?col_data[8:0]:9'b0);
 wire [9:0] yy=small_tiles?{2'b0,sy1[7:0]}:{1'b0,sy1[8:0]};
 wire [5:0] col=small_tiles?sx[8:3]:sx[9:4];
 wire [4:0] row=small_tiles?yy[7:3]:yy[8:4];
 wire [8:0] row_offset=ctrl0[6] ? {8'b0,((ctrl0[5:3]==0)&&sy[8])} : (sy[8:0] >> ctrl0[5:3]);
 assign row_addr={2'b00,row_offset};
 // Fixed /8 first, then only six significant bits enter the variable shifter.
 wire [5:0] col_offset=sx[8:3] >> ctrl0[2:0];
 assign col_addr={5'b01000,col_offset};
 // Locked 'n Loaded US chip 1 has two 32x32 playfields.
 assign tile_addr=HALF_WIDTH?{1'b0,row,col[4:0]}:(small_tiles?{row,col}:{col[5],row,col[4:0]});
 assign px=small_tiles?{1'b0,sx[2:0]}:sx[3:0];
 assign py=small_tiles?{1'b0,yy[2:0]}:yy[3:0];
 assign enabled=ctrl0[7];
endmodule

module deco32_tile_attributes #(parameter bit LOCKLOAD_US=0)(
 input wire [1:0] plane,
 input wire [15:0] tile,
 input wire [7:0] ctrl1,bank,
 output wire [1:0] gfx_mode,
 output reg [15:0] code,
 output wire flip_x,flip_y,
 output reg [10:0] palette_base
);
 wire small_tiles=ctrl1[7];
 wire chip=plane[1];
 wire [3:0] colour=(tile[15] && (|ctrl1[1:0]))?{1'b0,tile[14:12]}:tile[15:12];
 wire [15:0] offset=chip?(plane[0]?16'b0:{1'b0,bank[7:5],12'b0}):{bank[7:4],12'b0};
 wire [15:0] raw_code={offset[15:12],tile[11:0]};
 wire signed [3:0] residue=$signed({1'b0,raw_code[12:10]})-$signed({1'b0,raw_code[15:13]});
 wire [3:0] mod9=residue[3]?(residue+4'd9):residue;
 assign gfx_mode=small_tiles?2'd0:chip?2'd2:2'd1;
 assign flip_x=tile[15]&&ctrl1[0];
 assign flip_y=tile[15]&&ctrl1[1];
 always @* begin
   // MAME gfx_element wraps codes at number of elements.
   if(small_tiles)code={4'b0,raw_code[11:0]};
   else if(chip)code=LOCKLOAD_US?{1'b0,raw_code[14:0]}:{2'b0,raw_code[13:0]};
   else if(LOCKLOAD_US)code={3'b0,raw_code[12:0]};
   else begin
     code={2'b0,mod9,raw_code[9:0]};
   end
   if(!chip)palette_base={plane[0]?3'd3:3'd2,colour,4'b0};
   else if(small_tiles)palette_base={5'b0,2'b01,colour[1:0],4'b0};
   else palette_base={1'b1,colour[1:0],8'b0};
 end
endmodule


