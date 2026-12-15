// SPDX-License-Identifier: GPL-3.0-or-later
// Pocket-side adapter for the user's existing GPL Irem M77 hardware RTL.
// The emulated board receives active-low cabinet controls and native timing.
// No game ROM, artwork, translation, or high-score contents.
module m77_native_board(
 input wire clk,reset,run,
 input wire [5:0] p1_n,p2_n,input wire [3:0] start_n,coin_n,
 input wire service_n,pause_n,input wire [15:0] dips,
 output wire [4:0] red,green,blue,
 output wire h_active,v_active,hs,vs,pixel_ce,
 output wire signed [15:0] fm_l,fm_r,output wire signed [7:0] pcm,
 output wire mem_req,output wire [17:0] mem_word_addr,
 input wire mem_accept,mem_rvalid,input wire [31:0] mem_rdata,
 output wire mem_idle,range_error,
 input wire tile_load_clk,tile_load_valid,input wire [31:0] tile_load_index,tile_load_data
);
 wire board_reset=reset||!run;
 wire pixel2_ce,cpu_ce,fm_ce,clock_cpu_ce,clock_fm_ce;
 m77_clock_en clocking_en(clk,board_reset,pixel_ce,pixel2_ce,clock_cpu_ce,clock_fm_ce);
 assign cpu_ce=clock_cpu_ce&&pause_n; assign fm_ce=clock_fm_ce&&pause_n;
 wire [17:0] main_addr;
 wire [15:0] snd_addr,pcm_addr,tile_addr;
 wire [16:0] obj_addr;
 wire main_cs,snd_cs,pcm_cs,tile_cs,obj_cs;
 wire main_ok,snd_ok,pcm_ok,tile_ok,obj_ok;
 wire [7:0] main_data,snd_data,pcm_data;
 wire [31:0] tile_data,obj_data;
 wire remote_range_error;
 m77_local_tile_rom tile_rom(tile_load_clk,tile_load_valid,tile_load_index,tile_load_data,clk,run&&!reset,tile_cs,tile_addr,tile_ok,tile_data);
 assign range_error=remote_range_error||(run&&tile_cs&&tile_addr[15]);
 m77_rom_ports ports(clk,reset,run,main_cs,main_addr,main_ok,main_data,
  snd_cs,snd_addr,snd_ok,snd_data,pcm_cs,pcm_addr,pcm_ok,pcm_data,
  1'b0,tile_addr,,,obj_cs,obj_addr,obj_ok,obj_data,
  mem_req,mem_word_addr,mem_accept,mem_rvalid,mem_rdata,mem_idle,remote_range_error);
 wire [11:0] vram_addr;
 wire [9:0] pal_addr;
 wire [7:0] main_dout,scr_dout,vram_dout,pal_cpu_dout,pal_dout;
 wire scr_we,pal_we;
 jtframe_dual_ram #(.AW(12)) vram(
  .clk0(clk),.addr0(vram_addr),.data0(8'd0),.we0(1'b0),.q0(vram_dout),
  .clk1(clk),.addr1(main_addr[11:0]),.data1(main_dout),.we1(scr_we&&!board_reset),.q1(scr_dout));
 jtframe_dual_ram #(.AW(10)) palette(
  .clk0(clk),.addr0(pal_addr),.data0(8'd0),.we0(1'b0),.q0(pal_dout),
  .clk1(clk),.addr1(main_addr[9:0]),.data1(main_dout),.we1(pal_we&&!board_reset),.q1(pal_cpu_dout));
 jtkick_game board(
  .rst(board_reset),.clk(clk),.rst24(board_reset),.clk24(clk),
  .rst96(board_reset),.clk96(clk),
  .pxl2_cen(pixel2_ce),.pxl_cen(pixel_ce),.cpu_cen(cpu_ce),.fm_cen(fm_ce),
  .red(red),.green(green),.blue(blue),.LHBL(h_active),.LVBL(),.pocket_vactive(v_active),.HS(hs),.VS(vs),
  .cab_1p(start_n),.coin(coin_n),.joystick1(p1_n),.joystick2(p2_n),
  .joystick3(6'h3f),.joystick4(6'h3f),.dial_x(2'd0),.dial_y(2'd0),
  .joyana_l1(16'd0),.joyana_l2(16'd0),.joyana_l3(16'd0),.joyana_l4(16'd0),
  .joyana_r1(16'd0),.joyana_r2(16'd0),.joyana_r3(16'd0),.joyana_r4(16'd0),
  .snd_en(6'h3f),.snd_vol(8'hff),.status(32'h00800000),.dipsw({16'hffff,dips}),
  .dip_pause(pause_n),.dip_test(1'b1),.service(service_n),.tilt(1'b1),.dip_flip(),.dip_fxlevel(2'b00),
  .gfx_en(4'hf),.debug_bus(8'd0),.debug_view(),
  .pcm(pcm),.fm_l(fm_l),.fm_r(fm_r),
  .prog_addr(22'd0),.prog_data(8'd0),.prog_we(1'b0),.prog_ba(2'd0),.ioctl_addr(26'd0),
  .prom_we(1'b0),.ioctl_ram(1'b0),.ioctl_cart(1'b0),
  .pal_dout(pal_dout),.pal1_dout(pal_cpu_dout),.vram_addr(vram_addr),.vram_dout(vram_dout),
  .main_dout(main_dout),.scr1_dout(scr_dout),.pal_addr(pal_addr),.scr1_we(scr_we),.pal1_we(pal_we),
  .main_addr(main_addr),.main_cs(main_cs),.main_data(main_data),.main_ok(main_ok),
  .snd_addr(snd_addr),.snd_cs(snd_cs),.snd_data(snd_data),.snd_ok(snd_ok),
  .pcm_addr(pcm_addr),.pcm_cs(pcm_cs),.pcm_data(pcm_data),.pcm_ok(pcm_ok),
  .scr1_addr(tile_addr),.scr1_cs(tile_cs),.scr1_data(tile_data),.scr1_ok(tile_ok),
  .obj_addr(obj_addr),.obj_cs(obj_cs),.obj_data(obj_data),.obj_ok(obj_ok));
endmodule



