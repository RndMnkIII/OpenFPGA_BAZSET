// Generic integer clock divider. Preserve legacy phase relationships.
// master is supplied by the platform clock generator, not an inferred PLL.
module arcade_clock_divider #(parameter H0=5,H1=10,H2=6,H3=12)(
 input wire master,reset,
 output reg c0,c1,c2,c3);
 initial begin c0=0;c1=0;c2=0;c3=0;end
 localparam W0=$clog2(H0+1),W1=$clog2(H1+1),W2=$clog2(H2+1),W3=$clog2(H3+1);
 reg [W0-1:0] n0=0;
 reg [W1-1:0] n1=0;
 reg [W2-1:0] n2=0;
 reg [W3-1:0] n3=0;
 always @(posedge master or posedge reset)begin
  if(reset)begin c0<=0;c1<=0;c2<=0;c3<=0;n0<=0;n1<=0;n2<=0;n3<=0;end
  else begin
   if(n0==H0-1)begin n0<=0;c0<=~c0;end else n0<=n0+1'b1;
   if(n1==H1-1)begin n1<=0;c1<=~c1;end else n1<=n1+1'b1;
   if(n2==H2-1)begin n2<=0;c2<=~c2;end else n2<=n2+1'b1;
   if(n3==H3-1)begin n3<=0;c3<=~c3;end else n3<=n3+1'b1;
  end
 end
endmodule


