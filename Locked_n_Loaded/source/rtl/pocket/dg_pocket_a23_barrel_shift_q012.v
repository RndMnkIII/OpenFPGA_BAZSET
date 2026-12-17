//////////////////////////////////////////////////////////////////
//                                                              //
//  Barrel Shifter for Amber 2 Core                             //
//                                                              //
//  This file is part of the Amber project                      //
//  http://www.opencores.org/project,amber                      //
//                                                              //
//  Description                                                 //
//  Provides 32-bit shifts LSL, LSR, ASR and ROR                //
//                                                              //
//  Author(s):                                                  //
//      - Conor Santifort, csantifort.amber@gmail.com           //
//                                                              //
//////////////////////////////////////////////////////////////////
//                                                              //
// Copyright (C) 2010 Authors and OPENCORES.ORG                 //
//                                                              //
// This source file may be used and distributed without         //
// restriction provided that this copyright statement is not    //
// removed from the file and that any derivative work contains  //
// the original copyright notice and the associated disclaimer. //
//                                                              //
// This source file is free software; you can redistribute it   //
// and/or modify it under the terms of the GNU Lesser General   //
// Public License as published by the Free Software Foundation; //
// either version 2.1 of the License, or (at your option) any   //
// later version.                                               //
//                                                              //
// This source is distributed in the hope that it will be       //
// useful, but WITHOUT ANY WARRANTY; without even the implied   //
// warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR      //
// PURPOSE.  See the GNU Lesser General Public License for more //
// details.                                                     //
//                                                              //
// You should have received a copy of the GNU Lesser General    //
// Public License along with this source; if not, download it   //
// from http://www.opencores.org/lgpl.shtml                     //
//                                                              //
//////////////////////////////////////////////////////////////////


module a23_barrel_shift (

input       [31:0]          i_in,
input                       i_carry_in,
input       [7:0]           i_shift_amount,     // uses 8 LSBs of Rs, or a 5 bit immediate constant
input                       i_shift_imm_zero,   // high when immediate shift value of zero selected
input       [1:0]           i_function,

output      [31:0]          o_out,
output                      o_carry_out

);

`include "a23_localparams.v"

// Q012: use the existing one shared shifter for all immediate-zero and
// large shifts too. Fold saturated output values into the operand mux,
// and express RRX as a right shift of one with carry fill. Only the carry
// needs scalar exception logic; do not mux special 32-bit results at output.
 wire left=i_function==LSL;
 wire rrx=i_function==ROR && i_shift_imm_zero;
 wire rotate=i_function==ROR && !i_shift_imm_zero;
 wire amount_large=|i_shift_amount[7:5];
 wire exactly32=i_shift_amount==8'd32;
 wire signed_fill=i_function==ASR && i_in[31];
 wire fill_bit=signed_fill || (rrx && i_carry_in);
 wire saturated=(left && !i_shift_imm_zero && amount_large) ||
                ((i_function==LSR || i_function==ASR) && (i_shift_imm_zero || amount_large));
 wire [4:0] shift_enable=({5{!i_shift_imm_zero}} & i_shift_amount[4:0]) | {4'b0,rrx};
 wire [31:0] reversed,operand,result_reverse;
 wire [32:0] stage[0:5];
 genvar b,g;
 generate for(b=0;b<32;b=b+1)begin:reverse_bits
  assign reversed[b]=i_in[31-b];
  assign result_reverse[b]=stage[5][32-b];
 end endgenerate
 assign operand=saturated?{32{signed_fill}}:(left?reversed:i_in);
 assign stage[0]={operand,i_carry_in};
 generate for(g=0;g<5;g=g+1)begin:shift_stage
  localparam D=1<<g;
  wire [D-1:0] fill=rotate?stage[g][D:1]:{D{fill_bit}};
  assign stage[g+1]=shift_enable[g]?{fill,stage[g][32:D]}:stage[g];
 end endgenerate
 assign o_out=left?result_reverse:stage[5][32:1];
 wire saturated_carry=(i_function==ASR && i_in[31]) ||
                      (i_function==LSR && (i_shift_imm_zero || exactly32) && i_in[31]) ||
                      (left && exactly32 && i_in[0]);
 wire full_rotate=rotate && amount_large && i_shift_amount[4:0]==0;
 assign o_carry_out=saturated?saturated_carry:full_rotate?i_in[31]:stage[5][0];

endmodule


