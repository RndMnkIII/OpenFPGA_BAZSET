// Original frame-boundary pause scheduler. A press toggles the desired
// state; transitions commit only on the raster's vertical sync event.
module bazset_frame_pause(
 input wire clk,reset,pause_request,frame_boundary,
 output reg paused
);
 reg desired;
 always @(posedge clk)begin
   if(reset)begin desired<=0;paused<=0;end
   else begin
     desired<=desired^pause_request;
     if(frame_boundary)paused<=desired^pause_request;
   end
 end
endmodule
