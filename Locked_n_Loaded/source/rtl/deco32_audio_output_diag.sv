// Hold asynchronous-rate chip PCM in one system clock domain, mix at 48 kHz.
// Nominal 28 MHz sys rate. Functional zero-order hold, not MAME's resampler.
module deco32_audio_output_diag(
 input wire clk,reset,diag_cold_reset,input wire [815:0] diag_extra_page,output wire [815:0] diag_sound_page,
 input wire fm_valid,oki1_valid,oki2_valid,oki3_valid,
 input wire signed [15:0] fm_l,fm_r,oki1,oki2,oki3,
 input wire [6:0] gain_l,gain_r,gain_gun,
 input wire oki3_to_main,
 output wire sample_valid,
 output wire signed [15:0] left,right,gun,
 output reg overrun
);
 reg signed [15:0] fl,fr,o1,o2,o3;
 reg [10:0] phase;
 wire tick=phase>=1747;
 wire busy;
 always @(posedge clk)begin
  if(reset)begin phase<=0;fl<=0;fr<=0;o1<=0;o2<=0;o3<=0;overrun<=0;end
  else begin
   phase<=tick?{9'b0,(phase[1:0]+2'd1)}:phase+11'd3;
   if(fm_valid)begin fl<=fm_l;fr<=fm_r;end
   if(oki1_valid)o1<=oki1;
   if(oki2_valid)o2<=oki2;
   if(oki3_valid)o3<=oki3;
   if(tick&&busy)overrun<=1;
  end
 end
 deco32_audio_mix mix(.clk(clk),.reset(reset),.start(tick&&!busy),
 .fm_l(fl),.fm_r(fr),.oki1(o1),.oki2(o2),.oki3(o3),.gain_l(gain_l),.gain_r(gain_r),.gain_gun(gain_gun),
 .oki3_to_main(oki3_to_main),.busy(busy),.done(sample_valid),.left(left),.right(right),.gun(gun));
 assign diag_sound_page=816'b0;
endmodule

