// Generic stereo sample mailbox: one outstanding atomic signed 16-bit pair.
// A source sample is accepted only with src_valid && src_ready; the producer
// must preserve both channels and valid while stalled. dst_valid and dst
// sample pair remain stable until dst_ready. This is a bundled-data CDC:
// held_data is stable until the returned acknowledge crosses back, and is
// captured one extra destination clock after detecting the synchronized req.
// Physical integration must constrain/verify the data bundle settling path,
// synchronizer placement, MTBF, clocks, and audio sample cadence separately.
// A shared asynchronous session reset flushes pending data and both toggles;
// local reset release waits two rising edges in each respective domain.
module pocket_stereo_mailbox(
 input wire src_clk, dst_clk, reset,
 input wire src_valid,
 output wire src_ready,
 input wire signed [15:0] src_left, src_right,
 output wire dst_valid,
 input wire dst_ready,
 output reg signed [15:0] dst_left, dst_right
);
 (* async_reg="true" *) reg [1:0] src_rst_pipe, dst_rst_pipe;
 always @(posedge src_clk or posedge reset)
   if(reset)src_rst_pipe<=2'b11;else src_rst_pipe<={src_rst_pipe[0],1'b0};
 always @(posedge dst_clk or posedge reset)
   if(reset)dst_rst_pipe<=2'b11;else dst_rst_pipe<={dst_rst_pipe[0],1'b0};

 reg [31:0] held_data;
 reg req_toggle, ack_toggle;
 (* async_reg="true" *) reg ack_meta, ack_sync, req_meta, req_sync;
 reg settle, pending_valid;
 assign src_ready=!src_rst_pipe[1]&&(ack_sync==req_toggle);
 assign dst_valid=!dst_rst_pipe[1]&&pending_valid;

 always @(posedge src_clk or posedge src_rst_pipe[1])begin
   if(src_rst_pipe[1])begin
     req_toggle<=0;held_data<=0;ack_meta<=0;ack_sync<=0;
   end else begin
     ack_meta<=ack_toggle;ack_sync<=ack_meta;
     if(src_valid&&src_ready)begin
       held_data<={src_left,src_right};
       req_toggle<=~req_toggle;
     end
   end
 end

 always @(posedge dst_clk or posedge dst_rst_pipe[1])begin
   if(dst_rst_pipe[1])begin
     req_meta<=0;req_sync<=0;ack_toggle<=0;settle<=0;
     pending_valid<=0;dst_left<=0;dst_right<=0;
   end else begin
     req_meta<=req_toggle;req_sync<=req_meta;
     if(pending_valid)begin
       if(dst_valid&&dst_ready)begin
         pending_valid<=0;
         ack_toggle<=req_sync;
       end
     end else if(req_sync!=ack_toggle)begin
       if(settle)begin
         {dst_left,dst_right}<=held_data;
         settle<=0;pending_valid<=1;
       end else settle<=1;
     end else settle<=0;
   end
 end
endmodule