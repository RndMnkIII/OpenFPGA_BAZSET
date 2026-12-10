`timescale 1ns/1ps
`default_nettype none

// Exact narrower MAME-style cubic resampler; same input/output cycle contract.
// See prove_bounds.py and README for full-domain fixed-point arithmetic proof.
// The original 17+3+1+23+1 stage schedule is retained exactly even though the
// phase recurrence and narrower division no longer require all those cycles.
module kaneko_mame_cubic_resampler_round3(
 input wire clk,input wire rst,input wire native_ce,
 input wire signed [14:0] native_sum,
 output reg signed [15:0] pcm_out,output reg pcm_ce
);
reg native_ce_d;
reg signed [14:0] s0,s1,s2,s3;
reg [2:0] history_count;
reg started;
reg [9:0] out_div;
wire out_tick=started&&(out_div==10'd999);
wire signed [14:0] cap0=native_ce_d?s1:s0;
wire signed [14:0] cap1=native_ce_d?s2:s1;
wire signed [14:0] cap2=native_ce_d?s3:s2;
wire signed [14:0] cap3=native_ce_d?native_sum:s3;

// Difference-factorization of the original coefficients. Every intermediate
// fits its signed width for all four arbitrary signed 15-bit input samples.
wire signed [15:0] d0=$signed({cap1[14],cap1})-$signed({cap0[14],cap0});
wire signed [15:0] d1=$signed({cap2[14],cap2})-$signed({cap1[14],cap1});
wire signed [15:0] d2=$signed({cap3[14],cap3})-$signed({cap2[14],cap2});
wire signed [16:0] dd0=$signed({d1[15],d1})-$signed({d0[15],d0});
wire signed [16:0] dd1=$signed({d2[15],d2})-$signed({d1[15],d1});
wire signed [17:0] c_comb=$signed({dd1[16],dd1})-$signed({dd0[16],dd0});
wire signed [18:0] d1_ext={{3{d1[15]}},d1};
wire signed [18:0] dd0_ext={{2{dd0[16]}},dd0};
wire signed [18:0] c_ext={c_comb[17],c_comb};
wire signed [18:0] b_comb=dd0_ext+(dd0_ext<<<1);
wire signed [18:0] a_comb=(d1_ext<<<2)+(d1_ext<<<1)-b_comb-c_ext;

reg signed [18:0] a_reg,b_reg,op;
reg signed [14:0] s1_reg;
wire signed [18:0] s1_ext={{4{s1_reg[14]}},s1_reg};
wire signed [18:0] s1_times6=(s1_ext<<<2)+(s1_ext<<<1);

// Exact phase quotient/remainder for n=(phase_num*1024+49), divide 99.
// Start phase_num=25: q=259,r=8. Each output advances numerator by
// 25*1024 = 258*99+58, modulo 99*1024. Quotient wraps modulo 1024.
reg [9:0] phase_q,p_reg;
reg [6:0] phase_rem;
wire phase_carry=phase_rem>=7'd41;
wire [9:0] phase_q_next=phase_q+10'd258+{9'd0,phase_carry};
wire [6:0] phase_r_next=phase_carry?phase_rem-7'd41:phase_rem+7'd58;
reg [4:0] phase_wait;

wire signed [10:0] p_signed=$signed({1'b0,p_reg});
wire signed [29:0] product=op*p_signed;
// Signed round-to-nearest, ties away from zero:
// positive=floor((v+512)/1024), negative=floor((v+511)/1024).
wire signed [29:0] product_rounded=product+(product[29]?30'sd511:30'sd512);
wire signed [18:0] rounded=19'(product_rounded>>>10);

// Horner final |op| <= 122881 over full signed15 history and legal phase.
// |op|+3 fits 17 bits, rounded quotient fits 15 bits. Six original leading
// zero iterations are intentionally consumed as idle clocks for exact PCM CE.
reg [16:0] d6_num;
reg [14:0] d6_quot;
reg [2:0] d6_rem;
reg [4:0] d6_count;
reg d6_neg;
wire [18:0] op_mag_plus3=op[18]?((~op)+19'd4):(op+19'd3);
wire [3:0] d6_trial={d6_rem,d6_num[16]};
wire d6_take=d6_trial>=4'd6;
wire [3:0] d6_rem_w=d6_take?(d6_trial-4'd6):d6_trial;
wire [14:0] d6_quot_next={d6_quot[13:0],d6_take};
wire signed [15:0] scaled_small=$signed({1'b0,d6_quot[11:0],3'b0});
reg [2:0] state;

always @(posedge clk) begin
 native_ce_d<=native_ce;
 pcm_ce<=0;
 if(rst)begin
  native_ce_d<=0;
  s0<=0;s1<=0;s2<=0;s3<=0;history_count<=0;
  started<=0;out_div<=0;phase_q<=10'd259;phase_rem<=7'd8;
  a_reg<=0;b_reg<=0;op<=0;s1_reg<=0;p_reg<=0;phase_wait<=0;
  d6_num<=0;d6_quot<=0;d6_rem<=0;d6_count<=0;d6_neg<=0;
  state<=0;pcm_out<=0;
 end else begin
  if(native_ce_d)begin
   s0<=s1;s1<=s2;s2<=s3;s3<=native_sum;
   if(history_count!=3'd4)history_count<=history_count+3'd1;
   if(!started)begin started<=1;out_div<=0;phase_q<=10'd259;phase_rem<=7'd8;end
  end
  if(started)begin
   if(out_tick)begin
    out_div<=0;phase_q<=phase_q_next;phase_rem<=phase_r_next;
    if(history_count>=3'd4&&state==3'd0)begin
     a_reg<=a_comb;b_reg<=b_comb;op<=c_ext;s1_reg<=cap1;p_reg<=phase_q;
     phase_wait<=5'd17;state<=3'd1;
    end
   end else out_div<=out_div+10'd1;
  end
  case(state)
   3'd0:begin end
   3'd1:begin
    phase_wait<=phase_wait-5'd1;
    if(phase_wait==5'd1)state<=3'd2;
   end
   3'd2:begin op<=b_reg+rounded;state<=3'd3;end
   3'd3:begin op<=a_reg+rounded;state<=3'd4;end
   3'd4:begin op<=s1_times6+rounded;state<=3'd5;end
   3'd5:begin
    d6_num<=op_mag_plus3[16:0];d6_quot<=0;d6_rem<=0;d6_count<=5'd23;
    d6_neg<=op[18];state<=3'd6;
   end
   3'd6:begin
    d6_count<=d6_count-5'd1;
    if(d6_count<=5'd17)begin
     d6_num<={d6_num[15:0],1'b0};d6_quot<=d6_quot_next;d6_rem<=d6_rem_w[2:0];
    end
    if(d6_count==5'd1)state<=3'd7;
   end
   3'd7:begin
    if(|d6_quot[14:12])pcm_out<=d6_neg?16'sh8000:16'sh7fff;
    else pcm_out<=d6_neg?-$signed(scaled_small):scaled_small;
    pcm_ce<=1;state<=3'd0;
   end
   default:state<=0;
  endcase
 end
end
endmodule
`default_nettype wire
