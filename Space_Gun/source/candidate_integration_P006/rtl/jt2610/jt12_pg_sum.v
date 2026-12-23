/*  This file is part of JT12.

    JT12 is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    JT12 is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with JT12.  If not, see <http://www.gnu.org/licenses/>.
    
    Author: Jose Tejada Gomez. Twitter: @topapate
    Version: 1.0
    Date: 2-11-2018
    
    Based on information posted by Nemesis on:
http://gendev.spritesmind.net/forum/viewtopic.php?t=386&postdays=0&postorder=asc&start=167

    Based on jt51_phasegen.v, from JT51 
    
    */

module jt12_pg_sum (
    input       [ 3:0]  mul,        
    input       [19:0]  phase_in,
    input               pg_rst,
    input signed [5:0]  detune_signed,
    input       [16:0]  phinc_pure,

    output reg  [19:0]  phase_out,
    output reg  [ 9:0]  phase_op
);


// SOURCE-ONLY CANDIDATE. Preserve original 17-bit premultiply wrap, zero-mul
// divides increment by two, and final modulo-20-bit phase arithmetic.
reg [16:0] phinc_premul;
always @(*) phinc_premul = phinc_pure + {{11{detune_signed[5]}},detune_signed};

wire [19:0] p20={3'd0,phinc_premul};
wire [19:0] t0 = mul==0 ? {4'd0,phinc_premul[16:1]} :
                      ({20{mul[0]}} & p20);
wire [19:0] t1 = ({20{mul[1]}} & (p20<<1));
wire [19:0] t2 = ({20{mul[2]}} & (p20<<2));
wire [19:0] t3 = ({20{mul[3]}} & (p20<<3));
// 4 multiplier terms plus phase_in compressed with independent carry-save
// trees; only the final 20-bit carry chain is a full-width addition.
wire [19:0] s1=t0 ^ t1 ^ t2;
wire [19:0] c1=((t0&t1) | (t0&t2) | (t1&t2))<<1;
wire [19:0] s2=s1 ^ c1 ^ t3;
wire [19:0] c2=((s1&c1) | (s1&t3) | (c1&t3))<<1;
wire [19:0] s3=s2 ^ c2 ^ phase_in;
wire [19:0] c3=((s2&c2) | (s2&phase_in) | (c2&phase_in))<<1;
always @(*) begin
    phase_out = pg_rst ? 20'd0 : (s3 + c3);
    phase_op = phase_out[19:10];
end
endmodule
