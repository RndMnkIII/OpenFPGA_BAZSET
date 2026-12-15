// Experimental 24-bit tile-row external read adapter for 32-system-clock slots.
// 32-bit padded row layout: word 2*row holds planes 0,1; 2*row+1 plane 2.
// No physical controller or production board integration yet.
module pocket_tile_row_fetch(
 input wire clk,reset,launch,
 input wire [14:0] row,
 output wire req, output wire [15:0] word_addr,
 input wire req_ready, rsp_valid, input wire [15:0] rsp_data,
 output reg busy,valid,overrun,
 output reg [23:0] pixels
);
 reg [14:0] saved;
 reg high_word,waiting;
 reg [15:0] low_word;
 assign req=busy&&!waiting;
 assign word_addr={saved,high_word};
 always @(posedge clk) begin
  if(reset)begin busy<=0;valid<=0;overrun<=0;saved<=0;high_word<=0;waiting<=0;low_word<=0;pixels<=0;end
  else begin
   valid<=0;
   if(launch)begin
    if(busy)overrun<=1;
    else begin saved<=row;busy<=1;high_word<=0;waiting<=0;end
   end
   if(req&&req_ready)waiting<=1;
   if(rsp_valid)begin
    if(!busy||!(waiting||(req&&req_ready)))overrun<=1;
    else begin
     waiting<=0;
     if(!high_word)begin low_word<=rsp_data;high_word<=1;end
     else begin pixels<={rsp_data[7:0],low_word};valid<=1;busy<=0;end
    end
   end
  end
 end
endmodule
