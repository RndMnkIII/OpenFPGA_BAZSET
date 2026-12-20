// SPDX-License-Identifier: GPL-3.0-only
// Pocket clock candidate. Requested frequencies/phases must be checked in Quartus/STA.
module expro02_pocket_clocks(
 input wire refclk,
 output wire sys_clk,sys_clk90,mem_clk,mclk,clock_ok,config_reset,board_reset,audio_locked,
 output wire cram_clk
);
 wire [3:0] sc;
 wire [0:0] ac;
 wire sys_locked,aud_locked;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(4),
 .output_clock_frequency0("48.0 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("48.0 MHz"),.phase_shift1("5208 ps"),.duty_cycle1(50),
 .output_clock_frequency2("48.0 MHz"),.phase_shift2("10417 ps"),.duty_cycle2(50),
 // P026: free-running PSRAM clock, 4.5 ns early (16333 ps = -4500 ps) like the
 // hardware-proven nullobject Pocket PSRAM design; cancels board round trip.
 .output_clock_frequency3("48.0 MHz"),.phase_shift3("16333 ps"),.duty_cycle3(50),
 .pll_type("General"),.pll_subtype("General"))
 game_pll(.refclk(refclk),.rst(1'b0),.outclk(sc),.locked(sys_locked),.fboutclk(),.fbclk(1'b0));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),
 .output_clock_frequency0("12.288 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .pll_type("General"),.pll_subtype("General"))
 audio_pll(.refclk(refclk),.rst(1'b0),.outclk(ac),.locked(aud_locked),.fboutclk(),.fbclk(1'b0));
 assign cram_clk=sc[3];
 assign sys_clk=sc[0];assign sys_clk90=sc[1];assign mem_clk=sc[2];assign mclk=ac[0];
 assign clock_ok=sys_locked;
 assign audio_locked=aud_locked;
 // APF host POR is independent of PLL lock; PLL loss is visible to mailbox.
 reg [15:0] por=16'hffff;
 always @(posedge refclk)por<={por[14:0],1'b0};
 assign config_reset=por[15];
 // Game and memory reset depends on game PLL only; audio lock is independent.
 wire async_reset=config_reset||!clock_ok;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg [3:0] board_reset_pipe=4'hf;
 always @(posedge sys_clk or posedge async_reset)
  if(async_reset)board_reset_pipe<=4'hf;
  else board_reset_pipe<={board_reset_pipe[2:0],1'b0};
 assign board_reset=board_reset_pipe[3];
endmodule
