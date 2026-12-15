`timescale 1ns/1ps
// SPDX-License-Identifier: BSD-3-Clause
// Copyright (c) 2026 BAZSET.
// Generic SC-01 filter-chain architecture adapted from MAME votrax.cpp
// (Copyright Olivier Galibert). See SC01_DIGITAL_LICENSE.txt.
// No proprietary speech data or upstream FPGA speech RTL is incorporated.
// Samples internal signed Q14 amplitudes; coefficients signed Q3.20.
// Each coefficient bundle packs {a3,a2,a1,b3,b2,b1,b0}; a's are pre-negated.
module sc01_analog_pipeline_ref(
    input wire clk,reset,sample_ce,
    input wire [7:0] pitch,
    input wire [3:0] va,fa,fc,
    input wire [2:0] closure,
    input wire noise_bit,
    input wire [167:0] coeff_f1,coeff_f2v,coeff_fn,coeff_f2n,
                       coeff_f3,coeff_f4,coeff_fx,
    output reg signed [15:0] pcm,
    output reg valid,
    output wire busy,
    output reg overrun
);
    localparam IDLE=3'd0, WAIT_FIRST=3'd1, WAIT_SECOND=3'd2,
               WAIT_F3=3'd3, WAIT_F4=3'd4, WAIT_FX=3'd5;
    reg [2:0] state;
    reg [3:0] fc_l;
    reg [2:0] closure_l;
    reg [167:0] f2v_coeff_l,f2n_coeff_l,f3_coeff_l,f4_coeff_l,fx_coeff_l;
    // Rounded signed Q14 representation of the nine-entry ladder wave.
    function automatic signed [27:0] glottal_wave(input [7:0] phase);
        case(phase[7:3])
            5'd1:glottal_wave=-28'sd9362;
            5'd2:glottal_wave=28'sd16384;
            5'd3:glottal_wave=28'sd14043;
            5'd4:glottal_wave=28'sd11703;
            5'd5:glottal_wave=28'sd9362;
            5'd6:glottal_wave=28'sd7022;
            5'd7:glottal_wave=28'sd4681;
            5'd8:glottal_wave=28'sd2341;
            default:glottal_wave=0;
        endcase
    endfunction
    wire signed [27:0] glottal=glottal_wave(pitch);

    function automatic signed [27:0] gain15(
        input signed [27:0] x,input [3:0] gain);
        reg signed [31:0] product;
        begin product=x*$signed({1'b0,gain}); gain15=product/32'sd15; end
    endfunction
    function automatic signed [27:0] gain7(
        input signed [27:0] x,input [2:0] gain);
        reg signed [31:0] product;
        begin product=x*$signed({1'b0,gain}); gain7=product/32'sd7; end
    endfunction
    function automatic signed [27:0] add_sat(
        input signed [27:0] a,input signed [27:0] b);
        reg signed [28:0] wide;
        begin
            wide={a[27],a}+{b[27],b};
            if(wide>29'sd134217727) add_sat=28'sh7ffffff;
            else if(wide< -29'sd134217728) add_sat=28'sh8000000;
            else add_sat=wide[27:0];
        end
    endfunction
    function automatic signed [15:0] final_pcm(input signed [27:0] sample);
        reg signed [31:0] scaled;
        begin
            // MAME output gain=.35 and Q14->Q15=2: factor=7/10.
            scaled=(sample*32'sd7)/32'sd10;
            if(scaled>32767) final_pcm=16'sh7fff;
            else if(scaled< -32768) final_pcm=16'sh8000;
            else final_pcm=scaled[15:0];
        end
    endfunction

    wire signed [27:0] voice= gain15(glottal,va);
    wire signed [27:0] raw_noise = (pitch[6] && noise_bit) ?
                                      28'sd81920000 : -28'sd81920000;
    wire signed [27:0] noise_sample=gain15(raw_noise,fa);
    assign busy = state!=IDLE;
    wire start_first=(state==IDLE) && sample_ce;
    wire vf1,vfn,vf2v,vf2n,vf3,vf4,vfx;
    wire signed [27:0] yf1,yfn,yf2v,yf2n,yf3,yf4,yfx;
    wire start_second=(state==WAIT_FIRST)&&vf1&&vfn;
    wire start_f3=(state==WAIT_SECOND)&&vf2v&&vf2n;
    wire start_f4=(state==WAIT_F3)&&vf3;
    wire start_fx=(state==WAIT_F4)&&vf4;

    // F1 shapes the voiced source; FN shapes the fricative noise.
    speech_iir3_ref f1(.clk(clk),.reset(reset),.start(start_first),.sample(voice),
        .b0(coeff_f1[0+:24]),.b1(coeff_f1[24+:24]),.b2(coeff_f1[48+:24]),.b3(coeff_f1[72+:24]),
        .a1(coeff_f1[96+:24]),.a2(coeff_f1[120+:24]),.a3(coeff_f1[144+:24]),
        .result(yf1),.busy(),.valid(vf1));
    speech_iir3_ref fn(.clk(clk),.reset(reset),.start(start_first),.sample(noise_sample),
        .b0(coeff_fn[0+:24]),.b1(coeff_fn[24+:24]),.b2(coeff_fn[48+:24]),.b3(coeff_fn[72+:24]),
        .a1(coeff_fn[96+:24]),.a2(coeff_fn[120+:24]),.a3(coeff_fn[144+:24]),
        .result(yfn),.busy(),.valid(vfn));

    // A fraction of the noise enters through its own F2 response;
    // the remainder enters downstream of F3.
    wire signed [27:0] noise_f2=gain15(yfn,fc_l);
    wire signed [27:0] noise_late=gain15(yfn,(4'd15-fc_l));
    speech_iir3_ref f2v(.clk(clk),.reset(reset),.start(start_second),.sample(yf1),
        .b0(f2v_coeff_l[0+:24]),.b1(f2v_coeff_l[24+:24]),.b2(f2v_coeff_l[48+:24]),.b3(f2v_coeff_l[72+:24]),
        .a1(f2v_coeff_l[96+:24]),.a2(f2v_coeff_l[120+:24]),.a3(f2v_coeff_l[144+:24]),
        .result(yf2v),.busy(),.valid(vf2v));
    speech_iir3_ref f2n(.clk(clk),.reset(reset),.start(start_second),.sample(noise_f2),
        .b0(f2n_coeff_l[0+:24]),.b1(f2n_coeff_l[24+:24]),.b2(f2n_coeff_l[48+:24]),.b3(f2n_coeff_l[72+:24]),
        .a1(f2n_coeff_l[96+:24]),.a2(f2n_coeff_l[120+:24]),.a3(f2n_coeff_l[144+:24]),
        .result(yf2n),.busy(),.valid(vf2n));
    speech_iir3_ref f3(.clk(clk),.reset(reset),.start(start_f3),.sample(add_sat(yf2v,yf2n)),
        .b0(f3_coeff_l[0+:24]),.b1(f3_coeff_l[24+:24]),.b2(f3_coeff_l[48+:24]),.b3(f3_coeff_l[72+:24]),
        .a1(f3_coeff_l[96+:24]),.a2(f3_coeff_l[120+:24]),.a3(f3_coeff_l[144+:24]),
        .result(yf3),.busy(),.valid(vf3));
    speech_iir3_ref f4(.clk(clk),.reset(reset),.start(start_f4),.sample(add_sat(yf3,noise_late)),
        .b0(f4_coeff_l[0+:24]),.b1(f4_coeff_l[24+:24]),.b2(f4_coeff_l[48+:24]),.b3(f4_coeff_l[72+:24]),
        .a1(f4_coeff_l[96+:24]),.a2(f4_coeff_l[120+:24]),.a3(f4_coeff_l[144+:24]),
        .result(yf4),.busy(),.valid(vf4));
    speech_iir3_ref fx(.clk(clk),.reset(reset),.start(start_fx),.sample(gain7(yf4,(3'd7-closure_l))),
        .b0(fx_coeff_l[0+:24]),.b1(fx_coeff_l[24+:24]),.b2(fx_coeff_l[48+:24]),.b3(fx_coeff_l[72+:24]),
        .a1(fx_coeff_l[96+:24]),.a2(fx_coeff_l[120+:24]),.a3(fx_coeff_l[144+:24]),
        .result(yfx),.busy(),.valid(vfx));

    // Coefficients/control inputs captured once for a whole speech sample;
    // another filter-state update during processing cannot tear the chain.
    always @(posedge clk) begin
        if(reset) begin
            state<=IDLE; valid<=0; overrun<=0; pcm<=0;fc_l<=0;closure_l<=7;
            f2v_coeff_l<=0;f2n_coeff_l<=0;f3_coeff_l<=0;f4_coeff_l<=0;fx_coeff_l<=0;
        end else begin
            valid<=0;
            overrun<=busy&&sample_ce;
            case(state)
                IDLE: if(sample_ce) begin
                    fc_l<=fc;closure_l<=closure;
                    f2v_coeff_l<=coeff_f2v; f2n_coeff_l<=coeff_f2n;
                    f3_coeff_l<=coeff_f3; f4_coeff_l<=coeff_f4; fx_coeff_l<=coeff_fx;
                    state<=WAIT_FIRST;
                end
                WAIT_FIRST: if(start_second) state<=WAIT_SECOND;
                WAIT_SECOND: if(start_f3) state<=WAIT_F3;
                WAIT_F3: if(start_f4) state<=WAIT_F4;
                WAIT_F4: if(start_fx) state<=WAIT_FX;
                WAIT_FX: if(vfx) begin
                    pcm<=final_pcm(yfx); valid<=1; state<=IDLE;
                end
                default:state<=IDLE;
            endcase
        end
    end
endmodule

