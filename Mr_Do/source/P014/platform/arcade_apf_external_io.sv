// APF-facing native hardware adapter with injected platform clocks.
// This module has only framework-facing IO, not target-specific pins or PLL.
// No game content is provided. LOAD_BYTES is a synthetic fixture unless manifest-verified.
module arcade_apf_external_io #(parameter integer LOAD_BYTES=8, parameter CHECK_CRC=0, parameter [31:0] EXPECTED_CRC=0, parameter integer ACTIVE_LIMIT=0, FRAME_INSET=0)(
 input wire host_clk,master_clk,sys_clk,audio_mclk,por,clock_locked,host_reset_n,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 input wire [31:0] bridge_addr,bridge_data,input wire bridge_wr,allcomplete,
 input wire [31:0] pad1,pad2,input wire menu_active,
 output wire boot_done,setup_done,error,slot_ack,slot_ok,
 output wire [23:0] video_rgb,output wire video_de,video_hs,video_vs,video_rgb_clock,video_rgb_clock_90,
 output wire audio_lrck,audio_dac,output wire game_reset);
 wire [23:0] rgb;
 wire de,hs,vs,pixel;
 wire [15:0] pcm,pcm_audio;
 wire av_reset=por||!clock_locked;
 arcade_apf_native_adapter #(.LOAD_BYTES(LOAD_BYTES),.CHECK_CRC(CHECK_CRC),.EXPECTED_CRC(EXPECTED_CRC)) native_io(host_clk,master_clk,sys_clk,por,clock_locked,host_reset_n,slot_req,slot_id,slot_size,bridge_addr,bridge_data,bridge_wr,allcomplete,pad1,pad2,menu_active,boot_done,setup_done,error,slot_ack,slot_ok,rgb,de,hs,vs,pixel,pcm,game_reset);
 arcade_apf_video_phase #(.ACTIVE_LIMIT(ACTIVE_LIMIT),.FRAME_INSET(FRAME_INSET)) video_io(master_clk,pixel,av_reset,rgb,de&&!game_reset,hs,vs,video_rgb_clock,video_rgb_clock_90,video_rgb,video_de,video_hs,video_vs);
 arcade_platform_mailbox #(.W(16)) audio_cdc(.src_clk(sys_clk),.dst_clk(audio_mclk),.reset(av_reset),.src_data(game_reset?16'd0:pcm),.dst_data(pcm_audio));
 wire audio_reset;
 arcade_reset_release audio_gate(audio_mclk,av_reset,!game_reset,audio_reset);
 arcade_platform_i2s audio_io(audio_mclk,audio_reset,pcm_audio,audio_lrck,audio_dac);
endmodule


