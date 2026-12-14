`timescale 1ns/1ps
// SPDX-License-Identifier: BSD-3-Clause
// Copyright (c) 2026 BAZSET.
// Generic SC-01 filter-chain architecture adapted from MAME votrax.cpp
// (Copyright Olivier Galibert). See SC01_DIGITAL_LICENSE.txt.
// No proprietary speech data or upstream FPGA speech RTL is incorporated.
// Samples internal signed Q14 amplitudes; coefficients signed Q3.20.
// Each coefficient bundle packs {a3,a2,a1,b3,b2,b1,b0}; a's are pre-negated.
module sc01_analog_pipeline(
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
    localparam IDLE=0, WAIT_SRC=1, WAIT_FIRST=2, WAIT_SPLIT=3,
               WAIT_SECOND=4, WAIT_F3=5, WAIT_F4=6, WAIT_CLOSURE=7,
               WAIT_FX=8, WAIT_PCM=9;
    reg [3:0] state;
    reg [167:0] f1_coeff_l,fn_coeff_l;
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
    wire signed [27:0] raw_noise = (pitch[6] && noise_bit) ?
                                      28'sd81920000 : -28'sd81920000;
    assign busy = state!=IDLE;
    wire take=(state==IDLE)&&sample_ce;
    wire vv,vn,vnf,vnl,vc,vp;
    wire signed [31:0] voice,noise_sample,noise_f2,noise_late,closed,scaled;
    wire vf1,vfn,vf2v,vf2n,vf3,vf4,vfx;
    wire signed [27:0] yf1,yfn,yf2v,yf2n,yf3,yf4,yfx;
    wire start_first=(state==WAIT_SRC)&&vv&&vn;
    wire start_split=(state==WAIT_FIRST)&&vf1&&vfn;
    wire start_second=(state==WAIT_SPLIT)&&vnf&&vnl;
    wire start_f3=(state==WAIT_SECOND)&&vf2v&&vf2n;
    wire start_f4=(state==WAIT_F3)&&vf3;
    wire start_close=(state==WAIT_F4)&&vf4;
    wire start_fx=(state==WAIT_CLOSURE)&&vc;
    wire start_pcm=(state==WAIT_FX)&&vfx;
    speech_gain_exact #(.DIVISOR(15)) gv(clk,reset,take,glottal,va,voice,vv);
    speech_gain_exact #(.DIVISOR(15)) gn(clk,reset,take,raw_noise,fa,noise_sample,vn);
    speech_gain_exact #(.DIVISOR(15)) gf(clk,reset,start_split,yfn,fc_l,noise_f2,vnf);
    speech_gain_exact #(.DIVISOR(15)) gl(clk,reset,start_split,yfn,(4'd15-fc_l),noise_late,vnl);
    speech_gain_exact #(.DIVISOR(7)) gc(clk,reset,start_close,yf4,{1'b0,(3'd7-closure_l)},closed,vc);
    speech_gain_exact #(.DIVISOR(10)) gp(clk,reset,start_pcm,yfx,4'd7,scaled,vp);

    // F1 shapes the voiced source; FN shapes the fricative noise.
    speech_iir3 f1(.clk(clk),.reset(reset),.start(start_first),.sample(voice[27:0]),
        .b0(f1_coeff_l[0+:24]),.b1(f1_coeff_l[24+:24]),.b2(f1_coeff_l[48+:24]),.b3(f1_coeff_l[72+:24]),
        .a1(f1_coeff_l[96+:24]),.a2(f1_coeff_l[120+:24]),.a3(f1_coeff_l[144+:24]),
        .result(yf1),.busy(),.valid(vf1));
    speech_iir3 fn(.clk(clk),.reset(reset),.start(start_first),.sample(noise_sample[27:0]),
        .b0(fn_coeff_l[0+:24]),.b1(fn_coeff_l[24+:24]),.b2(fn_coeff_l[48+:24]),.b3(fn_coeff_l[72+:24]),
        .a1(fn_coeff_l[96+:24]),.a2(fn_coeff_l[120+:24]),.a3(fn_coeff_l[144+:24]),
        .result(yfn),.busy(),.valid(vfn));

    // A fraction of the noise enters through its own F2 response;
    // the remainder enters downstream of F3.
    speech_iir3 f2v(.clk(clk),.reset(reset),.start(start_second),.sample(yf1),
        .b0(f2v_coeff_l[0+:24]),.b1(f2v_coeff_l[24+:24]),.b2(f2v_coeff_l[48+:24]),.b3(f2v_coeff_l[72+:24]),
        .a1(f2v_coeff_l[96+:24]),.a2(f2v_coeff_l[120+:24]),.a3(f2v_coeff_l[144+:24]),
        .result(yf2v),.busy(),.valid(vf2v));
    speech_iir3 f2n(.clk(clk),.reset(reset),.start(start_second),.sample(noise_f2[27:0]),
        .b0(f2n_coeff_l[0+:24]),.b1(f2n_coeff_l[24+:24]),.b2(f2n_coeff_l[48+:24]),.b3(f2n_coeff_l[72+:24]),
        .a1(f2n_coeff_l[96+:24]),.a2(f2n_coeff_l[120+:24]),.a3(f2n_coeff_l[144+:24]),
        .result(yf2n),.busy(),.valid(vf2n));
    speech_iir3 f3(.clk(clk),.reset(reset),.start(start_f3),.sample(add_sat(yf2v,yf2n)),
        .b0(f3_coeff_l[0+:24]),.b1(f3_coeff_l[24+:24]),.b2(f3_coeff_l[48+:24]),.b3(f3_coeff_l[72+:24]),
        .a1(f3_coeff_l[96+:24]),.a2(f3_coeff_l[120+:24]),.a3(f3_coeff_l[144+:24]),
        .result(yf3),.busy(),.valid(vf3));
    speech_iir3 f4(.clk(clk),.reset(reset),.start(start_f4),.sample(add_sat(yf3,noise_late[27:0])),
        .b0(f4_coeff_l[0+:24]),.b1(f4_coeff_l[24+:24]),.b2(f4_coeff_l[48+:24]),.b3(f4_coeff_l[72+:24]),
        .a1(f4_coeff_l[96+:24]),.a2(f4_coeff_l[120+:24]),.a3(f4_coeff_l[144+:24]),
        .result(yf4),.busy(),.valid(vf4));
    speech_iir3 fx(.clk(clk),.reset(reset),.start(start_fx),.sample(closed[27:0]),
        .b0(fx_coeff_l[0+:24]),.b1(fx_coeff_l[24+:24]),.b2(fx_coeff_l[48+:24]),.b3(fx_coeff_l[72+:24]),
        .a1(fx_coeff_l[96+:24]),.a2(fx_coeff_l[120+:24]),.a3(fx_coeff_l[144+:24]),
        .result(yfx),.busy(),.valid(vfx));

    // Coefficients/control inputs captured once for a whole speech sample;
    // another filter-state update during processing cannot tear the chain.
    always @(posedge clk) begin
        if(reset) begin
            state<=IDLE; valid<=0; overrun<=0; pcm<=0;fc_l<=0;closure_l<=7;
            f1_coeff_l<=0;fn_coeff_l<=0;f2v_coeff_l<=0;f2n_coeff_l<=0;f3_coeff_l<=0;f4_coeff_l<=0;fx_coeff_l<=0;
        end else begin
            valid<=0;
            overrun<=busy&&sample_ce;
            case(state)
                IDLE: if(sample_ce) begin
                    fc_l<=fc;closure_l<=closure;f1_coeff_l<=coeff_f1;fn_coeff_l<=coeff_fn;
                    f2v_coeff_l<=coeff_f2v; f2n_coeff_l<=coeff_f2n;
                    f3_coeff_l<=coeff_f3; f4_coeff_l<=coeff_f4; fx_coeff_l<=coeff_fx;
                    state<=WAIT_SRC;
                end
                WAIT_SRC: if(start_first) state<=WAIT_FIRST;
                WAIT_FIRST: if(start_split) state<=WAIT_SPLIT;
                WAIT_SPLIT: if(start_second) state<=WAIT_SECOND;
                WAIT_SECOND: if(start_f3) state<=WAIT_F3;
                WAIT_F3: if(start_f4) state<=WAIT_F4;
                WAIT_F4: if(start_close) state<=WAIT_CLOSURE;
                WAIT_CLOSURE: if(start_fx) state<=WAIT_FX;
                WAIT_FX: if(start_pcm) state<=WAIT_PCM;
                WAIT_PCM: if(vp) begin
                    if(scaled>32767) pcm<=16'sh7fff;
                    else if(scaled< -32768) pcm<=16'sh8000;
                    else pcm<=scaled[15:0];
                    valid<=1; state<=IDLE;
                end
                default:state<=IDLE;
            endcase
        end
    end
endmodule

 // Exact signed truncation toward zero, one restoring quotient bit per clock.
module speech_gain_exact #(parameter [4:0] DIVISOR=5'd15)(
 input wire clk,reset,start,
 input wire signed [27:0] x,
 input wire [3:0] gain,
 output reg signed [31:0] result,
 output reg valid
);
 reg [2:0] stage;
 reg signed [27:0] x_l;
 reg [3:0] gain_l;
 reg signed [31:0] product;
 reg neg;
 reg [31:0] bits;
 reg [4:0] rem_l;
 reg [5:0] count;
 wire [5:0] trial={rem_l,bits[31]};
 wire ge=(trial>={1'b0,DIVISOR});
 wire [5:0] reduced=ge?trial-{1'b0,DIVISOR}:trial;
 always @(posedge clk) begin
  if(reset) begin
   stage<=0;valid<=0;result<=0;x_l<=0;gain_l<=0;
   product<=0;neg<=0;bits<=0;rem_l<=0;count<=0;
  end else begin
   valid<=0;
   case(stage)
    0: if(start) begin x_l<=x;gain_l<=gain;stage<=1;end
    1: begin product<=x_l*$signed({1'b0,gain_l});stage<=2;end
    2: begin
      neg<=product[31];bits<=product[31] ? -product : product;
      rem_l<=0;count<=0;stage<=3;
    end
    3: begin
      rem_l<=reduced[4:0];bits<={bits[30:0],ge};
      if(count==31) stage<=4;
      else count<=count+1'b1;
    end
    4: begin result<=neg ? -$signed(bits) : $signed(bits);valid<=1;stage<=0;end
    default: stage<=0;
   endcase
  end
 end
endmodule
