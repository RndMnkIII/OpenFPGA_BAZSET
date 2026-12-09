// Isolated U88 BW002 brightness candidate; not part of U87 fitted QSF.
// Berlin Wall / Pack'n Bang Bang 15-bit GRB background contrast.
// MAME driver scales bg palette with brt=(register & 255)/255.
// 5-to-8 channel expand uses conventional pal5bit. Integer floor
// contrast can be computed with NO divider: floor(p/255) =
// (p + 1 + (p >> 8)) >> 8 for every 0 <= p <= 65025.
// Full MAME final pen gamma/rounding parity remains pending.
`timescale 1ns/1ps
`default_nettype none
module kaneko_bw002_bg15_contrast_candidate(
 input wire [14:0] grb555,
 input wire [7:0] bg_bright,
 output wire [23:0] rgb888
);
 function automatic [7:0] scale5;
 input [4:0] c5;
 input [7:0] brightness;
 reg [7:0] expanded;
 reg [15:0] product;
 reg [15:0] corrected;
 begin
   expanded={c5,c5[4:2]};
   product=expanded*brightness;
   corrected=product+16'd1+(product>>8);
   scale5=corrected[15:8];
 end
 endfunction
 assign rgb888={scale5(grb555[9:5],bg_bright),
                scale5(grb555[14:10],bg_bright),
                scale5(grb555[4:0],bg_bright)};
endmodule
`default_nettype wire
