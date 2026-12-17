module deco32_sprite_divider(
 input wire clk,reset,start,input wire [20:0] numerator,input wire [9:0] denominator,
 output reg busy,done,invalid,output reg [20:0] quotient,output reg [9:0] remainder
);
 reg [20:0] bits;reg [9:0] den;reg [4:0] left;
 wire [10:0] trial0={remainder,bits[20]};
 wire [11:0] diff0={1'b0,trial0}-{2'b0,den};
 wire ge0=!diff0[11];
 wire [9:0] r0=ge0?diff0[9:0]:trial0[9:0];
 wire [10:0] trial1={r0,bits[19]};
 wire [11:0] diff1={1'b0,trial1}-{2'b0,den};
 wire ge1=!diff1[11];
 wire [9:0] r1=ge1?diff1[9:0]:trial1[9:0];
 always @(posedge clk)begin
  done<=0;
  if(reset)begin busy<=0;done<=0;invalid<=0;quotient<=0;remainder<=0;bits<=0;den<=0;left<=0;end
  else if(!busy&&start)begin
   invalid<=denominator==0;quotient<=0;remainder<=0;
   if(denominator==0)done<=1;else begin busy<=1;bits<=numerator;den<=denominator;left<=21;end
  end else if(busy)begin
   if(left==1)begin remainder<=r0;quotient<={quotient[19:0],ge0};bits<={bits[19:0],1'b0};left<=0;busy<=0;done<=1;end
   else begin remainder<=r1;quotient<={quotient[18:0],ge0,ge1};bits<={bits[18:0],2'b0};left<=left-2;end
  end
 end
endmodule
