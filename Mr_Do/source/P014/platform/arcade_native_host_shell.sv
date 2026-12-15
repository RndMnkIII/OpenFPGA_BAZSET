// Host-neutral integration of the existing licensed HDL through a generic platform seam.
// Simulation candidate. No game ROMs or artwork are included.
module arcade_native_host_shell #(parameter integer LOAD_BYTES=8, parameter CHECK_CRC=0, parameter [31:0] EXPECTED_CRC=0)(
 input wire host_clk, master_clk, sys_clk, power_reset,
 input wire [31:0] host_addr,host_data,input wire host_wr,host_complete,
 input wire [15:0] joystick_0,joystick_1,
 input wire menu_active,soft_reset,
 output wire [23:0] video_rgb,output wire video_de,video_hsync,video_vsync,video_pixel_clock,
 output wire [15:0] audio_pcm,
 output wire loaded,failed,game_reset
);
 wire c10,c5,c8,c4;
 wire we;
 wire [26:0] wa;
 wire [7:0] wd;
 wire boot_reset, rom_loaded;
 // Restore the original host-delivered DIP banks before exposing setup_done.
 // DSW1 DF: easy, rack test OFF, upright, 3 lives; DSW2 FF: 1 coin/credit.
 // Bank 2 bit 0: flip OFF. Remaining banks are unused.
 reg [7:0] dip_step=0;
 wire dip_write=rom_loaded && !failed && dip_step<8;
 always @(posedge sys_clk or posedge power_reset)
   if(power_reset) dip_step<=0;
   else if(rom_loaded && !failed && dip_step<64) dip_step<=dip_step+1'b1;
 wire [7:0] dip_value=(dip_step==0)?8'hDF:(dip_step==1)?8'hFF:8'h00;
 assign loaded=rom_loaded && dip_step==64 && !failed;
 wire [11:0] rgb;
 wire hb,vb;
 wire [15:0] pcm_l,pcm_r;
 wire pcm_signed;
 arcade_clock_divider clkdiv(master_clk,power_reset,c10,c5,c8,c4);
 arcade_apf_boot_guard #(.BYTES(LOAD_BYTES),.CHECK_CRC(CHECK_CRC),.EXPECTED_CRC(EXPECTED_CRC)) loader(host_clk,sys_clk,power_reset,host_addr,host_data,host_wr,host_complete,we,wa,wd,boot_reset,rom_loaded,failed);
 assign game_reset=power_reset||boot_reset||!loaded||soft_reset;
 licensed_arcade_native model(
 .clk_sys(sys_clk),.clk_5M(c5),.clk_10M(c10),.clk_4M(c4),.clk_8M(c8),
 .RESET(game_reset),.OSD_STATUS(menu_active),.status(32'b0),.buttons(2'b0),
 .joystick_0(joystick_0),.joystick_1(joystick_1),
 .ioctl_download(boot_reset&&!power_reset),.ioctl_upload(1'b0),.ioctl_wr(we||dip_write),
 .ioctl_index(dip_write?8'd254:8'd0),.ioctl_addr(dip_write?{22'd0,dip_step[2:0]}:wa[24:0]),.ioctl_dout(dip_write?dip_value:wd),.ioctl_din(),.ioctl_upload_req(),
 .native_rgb(rgb),.native_hblank(hb),.native_vblank(vb),.native_hsync(video_hsync),.native_vsync(video_vsync),.native_pixel_clock(video_pixel_clock),
 .AUDIO_L(pcm_l),.AUDIO_R(pcm_r),.AUDIO_S(pcm_signed));
 arcade_av_boundary av(rgb[11:8],rgb[7:4],rgb[3:0],hb,vb,pcm_l,game_reset,video_rgb,video_de,audio_pcm);
endmodule



