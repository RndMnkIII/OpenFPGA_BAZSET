// Original generic one-word asynchronous ready/valid mailbox.
// Common asynchronous reset assertion; separate synchronized releases.
// Source payload remains stable from request toggle until returned acknowledge.
// Only request/ack cross via synchronizers. Bundled payload requires a physical
// max-delay constraint satisfying capture after the two request synchronizer edges.
module bazset_pcm_mailbox #(parameter integer WIDTH=16)(
 input wire src_clk,dst_clk,async_reset,
 input wire src_valid,input wire [WIDTH-1:0] src_data,
 output wire src_ready,
 output reg dst_valid,output reg [WIDTH-1:0] dst_data,
 input wire dst_ready
);
 wire sr,dr;
 bazset_reset_release sr_sync(src_clk,async_reset,sr);
 bazset_reset_release dr_sync(dst_clk,async_reset,dr);
 reg req,ack;
 reg [WIDTH-1:0] held;
 (* async_reg="true" *) reg ack_1,ack_2,req_1,req_2;
 assign src_ready=!sr&&(req==ack_2);
 always @(posedge src_clk or posedge sr) begin
   if(sr) begin req<=0;held<=0;ack_1<=0;ack_2<=0;end
   else begin
     ack_1<=ack;ack_2<=ack_1;
     if(src_valid&&src_ready) begin held<=src_data;req<=!req;end
   end
 end
 always @(posedge dst_clk or posedge dr) begin
   if(dr) begin ack<=0;req_1<=0;req_2<=0;dst_valid<=0;dst_data<=0;end
   else begin
     req_1<=req;req_2<=req_1;
     if(dst_valid) begin
       if(dst_ready)begin ack<=req_2;dst_valid<=0;end
     end else if(req_2!=ack)begin dst_data<=held;dst_valid<=1;end
   end
 end
endmodule
