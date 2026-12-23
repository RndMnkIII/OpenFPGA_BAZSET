// P1149 supplemental actual pixel band detector. A frame is flagged only
// when all-black active scanline(s) lie BETWEEN nonblack active scanlines.
// It distinguishes leading/trailing letterbox black, not intentional art.
module p1149_black_band(
 input wire vclk,vrst,video_de,video_vs,input wire [23:0] rgb,
 input wire gclk,grst,output reg band_event,band_frame
);
 reg prev_de,prev_vs,line_nonblack,seen_nonblack,black_run,band_seen,toggle,held;
 always @(posedge vclk)begin
  if(vrst)begin prev_de<=0;prev_vs<=0;line_nonblack<=0;seen_nonblack<=0;black_run<=0;band_seen<=0;toggle<=0;held<=0;end
  else begin
   prev_de<=video_de;prev_vs<=video_vs;
   if(video_vs&&!prev_vs)begin
    held<=band_seen;toggle<=!toggle;line_nonblack<=0;seen_nonblack<=0;black_run<=0;band_seen<=0;
   end else if(video_de)line_nonblack<=line_nonblack|(|rgb);
   else if(prev_de)begin
    if(line_nonblack)begin
     if(seen_nonblack&&black_run)band_seen<=1;
     seen_nonblack<=1;black_run<=0;
    end else if(seen_nonblack)black_run<=1;
    line_nonblack<=0;
   end
  end
 end
 (* async_reg="true" *) reg t0,t1,h0,h1;reg old_t,settle;
 always @(posedge gclk)begin
  if(grst)begin t0<=0;t1<=0;h0<=0;h1<=0;old_t<=0;settle<=0;band_event<=0;band_frame<=0;end
  else begin
   t0<=toggle;t1<=t0;h0<=held;h1<=h0;band_event<=0;
   if(t1!=old_t)begin old_t<=t1;settle<=1;end
   else if(settle)begin settle<=0;band_event<=1;band_frame<=h1;end
  end
 end
endmodule
