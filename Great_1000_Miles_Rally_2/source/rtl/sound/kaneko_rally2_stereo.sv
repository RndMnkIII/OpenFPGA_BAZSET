// 1000 Miles Rally 2 B01 BAZSET optional enhanced stereo output ONLY.
// Authentic GTMR2 board is mono (MAME 0.289: two OKI6295 routes to "mono").
// Default OFF is bit-for-bit unchanged mono to BOTH channels.
// A 32-sample rearward tap mixes at most 1/8 into the right channel.
// All mix coefficients are nonnegative and total 1; no clipping on valid PCM.
// This is NOT a second authentic cabinet channel, no game/audio-clock changes.
`timescale 1ns/1ps
`default_nettype none
module kaneko_rally2_stereo(
 input wire clk,input wire rst,input wire pcm_ce,input wire enable,
 input wire signed [15:0] mono,
 output wire signed [15:0] audio_l,audio_r
);
 (* ramstyle="MLAB" *) logic signed[15:0] delay_ram[0:31];
 logic signed [15:0] old_sample;
 logic [4:0] ptr;
 logic [5:0] warm;
 logic [3:0] ramp_tick;
 logic [3:0] mix_amount; // 0..8 out of 64 -> 0..1/8
 always_ff @(posedge clk) begin
  if(rst)begin
   ptr<=0;warm<=0;ramp_tick<=0;mix_amount<=0;old_sample<=0;
  end else if(pcm_ce)begin
   old_sample <= (warm>=6'd32) ? delay_ram[ptr] : mono;
   delay_ram[ptr] <= mono;
   ptr <= ptr+1'b1;
   if(warm<6'd32)warm<=warm+1'b1;
   ramp_tick<=ramp_tick+1'b1;
   if(ramp_tick==4'd15)begin
    if(enable && mix_amount<4'd8)mix_amount<=mix_amount+1'b1;
    if(!enable && mix_amount>4'd0)mix_amount<=mix_amount-1'b1;
   end
  end
 end
 wire signed[16:0] delta=$signed({old_sample[15],old_sample})-$signed({mono[15],mono});
 wire signed[21:0] product=delta*$signed({1'b0,mix_amount});
 wire signed[21:0] base={{6{mono[15]}},mono};
 wire signed[21:0] mixed=base+(product>>>6);
 assign audio_l=mono;
 assign audio_r=(mix_amount==0) ? mono : mixed[15:0];
endmodule
`default_nettype wire
