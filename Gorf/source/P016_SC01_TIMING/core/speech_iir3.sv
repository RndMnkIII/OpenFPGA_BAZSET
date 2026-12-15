// SPDX-License-Identifier: BSD-3-Clause
// Generic serial third-order IIR. P016 adds registered select/product/sum
// phases; identical signed arithmetic and feedback rounding to P015.
module speech_iir3(
 input wire clk,reset,start,
 input wire signed [27:0] sample,
 input wire signed [23:0] b0,b1,b2,b3,a1,a2,a3,
 output reg signed [27:0] result,
 output reg busy,valid
);
 reg [2:0] step,phase;
 reg signed [27:0] x0,x1,x2,x3,y1,y2,y3;
 reg signed [23:0] coeff[0:6], coeff_l;
 reg signed [55:0] accum,scaled;
 reg signed [27:0] operand;
 reg signed [51:0] product;
 wire signed [55:0] next_sum=accum+{{4{product[51]}},product};
 wire signed [27:0] clipped=scaled > 56'sd134217727 ? 28'sh7ffffff :
    scaled < -56'sd134217728 ? 28'sh8000000 : scaled[27:0];
 always @(posedge clk) begin
  if(reset) begin
   result<=0;busy<=0;valid<=0;step<=0;phase<=0;accum<=0;scaled<=0;
   x0<=0;x1<=0;x2<=0;x3<=0;y1<=0;y2<=0;y3<=0;
   operand<=0;coeff_l<=0;product<=0;
  end else begin
   valid<=0;
   if(start && !busy) begin
    x0<=sample; coeff[0]<=b0; coeff[1]<=b1; coeff[2]<=b2;
    coeff[3]<=b3; coeff[4]<=a1; coeff[5]<=a2; coeff[6]<=a3;
    accum<=0;step<=0;phase<=0;busy<=1;
   end else if(busy) case(phase)
    0: begin
      case(step)
       0: operand<=x0; 1: operand<=x1; 2: operand<=x2;
       3: operand<=x3; 4: operand<=y1; 5: operand<=y2;
       default: operand<=y3;
      endcase
      coeff_l<=coeff[step];phase<=1;
    end
    1: begin product<=operand*coeff_l;phase<=2;end
    2: begin
      accum<=next_sum;
      if(step==6) phase<=3;
      else begin step<=step+1'b1;phase<=0;end
    end
    3: begin scaled<=(accum+56'sd524288) >>> 20;phase<=4;end
    4: begin
      result<=clipped;valid<=1;busy<=0;
      x3<=x2;x2<=x1;x1<=x0;
      y3<=y2;y2<=y1;y1<=clipped;
    end
    default: begin phase<=0;busy<=0;end
   endcase
  end
 end
endmodule
