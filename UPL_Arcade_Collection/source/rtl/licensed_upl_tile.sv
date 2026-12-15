// SPDX-License-Identifier: BSD-3-Clause
// Hardware tile addressing and descriptor extraction based on the
// BSD-licensed MAME hardware descriptions, reference/NOTICE.md.
module licensed_upl_tile(
 input wire [1:0] profile,
 input wire foreground,
 input wire [10:0] pixel_x,
 input wire [8:0] pixel_y,
 input wire [15:0] scroll_x,scroll_y,
 input wire [7:0] tile_lo,tile_hi,
 output reg [12:0] tile_byte_address,
 output reg [11:0] tile_number,
 output wire [3:0] palette,
 output reg [3:0] tex_x,tex_y
);
 reg [10:0] x;
 reg [8:0] y;
 reg [6:0] col;
 reg [4:0] row;
 reg [11:0] index;
 reg flipx,flipy;
 assign palette=tile_hi[3:0];
 always @* begin
  x=foreground?pixel_x:pixel_x+scroll_x[10:0];
  y=foreground?pixel_y:pixel_y+scroll_y[8:0];
  flipx=0;flipy=0;
  if(foreground) begin
   col={2'b00,x[7:3]}; row=y[7:3];
   tex_x={1'b0,x[2:0]};tex_y={1'b0,y[2:0]};
  end else begin
   col=x[10:4];row=y[8:4];
   tex_x=x[3:0];tex_y=y[3:0];
  end
  if(foreground || profile<2) begin
   index={2'b00,row,col[4:0]};
   if(!foreground && profile==1) begin
    tile_number={1'b0,tile_hi[4],tile_hi[7:6],tile_lo};
    flipy=tile_hi[5];
   end else begin
    tile_number={2'b00,tile_hi[7:6],tile_lo};
    flipx=tile_hi[4];flipy=tile_hi[5];
   end
  end else begin
   index={profile==2?2'b00:col[6:5],col[4],row,col[3:0]};
   tile_number={tile_hi[4],tile_hi[5],tile_hi[7:6],tile_lo};
  end
  tile_byte_address={index,1'b0};
  if(flipx)tex_x=tex_x^(foreground?4'h7:4'hf);
  if(flipy)tex_y=tex_y^(foreground?4'h7:4'hf);
 end
endmodule

