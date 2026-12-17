// SPDX-License-Identifier: GPL-3.0-or-later
// Native reference: MAME sprite_control_w assigns full data; speaker bit 0 routes OKI3.
// No physical cabinet output guessed; unknown cabinet write is logged by bus harness.
module deco32_board_control(
 input wire clk,reset,sprite_wr,speaker_wr,
 input wire [31:0] data,
 output reg [31:0] sprite_control,
 output reg oki3_to_main
);
 always @(posedge clk)begin
   if(reset)begin sprite_control<=0;oki3_to_main<=0;end
   else begin
     if(sprite_wr)sprite_control<=data;
     if(speaker_wr)oki3_to_main<=data[0];
   end
 end
endmodule

// Rational reduction at elaboration: no runtime divider, same phase as
// full-width accumulator. Exact ratio from 32.22 MHz crystal.
module deco32_oki_ce_compact #(parameter integer SYS_HZ=28000000, parameter integer DIV=4224)(
 input wire clk,reset,
 output reg ce
);
 function automatic [63:0] gcd(input [63:0] a,b);
   reg [63:0] x,y,t;
   begin
     x=a;y=b;
     while(y!=0)begin t=x%y;x=y;y=t;end
     gcd=x;
   end
 endfunction
 localparam [63:0] FULL_DEN=64'(SYS_HZ)*DIV;
 localparam [63:0] G=gcd(32220000,FULL_DEN);
 localparam [63:0] DEN=FULL_DEN/G;
 localparam [63:0] NUM=32220000/G;
 localparam integer W=$clog2(DEN);
 reg [W-1:0] phase;
 wire [W:0] nxt={1'b0,phase}+NUM;
 always @(posedge clk)begin
   if(reset)begin phase<=0;ce<=0;end
   else if(nxt>=DEN)begin phase<=nxt-DEN;ce<=1;end
   else begin phase<=nxt;ce<=0;end
 end
endmodule
