// Generic same-domain PCM mixing + coherent asynchronous sample transport.
// Caller supplies channels and periodic sample_ce. Unaccepted samples are
// dropped rather than silently overwriting the active mailbox; overrun is sticky.
module bazset_pcm_sample_transport(
 input wire src_clk,dst_clk,async_reset,sample_ce,mute,
 input wire signed [15:0] channel0,channel1,channel2,channel3,
 output wire dst_valid,output wire signed [15:0] dst_pcm,
 input wire dst_ready,output reg overrun
);
 wire src_reset;
 bazset_reset_release reset_sync(src_clk,async_reset,src_reset);
 wire valid,ready;
 wire signed [15:0] pcm;
 bazset_pcm_mixer mixer(src_clk,src_reset,sample_ce,mute,
   channel0,channel1,channel2,channel3,pcm,valid);
 bazset_pcm_mailbox mailbox(src_clk,dst_clk,async_reset,valid,pcm,ready,
   dst_valid,dst_pcm,dst_ready);
 always @(posedge src_clk or posedge src_reset)begin
   if(src_reset)overrun<=0;
   else if(valid&&!ready)overrun<=1;
 end
endmodule
