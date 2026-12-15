// Bonk dual-OKI subsystem. MAME 0.226: two M6295 at 16 MHz / 8, PIN7_LOW.
// Sample delivery uses the hardware-proven B.Rap per-voice runway cache while
// retaining Bonk's own MAME-derived bank maps and ROM bases.
`timescale 1ns/1ps
module kaneko_bonk_audio #(parameter integer SDR_AW=25,parameter [SDR_AW:1] BASE0=25'h500000,parameter [SDR_AW:1] BASE1=25'h580000)(
 input wire clk,input wire rst,input wire wr0,input wire wr1,input wire [7:0] din,input wire bank0_we,input wire bank1_we,input wire [3:0] bank_data,
 input wire calc3_mode,brap_mode,gp2_mode,input wire gp2_special_profile,input wire gp2_quiz_profile,input wire [3:0] gp2_bank0,gp2_bank1,calc3_bank_we,input wire [7:0] calc3_bank_data,
 input wire [SDR_AW:1] calc3_base0,calc3_base1,
 output wire [7:0] q0,output wire [7:0] q1,output wire signed [15:0] mono,
 output wire signed [15:0] gp2_left,gp2_right,
 output wire [1:0] sdr_req,output wire [1:0][SDR_AW:1] sdr_addr,input wire [1:0] sdr_ack,input wire [1:0][63:0] sdr_dout
);
 // Pocket native GP2-only: all other board profiles are disabled.
 // Their original top forces audio reset whenever GP2 is not qualified.
 wire audio_reset=rst||!gp2_mode;
 wire [17:0] a0,a1,pre0,pre1;
 wire [23:0] ra0,ra1,pra0,pra1;
 function automatic [23:0] map0(input [17:0] addr,input [3:0] page);
  begin
   map0=addr<18'h30000 ? {6'd0,addr}:24'h40000+({20'd0,page}<<16)+{8'd0,addr[15:0]};
  end
 endfunction
 function automatic [23:0] map1(input [17:0] addr,input [3:0] page);
  reg [3:0] adjusted;
  begin
   adjusted=(page>=4'd12)?page-4'd12:page;
   map1=({20'd0,adjusted}<<18)+{6'd0,addr};
  end
 endfunction
 assign ra0=map0(a0,gp2_bank0);assign pra0=map0(pre0,gp2_bank0);
 assign ra1=map1(a1,gp2_bank1);assign pra1=map1(pre1,gp2_bank1);
 wire [7:0] rd0,rd1;
 wire ready0,ready1;
 wire adpcm0,adpcm1,cap0,cap1;
 wire [1:0] voice0,voice1;
 wire [3:0] pmask0,pmask1;
 wire pready0,pready1;

 // B.Rap-proven protected four-line runway per active voice. Each Bonk OKI
 // owns an independent SDRAM port, so neither chip can evict the other's data.
 gp2_pocket_okicache_p009 #(.SDR_AW(SDR_AW),.ADDR_BITS(21)) u_cache0(
  .clk(clk),.rst(audio_reset),.req_addr(ra0),.req_adpcm(adpcm0),.adpcm_capture(cap0),.req_voice(voice0),
  .preload_addr(pra0),.preload_mask(pmask0),.preload_ready(pready0),.base_addr(((gp2_special_profile||gp2_quiz_profile)?25'h1320000:25'h12e0000)),
  .req_data(rd0),.ready(ready0),.sdr_req(sdr_req[0]),.sdr_addr(sdr_addr[0]),.sdr_ack(sdr_ack[0]),.sdr_dout(sdr_dout[0]),
  .dbg_bad_count(),.dbg_max_wait(),.dbg_first_bad_addr(),.dbg_first_bad_voice(),.dbg_bad_sticky(),.dbg_resident(),
  .dbg_adpcm_count(),.dbg_ctrl_miss(),.dbg_last_addr());
 gp2_pocket_okicache_p009 #(.SDR_AW(SDR_AW),.ADDR_BITS(22)) u_cache1(
  .clk(clk),.rst(audio_reset),.req_addr(ra1),.req_adpcm(adpcm1),.adpcm_capture(cap1),.req_voice(voice1),
  .preload_addr(pra1),.preload_mask(pmask1),.preload_ready(pready1),.base_addr((gp2_quiz_profile?25'h13e0000:gp2_special_profile?25'h13c0000:25'h1380000)),
  .req_data(rd1),.ready(ready1),.sdr_req(sdr_req[1]),.sdr_addr(sdr_addr[1]),.sdr_ack(sdr_ack[1]),.sdr_dout(sdr_dout[1]),
  .dbg_bad_count(),.dbg_max_wait(),.dbg_first_bad_addr(),.dbg_first_bad_voice(),.dbg_bad_sticky(),.dbg_resident(),
  .dbg_adpcm_count(),.dbg_ctrl_miss(),.dbg_last_addr());

 reg [4:0] div;
 always_ff @(posedge clk) begin if(audio_reset)div<=5'd0;else div<=(div==5'd23)?5'd0:(div+5'd1);end
 wire cen=(div==0);
 wire signed [13:0] s0,s1;
 wire sample0,sample1;

 jt6295 #(.INTERPOL(0),.SAMPLE(1),.GP2_INCLUSIVE_END(1),.GP2_COMMAND_RULES(1)) u0(
  .rst(audio_reset),.clk(clk),.cen(cen),.ss(gp2_mode),.wrn(~wr0),.din(din),.dout(q0),
  .rom_addr(a0),.rom_adpcm(adpcm0),.adpcm_capture(cap0),.rom_voice(voice0),
  .preload_addr(pre0),.preload_mask(pmask0),.preload_ready(pready0),
  .rom_data(rd0),.rom_ok(ready0),.sound(s0),.sound_raw(),.sample(sample0),
  .dbg_busy(),.dbg_start(),.dbg_stop(),.dbg_start_addr(),.dbg_stop_addr(),.dbg_ch_addr(),.dbg_ch_data(),.dbg_nibble(),.dbg_pipe_en(),.dbg_sample());
 jt6295 #(.INTERPOL(0),.SAMPLE(1),.GP2_INCLUSIVE_END(1),.GP2_COMMAND_RULES(1)) u1(
  .rst(audio_reset),.clk(clk),.cen(cen),.ss(gp2_mode),.wrn(~wr1),.din(din),.dout(q1),
  .rom_addr(a1),.rom_adpcm(adpcm1),.adpcm_capture(cap1),.rom_voice(voice1),
  .preload_addr(pre1),.preload_mask(pmask1),.preload_ready(pready1),
  .rom_data(rd1),.rom_ok(ready1),.sound(s1),.sound_raw(),.sample(sample1),
  .dbg_busy(),.dbg_start(),.dbg_stop(),.dbg_start_addr(),.dbg_stop_addr(),.dbg_ch_addr(),.dbg_ch_data(),.dbg_nibble(),.dbg_pipe_en(),.dbg_sample());

 // MAME GP2 routes chip0 to left, chip1 to right, no two duplicated OKI engines.
 // jt6295 signed 14-bit native PCM stretched to 16 bit.
 // M190 native original 2MHz/132 PIN7_HIGH ADPCM rate is 15151.515Hz.
 // A 48kHz raw sample-and-hold has spectral image at 15151.5-f.
 // Recover expected analog reconstruction attenuation independently on
 // left/right with a 7-tap unity-DC binomial FIR (coeff1,6,15,20,15,6,1).
 // 10.178kHz digital image suppressed ~12.54dB, 5kHz content ~2.84dB.
 // Never change true OKI ROM, bank, clock, cache, voice or raw PCM.
 wire signed [15:0] gp2_lpf_l,gp2_lpf_r;
 gp2_pcm_analog_7tap u_gp2_original_analog_reconstruction(
  .clk(clk),.rst(audio_reset),.enable(gp2_mode),
  .raw_l(s0),.raw_r(s1),
  .filtered_l(gp2_lpf_l),.filtered_r(gp2_lpf_r));
 assign gp2_left=gp2_lpf_l;
 assign gp2_right=gp2_lpf_r;
 // Mono path is never selected by native GP2; inactive mode is reset.
 assign mono=16'sd0;
endmodule

// One physical OKI address-map multiplexer; no duplicate decoders/players.
// Family map is exact, untouched kaneko_bonk_oki_map. CALC3 formulas are
// literal donor B07 bank-clamp rules, separated for B.Rap vs Shogun.



// M190 source-only GP2 analog-style 48kHz reconstruction, NOT digital ADPCM.
// Native dual OKI1 LEFT / OKI2 RIGHT channel isolation preserved.
// 48MHz / 1000 => 48kHz; sample both raw 2MHz/132 PIN7_HIGH channels.
// FIR H(z)=(1+z^-1)^6/64 => DC unity, ~-12.5dB at 10.18kHz.
// Entire filter shift-add only; no multipliers, no SDRAM/CPU/ROM gates.
// 6 history samples, deterministic 3 output-sample group delay (62.5us).
module gp2_pcm_analog_7tap (
 input wire clk,input wire rst,input wire enable,
 input wire signed [13:0] raw_l,raw_r,
 output reg signed [15:0] filtered_l,filtered_r
);
 reg [9:0] tick;
 reg signed [13:0] l0,l1,l2,l3,l4,l5;
 reg signed [13:0] r0,r1,r2,r3,r4,r5;
 // Each output sample arrives every 1000 clocks. The six history
 // coefficients sum to 63 per channel. Reuse one signed accumulator
 // for 126 additions, then combine the current sample at the original
 // output tick. History is stable throughout the accumulation window.
 reg signed [19:0] accum=0,left_history=0;
 wire right_phase=tick>=10'd63;
 wire [5:0] history_ix=6'(right_phase?tick-10'd63:tick);
 reg signed [13:0] history_sample;
 always @* begin
   if(history_ix<6'd6) history_sample=right_phase?r0:l0;
   else if(history_ix<6'd21) history_sample=right_phase?r1:l1;
   else if(history_ix<6'd41) history_sample=right_phase?r2:l2;
   else if(history_ix<6'd56) history_sample=right_phase?r3:l3;
   else if(history_ix<6'd62) history_sample=right_phase?r4:l4;
   else history_sample=right_phase?r5:l5;
 end
 wire signed [19:0] ext_sample={{6{history_sample[13]}},history_sample};
 wire signed [19:0] accum_next=(tick==10'd0||tick==10'd63)?ext_sample:accum+ext_sample;
 wire signed [19:0] sum_l=left_history+$signed({{6{raw_l[13]}},raw_l});
 wire signed [19:0] sum_r=accum+$signed({{6{raw_r[13]}},raw_r});
 always @(posedge clk)begin
   if(rst||!enable)begin accum<=0;left_history<=0;end
   else if(tick<10'd126)begin
    accum<=accum_next;
    if(tick==10'd62)left_history<=accum_next;
   end
 end
 always @(posedge clk) begin
  if(rst || !enable) begin
   tick<=0;
   l0<=0;l1<=0;l2<=0;l3<=0;l4<=0;l5<=0;
   r0<=0;r1<=0;r2<=0;r3<=0;r4<=0;r5<=0;
   filtered_l<=0;filtered_r<=0;
  end else if(tick==10'd999) begin
   tick<=0;
   l5<=l4;l4<=l3;l3<=l2;l2<=l1;l1<=l0;l0<=raw_l;
   r5<=r4;r4<=r3;r3<=r2;r2<=r1;r1<=r0;r0<=raw_r;
   filtered_l<=sum_l[19:4];
   filtered_r<=sum_r[19:4];
  end else tick<=tick+10'd1;
 end
endmodule

// Optional GP2 hiss reduction, post-reconstruction only. Original path
// is byte-exact when disabled; never modify OKI data, timing or bank.
