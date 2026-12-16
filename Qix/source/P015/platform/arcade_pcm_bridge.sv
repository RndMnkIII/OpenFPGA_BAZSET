// Generic coherent PCM crossing. Sample source is already current in sys_clk
// domain; source updates may be faster than audio output. Output samples held
// as paired 16-bit words; no asynchronous independent L/R sampling.
module arcade_pcm_bridge(
 input wire sys_clk,mclk,config_reset,audio_enable,
 input wire [15:0] pcm_l,pcm_r,
 output wire lrck,dac
);
 wire [31:0] sample_pair;
 arcade_av_mailbox #(.W(32)) sample_mail(
  .src_clk(sys_clk),.dst_clk(mclk),.reset(config_reset),
  .src_data({pcm_l,pcm_r}),.dst_data(sample_pair));
 wire mute_reset=config_reset||!audio_enable;
 (* async_reg="true" *) reg [1:0] release_sync=0;
 always @(posedge mclk or posedge mute_reset)
  if(mute_reset)release_sync<=0;else release_sync<={release_sync[0],1'b1};
 arcade_stereo_i2s serial(
  .mclk(mclk),.reset(!release_sync[1]),.pcm_l(sample_pair[31:16]),
  .pcm_r(sample_pair[15:0]),.lrck(lrck),.dac(dac));
endmodule
