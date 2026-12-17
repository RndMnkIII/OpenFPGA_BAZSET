// SPDX-License-Identifier: GPL-3.0-or-later
// Serial Sanyo LC7535, based on pinned BSD-3-Clause MAME device (Dirk Best).
// Gain expressed as numerator / 98 for MAME's linear approximation.
// Analog attenuation/loudness response and power-up volume are unverified.
module deco32_lc7535 #(parameter [3:0] ADDRESS=4'h8)(
 input wire clk,reset,wr,
 input wire [2:0] pins,
 output reg [6:0] gain_l,gain_r,
 output reg loudness,
 output reg committed
);
 reg old_clk,old_di;
 reg [3:0] addr;
 reg [15:0] data;
 reg [4:0] count;
 wire [15:0] next_data={old_di,data[15:1]};
 function automatic [6:0] gain(input [6:0] code);
   reg [2:0] fine;
   reg [3:0] coarse;
   begin
     fine=code[6:4];coarse=code[3:0];
     if(fine<2 || fine==7)gain=0;
     else gain=7'd98-5*(15-coarse)-(6-fine);
   end
 endfunction
 always @(posedge clk)begin
   committed<=0;
   if(reset)begin old_clk<=0;old_di<=0;addr<=0;data<=0;count<=0;gain_l<=0;gain_r<=0;loudness<=0;end
   else if(wr)begin
     // Driver calls ce_w, clk_w, di_w in that order.
     if(!old_clk && pins[1])begin
       if(!pins[2])begin
         addr<={old_di,(count==0?3'b0:addr[3:1])};
         count<=count==3?0:count+1'b1;
       end else if(addr==ADDRESS)begin
         data<=next_data;
         if(count==15)begin
           gain_l<=gain(next_data[14:8]);gain_r<=gain(next_data[6:0]);
           loudness<=next_data[7];addr<=0;count<=0;committed<=1;
         end else count<=count+1'b1;
       end
     end
     old_clk<=pins[1];old_di<=pins[0];
   end
 end
endmodule
