module bazset_p005_audio_interface(
 input wire sys_clk,audio_clk,async_reset,pixel_ce,mute,
 input wire [3:0] lfo,input wire [7:0] sound,pitch,
 input wire ay_select,ay_mute,input wire [11:0] ay_a0,ay_b0,ay_c0,ay_a1,ay_b1,ay_c1,
 input wire konami_select,input wire signed [15:0] konami_pcm,
 output wire timer_ce,sample_ce,output wire [3:0] timer_stages,
 output wire noise,output wire pcm_valid,output wire signed [15:0] pcm,
 input wire pcm_ready,output wire overrun,input wire speech_select,input wire [11:0] ay_a2,ay_b2,ay_c2,input wire signed [15:0] speech_pcm,input wire speech_pcm_valid,input wire checkman_mix,input wire kingball_mix,moon_mix,input wire sb_speech_mode
);
 wire reset;wire [7:0] count;
 bazset_reset_release rs(sys_clk,async_reset,reset);
 bazset_rate_enable #(4) timer_rate(sys_clk,reset,pixel_ce,timer_ce);
 bazset_rate_enable #(32) sample_rate(sys_clk,reset,timer_ce,sample_ce);
 wire signed [15:0] tone,background_centered,background_voltage,hit,fire,mixed;
 wire [14:0] bg_gain;
 bazset_galaxian_pitch_dac p(sys_clk,reset,timer_ce,sample_ce,pitch,sound[7:6],timer_stages,count,tone,bg_gain);
 bazset_galaxian_noise_latch n(sys_clk,reset,timer_ce,sample_ce,noise,,,);
 bazset_lean_galaxian_bg_discrete bg(.clk(sys_clk),.reset(reset),.sample_ce(sample_ce),.lfo(lfo),.fs_enable(sound[2:0]),.pcm(background_centered),.pcm_voltage(background_voltage));
 bazset_lean_galaxian_effects fx(sys_clk,reset,timer_ce,sample_ce,noise,sound[3],sound[5],hit,fire);
 wire signed [15:0] moon_mixed; wire sample_valid;
 bazset_lean_dual_analog_mix dual_mix(sys_clk,reset,sample_ce,tone,background_voltage,hit,fire,bg_gain,sound[7:6],mixed,moon_mixed,sample_valid);
 // Original discrete board routes only. Moon select remains for control IDs 1/18/23/30.
 // AY, speech, Konami RC, Kingball and SB audio are intentionally absent.
 wire signed [15:0] selected_pcm=moon_mix?moon_mixed:mixed;
 bazset_pcm_sample_transport transport(sys_clk,audio_clk,async_reset,sample_valid,mute,selected_pcm,16'sd0,16'sd0,16'sd0,pcm_valid,pcm,pcm_ready,overrun);
endmodule



