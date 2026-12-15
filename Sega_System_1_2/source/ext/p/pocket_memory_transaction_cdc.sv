// Mailbox transaction bridge: exactly one request and response outstanding.
// Bundled CDC buses are held stable from toggle until counterpart consumes.
// Same reset is asserted in both domains; caller must flush physical backend.
// Add explicit physical CDC constraints before hardware synthesis.
module pocket_memory_transaction_cdc #(
 parameter integer REQ_W=15,RSP_W=32
)(
 input wire src_clk,dst_clk,reset,
 input wire src_req,input wire [REQ_W-1:0] src_arg,
 output wire src_ready,output reg src_valid,output reg [RSP_W-1:0] src_data,
 output wire dst_req,output wire [REQ_W-1:0] dst_arg,
 input wire dst_ready,dst_valid,input wire [RSP_W-1:0] dst_data,
 output wire src_busy
);
 wire sr,dr;
 pocket_reset_release rs(src_clk,reset,sr);
 pocket_reset_release rd(dst_clk,reset,dr);
 reg req_toggle,rsp_toggle;
 (* async_reg="true" *) reg [1:0] req_sync,rsp_sync;
 reg [REQ_W-1:0] held_req;
 reg [RSP_W-1:0] held_rsp;
 reg [REQ_W-1:0] dst_latched;
 reg dst_offer,dst_wait;
 reg src_pending;
 reg seen_req,seen_rsp;
 assign src_ready=!sr&&!src_pending;
 assign src_busy=sr||src_pending;
 assign dst_req=!dr&&dst_offer;
 assign dst_arg=dst_latched;
 always @(posedge src_clk or posedge sr) begin
  if(sr)begin req_toggle<=0;rsp_sync<=0;held_req<=0;src_pending<=0;src_valid<=0;src_data<=0;seen_rsp<=0;end
  else begin
   rsp_sync<={rsp_sync[0],rsp_toggle};
   src_valid<=0;
   if(src_req&&src_ready)begin held_req<=src_arg;req_toggle<=!req_toggle;src_pending<=1;end
   if(src_pending&&rsp_sync[1]!=seen_rsp)begin
    seen_rsp<=rsp_sync[1];src_data<=held_rsp;src_valid<=1;src_pending<=0;
   end
  end
 end
 always @(posedge dst_clk or posedge dr) begin
  if(dr)begin req_sync<=0;rsp_toggle<=0;held_rsp<=0;dst_latched<=0;dst_offer<=0;dst_wait<=0;seen_req<=0;end
  else begin
   req_sync<={req_sync[0],req_toggle};
   if(!dst_offer&&!dst_wait&&req_sync[1]!=seen_req)begin
    seen_req<=req_sync[1];dst_latched<=held_req;dst_offer<=1;
   end
   if(dst_req&&dst_ready)begin dst_offer<=0;dst_wait<=1;end
   if(dst_valid&&(dst_wait||(dst_req&&dst_ready)))begin
    held_rsp<=dst_data;rsp_toggle<=!rsp_toggle;dst_wait<=0;
   end
  end
 end
endmodule
