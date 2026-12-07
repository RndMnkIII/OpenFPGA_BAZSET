// Copyright (c) 2026 BAZSET T264 Original World independent FM+ADPCM
// Signed 16-bit stereo mono output. Source MAME TAD toki.cpp both
// YM3812 and OKIM6295 routed mono with gain1.0. This digital 1:1 sum
// is only a candidate; MAME analogue/center clipping and output
// resampler phase are unverified. Arithmetic saturates; never wrap.
module toki_world_opl2_oki_mono_mixer_T264_ctx(input wire context_capture,context_restore,context_reset,

 input wire signed [15:0] fm_pcm,
 input wire signed [15:0] oki_pcm,
 output wire signed [15:0] mixed_pcm,
 output wire peak_clip
);
 wire signed [16:0] total=
  $signed({fm_pcm[15],fm_pcm}) + $signed({oki_pcm[15],oki_pcm});
 assign peak_clip=(total>17'sd32767)||(total< -17'sd32768);
 assign mixed_pcm=
   total>17'sd32767 ? 16'sh7fff :
   total< -17'sd32768 ? -16'sd32768 :
   total[15:0];
endmodule
