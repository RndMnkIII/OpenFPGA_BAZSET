// Generic phase-accumulator clock-enable generator. No derived physical clock.
module fractional_ce #(
 parameter integer NUM=1, DEN=8,
 parameter integer W=$clog2(DEN)
)(input wire clk, reset, output reg ce);
 reg [W-1:0] phase;
 wire [W:0] sum = {1'b0,phase} + (W+1)'(NUM);
 always @(posedge clk) begin
   if(reset) begin phase<=0; ce<=0; end
   // For exact-width power-of-two DEN, threshold is the adder carry.
   // Removing DEN leaves the same W low bits. All other parameter sets retain
   // the original expression, including callers overriding W.
   else if(DEN>1 && ((DEN & (DEN-1))==0) && W==$clog2(DEN)) begin
     phase<=sum[W-1:0]; ce<=sum[W];
   end
   else if(sum >= (W+1)'(DEN)) begin phase<=W'(sum-(W+1)'(DEN)); ce<=1; end
   else begin phase<=sum[W-1:0]; ce<=0; end
 end
endmodule
