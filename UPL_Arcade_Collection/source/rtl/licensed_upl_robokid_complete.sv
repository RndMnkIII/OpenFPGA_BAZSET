// SPDX-License-Identifier: BSD-3-Clause
// Independent PCB-side composition. This is not the Pocket bridge.
module licensed_upl_robokid_complete #(parameter [1:0] BOARD_PROFILE=2, parameter DYNAMIC_PROFILE=0)(
 input wire [1:0] board_profile,
 input wire clk,reset,main_wait_n,sound_wait_n,
 input wire [7:0] keycoin,pad1,pad2,dip1,dip2,
 output wire main_rom_request,
 output wire [18:0] main_rom_address,
 input wire [7:0] main_rom_data,
 output wire sound_rom_request,
 output wire [17:0] sound_rom_address,
 input wire [7:0] sound_rom_data,
 output wire tile_rom_req,
 input wire tile_rom_ready,
 output wire [1:0] tile_rom_region,
 output wire [18:0] tile_rom_address,
 input wire tile_rom_valid,
 input wire [31:0] tile_rom_data,
 output wire sprite_rom_req,
 input wire sprite_rom_ready,
 output wire [18:0] sprite_rom_address,
 input wire sprite_rom_valid,
 input wire [31:0] sprite_rom_data,
 output wire pixel_ce,hblank,vblank,hsync,vsync,visible,
 output wire [7:0] red,green,blue,
 output wire [15:0] late_lines,late_frames,
 output wire signed [15:0] audio,
 output wire audio_ce,
 output wire [7:0] sound_command,
 output wire sound_command_valid,sound_reset,
 output wire main_irq_ack,main_write,main_read,
 output wire [15:0] main_bus_address,sound_bus_address,
 output wire [7:0] main_bus_data,sound_bus_data,main_route,rom_bank,
 output wire sound_latch_read,ym0_write,ym1_write
);
 wire [2:0] video_select,layer_enable;
 wire [12:0] video_address;
 wire [15:0] video_data,sprite_video_data,palette_video_data;
 wire [10:0] sprite_video_address,palette_video_address;
 wire [47:0] scroll_x,scroll_y;
 wire flip_screen,overdraw,cpu_vblank;
 licensed_upl_robokid_board #(.DEDICATED_VIDEO_PORTS(1),.BOARD_PROFILE(BOARD_PROFILE),.DYNAMIC_PROFILE(DYNAMIC_PROFILE)) board(.vblank(cpu_vblank),.*);
 licensed_upl_robokid_video #(.BOARD_PROFILE(BOARD_PROFILE),.DYNAMIC_PROFILE(DYNAMIC_PROFILE)) video(.board_profile(board_profile),.clk(clk),.reset(reset),.scroll_x(scroll_x),.scroll_y(scroll_y),.layer_enable(layer_enable),.flip_screen(flip_screen),.overdraw(overdraw),
 .vram_select(video_select),.vram_address(video_address),.vram_data(video_data),.sprite_mem_address(sprite_video_address),.palette_address(palette_video_address),
 .sprite_mem_data(sprite_video_data),.palette_data(palette_video_data),.tile_rom_req(tile_rom_req),.tile_rom_ready(tile_rom_ready),.tile_rom_region(tile_rom_region),
 .tile_rom_address(tile_rom_address),.tile_rom_valid(tile_rom_valid),.tile_rom_data(tile_rom_data),.sprite_rom_req(sprite_rom_req),.sprite_rom_ready(sprite_rom_ready),
 .sprite_rom_address(sprite_rom_address),.sprite_rom_valid(sprite_rom_valid),.sprite_rom_data(sprite_rom_data),.cpu_vblank(cpu_vblank),
 .pixel_ce(pixel_ce),.hblank(hblank),.vblank(vblank),.hsync(hsync),.vsync(vsync),.visible(visible),.red(red),.green(green),.blue(blue),.late_lines(late_lines),.late_frames(late_frames));
endmodule




