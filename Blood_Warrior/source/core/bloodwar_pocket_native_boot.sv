// Modified 2026-12-10 by Javier (RndMnkIII): Passes blanking signals through to the Analogizer video path. Analogizer support only; core logic unchanged. See Analogizer.md.
// Board-neutral GP2 native boot integration, NOT Pocket APF or a memory PHY.
// Host must issue begin_load only while begin_ready and obey word ready/valid.
// A platform reset or lost SDRAM/PLL epoch discards the stream.
module bloodwar_pocket_native_boot(
 input wire clk_sys,clk_sdram,pll_locked,platform_reset,host_play_enable,
 output wire wram_req,wram_write,
 output wire [15:0] wram_addr,
 output wire [15:0] wram_din,
 output wire [1:0] wram_be,
 input wire wram_busy,wram_ack,
 input wire [15:0] wram_q,
 output wire hardware_ready,
 input wire [127:0] status,
 input wire [1:0] buttons,
 input wire [15:0] joystick_0,joystick_1,joystick_2,
 input wire begin_load,
 input wire [31:0] asset_bytes,
 input wire in_valid,in_last,abort_load,
 input wire [15:0] in_word,
 output wire begin_ready,in_ready,transfer_complete,transfer_failed,play_ready,
 output wire SDRAM_CKE,SDRAM_nCS,SDRAM_nRAS,SDRAM_nCAS,SDRAM_nWE,
 output wire [1:0] SDRAM_BA,
 output wire [12:0] SDRAM_A,
 output wire SDRAM_DQMH,SDRAM_DQML,
 input wire [15:0] SDRAM_DQ_IN,
 output wire [15:0] SDRAM_DQ_OUT,
 output wire SDRAM_DQ_OE,
 output wire video_ce,video_hs,video_vs,video_de,
 output wire video_hblank,video_vblank, // Analogizer export
 output wire [23:0] video_rgb,
 output wire [15:0] audio_l,audio_r
);
 wire host_ready,game_ready,rom_loaded,load_error,stream_busy;
 wire stream_reset=platform_reset||!host_ready;
 wire ioctl_wait,download,wr;
 wire [15:0] index,dout;
 wire [26:0] addr;
 wire failed,complete;
 wire [23:0] native_rgb;
 wire [15:0] native_audio_l,native_audio_r;
 assign hardware_ready=host_ready&&!platform_reset;
 assign begin_ready=!stream_reset&&!stream_busy&&!failed&&!complete;
 assign transfer_complete=complete&&!stream_reset;
 assign transfer_failed=failed||load_error;
 assign play_ready=transfer_complete&&rom_loaded&&game_ready&&!transfer_failed;
 assign video_rgb=(play_ready&&host_play_enable)?native_rgb:24'd0;
 assign audio_l=(play_ready&&host_play_enable)?native_audio_l:16'd0;
 assign audio_r=(play_ready&&host_play_enable)?native_audio_r:16'd0;
 bloodwar_pocket_rom_stream stream(
  .clk(clk_sys),.reset(stream_reset),.begin_load(begin_load&&begin_ready),.asset_bytes(asset_bytes),
  .in_valid(in_valid),.in_word(in_word),.in_last(in_last),.abort_load(abort_load),
  .in_ready(in_ready),.busy(stream_busy),.complete(complete),.failed(failed),
  .ioctl_wait(ioctl_wait),.ioctl_download(download),.ioctl_wr(wr),.ioctl_addr(addr),.ioctl_dout(dout),
  .rom_loaded(rom_loaded),.load_error(load_error));

 bloodwar_pocket_game game(
  .clk_sys(clk_sys),.clk_sdram(clk_sdram),.pll_locked(pll_locked),
 .wram_req(wram_req),.wram_write(wram_write),.wram_addr(wram_addr),.wram_din(wram_din),.wram_be(wram_be),
 .wram_busy(wram_busy),.wram_ack(wram_ack),.wram_q(wram_q),
  .RESET(platform_reset||!host_play_enable||!transfer_complete||failed||!host_ready),
  .buttons(buttons),.joystick_0(joystick_0),.joystick_1(joystick_1),
  .ioctl_download(download),.ioctl_wr(wr),.ioctl_dout(dout),.ioctl_addr(addr),.ioctl_wait(ioctl_wait),
  .game_ready(game_ready),.rom_loaded(rom_loaded),.load_error(load_error),.host_ready(host_ready),
  .SDRAM_CKE(SDRAM_CKE),.SDRAM_nCS(SDRAM_nCS),.SDRAM_nRAS(SDRAM_nRAS),
  .SDRAM_nCAS(SDRAM_nCAS),.SDRAM_nWE(SDRAM_nWE),.SDRAM_BA(SDRAM_BA),.SDRAM_A(SDRAM_A),
  .SDRAM_DQMH(SDRAM_DQMH),.SDRAM_DQML(SDRAM_DQML),.SDRAM_DQ_IN(SDRAM_DQ_IN),
  .SDRAM_DQ_OUT(SDRAM_DQ_OUT),.SDRAM_DQ_OE(SDRAM_DQ_OE),
  .video_ce(video_ce),.video_hs(video_hs),.video_vs(video_vs),.video_de(video_de),
  .video_hblank(video_hblank),.video_vblank(video_vblank),
  .video_rgb(native_rgb),.AUDIO_L(native_audio_l),.AUDIO_R(native_audio_r)
 );
endmodule
