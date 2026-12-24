// MAME-derived raster; native PLL mode is 60.002009 Hz, exact mode is 60.000000 Hz.
module board_clock_plan(input wire clk,reset,paused,fixed_60,
 output wire ce_pixel,ce_main,ce_sound,ce_adpcm,ce_phi1,ce_phi2);
 // Native pixel CE is SYS/8; exact-60 mode uses a fractional CE.
 // Both CPUs have the same numerator; sound DEN is six times half DEN.
 // Old sound phase = main_phase + 8192 * snd_div (0..5).
 // Preserve registered sound CE; both accumulator carries use the same edge.
 reg half_ce, sound_ce;
 reg [12:0] main_phase;
 reg [2:0] snd_div;
 wire [13:0] main_sum = {1'b0,main_phase} + 14'd3125;
 wire ce_pixel_native,ce_pixel_exact60;
 fractional_ce #(.NUM(1),.DEN(8)) pix_native(clk,reset,ce_pixel_native);
 // 62.9166667 MHz SYS / (294912/2359375) = 7.864320 MHz pixel.
 // 512x256 raster therefore averages exactly 60.000000 Hz. CPU/audio CEs are unchanged.
 fractional_ce #(.NUM(294912),.DEN(2359375),.W(22)) pix_exact60(clk,reset,ce_pixel_exact60);
 assign ce_pixel=fixed_60?ce_pixel_exact60:ce_pixel_native;
 always @(posedge clk) begin
   if(reset) begin
     main_phase<=0; half_ce<=0; sound_ce<=0; snd_div<=0;
   end else if(paused)begin half_ce<=0;sound_ce<=0;end else begin
     main_phase<=main_sum[12:0]; half_ce<=main_sum[13]; sound_ce<=0;
     if(main_sum[13]) begin
       if(snd_div==3'd5) begin snd_div<=0; sound_ce<=1; end
       else snd_div<=snd_div+3'd1;
     end
   end
 end
 // On a half pulse, old phi is parity of the preceding pulse count.
 // snd_div has counted the current pulse too; modulo 6 preserves parity.
 assign ce_phi1=half_ce && snd_div[0];
 assign ce_phi2=half_ce && !snd_div[0];
 assign ce_main=ce_phi1;
 assign ce_sound=sound_ce;
 wire adpcm_raw;
 fractional_ce #(.NUM(1375),.DEN(65536)) adpcm(clk,reset,adpcm_raw);
 assign ce_adpcm=adpcm_raw&&!paused;
endmodule
