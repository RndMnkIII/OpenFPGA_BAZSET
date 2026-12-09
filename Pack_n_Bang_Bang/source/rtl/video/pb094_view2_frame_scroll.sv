// Diagnostic alternative: hold the MAME frame-end layer0 scroll X for the next visible frame.
// Not a claim that the arcade PCB itself latches at row 240.
module pb094_view2_frame_scroll(
 input wire clk,reset,line_start,
 input wire [7:0] row,
 input wire [255:0] live_regs,
 output wire [255:0] render_regs
);
 reg [15:0] layer0_scroll_x;
 always @(posedge clk)
  if(reset) layer0_scroll_x<=16'd0;
  else if(line_start&&row==8'd240) layer0_scroll_x<=live_regs[47:32];
 assign render_regs={live_regs[255:48],layer0_scroll_x,live_regs[31:0]};
endmodule
