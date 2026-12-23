// Unified passive video event and color/band payload. Keeps original
// P1145 per-active-pixel frame classifier and P1149 bounded-black-line
// state machine; color and band are now received under ONE event toggle.
module p1154_unified_video_monitor(
 input wire vclk,vrst,video_de,video_vs,input wire [23:0] rgb,
 input wire gclk,grst,output reg frame_event,black_frame,yellow_frame,band_frame
);
 reg prev_vs,seen,nonblack,nonyellow,toggle;
 reg prev_de,line_nonblack,seen_nonblack,black_run,band_seen;
 reg [3:0] frame_flags;
 wire yellow=(&rgb[23:22])&&(&rgb[15:14])&&!(|rgb[7:6]);
 always @(posedge vclk)begin
  if(vrst)begin
   prev_vs<=0;seen<=0;nonblack<=0;nonyellow<=0;toggle<=0;frame_flags<=0;
   prev_de<=0;line_nonblack<=0;seen_nonblack<=0;black_run<=0;band_seen<=0;
  end else begin
   prev_vs<=video_vs;prev_de<=video_de;
   if(video_vs&&!prev_vs)begin
    frame_flags<={seen,seen&&!nonblack,seen&&!nonyellow,band_seen};toggle<=!toggle;
    seen<=video_de;nonblack<=video_de&&(|rgb);nonyellow<=video_de&&!yellow;
    line_nonblack<=0;seen_nonblack<=0;black_run<=0;band_seen<=0;
   end else begin
    if(video_de)begin
     seen<=1;nonblack<=nonblack|(|rgb);nonyellow<=nonyellow|!yellow;
     line_nonblack<=line_nonblack|(|rgb);
    end else if(prev_de)begin
     if(line_nonblack)begin
      if(seen_nonblack&&black_run)band_seen<=1;
      seen_nonblack<=1;black_run<=0;
     end else if(seen_nonblack)black_run<=1;
     line_nonblack<=0;
    end
   end
  end
 end
 // Preserve original two-stage data + toggle crossing and extra settling
 // stage, but deliver all three classifications atomically with the event.
 (* async_reg="true" *) reg toggle_meta,toggle_sync;
 (* async_reg="true" *) reg [3:0] flags_meta,flags_sync;
 reg toggle_prev,settle;
 always @(posedge gclk)begin
  if(grst)begin
   toggle_meta<=0;toggle_sync<=0;toggle_prev<=0;flags_meta<=0;flags_sync<=0;settle<=0;
   frame_event<=0;black_frame<=0;yellow_frame<=0;band_frame<=0;
  end else begin
   toggle_meta<=toggle;toggle_sync<=toggle_meta;flags_meta<=frame_flags;flags_sync<=flags_meta;
   frame_event<=0;
   if(toggle_sync!=toggle_prev)begin toggle_prev<=toggle_sync;settle<=1;end
   else if(settle)begin
    settle<=0;frame_event<=flags_sync[3];
    black_frame<=flags_sync[2];yellow_frame<=flags_sync[1];band_frame<=flags_sync[0];
   end
  end
 end
endmodule

