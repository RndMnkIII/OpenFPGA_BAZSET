// PB094 candidate: capture raw sprite RAM at line224, consume on next y0.
// The current renderer needs the full frame for draw; this preserves the
// MAME previous-224 epoch rather than supplying live moving RAM at parser start.
// No production integration or claim of exact PCB presentation timing.
module pb094_sprite_snapshot_phase(
 input wire clk, reset, line224, line0,
 input wire frozen, renderer_busy, parser_done,
 output wire capture, release_snapshot, frame_start, snapshot_admit,
 output reg in_use, output reg started
);
 assign capture=!reset&&line224;
 assign frame_start=!reset&&line0&&(started||frozen);
 assign snapshot_admit=frame_start&&frozen&&!in_use&&!renderer_busy;
 // An unused capture that misses its only admission boundary is discarded.
 // Never release an actively consumed snapshot before parser_done.
 assign release_snapshot=frozen&&(reset||(in_use&&parser_done)||
                         (line0&&renderer_busy&&!in_use));
 always @(posedge clk)begin
  if(reset)begin in_use<=0;started<=0;end
  else begin
   if(frozen)started<=1;
   if(release_snapshot)in_use<=0;
   else if(snapshot_admit)in_use<=1;
  end
 end
endmodule
