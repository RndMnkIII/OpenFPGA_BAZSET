// SPDX-License-Identifier: BSD-3-Clause
// Independent persistent sprite framebuffer. Reference: reference/NOTICE.md.
module licensed_upl_sprite_buffer(
 input wire clk, reset, erase_start, overdraw,
 input wire [1:0] profile,
 output wire erase_busy, pixel_ready,
 output reg erase_done, initialized,
 input wire pixel_valid,
 input wire signed [10:0] pixel_x,pixel_y,
 input wire [7:0] pixel_color,
 input wire [15:0] display_address,
 output reg [7:0] display_color
);
 localparam IDLE=0,SCAN=1,COMMIT=2;
 reg [1:0] state,frame_profile;
 reg keep_overdraw;
 reg [15:0] scan_address;
 reg [7:0] scan_color;
 reg [7:0] fb [0:65535];
 wire inside_screen=!pixel_x[10]&&!pixel_y[10]&&pixel_x<256&&pixel_y<256;
 wire replace_pixel=!keep_overdraw || frame_profile==3 ||
  (frame_profile==2 ? scan_color[7:4]<14 : scan_color[7:4]==15);
 assign erase_busy=state!=IDLE;
 assign pixel_ready=state==IDLE && initialized && !erase_start;
 always @(posedge clk) begin
  display_color<=initialized ? fb[display_address] : 8'h0f;
  erase_done<=0;
  if(reset)begin state<=IDLE;initialized<=0;scan_address<=0;scan_color<=0;frame_profile<=0;keep_overdraw<=0;end
  else case(state)
   IDLE:if(erase_start)begin
    state<=SCAN;scan_address<=0;frame_profile<=profile;keep_overdraw<=overdraw && initialized;
   end else if(pixel_valid && pixel_ready && inside_screen && pixel_color[3:0]!=15)
    fb[{pixel_y[7:0],pixel_x[7:0]}]<=pixel_color;
   SCAN:begin scan_color<=fb[scan_address];state<=COMMIT;end
   COMMIT:begin
    if(replace_pixel)fb[scan_address]<=8'h0f;
    if(scan_address==16'hffff)begin state<=IDLE;erase_done<=1;initialized<=1;end
    else begin scan_address<=scan_address+1;state<=SCAN;end
   end
   default:state<=IDLE;
  endcase
 end
endmodule

