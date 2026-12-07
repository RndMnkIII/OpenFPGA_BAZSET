// SPDX-License-Identifier: GPL-3.0-or-later
// Chack'n Pop B02 V3.3: independent output-only CRT geometry.
// Raster 396x256, active x=0..255, y=16..239; original clock untouched.
// Out-of-blanking sync positions are clamped before applying at frame start.
module chack_v33_geometry(
 input logic clk_sys,ce_pixel,
 input logic [8:0] hpos,
 input logic [7:0] vpos,
 input logic hs_in,vs_in,
 input logic adjust_on,
 input logic signed [5:0] h_req,v_req,
 input logic [3:0] hsize_req,
 output logic hs_out,vs_out,border_trim,
 output logic signed [5:0] applied_h=0,applied_v=0,
 output logic [4:0] applied_crop=0
);
 wire signed [5:0] hsaf=(h_req < -6'sd16) ? -6'sd16 : h_req;
 wire signed [5:0] vsaf=(v_req < -6'sd8) ? -6'sd8 :
                         (v_req > 6'sd20) ? 6'sd20 : v_req;
 always_ff @(posedge clk_sys)
  if(ce_pixel && hpos==9'd0 && vpos==8'd0) begin
    applied_h <= adjust_on ? hsaf : 6'sd0;
    applied_v <= adjust_on ? vsaf : 6'sd0;
    applied_crop <= adjust_on ? {hsize_req,1'b0} : 5'd0;
  end
 wire signed [10:0] hraw=$signed({2'b00,hpos}) -
   $signed({{5{applied_h[5]}},applied_h});
 wire signed [10:0] vraw=$signed({3'b000,vpos}) -
   $signed({{5{applied_v[5]}},applied_v});
 wire signed [10:0] hx=(hraw<0) ? hraw+11'sd396 :
                       (hraw>=11'sd396) ? hraw-11'sd396 : hraw;
 wire signed [10:0] vy=(vraw<0) ? vraw+11'sd256 :
                       (vraw>=11'sd256) ? vraw-11'sd256 : vraw;
 assign hs_out=(applied_h==0) ? hs_in :
               (hx>=11'sd272 && hx<11'sd304);
 assign vs_out=(applied_v==0) ? vs_in :
               (vy>=11'sd248 && vy<11'sd252);
 // Safe -2...-30 border trim. This is a window trim, not raster scaling.
 assign border_trim=(hpos<{4'd0,applied_crop}) ||
                    (hpos>=(9'd256-{4'd0,applied_crop}));
endmodule
