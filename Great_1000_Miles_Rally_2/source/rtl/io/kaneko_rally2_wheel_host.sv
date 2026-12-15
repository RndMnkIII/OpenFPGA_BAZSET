// GTMR2-only MiSTer controls -> MAME WHEEL[0..2] eight-bit readings.
// 270-degree paddle is centered at 0x80; 360-degree dial is a relative count.
`timescale 1ns/1ps
`default_nettype none
module kaneko_rally2_wheel_host(
 input wire clk,
 input wire rst_cold,
 input wire [7:0] left_analog_x,
 input wire [8:0] spinner,
 output wire [7:0] wheel_paddle,
 output logic [7:0] wheel_dial
);
 assign wheel_paddle=left_analog_x+8'h80;
 logic spinner_seen;
 always_ff @(posedge clk) begin
  if(rst_cold) begin
   spinner_seen<=1'b0;
   wheel_dial<=8'h00;
  end else if(spinner[8]!=spinner_seen) begin
   spinner_seen<=spinner[8];
   wheel_dial<=wheel_dial+spinner[7:0];
  end
 end
endmodule
`default_nettype wire
