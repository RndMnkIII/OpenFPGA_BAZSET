// Receiver-paced sample capture for continuous board PCM. One coherent sample
// per outgoing frame, not a lossless stream of all 40 MHz mixer values.
// reset is the shared async session/lock-failure flush; serializer release
// additionally waits two audio-clock edges. This is NOT a filter/resampler.
module pocket_audio_stream(
 input wire sys_clk, mclk, reset,
 input wire signed [15:0] board_l, board_r,
 output wire bclk, lrck, sdata
);
 wire audio_reset,src_ready,dst_valid,dst_ready;
 wire signed [15:0] dst_l,dst_r;
 pocket_reset_release release_audio(mclk,reset,audio_reset);
 // A continuously evolving waveform isn't a conventional valid/ready
 // producer. Offer only at ready, capturing the current pair on that edge.
 // Each destination frame acknowledgment requests the next sample.
 pocket_stereo_mailbox samples(
   .src_clk(sys_clk),.dst_clk(mclk),.reset(reset),
   .src_valid(src_ready),.src_ready(src_ready),
   .src_left(board_l),.src_right(board_r),
   .dst_valid(dst_valid),.dst_ready(dst_ready),
   .dst_left(dst_l),.dst_right(dst_r)
 );
 pocket_stereo_i2s serial_out(
   .mclk(mclk),.reset(audio_reset),
   .sample_valid(dst_valid),.sample_ready(dst_ready),
   .sample_left(dst_l),.sample_right(dst_r),
   .bclk(bclk),.lrck(lrck),.sdata(sdata)
 );
endmodule
