// SPDX-License-Identifier: BSD-3-Clause
// Fractional clock enable (no derived fabric clock).
module speech_ce #(
 parameter integer SYS_HZ=14318000,
 parameter integer DEVICE_HZ=756000
)(
 input wire clk,reset,
 output reg ce
);
 localparam integer W=$clog2(SYS_HZ+DEVICE_HZ);
 reg [W-1:0] phase;
 localparam [W-1:0] INC=DEVICE_HZ;
 localparam [W-1:0] LIMIT=SYS_HZ-DEVICE_HZ;
 always @(posedge clk) begin
  if(reset) begin phase<=0;ce<=0;end
  else if(phase>=LIMIT) begin phase<=phase-LIMIT;ce<=1;end
  else begin phase<=phase+INC;ce<=0;end
 end
endmodule
