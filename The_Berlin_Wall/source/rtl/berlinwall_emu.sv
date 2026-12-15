// SPDX-License-Identifier: GPL-3.0-only
// Berlin Wall BW-002 functional MiSTer FPGA emu carrier candidate.
// NO diagnostic/test RBF game bypass: this instance is the original
// FX68K game, original ROM0 through HPS, 8port physical SDRAM, genuine
// YM2149x2+OKI, BG15+VIEW2+VU002 native V3 output.
// Official MiSTer sys/ copied unchanged from owner's B.Rap V3 b05.
// Remains INTERNAL until Quartus proper PLL pinout+STA and real PVM tests.
// TODO v3.3 extended CRT four-axis OSD and proven clock PLL error/ranges.
// Do not put unimplemented geometry options on the OSD.
`default_nettype none
module emu (
 `include "sys/emu_ports.vh"
);
`include "build_id.v"

localparam CONF_STR = {
  "The Berlin Wall [BAZSET] - V3.3 WIP;;",
  "-;",
  "O[55:54],Aspect Ratio,Original 4:3,Full Screen,16:9;",
  "O[13],Service Mode,Off,On;",
  "-;",
  "R[12],Reset;",
  "-;",
  "J1,Dig,Fill,Mystery,Start,Coin,Pause;",
  "V,v",`BUILD_DATE
};
wire clk_sys,clk_sdram,clk_sdram_ps,pll_locked;
pll pll(
  .refclk(CLK_50M),.rst(1'b0),
  .outclk_0(clk_sdram),.outclk_1(clk_sys),
  .outclk_2(clk_sdram_ps),.locked(pll_locked));
wire[63:0]status;
wire[1:0]buttons;
wire forced_scandoubler,direct_video,ioctl_download,ioctl_wr,ioctl_wait;
wire[15:0]ioctl_index,ioctl_dout;
wire[26:0]ioctl_addr;
wire[15:0]joystick_0,joystick_1;
wire[21:0]gamma_bus;
hps_io #(.CONF_STR(CONF_STR),.WIDE(1)) u_official_mister_hps(
 .clk_sys(clk_sys),.HPS_BUS(HPS_BUS),.EXT_BUS(),
 .forced_scandoubler(forced_scandoubler),
 .gamma_bus(gamma_bus),.direct_video(direct_video),
 .status_menumask(16'd0),
 .ioctl_download(ioctl_download),.ioctl_index(ioctl_index),
 .ioctl_wr(ioctl_wr),.ioctl_addr(ioctl_addr),
 .ioctl_dout(ioctl_dout),.ioctl_wait(ioctl_wait),
 .joystick_0(joystick_0),.joystick_1(joystick_1),
 .status(status),.buttons(buttons));
wire reset_core = RESET || !pll_locked || status[12] || buttons[1];
wire pause_pressed=joystick_0[8]||joystick_1[8];
reg pause_d=0,paused=0;
always @(posedge clk_sys)begin
 if(reset_core)begin
   pause_d<=0;paused<=0;
 end else begin
   pause_d<=pause_pressed;
   if(pause_pressed&&!pause_d)paused<=~paused;
 end
end
wire[6:0]p1={
 joystick_0[6],joystick_0[5],joystick_0[4],
 joystick_0[0],joystick_0[1],joystick_0[2],joystick_0[3]};
wire[6:0]p2={
 joystick_1[6],joystick_1[5],joystick_1[4],
 joystick_1[0],joystick_1[1],joystick_1[2],joystick_1[3]};
wire[23:0]native_rgb,v33_rgb;
wire native_pix_valid,native_de,v33_ce,v33_de,v33_hs,v33_vs;
wire[7:0]native_x,native_y,v33_vpos;
wire[8:0]v33_hpos;
wire signed[15:0]game_audio;
wire[15:0]sprite_overrun,bg15_overrun;
wire rom_loaded,loader_overflow;
berlinwall_mister_game_soc #(
 .SYS_HZ(47185920),.SDR_AW(25)
) u_original_berlinwall(
 .clk_sys(clk_sys),.clk_sdram_fast(clk_sdram),
 .clk_sdram_ps(clk_sdram_ps),.pll_locked(pll_locked),
 .core_reset(reset_core),.paused(paused),
 .sdram_capture_delay(2'd0),
 .ioctl_download(ioctl_download),.ioctl_wr(ioctl_wr),
 .ioctl_index(ioctl_index),.ioctl_dout(ioctl_dout),
 .ioctl_addr(ioctl_addr),.ioctl_wait(ioctl_wait),
 .loader_overflow(loader_overflow),.rom_loaded(rom_loaded),
 .player1_pressed(p1),.player2_pressed(p2),
 .start1(joystick_0[11]),.start2(joystick_1[11]),
 .coin1(joystick_0[10]),.coin2(joystick_1[10]),
 .service_dip(status[13]),.tilt(1'b0),.service1(1'b0),
 .dip1(8'hff),.dip2(8'hff),
 .pixel_valid(native_pix_valid),.pixel_de(native_de),
 .pixel_x(native_x),.pixel_y(native_y),
 .pixel_rgb(native_rgb),
 .v33_ce(v33_ce),.v33_de(v33_de),
 .v33_hs(v33_hs),.v33_vs(v33_vs),
 .v33_rgb(v33_rgb),.v33_hpos(v33_hpos),
 .v33_vpos(v33_vpos),
 .mono_audio(game_audio),.sprite_overruns(sprite_overrun),
 .bg15_overruns(bg15_overrun),
 .SDRAM_CLK(SDRAM_CLK),.SDRAM_CKE(SDRAM_CKE),
 .SDRAM_nCS(SDRAM_nCS),.SDRAM_nRAS(SDRAM_nRAS),
 .SDRAM_nCAS(SDRAM_nCAS),.SDRAM_nWE(SDRAM_nWE),
 .SDRAM_BA(SDRAM_BA),.SDRAM_A(SDRAM_A),
 .SDRAM_DQML(SDRAM_DQML),.SDRAM_DQMH(SDRAM_DQMH),
 .SDRAM_DQ(SDRAM_DQ));
assign CLK_VIDEO=clk_sys;
assign CE_PIXEL=v33_ce;
wire[1:0]aspect=status[55:54];
assign VIDEO_ARX = (aspect == 2'd1) ? 13'd0 : ((aspect == 2'd2) ? 13'd16 : 13'd4);
assign VIDEO_ARY = (aspect == 2'd1) ? 13'd0 : ((aspect == 2'd2) ? 13'd9 : 13'd3);
assign VGA_R=v33_de?v33_rgb[23:16]:8'd0;
assign VGA_G=v33_de?v33_rgb[15:8]:8'd0;
assign VGA_B=v33_de?v33_rgb[7:0]:8'd0;
assign VGA_HS=v33_hs;
assign VGA_VS=v33_vs;
assign VGA_DE=v33_de;
assign VGA_F1=0;
assign VGA_SL=2'd0;
assign VGA_SCALER=forced_scandoubler;
assign VGA_DISABLE=0;
assign HDMI_FREEZE=0;
assign HDMI_BLACKOUT=0;
assign HDMI_BOB_DEINT=0;
assign AUDIO_L=game_audio;
assign AUDIO_R=game_audio;
assign AUDIO_S=1'b1;
assign AUDIO_MIX=2'd0;
assign LED_USER=ioctl_download;
assign LED_DISK=2'b00;
assign LED_POWER=2'b00;
assign BUTTONS=2'b00;
assign ADC_BUS='z;
assign {SD_SCK,SD_MOSI,SD_CS}='z;
assign USER_OUT='1;
assign {UART_RTS,UART_TXD,UART_DTR}=3'b000;
assign DDRAM_CLK=clk_sys;
assign DDRAM_BURSTCNT=0;
assign DDRAM_ADDR=0;
assign DDRAM_DIN=0;
assign DDRAM_BE=0;
assign DDRAM_RD=0;
assign DDRAM_WE=0;
endmodule
`default_nettype wire
