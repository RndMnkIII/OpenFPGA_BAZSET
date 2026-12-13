// DR-B79 Diamond Run candidate: native-MAME-silent boot FM DC auto centering.
// JT03 fm_snd reports a stable offset with all FM operators unkeyed. This
// captures the measured chip-idle code after 1024 genuine YM enable strobes,
// rather than imposing a guessed -24504 signed sample constant.
// Only original game cold boot can currently assert no writes during settle.
// Not verified against actual analog board nor audible MAME waveform yet.
module diamrun_mono_route_mixer_auto_zero #(
  parameter integer SETTLE_YM_ENABLES=1024,
  parameter integer PSG_PCM_SCALE=128
)(
  input wire clk_sys, reset, cen_ym_1p5,
  input wire [7:0] psg0_a,psg0_b,psg0_c,
  input wire [7:0] psg1_a,psg1_b,psg1_c,
  input wire signed [15:0] fm0,fm1,
  output reg signed [15:0] mono,
  output reg overflow_positive,overflow_negative,
  output reg calibrated,
  output reg signed [15:0] fm0_idle,fm1_idle
);
  localparam integer COUNT_W=$clog2(SETTLE_YM_ENABLES+1);
  reg [COUNT_W-1:0] elapsed;
  initial begin
    if (SETTLE_YM_ENABLES<8) $error("Audio FM idle settle must be at least 8 YM enables");
  end
  always @(posedge clk_sys) begin
    if(reset) begin
      elapsed<=0;
      calibrated<=0;
      fm0_idle<=0;
      fm1_idle<=0;
    end else if(cen_ym_1p5 && !calibrated) begin
      if(elapsed==SETTLE_YM_ENABLES-1) begin
        fm0_idle<=fm0;
        fm1_idle<=fm1;
        calibrated<=1;
      end else elapsed<=elapsed+1'b1;
    end
  end
  integer signed psg_sum,numerator,scaled;
  integer signed fm0_delta,fm1_delta;
  always_comb begin
    psg_sum=int'(psg0_a)+int'(psg0_b)+int'(psg0_c)+
            int'(psg1_a)+int'(psg1_b)+int'(psg1_c);
    fm0_delta=int'($signed(fm0))-int'($signed(fm0_idle));
    fm1_delta=int'($signed(fm1))-int'($signed(fm1_idle));
    numerator=psg_sum*(2*PSG_PCM_SCALE)+fm0_delta+fm1_delta;
    scaled=numerator/5;
    overflow_positive=0;
    overflow_negative=0;
    mono=0;
    if(calibrated) begin
      overflow_positive=(scaled>32767);
      overflow_negative=(scaled< -32768);
      if(overflow_positive) mono=16'sh7fff;
      else if(overflow_negative) mono=-16'sd32768;
      else mono=scaled[15:0];
    end
  end
endmodule
