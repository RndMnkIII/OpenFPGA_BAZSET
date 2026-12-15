// SPDX-License-Identifier: BSD-3-Clause
// Copyright (c) 2026 BAZSET
// Generic precomputed coefficient lookup. No phoneme or game data.
// Combinational read for the prototype sample latch. A synchronous
// registered implementation should be evaluated for BRAM inference.
module speech_coeff_rom #(
 parameter F1_FILE = "generated_filter_coeffs_756000/reduced_f1_bundle.hex",
 parameter F2V_FILE = "generated_filter_coeffs_756000/reduced_f2v_bundle.hex",
 parameter FN_FILE = "generated_filter_coeffs_756000/reduced_fn_bundle.hex",
 parameter F2N_FILE = "generated_filter_coeffs_756000/reduced_f2n_bundle.hex",
 parameter F3_FILE = "generated_filter_coeffs_756000/reduced_f3_bundle.hex",
 parameter F4_FILE = "generated_filter_coeffs_756000/reduced_f4_bundle.hex",
 parameter FX_FILE = "generated_filter_coeffs_756000/reduced_fx_bundle.hex"
)(
 input wire [3:0] f1,
 input wire [4:0] f2,
 input wire [3:0] f2q,
 input wire [3:0] f3,
 output wire [167:0] coeff_f1,
 output wire [167:0] coeff_f2v,
 output wire [167:0] coeff_fn,
 output wire [167:0] coeff_f2n,
 output wire [167:0] coeff_f3,
 output wire [167:0] coeff_f4,
 output wire [167:0] coeff_fx
);
 reg [167:0] rom_f1[0:15], rom_f3[0:15];
 reg [167:0] rom_f2v[0:511], rom_f2n[0:511];
 reg [167:0] rom_fn[0:0], rom_f4[0:0], rom_fx[0:0];
 initial begin
  $readmemh(F1_FILE,rom_f1);
  $readmemh(F2V_FILE,rom_f2v);
  $readmemh(FN_FILE,rom_fn);
  $readmemh(F2N_FILE,rom_f2n);
  $readmemh(F3_FILE,rom_f3);
  $readmemh(F4_FILE,rom_f4);
  $readmemh(FX_FILE,rom_fx);
 end
 // F2 index = 16*f2+f2q. Within each bundle: b0 at low 24 bits;
 // b1,b2,b3,a1,a2,a3 in ascending bit order; feedback pre-negated.
 assign coeff_f1=rom_f1[f1];
 assign coeff_f2v=rom_f2v[{f2,f2q}];
 assign coeff_fn=rom_fn[0];
 assign coeff_f2n=rom_f2n[{f2,f2q}];
 assign coeff_f3=rom_f3[f3];
 assign coeff_f4=rom_f4[0];
 assign coeff_fx=rom_fx[0];
endmodule
