`timescale 1ns/1ps
// P077: same arithmetic as the P003 mixer, split into five registered stages.
// The one-clock version missed 96 MHz by 9.2 ns. Output is 5 clk (52 ns) later.
module spacegun_audio_mixer(
 input logic clk,
 input logic signed [15:0] chip1,chip2,
 input logic [9:0] psg,
 input logic [7:0] pan0,pan1,pan2,pan3,
 output logic signed [15:0] out_l,out_r
);
 // Stage 1: magnitudes. Index 0..3 = chip1 L, chip1 R, chip2 L, chip2 R.
 logic s1_1,s2_1; logic [15:0] m1_1,m2_1; logic [7:0] g1[0:3]; logic [9:0] psg_1;
 // Stage 2: products
 logic s1_2,s2_2; logic [22:0] p2[0:3]; logic [9:0] psg_2;
 // Stage 3: first fold
 logic s1_3,s2_3; logic [17:0] hm3[0:3]; logic [9:0] h3[0:3]; logic [10:0] fold3[0:3]; logic [9:0] psg_3;
 // Stage 4: exact quotient, sign applied
 logic signed [20:0] t4[0:3]; logic [14:0] bias4;
 // Stage 5: sum and saturate
 logic signed [20:0] suml,sumr;
 wire [1:0] neg_count={1'b0,s1_3}+{1'b0,s2_3};
 wire [11:0] psg3x={2'b0,psg_3}+{1'b0,psg_3,1'b0};
 function automatic signed [15:0] sat16(input logic signed [20:0] x);
  if(x[20:15]!={6{x[20]}})sat16=x[20]?16'sh8000:16'sh7fff;
  else sat16=x[15:0];
 endfunction
 genvar k;
 generate for(k=0;k<4;k=k+1)begin:g_term
  wire [15:0] mag=(k<2)?m1_1:m2_1;
  wire sgn=(k<2)?s1_3:s2_3;
  wire [8:0] tail={1'b0,fold3[k][7:0]}+{6'b0,fold3[k][10:8]};
  wire [3:0] extra={1'b0,fold3[k][10:8]}+{3'b0,(tail>=9'd255)};
  wire [18:0] q={1'b0,hm3[k]}+{9'b0,h3[k]}+{15'b0,extra};
  always_ff @(posedge clk) begin
   p2[k]<=mag*g1[k];
   hm3[k]<=p2[k][22:5];
   h3[k]<=p2[k][22:13];
   fold3[k]<={1'b0,p2[k][22:13]}+{3'b0,p2[k][12:5]}+{3'b0,p2[k][4:0],3'b0};
   t4[k]<={{2{sgn}},q^{19{sgn}}};
  end
 end endgenerate
 always_ff @(posedge clk) begin
  s1_1<=chip1[15];s2_1<=chip2[15];
  m1_1<=chip1[15]?(~chip1+16'd1):chip1;
  m2_1<=chip2[15]?(~chip2+16'd1):chip2;
  g1[0]<=pan1;g1[1]<=pan0;g1[2]<=pan3;g1[3]<=pan2;
  psg_1<=psg;psg_2<=psg_1;psg_3<=psg_2;
  s1_2<=s1_1;s2_2<=s2_1;s1_3<=s1_2;s2_3<=s2_2;
  bias4<={psg3x,1'b0,neg_count};
  suml<=t4[0]+t4[2]+$signed({6'b0,bias4});
  sumr<=t4[1]+t4[3]+$signed({6'b0,bias4});
 end
 always_comb begin out_l=sat16(suml);out_r=sat16(sumr);end
endmodule
