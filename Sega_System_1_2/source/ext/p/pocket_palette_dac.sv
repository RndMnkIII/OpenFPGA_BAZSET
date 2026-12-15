// P001 exact MAME reference DAC conversion, distinct from B24 nibble replication.
// Raw 12-bit board RGB is B,G,R nibbles. PROM flag is immutable per loaded image.
module pocket_palette_dac(input wire [11:0] raw_bgr,input wire has_color_prom,output wire [23:0] rgb);
 function automatic [7:0] rg_level(input [2:0] v);
  case(v)
  0:rg_level=0;1:rg_level=36;2:rg_level=73;3:rg_level=110;
  4:rg_level=145;5:rg_level=182;6:rg_level=219;7:rg_level=255;
  endcase
 endfunction
 function automatic [7:0] b_level(input [1:0] v);
  case(v)
  0:b_level=0;1:b_level=86;2:b_level=169;3:b_level=255;
  endcase
 endfunction
 function automatic [7:0] prom_level(input [3:0] v);
  case(v)
  0:prom_level=0;1:prom_level=14;2:prom_level=31;3:prom_level=45;
  4:prom_level=67;5:prom_level=81;6:prom_level=98;7:prom_level=112;
  8:prom_level=143;9:prom_level=157;10:prom_level=174;11:prom_level=188;
  12:prom_level=210;13:prom_level=224;14:prom_level=241;15:prom_level=255;
  endcase
 endfunction
 assign rgb=has_color_prom?{prom_level(raw_bgr[3:0]),prom_level(raw_bgr[7:4]),prom_level(raw_bgr[11:8])}:
  {rg_level(raw_bgr[3:1]),rg_level(raw_bgr[7:5]),b_level(raw_bgr[11:10])};
endmodule

