// Experimental MAME both-axes-zero fullscreen zoom semantics.
// Capture the last valid rendered origin palette index, not RGB.
// The actual P102 rbuf publishes at request+2; consumer samples at +3.
module p234_zero_zoom_origin(
 input wire clk,rst,
 input wire capture_origin,
 input wire both_zero,
 input wire[16:0] rb_q,
 output wire[16:0] selected_index
);
 reg[2:0] capture_pipe;
 reg[16:0] origin_index;
 always @(posedge clk or posedge rst)begin
  if(rst)begin capture_pipe<=0;origin_index<=0;end
  else begin
   capture_pipe<={capture_pipe[1:0],capture_origin};
   if(capture_pipe[2])origin_index<=rb_q;
  end
 end
 assign selected_index=both_zero?origin_index:rb_q;
`ifdef P234_WITNESS
 reg old_zero;
 always @(posedge clk) begin
   if(rst)old_zero<=0;
   else begin
    if(both_zero!=old_zero)$display("P234_ZERO_ZOOM zero=%0d origin=%05x",both_zero,origin_index);
    old_zero<=both_zero;
   end
 end
`endif
endmodule
