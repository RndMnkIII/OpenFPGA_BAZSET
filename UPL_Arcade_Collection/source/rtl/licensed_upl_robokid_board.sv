// SPDX-License-Identifier: BSD-3-Clause
// Independent PCB-side composition. This is not the Pocket bridge.
module licensed_upl_robokid_board #(parameter DEDICATED_VIDEO_PORTS=0, parameter [1:0] BOARD_PROFILE=2, parameter DYNAMIC_PROFILE=0)(
 input wire [1:0] board_profile,
 input wire clk,reset,vblank,main_wait_n,sound_wait_n,
 input wire [7:0] keycoin,pad1,pad2,dip1,dip2,
 output wire main_rom_request,
 output wire [18:0] main_rom_address,
 input wire [7:0] main_rom_data,
 output wire sound_rom_request,
 output wire [17:0] sound_rom_address,
 input wire [7:0] sound_rom_data,
 input wire [2:0] video_select,
 input wire [12:0] video_address,
 output wire [15:0] video_data,
 input wire [10:0] sprite_video_address,palette_video_address,
 output wire [15:0] sprite_video_data,palette_video_data,
 output wire [47:0] scroll_x,scroll_y,
 output wire [2:0] layer_enable,
 output wire flip_screen,overdraw,
 output wire signed [15:0] audio,
 output wire audio_ce,
 output wire [7:0] sound_command,
 output wire sound_command_valid,sound_reset,
 output wire main_irq_ack,main_write,main_read,
 output wire [15:0] main_bus_address,sound_bus_address,
 output wire [7:0] main_bus_data,sound_bus_data,main_route,rom_bank,
 output wire sound_latch_read,ym0_write,ym1_write
);
 wire main_cpu_ce;
 wire main_halt,sound_cpu_read,sound_cpu_write;
 licensed_upl_clock_ce #(.TARGET_HZ(6000000)) main_clock(clk,reset,main_cpu_ce);
 licensed_upl_robokid_main #(.DEDICATED_VIDEO_PORTS(DEDICATED_VIDEO_PORTS),.BOARD_PROFILE(BOARD_PROFILE),.DYNAMIC_PROFILE(DYNAMIC_PROFILE)) main_cpu(.board_profile(board_profile),.clk(clk),.reset(reset),.cpu_ce(main_cpu_ce),.rom_wait_n(main_wait_n),.vblank(vblank),
 .keycoin(keycoin),.pad1(pad1),.pad2(pad2),.dip1(dip1),.dip2(dip2),.rom_request(main_rom_request),.rom_address(main_rom_address),.rom_data(main_rom_data),
 .video_select(video_select),.video_address(video_address),.video_data(video_data),.sprite_video_address(sprite_video_address),.palette_video_address(palette_video_address),.sprite_video_data(sprite_video_data),.palette_video_data(palette_video_data),.scroll_x(scroll_x),.scroll_y(scroll_y),.layer_enable(layer_enable),
 .sound_reset(sound_reset),.flip_screen(flip_screen),.overdraw(overdraw),.sound_command_valid(sound_command_valid),.sound_command(sound_command),
 .cpu_address(main_bus_address),.cpu_data_out(main_bus_data),.cpu_read(main_read),.cpu_write(main_write),.cpu_irq_ack(main_irq_ack),.cpu_halt(main_halt),.cpu_route(main_route),.rom_bank(rom_bank));
 wire [1:0] active_profile=DYNAMIC_PROFILE?board_profile:BOARD_PROFILE;
 licensed_upl_robokid_sound sound_cpu(.profile(active_profile),.clk(clk),.reset(reset),.sound_reset(sound_reset),.rom_wait_n(sound_wait_n),
 .sound_latch(sound_command),.rom_request(sound_rom_request),.rom_address(sound_rom_address),.rom_data(sound_rom_data),
 .audio(audio),.audio_ce(audio_ce),.cpu_address(sound_bus_address),.cpu_data_out(sound_bus_data),
 .cpu_rom_read(sound_cpu_read),.cpu_ram_write(sound_cpu_write),.ym0_write(ym0_write),.ym1_write(ym1_write),.latch_read(sound_latch_read));
endmodule






