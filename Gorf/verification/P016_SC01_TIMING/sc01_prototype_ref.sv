// SPDX-License-Identifier: BSD-3-Clause
// Generic SC-01 stand-alone prototype. External parameter loading required.
module sc01_prototype_ref(
 input wire clk,reset,enabled,strobe,
 input wire [7:0] command_data,
 input wire load_en,
 input wire [5:0] load_addr,
 input wire [47:0] load_data,
 output wire loaded,ready,valid,busy,overrun,
 output wire signed [15:0] pcm
);
 wire [47:0] params;
 wire [5:0] lookup_phone;
 speech_param_store store(.clk(clk),.reset(reset),.load_en(load_en&&!enabled),
   .load_addr(load_addr),.load_data(load_data),.read_addr(lookup_phone),.params(params),.loaded(loaded));
 wire synth_reset=reset||!loaded||!enabled;
 wire master_ce,commit,sample_ce,logic_ce,internal_ready;
 wire [1:0] inflection;
 speech_ce rate(.clk(clk),.reset(synth_reset),.ce(master_ce));
 sc01_timing timing(.clk(clk),.reset(synth_reset),.master_ce(master_ce),.strobe(strobe),
   .phone(command_data[5:0]),.inflection(command_data[7:6]),.duration(params[42:36]),
   .lookup_phone(lookup_phone),.pitch(inflection),.ready(internal_ready),
   .commit(commit),.sample_ce(sample_ce),.logic_ce(logic_ce));
 assign ready=synth_reset?1'b1:internal_ready;
 wire [3:0] f1,f2q,f3,va,fa,fc;
 wire [4:0] f2;
 wire [7:0] pitch;
 wire [2:0] closure;
 wire noise_bit,filter_commit;
 sc01_digital_state digital_state(.clk(clk),.reset(synth_reset),.chip_ce(logic_ce),
   .phone_commit(commit),.inflection(inflection),.p_f1(params[3:0]),.p_f2(params[7:4]),
   .p_f2q(params[11:8]),.p_f3(params[15:12]),.p_va(params[19:16]),.p_fa(params[23:20]),
   .p_fc(params[27:24]),.p_vd(params[31:28]),.p_cld(params[35:32]),.p_duration(params[42:36]),
   .p_closure(params[43]),.p_pause(params[44]),.f1(f1),.f2(f2),.f2q(f2q),
   .f3(f3),.va(va),.fa(fa),.fc(fc),.pitch(pitch),.noise_bit(noise_bit),.closure(closure),
   .filter_commit(filter_commit));
 wire [167:0] coeff_f1,coeff_f2v,coeff_fn,coeff_f2n,coeff_f3,coeff_f4,coeff_fx;
 speech_coeff_rom_sync coeffs(.clk(clk),.f1(f1),.f2(f2),.f2q(f2q),.f3(f3),
   .coeff_f1(coeff_f1),.coeff_f2v(coeff_f2v),.coeff_fn(coeff_fn),.coeff_f2n(coeff_f2n),
   .coeff_f3(coeff_f3),.coeff_f4(coeff_f4),.coeff_fx(coeff_fx));
 sc01_analog_pipeline_ref analog(.clk(clk),.reset(synth_reset),.sample_ce(sample_ce),
   .pitch(pitch),.va(va),.fa(fa),.fc(fc),.closure(closure),.noise_bit(noise_bit),
   .coeff_f1(coeff_f1),.coeff_f2v(coeff_f2v),.coeff_fn(coeff_fn),.coeff_f2n(coeff_f2n),
   .coeff_f3(coeff_f3),.coeff_f4(coeff_f4),.coeff_fx(coeff_fx),.pcm(pcm),.valid(valid),
   .busy(busy),.overrun(overrun));
endmodule


