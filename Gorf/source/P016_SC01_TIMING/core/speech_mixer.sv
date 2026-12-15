// SPDX-License-Identifier: BSD-3-Clause
// Generic signed saturating audio mixer; disabled output is bit-identical.
module speech_mixer(
 input wire enabled, running,
 input wire signed [15:0] base_pcm, voice_pcm,
 output wire signed [15:0] mixed_pcm
);
 wire signed [16:0] voice_scaled = $signed({voice_pcm[15],voice_pcm}) >>> 1;
 wire signed [16:0] total = {base_pcm[15],base_pcm} + voice_scaled;
 assign mixed_pcm = !running ? 16'sd0 :
   !enabled ? base_pcm :
   total > 17'sd32767 ? 16'sh7fff :
   total < -17'sd32768 ? 16'sh8000 : total[15:0];
endmodule
