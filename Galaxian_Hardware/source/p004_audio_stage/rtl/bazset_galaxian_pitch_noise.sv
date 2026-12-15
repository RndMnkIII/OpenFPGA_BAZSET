// Original fixed-point Galaxian pitch DAC and balanced noise timing primitives.
// Hardware values from local pinned MAME galaxian_a.cpp; independent RTL.
// No game program/content and no imported HDL. Intended for 1.536 MHz timer
// enable, with one sample_ce every 32 timer enables (48 kHz). Same clock domain.
module bazset_galaxian_pitch_dac #(
   // MAME uses the counter state at the end of the 48 kHz sample. Optional
   // timer-rate box integration is available for real-hardware sound tuning.
   parameter integer BOX_AVERAGE = 0
)(
 input wire clk,reset,timer_ce,sample_ce,
 input wire [7:0] pitch,
 input wire [1:0] volume, // {VOL2,VOL1} = sound[7:6]
 output reg [3:0] timer_stages,
 output reg [7:0] timer_count,
 output wire signed [15:0] tone_pcm,
 output reg [14:0] background_gain_q15
);
 // MAME's NOTE divider holds both counters when pitch=$ff, not divide-by-1.
 // All remaining values reload only at rollover. Initial count = input data.
 wire counting = timer_ce && pitch!=8'hff;
 wire overflow = counting && timer_count==8'hff;
 wire [3:0] next_stage = overflow ? timer_stages+4'd1 : timer_stages;
 // The pre-mixer is resistive: QA via 33k; QC via 22k and an additional
 // parallel 10k when VOL1=1; QD via a switched 15k when VOL2=1.
 // The 5.1k background branch is included in the conductance denominator,
 // even when its signal is silent. Q15 coefficient values are rounded from
 // G_i/(sum G), 32767 represents 2 V about a 2 V common-mode reference.
 reg signed [15:0] wa,wc,wd;
 always_comb begin
   case(volume)
     2'd0:begin wa=16'sd3653;wc=16'sd5479;wd=16'sd0; background_gain_q15=15'd23635;end
     2'd1:begin wa=16'sd2670;wc=16'sd12818;wd=16'sd0; background_gain_q15=15'd17279;end
     2'd2:begin wa=16'sd2933;wc=16'sd4400;wd=16'sd6453; background_gain_q15=15'd18980;end
     default:begin wa=16'sd2264;wc=16'sd10869;wd=16'sd4982;background_gain_q15=15'd14652;end
   endcase
 end
 wire signed [15:0] ta=next_stage[0]?wa:-wa;
 wire signed [15:0] tc=next_stage[2]?wc:-wc;
 wire signed [15:0] td=next_stage[3]?wd:-wd;
 wire signed [15:0] current_pcm=ta+tc+td;
 // Optional averaging registers are removed by synthesis in endpoint mode.
 // Mixer samples tone_pcm on the same edge as sample_ce; combinational
 // forwarding avoids adding a stale sample delay.
 reg signed [20:0] sum;
 reg signed [15:0] held_pcm;
 wire signed [20:0] accumulated=sum+{{5{current_pcm[15]}},current_pcm};
 wire signed [15:0] averaged=accumulated[20:5];
 wire signed [15:0] sample_now=(BOX_AVERAGE!=0)?averaged:current_pcm;
 assign tone_pcm=reset?16'sd0:(sample_ce?sample_now:held_pcm);
 always @(posedge clk) begin
   if(reset) begin
     timer_count<=pitch;
     timer_stages<=0;sum<=0;held_pcm<=0;
   end else begin
     if(counting) begin
       if(overflow)begin timer_count<=pitch;timer_stages<=next_stage;end
       else timer_count<=timer_count+8'd1;
     end
     if(timer_ce) begin
       if(sample_ce)sum<=0;
       else if(BOX_AVERAGE!=0)sum<=accumulated;
     end
     if(sample_ce)held_pcm<=sample_now;
   end
 end
endmodule

module bazset_galaxian_noise_latch #(
   // The MAME discrete model deliberately runs the 12.288 MHz board
   // shift register at 1/100 rate, latching on a nominal 7920 Hz square
   // wave. Its latch sees the end-of-sample LFSR value; this is the default
   // reproducibility path. Continuous-time latch is an explicit option.
   parameter integer SAMPLE_LATCH=1
)(
 input wire clk,reset,timer_ce,sample_ce,
 output wire latched_noise,
 output reg [16:0] lfsr_state,
 output wire lfsr_shift_ce,noise_latch_ce
);
 // First ratio: 122880/1536000 = 2/25 exactly, no derived clock.
 reg [4:0] rng_phase;
 wire [5:0] rng_sum={1'b0,rng_phase}+6'd2;
 assign lfsr_shift_ce=!reset&&timer_ce&&(rng_sum>=6'd25);
 wire fb=~(lfsr_state[4]^lfsr_state[16]);
 wire [16:0] next_state={lfsr_state[15:0],fb};
 wire next_fb=~(next_state[4]^next_state[16]);
 // Before first shift the MAME node output is the reset register bit (0).
 // Once clocked, the pin corresponds to the feedback of the new state.
 reg f0;
 wire f0_visible=lfsr_shift_ce?next_fb:f0;
 // Second ratio: 7920/48000 = 33/200; timer alternative 33/6400.
 // Half-cycle phase threshold models low-to-high latch edge.
 reg [7:0] sample_phase;
 wire [8:0] sample_phase_sum={1'b0,sample_phase}+9'd33;
 wire [8:0] sample_phase_mod=(sample_phase_sum>=9'd200)?
    sample_phase_sum-9'd200:sample_phase_sum;
 wire sample_rise=sample_ce&&(sample_phase<8'd100)&&(sample_phase_mod>=9'd100);
 reg [12:0] timer_phase;
 wire [13:0] timer_phase_sum={1'b0,timer_phase}+14'd33;
 wire [13:0] timer_phase_mod=(timer_phase_sum>=14'd6400)?
    timer_phase_sum-14'd6400:timer_phase_sum;
 wire timer_rise=timer_ce&&(timer_phase<13'd3200)&&(timer_phase_mod>=14'd3200);
 assign noise_latch_ce=!reset&&((SAMPLE_LATCH!=0)?sample_rise:timer_rise);
 reg held_noise;
 assign latched_noise=reset?1'b0:(noise_latch_ce?f0_visible:held_noise);
 always @(posedge clk) begin
   if(reset) begin
     rng_phase<=0;lfsr_state<=0;f0<=0;held_noise<=0;
     // MAME's square oscillator takes one sample step during reset.
     sample_phase<=8'd33;
     timer_phase<=0;
   end else begin
     if(timer_ce) begin
       if(lfsr_shift_ce)begin rng_phase<=5'(rng_sum-6'd25);lfsr_state<=next_state;f0<=next_fb;end
       else rng_phase<=rng_sum[4:0];
       if(SAMPLE_LATCH==0)timer_phase<=timer_phase_mod[12:0];
     end
     if(sample_ce && SAMPLE_LATCH!=0)sample_phase<=sample_phase_mod[7:0];
     if(noise_latch_ce)held_noise<=f0_visible;
   end
 end
endmodule


