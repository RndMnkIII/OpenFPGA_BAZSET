// External-clock MiSTer-facing hardware adapter. No game bytes included.
// Parent emu/PLL supplies qualified sys, memory and memory-pin clocks.
module mug_mister_adapter #(
 parameter integer LEN0=0,LEN2=0,LEN3=0,LEN4=0,LEN5=0,
 parameter integer SYS_HZ=62880000,PIXEL_HZ=6288000,MEM_HZ=125760000,
 parameter integer POWERUP=25152,CL=3,T_RCD=3,T_RAS=6,T_RP=3,T_RC=9,
 parameter integer T_WR=3,T_RTP=2,T_RFC=10,T_MRD=2,REFRESH_MAX=900,
 parameter bit SHORT_PRE=1,CHECK_CLOCK_PLAN=0
)(
 input logic clk,mem_clk,rst,mute,
 inout wire [45:0] HPS_BUS,
 input logic [7:0] sw1_n,sw2_n,
 output logic CLK_VIDEO,CE_PIXEL,
 output logic [7:0] VGA_R,VGA_G,VGA_B,
 output logic VGA_HS,VGA_VS,VGA_DE,VGA_HB,VGA_VB,
 output logic signed [15:0] AUDIO_L,AUDIO_R,
 output logic direct_video,forced_scandoubler,
 output logic [1:0] buttons,
 output logic [127:0] status,
 output logic started,boot_fault,backend_fault,
 output wire [5711:0] diag_pages,
 output logic sd_cke,sd_ncs,sd_nras,sd_ncas,sd_nwe,
 output logic [12:0] sd_a,
 output logic [1:0] sd_ba,sd_dqm,
 output logic [15:0] dq_out,
 output logic dq_oe,
 input logic [15:0] dq_in
);
 localparam CONF_STR={
  "Mug Smashers;;",
  "P1,Video Settings;",
  "P2,Game Settings;",
  "P1O[19:18],Aspect Ratio,Original,Full Screen,1:1,16:9;",
  "P1O[21:20],Scaling,Normal,V Integer,HV Integer;",
  "P1O[23:22],Scanlines,Off,25%,50%,75%;",
  "P1O[26:24],HDMI H Size,Normal,Squash 6%,Squash 12%,Stretch 6%,Stretch 12%;",
  "P1O[29:27],HDMI V Size,Normal,Squash 6%,Squash 12%,Stretch 6%,Stretch 12%;",
  "P1O[6],CRT Adjust,Off,On;",
  "P1O[9:7],CRT H Position,0,+4,+8,+16,-4,-8,-16;",
  "P1O[12:10],CRT V Position,0,+1,+4,+8,-1,-2;",
  "P1O[15:13],CRT H Border Trim,0,2,4,6,8,10,12,14;",
  "P1O[17:16],CRT V Border Trim,0,2,4,6;",
  "P2O[5],Sound,On,Mute;",
  "J1,Punch,Jump,Kick,Start,Coin;"
 };
 logic [31:0] joy0,joy1;
 logic host_download,host_wr,hps_wait;
 logic [15:0] host_index;
 logic [26:0] host_addr;
 logic [7:0] host_data;
 wire [21:0] gamma;
 wire [35:0] ext;
 assign ext[32]=0;
 wire [31:0] sd_lba[0:0];
 wire [5:0] sd_blk_cnt[0:0];
 wire [7:0] sd_buff_din[0:0];
 assign sd_lba[0]=0;assign sd_blk_cnt[0]=0;assign sd_buff_din[0]=0;
 hps_io #(.CONF_STR(CONF_STR),.CONF_STR_BRAM(1),.WIDE(0)) hps(
  .clk_sys(clk),.HPS_BUS,.joystick_0(joy0),.joystick_1(joy1),
  .joystick_0_rumble(16'd0),.joystick_1_rumble(16'd0),.joystick_2_rumble(16'd0),
  .joystick_3_rumble(16'd0),.joystick_4_rumble(16'd0),.joystick_5_rumble(16'd0),
  .ps2_kbd_clk_in(1'b1),.ps2_kbd_data_in(1'b1),.ps2_kbd_led_status(3'd0),.ps2_kbd_led_use(3'd0),
  .ps2_mouse_clk_in(1'b1),.ps2_mouse_data_in(1'b1),
  .buttons,.forced_scandoubler,.direct_video,.video_rotated(1'b0),.new_vmode(1'b0),.gamma_bus(gamma),
  .status,.status_in(128'd0),.status_set(1'b0),.status_menumask(16'd0),.info_req(1'b0),.info(8'd0),
  .sd_lba,.sd_blk_cnt,.sd_rd(1'b0),.sd_wr(1'b0),.sd_buff_din,
  .ioctl_download(host_download),.ioctl_index(host_index),.ioctl_wr(host_wr),.ioctl_addr(host_addr),
  .ioctl_dout(host_data),.ioctl_upload_req(1'b0),.ioctl_upload_index(8'd0),.ioctl_din(8'd0),
  .ioctl_wait(hps_wait),.EXT_BUS(ext));
 // MiSTer direction bits: right,left,down,up -> board right,left,up,down.
 wire [7:0] p1={joy0[7:4],joy0[2],joy0[3],joy0[1:0]};
 wire [7:0] p2={joy1[7:4],joy1[2],joy1[3],joy1[1:0]};
 wire [1:0] coin={joy1[8],joy0[8]};
 wire [23:0] rgb;
 assign CLK_VIDEO=clk;assign {VGA_R,VGA_G,VGA_B}=rgb;
 mug_sdram_platform #(.LEN0(LEN0),.LEN2(LEN2),.LEN3(LEN3),.LEN4(LEN4),.LEN5(LEN5),
  .SYS_HZ(SYS_HZ),.PIXEL_HZ(PIXEL_HZ),.MEM_HZ(MEM_HZ),.CHECK_CLOCK_PLAN(CHECK_CLOCK_PLAN),
  .CONTINUOUS_RASTER(1),.POWERUP(POWERUP),.CL(CL),.T_RCD(T_RCD),.T_RAS(T_RAS),.T_RP(T_RP),
  .T_RC(T_RC),.T_WR(T_WR),.T_RTP(T_RTP),.T_RFC(T_RFC),.T_MRD(T_MRD),.REFRESH_MAX(REFRESH_MAX),.SHORT_PRE(SHORT_PRE)) platform(
  .clk,.mem_clk,.rst,.backend_operational(),.backend_fault,
  .host_download,.host_wr,.host_index,.host_addr,.host_data,.host_wait(),.hps_wait,.started,.boot_fault,
  .p1,.p2,.sw1_n,.sw2_n,.coin,.mute,
  .sd_cke,.sd_ncs,.sd_nras,.sd_ncas,.sd_nwe,.sd_a,.sd_ba,.sd_dqm,.dq_out,.dq_oe,.dq_in,
  .video_valid(CE_PIXEL),.video_active(VGA_DE),.video_hsync(VGA_HS),.video_vsync(VGA_VS),.video_hblank(VGA_HB),.video_vblank(VGA_VB),.video_rgb(rgb),
  .audio_l(AUDIO_L),.audio_r(AUDIO_R),.audio_sample_ce(),.underflow_count(),.sample_late(),
  .video_protocol_error(),.invalid_index(),.memory_invalid(),.diag_pages);
endmodule
