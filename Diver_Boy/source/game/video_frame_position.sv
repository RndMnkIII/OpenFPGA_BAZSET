// Provisional raster geometry derived from emulation reference, not PCB sync.
// 512x256 total at 60 Hz; visible x=4..321, y=16..255, inclusive.
// No unverified hardware HSYNC/VSYNC pulse width or polarity is asserted.
module video_frame_position(
 input wire clk,reset,ce_pixel,
 output reg [8:0] x,output reg [7:0] y,
 output wire active_video,output wire vblank,output reg vblank_start
);
 assign active_video=x>=9'd4&&x<=9'd321&&y>=8'd16;
 assign vblank=y<8'd16;
 always @(posedge clk)begin
  if(reset)begin x<=0;y<=0;vblank_start<=0;end
  else begin
   vblank_start<=0;
   if(ce_pixel)begin
    x<=x+1'b1;
    if(&x)begin
     y<=y+1'b1;
     if(y==8'd255)vblank_start<=1;
    end
   end
  end
 end
endmodule

// Level held through masking until the corresponding interrupt acknowledge.
// A new event in the acknowledge cycle is not lost.
module held_video_irq #(
 parameter [2:0] LEVEL=3'd6
)(
 input wire clk,reset,event_pulse,ack,input wire [2:0] ack_level,
 output wire [2:0] irq_level
);
 reg pending;
 assign irq_level=pending?LEVEL:3'd0;
 always @(posedge clk)begin
  if(reset)pending<=0;
  else if(event_pulse)pending<=1;
  else if(ack&&ack_level==LEVEL)pending<=0;
 end
endmodule
