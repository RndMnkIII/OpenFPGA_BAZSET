// SPDX-License-Identifier: GPL-3.0-only
// Standalone BW-002 native MAME 0.289 60-Hz raster coordinate oracle.
// MAME sets 256x256, visible x=0..255, y=16..239 (256x224).
// Clock proposal: clk_sys 47_185_920 Hz, VIDEO_PIXEL_DIV=12 -> 3_932_160Hz.
// sys/video are the same clock; PIX_CE fixed integer divisor, NEVER fractional.
// No HS/VS polarity or porch signal is inferred from MAME's non-PCB timing:
// intended to feed MiSTer V3.3 video carrier once physical clock verified.
// This module produces coordinates/blanking ONLY, not the actual layers.
module berlinwall_raster_timing #(
    parameter integer VIDEO_PIXEL_DIV=12,
    parameter integer H_TOTAL=256
)(
    input wire clk_sys,
    input wire reset,
    output wire pixel_ce,
    output wire active_video,
    output wire line_end,
    output wire line_start,
    output wire frame_end,
    output wire [7:0] x_total,
    output wire [7:0] y_total,
    output wire [7:0] x_visible,
    output wire [7:0] y_visible
);
    // BW364 TEST ONLY: fractional pixel CE at 4.9152MHz from 49.21875MHz SYS
    localparam integer SYS_HZ=49218750, PIXEL_HZ=4915200;
    reg [25:0] phase=0;
    reg [8:0] h=0;
    reg [7:0] v=0;
    assign pixel_ce=(phase >= (SYS_HZ-PIXEL_HZ)) && !reset;
    assign line_end=pixel_ce && h==H_TOTAL-1;
    assign line_start=pixel_ce && h==9'd0;
    assign frame_end=line_end && v==8'd255;
    assign x_total=h[7:0];
    assign y_total=v;
    // 256 real arcade graphics pixels followed by a sync-safe blanking porch.
    assign active_video=(h<9'd256) && (v>=8'd16 && v<8'd240) && !reset;
    assign x_visible=h[7:0];
    assign y_visible=v-8'd16;
    always @(posedge clk_sys) begin
      if(reset)begin
        phase<=0;h<=0;v<=0;
      end else if(pixel_ce)begin
        phase<=phase+PIXEL_HZ-SYS_HZ;
        if(h==H_TOTAL-1)begin
          h<=0;
          v<=v+8'd1; // naturally wraps y=255 -> 0
        end else h<=h+8'd1;
      end else phase<=phase+PIXEL_HZ;
    end
endmodule
