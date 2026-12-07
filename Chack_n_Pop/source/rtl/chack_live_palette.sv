// SPDX-License-Identifier: GPL-3.0-or-later
// B02 original-ROM MiSTer palette. ROM0 HPS stream loads both physical
// 1KiB PROMs into dedicated M10K; addresses are MAME 10-bit OR-composite
// indices. Registered read at 48MHz with >=6 clocks before CE_PIXEL.
// No original Taito ROM contents embedded into the RBF.
module chack_live_palette(
 input logic clk_sys,
 input logic ioctl_download,
 input logic [15:0] ioctl_index,
 input logic ioctl_wr,
 input logic [26:0] ioctl_addr,
 input logic [7:0] ioctl_dout,
 input logic [9:0] palette_index,
 output logic [7:0] red,green,blue
);
 (* ramstyle="M10K" *) logic [7:0] prom_l[0:1023];
 (* ramstyle="M10K" *) logic [7:0] prom_h[0:1023];
 logic [7:0] lo=0,hi=0;
 wire loading=(ioctl_download && ioctl_index==16'd0 && ioctl_wr);
 always_ff @(posedge clk_sys) begin
   if(loading && ioctl_addr>=27'h12800 && ioctl_addr<27'h12c00)
     prom_l[ioctl_addr[9:0]]<=ioctl_dout;
   if(loading && ioctl_addr>=27'h12c00 && ioctl_addr<27'h13000)
     prom_h[ioctl_addr[9:0]]<=ioctl_dout;
 end
 always_ff @(posedge clk_sys)begin
   lo<=prom_l[palette_index];
   hi<=prom_h[palette_index];
 end
 chack_palette_dac orig_dac(.prom_low(lo),.prom_high(hi),
                           .rgb_r(red),.rgb_g(green),.rgb_b(blue));
endmodule
