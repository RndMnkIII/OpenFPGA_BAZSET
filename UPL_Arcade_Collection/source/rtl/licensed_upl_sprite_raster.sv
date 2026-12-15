// SPDX-License-Identifier: BSD-3-Clause
// Packed MSB-first graphics ROM layout (see reference/generic_video.cpp).
module licensed_upl_gfx_addr(
 input wire foreground,column_order,
 input wire [11:0] tile_code,
 input wire [3:0] x,y,
 input wire [7:0] rom_byte,
 output wire [18:0] rom_address,
 output wire [3:0] pen
);
 wire [1:0] block_index=column_order?{x[3],y[3]}:{y[3],x[3]};
 assign rom_address=foreground?{2'b0,tile_code,y[2:0],x[2:1]}:
 {tile_code,block_index,y[2:0],x[2:1]};
 assign pen=x[0]?rom_byte[3:0]:rom_byte[7:4];
endmodule

// Rasterizes one sprite tile into a backpressured stream of palette-index bytes.
// The ROM response must arrive at least one cycle after request acceptance.
module licensed_upl_sprite_raster #(parameter VISIBLE_ONLY=0)(
 input wire clk,reset,
 input wire tile_valid,
 output wire tile_ready,busy,
 input wire column_order,
 input wire signed [10:0] tile_x,tile_y,
 input wire [10:0] tile_code,
 input wire [3:0] tile_palette,
 input wire tile_flip_x,tile_flip_y,
 output wire rom_req,
 input wire rom_ready,
 output wire [18:0] rom_address,
 input wire rom_valid,
 input wire [31:0] rom_data,
 output wire pixel_valid,
 input wire pixel_ready,
 output wire signed [10:0] pixel_x,pixel_y,
 output wire [7:0] pixel_color
);
 localparam IDLE=0,REQUEST=1,WAIT_DATA=2,PIXELS=3;
 reg [1:0] state;
 reg [3:0] cx,cy;
 reg signed [10:0] ox,oy;
 reg [10:0] code;
 reg [3:0] pal;
 reg order,fx,fy;
 reg [31:0] row_word;
 wire [3:0] tx=cx^{4{fx}},ty=cy^{4{fy}};
 wire [18:0] packed_address;
 wire [3:0] unused_pen;
 licensed_upl_gfx_addr map(1'b0,order,{1'b0,code},tx,ty,8'b0,packed_address,unused_pen);
 assign rom_address={packed_address[18:2],2'b00};
 wire [7:0] packed_byte=row_word[8*tx[2:1]+:8];
 wire [3:0] pen=tx[0]?packed_byte[3:0]:packed_byte[7:4];
 wire signed [11:0] group_x=$signed(ox)+$signed({8'b0,cx});
 wire signed [11:0] row_y=$signed(oy)+$signed({8'b0,cy});
 wire row_visible=!VISIBLE_ONLY||(row_y>=12'sd32&&row_y<12'sd224);
 wire group_visible=!VISIBLE_ONLY||(group_x>=-12'sd7&&group_x<12'sd256);
 assign busy=state!=IDLE;assign tile_ready=state==IDLE;
 assign rom_req=state==REQUEST&&row_visible&&group_visible;
 assign pixel_valid=state==PIXELS;
 assign pixel_x=ox+$signed({7'b0,cx});assign pixel_y=oy+$signed({7'b0,cy});
 assign pixel_color={pal,pen};
 always @(posedge clk)if(reset)begin state<=IDLE;cx<=0;cy<=0;ox<=0;oy<=0;code<=0;pal<=0;order<=0;fx<=0;fy<=0;row_word<=0;end
 else case(state)
  IDLE:if(tile_valid)begin ox<=tile_x;oy<=tile_y;code<=tile_code;pal<=tile_palette;order<=column_order;fx<=tile_flip_x;fy<=tile_flip_y;cx<=0;cy<=0;state<=REQUEST;end
  REQUEST:if(!row_visible||(!group_visible&&cx==8))begin cx<=0;if(cy==15)state<=IDLE;else cy<=cy+1'b1;end
   else if(!group_visible)cx<=8;
   else if(rom_ready)state<=WAIT_DATA;
  WAIT_DATA:if(rom_valid)begin row_word<=rom_data;state<=PIXELS;end
  PIXELS:if(pixel_ready)begin
   if(cx==15)begin cx<=0;if(cy==15)state<=IDLE;else begin cy<=cy+1'b1;state<=REQUEST;end end
   else begin cx<=cx+1'b1;if(cx==7)state<=REQUEST;end
  end
  default:state<=IDLE;
 endcase
endmodule
