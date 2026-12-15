// External 16-bit word reader for the original Sega sprite cadence.
// The controller must complete initial launch within 17 sys edges (first
// data consumption is at edge 18); subsequent crossing consumes at edge 22.
// Same-word adjacent bytes use a held lane. Reset must flush the backend too.
module pocket_sprite_word_fetch(
 input wire clk, reset, launch, input wire [16:0] launch_addr,
 input wire capture, input wire [16:0] byte_addr,
 output wire [7:0] byte_data, output wire byte_valid,
 output wire req, output wire [15:0] word_addr,
 input wire req_ready, rsp_valid, input wire [15:0] rsp_data,
 output reg busy, fault
);
 reg valid, waiting;
 reg [15:0] tag, held, pending;
 assign byte_valid=valid && tag==byte_addr[16:1];
 assign byte_data=byte_addr[0]?held[15:8]:held[7:0];
 assign req=busy&&!waiting;
 assign word_addr=pending;
 always @(posedge clk)begin
  if(reset)begin busy<=0;fault<=0;waiting<=0;valid<=0;tag<=0;held<=0;pending<=0;end
  else begin
   if(capture&&!byte_valid)fault<=1;
   if(launch && !(valid&&tag==launch_addr[16:1]))begin
    if(busy && pending!=launch_addr[16:1])fault<=1;
    else if(!busy)begin pending<=launch_addr[16:1];busy<=1;waiting<=0;end
   end
   if(req&&req_ready)waiting<=1;
   if(rsp_valid)begin
    if(busy&&(waiting||(req&&req_ready)))begin
     tag<=pending;held<=rsp_data;valid<=1;busy<=0;waiting<=0;
    end else fault<=1;
   end
  end
 end
endmodule
