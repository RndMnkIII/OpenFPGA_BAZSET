// Original generic integer-ratio clock-enable divider.
// DIVIDE >= 1. Stopping source_enable holds phase; downstream remains in clk domain.
module bazset_rate_enable #(
 parameter integer DIVIDE=4,
 parameter integer WIDTH=(DIVIDE<=1)?1:$clog2(DIVIDE)
)(
 input wire clk,reset,source_enable,
 output wire tick
);
 localparam [WIDTH-1:0] LAST=WIDTH'(DIVIDE-1);
 reg [WIDTH-1:0] phase;
 assign tick=source_enable&&!reset&&(phase==LAST);
 always @(posedge clk) begin
   if(reset) phase<=0;
   else if(source_enable) begin
     if(phase==LAST) phase<=0;
     else phase<=phase+1'b1;
   end
 end
endmodule
