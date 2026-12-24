// Classify actual output pixels, not game logic. One immutable per-video-frame
// 3-bit payload plus toggle. No backpressure. Two-cycle settling at game receiver.
module p1145_video_monitor(
 input wire vclk,vrst,video_de,video_vs,input wire [23:0] rgb,
 input wire gclk,grst,output reg frame_event,black_frame,yellow_frame
);
 reg prev_vs,seen,nonblack,nonyellow,toggle;
 reg [2:0] frame_flags;
 wire yellow=(&rgb[23:22])&&(&rgb[15:14])&&!(|rgb[7:6]);
 always @(posedge vclk)begin
  if(vrst)begin prev_vs<=0;seen<=0;nonblack<=0;nonyellow<=0;toggle<=0;frame_flags<=0;end
  else begin
   prev_vs<=video_vs;
   if(video_vs&&!prev_vs)begin
    frame_flags<={seen,seen&&!nonblack,seen&&!nonyellow};toggle<=!toggle;
    seen<=video_de;nonblack<=video_de&&(|rgb);nonyellow<=video_de&&!yellow;
   end else if(video_de)begin seen<=1;nonblack<=nonblack|(|rgb);nonyellow<=nonyellow|!yellow;end
  end
 end
 (* async_reg="true" *) reg toggle_meta,toggle_sync;
 (* async_reg="true" *) reg [2:0] flags_meta,flags_sync;
 reg toggle_prev,settle;
 always @(posedge gclk)begin
  if(grst)begin toggle_meta<=0;toggle_sync<=0;toggle_prev<=0;flags_meta<=0;flags_sync<=0;settle<=0;frame_event<=0;black_frame<=0;yellow_frame<=0;end
  else begin
   toggle_meta<=toggle;toggle_sync<=toggle_meta;flags_meta<=frame_flags;flags_sync<=flags_meta;
   frame_event<=0;
   if(toggle_sync!=toggle_prev)begin toggle_prev<=toggle_sync;settle<=1;end
   else if(settle)begin settle<=0;frame_event<=flags_sync[2];black_frame<=flags_sync[1];yellow_frame<=flags_sync[0];end
  end
 end
endmodule
