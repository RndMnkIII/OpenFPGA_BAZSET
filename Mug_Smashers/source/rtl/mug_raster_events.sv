// Convert raster coordinates to pre-pixel line scheduler boundaries.
// Blank lines must not issue line_begin: scheduler would discard prefetched y=8.
module mug_raster_events(
 input logic clk,rst,
 input logic [8:0] x,y,
 output logic prepare_frame,line_begin
);
 logic seen_x0;
 wire first_slot = !rst && x==0 && !seen_x0;
 assign prepare_frame = first_slot && y==0;
 assign line_begin = first_slot && y>=8 && y<248;
 always_ff @(posedge clk) begin
  if(rst) seen_x0<=0;
  else seen_x0<=x==0;
 end
endmodule
