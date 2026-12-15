// SPDX-License-Identifier: BSD-3-Clause
// Board-facing single ROM transport. The Pocket host/SDRAM bridge will drive
// reset, controls and the aligned read handshake; no game ROM embedded.
module licensed_upl_robokid_transport_top(
 input wire [1:0] board_profile,
 input wire clk,reset,
 input wire [7:0] keycoin,pad1,pad2,dip1,dip2,
 output wire mem_req,
 input wire mem_ready,
 output wire [21:0] mem_addr,
 input wire mem_valid,
 input wire [31:0] mem_data,
 output wire pixel_ce,hblank,vblank,hsync,vsync,visible,
 output wire [7:0] red,green,blue,
 output wire signed [15:0] audio,
 output wire audio_ce,
 output wire [15:0] late_lines,late_frames
);
 wire main_rom_request,sound_rom_request,tile_rom_req,sprite_rom_req;
 wire [18:0] main_rom_address,tile_rom_address,sprite_rom_address;
 wire [17:0] sound_rom_address;
 wire [7:0] main_rom_data,sound_rom_data; wire [31:0] sprite_rom_data;
 wire [1:0] tile_rom_region;
 wire tile_rom_ready,sprite_rom_ready,tile_rom_valid,sprite_rom_valid;
 wire main_wait_n,sound_wait_n;
 wire [31:0] tile_rom_data;
 wire sound_command_valid,sound_reset,main_irq_ack,main_write,main_read,sound_latch_read,ym0_write,ym1_write;
 wire [7:0] sound_command,main_bus_data,sound_bus_data,main_route,rom_bank;
 wire [15:0] main_bus_address,sound_bus_address;
 licensed_upl_robokid_complete #(.DYNAMIC_PROFILE(1)) board(.*);
 licensed_upl_robokid_rom_mux mux(.clk(clk),.reset(reset),.main_req(main_rom_request),.sound_req(sound_rom_request),
 .main_addr(main_rom_address),.sound_addr(sound_rom_address),.main_wait_n(main_wait_n),.sound_wait_n(sound_wait_n),
 .main_data(main_rom_data),.sound_data(sound_rom_data),.tile_req(tile_rom_req),.sprite_req(sprite_rom_req),
 .tile_region(tile_rom_region),.tile_addr(tile_rom_address),.sprite_addr(sprite_rom_address),.tile_ready(tile_rom_ready),
 .sprite_ready(sprite_rom_ready),.tile_valid(tile_rom_valid),.sprite_valid(sprite_rom_valid),.tile_data(tile_rom_data),
 .sprite_data(sprite_rom_data),.mem_req(mem_req),.mem_ready(mem_ready),.mem_addr(mem_addr),.mem_valid(mem_valid),.mem_data(mem_data));
endmodule


