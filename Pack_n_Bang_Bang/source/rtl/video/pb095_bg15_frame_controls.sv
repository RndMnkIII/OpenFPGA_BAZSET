// Frame-stable MAME-reference BG15 render controls; CPU-visible registers stay live.
module pb095_bg15_frame_controls(
 input wire clk,reset,line_start,
 input wire [7:0] row,live_brightness,live_page,
 input wire [15:0] live_scroll,
 output reg [7:0] render_brightness,render_page,
 output reg [15:0] render_scroll
);
 always @(posedge clk)
  if(reset) begin render_brightness<=0;render_page<=0;render_scroll<=0;end
  else if(line_start&&row==8'd240) begin
   render_brightness<=live_brightness;
   render_page<=live_page;
   render_scroll<=live_scroll;
  end
endmodule
