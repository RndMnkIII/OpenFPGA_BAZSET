// B02 physical clock REQUEST candidate: no PLL implementation/fit result.
// Exact Gorf 14.318 MHz video params; Model2 donor native 12.288 MHz audio.
// New 96 MHz pair requested only; verify realized VCO/dividers/phase.
module chase_pocket_board_clocks_b02(
 input wire clk_74a,clk_74b,
 output wire clk_sys,clk_fwd,video_clk,video_clk90,audio_mclk,clock_ready
);
 reg [3:0] por_a=0,por_b=0;
 always @(posedge clk_74a) if(!(&por_a)) por_a<=por_a+1'b1;
 always @(posedge clk_74b) if(!(&por_b)) por_b<=por_b+1'b1;
 wire [1:0] sys_clocks,video_clocks; wire [0:0] aud_clocks;
 wire sys_locked,video_locked,aud_locked;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("normal"),.number_of_clocks(2),
  .output_clock_frequency0("96.0 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .output_clock_frequency1("96.0 MHz"),.phase_shift1("7068 ps"),.duty_cycle1(50),
  .pll_type("General"),.pll_subtype("General"))
 game_pll(.refclk(clk_74a),.rst(!(&por_a)),.outclk(sys_clocks),.locked(sys_locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("normal"),.number_of_clocks(2),
  .output_clock_frequency0("14.318 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .output_clock_frequency1("14.318 MHz"),.phase_shift1("17460 ps"),.duty_cycle1(50),
  .pll_type("General"),.pll_subtype("General"))
 video_pll(.refclk(clk_74a),.rst(!(&por_a)),.outclk(video_clocks),.locked(video_locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
  .operation_mode("normal"),.number_of_clocks(1),
  .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
  .pll_type("General"),.pll_subtype("General"))
 audio_pll(.refclk(clk_74b),.rst(!(&por_b)),.outclk(aud_clocks),.locked(aud_locked),.fboutclk(),.fbclk(1'b0));
 assign clk_sys=sys_clocks[0];assign clk_fwd=sys_clocks[1];
 assign video_clk=video_clocks[0];assign video_clk90=video_clocks[1];assign audio_mclk=aud_clocks[0];
 wire locks=sys_locked&&video_locked&&aud_locked;
 (* async_reg="true" *) reg [1:0] lock_sync=0; reg [7:0] lock_stable=0;
 always @(posedge clk_74a or negedge locks)
  if(!locks) begin lock_sync<=0;lock_stable<=0;end
  else begin
   lock_sync<={lock_sync[0],1'b1};
   if(!lock_sync[1])lock_stable<=0;
   else if(!(&lock_stable))lock_stable<=lock_stable+1'b1;
  end
 assign clock_ready=locks&&(&lock_stable);
 // Each destination must synchronize cold reset deassert locally.
endmodule
