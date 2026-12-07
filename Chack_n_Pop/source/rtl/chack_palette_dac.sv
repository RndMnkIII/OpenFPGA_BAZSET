// SPDX-License-Identifier: GPL-2.0-or-later
// Pocket experiment: exact combinational resistor-weight lookup, no adders.
module chack_palette_dac(
 input logic [7:0] prom_low,prom_high,
 output logic [7:0] rgb_r,rgb_g,rgb_b
);
 wire [7:0] c={prom_high[3:0],prom_low[3:0]};
 function automatic [7:0] dac3(input [2:0] v);
  case(v)
   0:dac3=8'h00;1:dac3=8'h21;2:dac3=8'h47;3:dac3=8'h68;
   4:dac3=8'h97;5:dac3=8'hb8;6:dac3=8'hde;7:dac3=8'hff;
   default:dac3=8'h00;
  endcase
 endfunction
 function automatic [7:0] dac2(input [1:0] v);
  case(v)
   0:dac2=8'h00;1:dac2=8'h52;2:dac2=8'had;3:dac2=8'hff;
   default:dac2=8'h00;
  endcase
 endfunction
 assign rgb_r=dac3(c[2:0]);
 assign rgb_g=dac3(c[5:3]);
 assign rgb_b=dac2(c[7:6]);
endmodule
