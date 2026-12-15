// SPDX-License-Identifier: BSD-3-Clause
// Integration of independently implemented UPL sprite hardware blocks.
module licensed_upl_sprite_engine(
 input wire clk,reset,start,overdraw,flip_screen,
 input wire [1:0] profile,
 output reg busy,done,
 output wire [10:0] descriptor_address,
 output wire descriptor_ready,
 input wire descriptor_valid,
 input wire [7:0] sy,sx,attr,code_lo,color,
 output wire rom_req,
 input wire rom_ready,
 output wire [18:0] rom_address,
 input wire rom_valid,
 input wire [7:0] rom_data,
 input wire [15:0] display_address,
 output wire [7:0] display_color,
 output wire [6:0] slots_used
);
 wire accept=start&&!busy&&!reset;
 reg [1:0] frame_profile;
 reg frame_flip;
 reg list_ended;
 wire erase_busy,erase_done,initialized,cmd_busy,cmd_done,raster_busy;
 wire tile_valid,tile_ready,fx,fy,pixel_valid,pixel_ready;
 wire signed [10:0] tile_x,tile_y,pixel_x,pixel_y;
 wire [10:0] tile_code;
 wire [3:0] tile_palette;
 wire [7:0] pixel_color;
 licensed_upl_sprite_buffer buffer(
 .clk(clk),.reset(reset),.erase_start(accept),.overdraw(overdraw),.profile(profile),
 .erase_busy(erase_busy),.erase_done(erase_done),.initialized(initialized),
 .pixel_ready(pixel_ready),.pixel_valid(pixel_valid),.pixel_x(pixel_x),.pixel_y(pixel_y),
 .pixel_color(pixel_color),.display_address(display_address),.display_color(display_color));
 licensed_upl_sprite_commands commands(
 .clk(clk),.reset(reset),.start(erase_done),.robokid_order(frame_profile>=2),.flip_screen(frame_flip),
 .busy(cmd_busy),.done(cmd_done),.descriptor_address(descriptor_address),.descriptor_ready(descriptor_ready),
 .descriptor_valid(descriptor_valid),.sy(sy),.sx(sx),.attr(attr),.code_lo(code_lo),.color(color),
 .tile_valid(tile_valid),.tile_ready(tile_ready),.tile_x(tile_x),.tile_y(tile_y),.tile_code(tile_code),
 .tile_palette(tile_palette),.tile_flip_x(fx),.tile_flip_y(fy),.slots_used(slots_used));
 licensed_upl_sprite_raster raster(
 .clk(clk),.reset(reset),.tile_valid(tile_valid),.tile_ready(tile_ready),.busy(raster_busy),
 .column_order(frame_profile>=2),.tile_x(tile_x),.tile_y(tile_y),.tile_code(tile_code),
 .tile_palette(tile_palette),.tile_flip_x(fx),.tile_flip_y(fy),
 .rom_req(rom_req),.rom_ready(rom_ready),.rom_address(rom_address),.rom_valid(rom_valid),.rom_data(rom_data),
 .pixel_valid(pixel_valid),.pixel_ready(pixel_ready),.pixel_x(pixel_x),.pixel_y(pixel_y),.pixel_color(pixel_color));
 always @(posedge clk)begin
  done<=0;
  if(reset)begin busy<=0;frame_profile<=0;frame_flip<=0;list_ended<=0;end
  else if(accept)begin busy<=1;frame_profile<=profile;frame_flip<=flip_screen;list_ended<=0;end
  else if(busy)begin
   if(cmd_done)list_ended<=1;
   if(list_ended&&!raster_busy)begin busy<=0;done<=1;list_ended<=0;end
  end
 end
endmodule

