// SPDX-License-Identifier: GPL-3.0-or-later
// DECO16 graphics ROM row address and packed-plane pen decoder.
// mode=0 8x8 4bpp, 1 16x16 4bpp, 2 16x16 8bpp.
// pair address is byte address of adjacent bitplanes, big-endian word.
// One 8-pixel group at a time; 16x16 uses two groups in reversed ROM order.
module deco32_tile_row(
 input wire [1:0] mode,
 input wire [15:0] code,
 input wire [3:0] y,
 input wire half,
 input wire flip_x,flip_y,
 output wire [21:0] addr0,addr1,addr2,addr3,
 input wire [15:0] pair0,pair1,pair2,pair3,
 output wire [63:0] pens
);
 wire is_small=mode==0;
 wire wide=mode==2;
 wire [3:0] ry=is_small?{1'b0,(y[2:0]^{3{flip_y}})}:(y^{4{flip_y}});
 wire group_sel=half^flip_x;
 // Tile code modulo actual gfx counts: 4096 chars, 9216 4bpp tiles, 16384 8bpp tiles.
 // Caller must provide valid/mapped code (non-power-of-two wrapping separate).
 // Address fields never overlap: no carry chain is needed.
 wire [21:0] base=is_small?{2'b00,code,ry[2:0],1'b0}:
                              {code,~group_sel,ry,1'b0};
 assign addr0=base;
 assign addr1=base+(is_small?22'h10000:wide?22'h100000:22'h90000);
 assign addr2=base+22'h200000;
 assign addr3=base+22'h300000;
 genvar i;
 generate for(i=0;i<8;i=i+1)begin: pix
   // Fixed bit selection on each side; one flip mux per decoded pixel.
   wire [7:0] forward={pair3[i],pair3[8+i],pair2[i],pair2[8+i],pair1[i],pair1[8+i],pair0[i],pair0[8+i]};
   wire [7:0] reverse={pair3[7-i],pair3[15-i],pair2[7-i],pair2[15-i],pair1[7-i],pair1[15-i],pair0[7-i],pair0[15-i]};
   wire [7:0] pen=flip_x?forward:reverse;
   assign pens[i*8+:8]={wide?pen[7:4]:4'b0,pen[3:0]};
 end endgenerate
endmodule

