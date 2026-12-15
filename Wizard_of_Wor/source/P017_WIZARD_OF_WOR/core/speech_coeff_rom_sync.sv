// SPDX-License-Identifier: BSD-3-Clause
// Copyright (c) 2026 BAZSET
// Generic synchronous coefficient ROM alternative. No phoneme or game data.
// Outputs update on rising edge; consumers must latch the addressed row
// on a subsequent edge. Before the first edge, outputs are unspecified.
module speech_coeff_rom_sync #(
 parameter F1_FILE = "generated_filter_coeffs_756000/reduced_f1_bundle.hex",
 parameter F2V_FILE = "generated_filter_coeffs_756000/reduced_f2v_bundle.hex",
 parameter FN_FILE = "generated_filter_coeffs_756000/reduced_fn_bundle.hex",
 parameter F2N_FILE = "generated_filter_coeffs_756000/reduced_f2n_bundle.hex",
 parameter F3_FILE = "generated_filter_coeffs_756000/reduced_f3_bundle.hex",
 parameter F4_FILE = "generated_filter_coeffs_756000/reduced_f4_bundle.hex",
 parameter FX_FILE = "generated_filter_coeffs_756000/reduced_fx_bundle.hex"
)(
 input wire clk,
 input wire [3:0] f1,
 input wire [4:0] f2,
 input wire [3:0] f2q,
 input wire [3:0] f3,
 output reg [167:0] coeff_f1,
 output reg [167:0] coeff_f2v,
 output reg [167:0] coeff_fn,
 output reg [167:0] coeff_f2n,
 output reg [167:0] coeff_f3,
 output reg [167:0] coeff_f4,
 output reg [167:0] coeff_fx
);
 // A synchronous read pattern permits block RAM inference; actual
 // device-specific allocation must be confirmed in a map report.
 (* ramstyle="M10K" *) reg [167:0] rom_f1[0:15],rom_f3[0:15];
 (* ramstyle="M10K" *) reg [167:0] rom_f2v[0:511],rom_f2n[0:511];
 reg [167:0] rom_fn[0:0],rom_f4[0:0],rom_fx[0:0];
 initial begin
  $readmemh(F1_FILE,rom_f1);
  $readmemh(F2V_FILE,rom_f2v);
  $readmemh(FN_FILE,rom_fn);
  $readmemh(F2N_FILE,rom_f2n);
  $readmemh(F3_FILE,rom_f3);
  $readmemh(F4_FILE,rom_f4);
  $readmemh(FX_FILE,rom_fx);
 end
 always @(posedge clk) begin
  coeff_f1<=rom_f1[f1];
  coeff_f2v<=rom_f2v[{f2,f2q}];
  coeff_fn<=rom_fn[0];
  coeff_f2n<=rom_f2n[{f2,f2q}];
  coeff_f3<=rom_f3[f3];
  coeff_f4<=rom_f4[0];
  coeff_fx<=rom_fx[0];
 end
endmodule
