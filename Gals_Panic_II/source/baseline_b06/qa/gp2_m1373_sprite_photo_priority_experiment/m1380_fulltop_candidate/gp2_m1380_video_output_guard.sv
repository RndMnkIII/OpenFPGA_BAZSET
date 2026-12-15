module gp2_m1380_video_output_guard(
 input wire clk,reset,enabled,raw_de,raw_sprite_valid,
 input wire [23:0] composite_rgb,
 input wire composite_valid,
 output wire [23:0] out_rgb,
 output wire out_valid,
 output wire sprite_present
);
 reg [4:0] de_d,sv_d;
 reg enabled_d=0;
 always @(posedge clk) begin
  enabled_d<=enabled;
  if(reset)begin de_d<=0;sv_d<=0;end
  else begin de_d<={de_d[3:0],raw_de};sv_d<={sv_d[3:0],raw_sprite_valid};end
 end
 assign out_valid=enabled_d&&de_d[4]&&composite_valid;
 assign out_rgb=out_valid?composite_rgb:24'd0;
 assign sprite_present=enabled_d&&de_d[4]&&sv_d[4];
endmodule
