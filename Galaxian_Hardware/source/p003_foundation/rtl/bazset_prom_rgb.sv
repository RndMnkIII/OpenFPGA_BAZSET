// Original fixed LUT for the base 1000/470/220-ohm RGB resistor model,
// 470-ohm pulldown and normalized 224 headroom. Independently calculated
// using conductances; compatible with the pinned BSD-3-Clause MAME model.
// Reference: galaxian_v.cpp, src/emu/video/resnet.cpp (25e9242e...),
// resnet.h (53ef41ee...), afb4e147df7f6bed9d872664387fe07bf7dbbf4d.
// No PROM contents included. Alternate resistor boards and additive star/
// bullet effects are outside this model. All 256 input bytes tested.
module bazset_prom_rgb(input wire [7:0] prom_byte,output wire [23:0] rgb);
 function automatic [7:0] rg(input [2:0] bits);
   case(bits)
     3'd0:rg=0; 3'd1:rg=29; 3'd2:rg=62; 3'd3:rg=91;
     3'd4:rg=133;3'd5:rg=162;3'd6:rg=195;3'd7:rg=224;
     default:rg=0;
   endcase
 endfunction
 function automatic [7:0] b(input [1:0] bits);
   case(bits)
     2'd0:b=0;2'd1:b=69;2'd2:b=148;2'd3:b=217;
     default:b=0;
   endcase
 endfunction
 assign rgb={rg(prom_byte[2:0]),rg(prom_byte[5:3]),b(prom_byte[7:6])};
endmodule
