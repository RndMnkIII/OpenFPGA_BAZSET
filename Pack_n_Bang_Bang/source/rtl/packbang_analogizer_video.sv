// SPDX-License-Identifier: GPL-3.0-only
// Analogizer-only video tap for Pack'n Bang Bang (BAZSET branch "analogizer").
//
// Passive observer of the native pixel stream that already feeds
// packbang_pocket_video. It changes nothing in the game or in the Pocket
// video path; it only rebuilds the per-pixel CE, blanking and sync that the
// Analogizer analog/Y-C output needs.
//
// Native raster (berlinwall_raster_timing): 320 total x 256 total,
// 256x224 visible (h < 256, 16 <= y < 240), fractional pixel CE of
// 4.9152 MHz from the 49.21875 MHz sys clock -> 15.36 kHz / 60.0 Hz.
//
// source_x is only 8 bits wide and wraps inside the blanking area, so a local
// 0..319 counter is locked at x=64 (unique within each line) and every sample
// is checked against it, exactly as packbang_pocket_video does.
//
// PROVISIONAL SYNC: the core declares that no HS/VS polarity or porch is
// derived from MAME (no PCB measurement exists). The positions below are a
// conventional 15 kHz placement inside the existing blanking, not the real
// board timing:
//   HS low h = 272..295 (24 px = 4.9 us), front porch 16 px, back porch 24 px
//   VS low y = 244..246 (3 lines),        front porch 4 lines
// Sync is active-low; the Analogizer wrapper normalises polarity anyway.
module packbang_analogizer_video(
 input wire clk_sys,
 input wire reset,
 input wire source_valid,
 input wire source_de,
 input wire rgb_ready,
 input wire [7:0] source_x,
 input wire [7:0] source_y,
 input wire [23:0] source_rgb,
 output reg ce=0,
 output reg hs=1,
 output reg vs=1,
 output reg hblank=1,
 output reg vblank=1,
 output reg [23:0] rgb=0
);
 localparam [8:0] H_LAST=9'd319, H_ACTIVE=9'd256, HS_START=9'd272, HS_END=9'd296;
 localparam [7:0] V_FIRST=8'd16, V_END=8'd240, VS_START=8'd244, VS_END=8'd247;
 reg [8:0] h=0;
 reg locked=0;
 always @(posedge clk_sys) begin
  ce<=0;
  if(reset)begin
   h<=0;locked<=0;hs<=1;vs<=1;hblank<=1;vblank<=1;rgb<=0;
  end else if(source_valid)begin
   ce<=1;
   if(!locked || source_x!=h[7:0])begin
    // Unlocked (or lost alignment): blank output, re-acquire at x=64.
    locked<=(source_x==8'd64);
    h<=9'd65;
    hs<=1;vs<=1;hblank<=1;vblank<=1;rgb<=0;
   end else begin
    h<=(h==H_LAST)?9'd0:h+1'b1;
    hblank<=!(h<H_ACTIVE);
    vblank<=(source_y<V_FIRST)||(source_y>=V_END);
    hs<=!((h>=HS_START)&&(h<HS_END));
    vs<=!((source_y>=VS_START)&&(source_y<VS_END));
    rgb<=(source_de&&rgb_ready)?source_rgb:24'd0;
   end
  end
 end
endmodule
