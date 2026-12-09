// SPDX-License-Identifier: GPL-3.0-only
// BAZSET BerlinWall BW1084 source-targeted correction of physical 7G/1R boot.
// HPS original ROM0 / memory read reply present, original 68000 not advancing.
// After ROM0 completes, automatically try four SDRAM read-capture timings,
// resetting ONLY the GAME CPU between attempts. Video/PLL/HPS/ROM0 continue.
module berlinwall_boot_capture_autoretry #(
 parameter integer WAIT_CLKS = 12304688, // 250ms at 49.21875MHz sys
 parameter integer RESET_CLKS = 98438     // 2ms CPU reset after capture change
)(
 input wire clk_sys,
 input wire pll_locked,
 input wire rom_loaded,
 input wire mem_ready,
 input wire cpu_advanced,            // current-epoch accepted program-space evidence
 input wire external_game_reset,    // user reset, not the internal retry-reset feedback
 input wire [1:0] user_capture_mode, // 00 Auto, 01 CL+2, 10 CL+1, 11 CL+0
 output wire [2:0] sdram_capture_sel, // to original SDRAM rd_lat_sel
 output wire game_retry_reset,       // ONLY affects original 68000/game
 output reg [2:0] active_phase = 0,
 output reg exhausted = 0
);
 localparam integer W = (WAIT_CLKS < 2) ? 1 : $clog2(WAIT_CLKS + 1);
 localparam integer R = (RESET_CLKS < 2) ? 1 : $clog2(RESET_CLKS + 1);
 reg [W-1:0] elapsed = 0;
 reg [R-1:0] reset_count = 0;
 reg locked_success = 0;
 reg [1:0] previous_mode = 0;
 wire auto_mode = (user_capture_mode == 2'd0);
 // Selected unmodified BW993 SDRAM controller mapping:
 // rd_lat_sel=3 -> CL+3, 2 -> CL+2, 0 -> CL+1, 1 -> CL+0.
 assign sdram_capture_sel = !auto_mode
   ? (user_capture_mode == 2'd1 ? 3'd2 :
      user_capture_mode == 2'd2 ? 3'd0 : 3'd1)
   : (active_phase == 3'd0 ? 3'd3 :
      active_phase == 3'd1 ? 3'd2 :
      active_phase == 3'd2 ? 3'd0 :
      active_phase == 3'd3 ? 3'd1 : 3'd4);
 assign game_retry_reset = (reset_count != 0);
 always @(posedge clk_sys or negedge pll_locked) begin
  if(!pll_locked) begin
   active_phase <= 0;
   elapsed <= 0;
   reset_count <= 0;
   locked_success <= 0;
   exhausted <= 0;
   previous_mode <= 0;
  end else if(user_capture_mode != previous_mode) begin
   // Switching OSD manual/auto capture resets original CPU without
   // resetting PLL, RAM initialization, HPS ROM or HDMI sync.
   previous_mode <= user_capture_mode;
   active_phase <= 0;
   elapsed <= 0;
   reset_count <= R'(RESET_CLKS);
   locked_success <= 0;
   exhausted <= 0;
  end else if(!rom_loaded || !mem_ready) begin
   active_phase <= 0;
   elapsed <= 0;
   reset_count <= 0;
   locked_success <= 0;
   exhausted <= 0;
  end else if(external_game_reset) begin
   // Retain selected capture phase but re-arm success on a fresh user reset.
   elapsed <= 0;
   locked_success <= 0;
   exhausted <= 0;
   if(reset_count != 0) reset_count <= reset_count - 1'b1;
  end else if(!auto_mode) begin
   // Explicit user-selected timing remains stable.
   elapsed <= 0;
   if(reset_count != 0)reset_count <= reset_count - 1'b1;
  end else if(reset_count != 0) begin
   // A stale witness must never shorten the required reset interval.
   reset_count <= reset_count - 1'b1;
  end else if(cpu_advanced) begin
   // Accepted program-space progress and four matched reset-vector reads, current epoch.
   // Does not certify instruction retirement or successful game initialization.
   locked_success <= 1;
   reset_count <= 0;
  end else if(!locked_success && !exhausted) begin
   if(elapsed >= W'(WAIT_CLKS-1)) begin
    elapsed <= 0;
    if(active_phase == 3'd4) begin
     exhausted <= 1;
    end else begin
     active_phase <= active_phase + 1'b1;
     reset_count <= R'(RESET_CLKS);
    end
   end else elapsed <= elapsed + 1'b1;
  end
 end
endmodule
