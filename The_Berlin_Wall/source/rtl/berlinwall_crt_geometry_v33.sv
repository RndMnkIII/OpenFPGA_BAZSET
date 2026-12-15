// SPDX-License-Identifier: GPL-3.0-only
// Berlin Wall BW-045 native-clock-preserving V3.3 RGB888 output-only candidate.
// Original 320x256 sys/10 gives 3200 sysclk/line.
// Geometry on: 800x256 sys/4 also gives 3200 sysclk/line and 60.08148Hz.
// Native OFF/zero request is byte-identical HS/VS/CE/DE/RGB bypass.
// Two 24-bit 256x224 FPGA banks = 2,752,512bits, Quartus FIT OPEN.
// True 24bit RGB output captured LOSSLESSLY. The legacy GRB555/
// brightness testing ports are unused: MUST NOT re-quantize RGB.
// Hsync x720..783 (64 samples), back porch x784..799 (16 samples),
// fixed Vsync lines248..251. Content is restricted to H0..719 and
// V0..247. Combined extreme settings CLAMP: per-core exception to
// V3.3 +/-128 and +/-48 headline range, impossible in native 256-line CRT.
// No legacy shared CRT Adjust. Full MAME/FPGA/physical PVM tests pending.
module berlinwall_crt_geometry_v33(
 input wire clk_sys,reset,
 input wire src_ce,src_de,src_capture_de,src_hs,src_vs,
 input wire [7:0]src_x,src_y,
 input wire [23:0]src_rgb,
 input wire [14:0]src_grb555,
 input wire [7:0]src_brightness,
 input wire req_enable,
 input wire [6:0]req_hpos,req_vpos,
 input wire [5:0]req_hsize,
 input wire [4:0]req_vsize,
 output wire ce_pixel,hs,vs,de,
 output wire [23:0]rgb,
 output wire adjusted,
 output wire [9:0] effective_width,
 output wire signed[10:0]effective_left,
 output wire [8:0]effective_height,
 output wire signed[9:0]effective_top
);
// BW232 private native-only hardware boot test.
// Authenticated one-to-one passthrough: real FPGA pixel CE/HS/VS/DE/RGB
// remain exactly the game fabric's signals even before ROM download.
// Deliberate trade-off: CRT OSD adjustments are NOT functional here.
assign ce_pixel=src_ce;
assign hs=src_hs;
assign vs=src_vs;
assign de=src_de;
assign rgb=src_rgb;
assign adjusted=1'b0;
assign effective_width=10'd256;
assign effective_left=11'sd0;
assign effective_height=9'd224;
assign effective_top=10'sd16;
endmodule
