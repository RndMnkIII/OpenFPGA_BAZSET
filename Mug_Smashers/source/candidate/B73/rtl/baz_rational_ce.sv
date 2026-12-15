// Standalone generic exact rational clock-enable candidate.
// Euclidean reduction is elaboration-time only; no runtime division.
module baz_rational_ce #(
    parameter int unsigned CLK_HZ=60000000,
    parameter int unsigned RATE_HZ=12000000
)(
    input logic clk, reset,
    output logic ce
);
    function automatic int unsigned gcd(input int unsigned a,b);
        int unsigned t;
        begin
            while(b!=0) begin t=a%b; a=b; b=t; end
            gcd=(a==0)?1:a;
        end
    endfunction
    localparam int unsigned G=gcd(CLK_HZ,RATE_HZ);
    localparam int unsigned DEN=CLK_HZ/G;
    localparam int unsigned NUM=RATE_HZ/G;
    localparam int W=DEN<=1?1:$clog2(DEN);
    logic [W-1:0] phase;
    logic [W:0] sum;
    always_comb sum={1'b0,phase}+(W+1)'(NUM);
    always_ff @(posedge clk) begin
        if(reset) begin phase<='0;ce<=1'b0;end
        else if(sum>=(W+1)'(DEN)) begin
            phase<=W'(sum-(W+1)'(DEN));ce<=1'b1;
        end else begin phase<=sum[W-1:0];ce<=1'b0;end
    end
    initial begin
        if(CLK_HZ==0 || RATE_HZ>CLK_HZ) $fatal(1,"invalid rational CE rate");
    end
endmodule
