`timescale 1ns/1ps
`default_nettype none
// U649 original MAME berlwall_map 480000,500001,580001 word/odd-byte regs.
// One BW002 register block, shared by berlwall / packbang board profiles.
// Exact byte-enable writes; MAME's bg15_bright starts at FF after video_start.
// Reinitialize on ROM change. NOT a framebuffer nor an RBF.
module kaneko_bw002_bg15_cpu_regs(
 input wire clk,reset,active,
 input wire scroll_we,bright_we,select_we,
 input wire uds,lds,
 input wire [15:0] cpu_wdata,
 output reg [15:0] scroll,
 output reg [7:0] brightness,
 output reg [7:0] selection
);
 always @(posedge clk) begin
  if(reset||!active)begin
   scroll<=16'h0000;
   brightness<=8'hff;
   selection<=8'h00;
  end else begin
   if(scroll_we)begin
    if(uds)scroll[15:8]<=cpu_wdata[15:8];
    if(lds)scroll[7:0]<=cpu_wdata[7:0];
   end
   if(bright_we&&lds)brightness<=cpu_wdata[7:0];
   if(select_we&&lds)selection<=cpu_wdata[7:0];
  end
 end
endmodule
`default_nettype wire
