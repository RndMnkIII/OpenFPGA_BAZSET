// SPDX-License-Identifier: BSD-3-Clause
// External user-provided generic speech parameter lookup. No initialized ROM.
module speech_param_store(
 input wire clk,reset, load_en,
 input wire [5:0] load_addr, read_addr,
 input wire [47:0] load_data,
 output wire [47:0] params,
 output wire loaded
);
 reg [47:0] mem[0:63];
 reg [63:0] present;
 always @(posedge clk) begin
  if(reset) present<=0;
  else if(load_en) begin
   mem[load_addr]<=load_data;
   present[load_addr]<=1;
  end
 end
 assign loaded=&present;
 assign params=loaded ? mem[read_addr] : 48'd0;
endmodule
