// Original producer for controller/configuration registers supplied in one
// decoded clock domain. Holds in-flight data until acceptance; coalesces
// changes while stalled into the latest following snapshot, not a raw PAD decoder.
module bazset_decoded_pad_source(
 input wire clk,reset,input wire [71:0] current_data,input wire ready,
 output reg valid,output reg [71:0] data
);
 reg initialized;
 always @(posedge clk)begin
   if(reset)begin data<=0;valid<=0;initialized<=0;end
   else if(!valid||ready)begin
     if(!initialized||current_data!=data)begin
       data<=current_data;valid<=1;initialized<=1;
     end else valid<=0;
   end
 end
endmodule
