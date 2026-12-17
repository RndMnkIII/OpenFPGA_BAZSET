/*  This file is part of JT51.

    JT51 is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    JT51 is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with JT51.  If not, see <http://www.gnu.org/licenses/>.

    Author: Jose Tejada Gomez. Twitter: @topapate
    Version: 1.0
    Date: 27-10-2016
    */


module jt51_pm(
    input      [ 6:0] kc_I,
    input      [ 5:0] kf_I,
    input      [ 8:0] mod_I,
    input             add,
    output reg [12:0] kcex
);

// Split fractional and note arithmetic: the skipped note correction
// affects only the coarse quotient, never the six fractional bits.
wire [7:0] cleaned = {1'b0,kc_I} + (kc_I[1:0]==2'd3);
wire carry=cleaned[7];
wire [6:0] kcin=cleaned[6:0];
wire [10:0] mod_operand = {2'b0,mod_I} ^ {11{!add}};
wire signed [10:0] frac_sum = {5'b0,kf_I} + mod_operand + {10'b0,!add};
wire signed [4:0] coarse = frac_sum[10:6];
reg signed [2:0] correction;
always @(*) begin
    correction=0;
    case ({add,kcin[1:0]})
       3'b100: if(coarse>=5'sd7) correction=2;
               else if(coarse>=5'sd4) correction=1;
       3'b101: if(coarse>=5'sd6) correction=2;
               else if(coarse>=5'sd3) correction=1;
       3'b110: if(coarse>=5'sd8) correction=3;
               else if(coarse>=5'sd5) correction=2;
               else if(coarse>=5'sd2) correction=1;
       3'b000: if(coarse<=-5'sd8) correction=-3;
               else if(coarse<=-5'sd5) correction=-2;
               else if(coarse<=-5'sd2) correction=-1;
       3'b001: if(coarse<=-5'sd6) correction=-2;
               else if(coarse<=-5'sd3) correction=-1;
       3'b010: if(coarse<=-5'sd7) correction=-2;
               else if(coarse<=-5'sd4) correction=-1;
       default: correction=0;
    endcase
end
wire signed [4:0] coarse_delta = coarse + {{2{correction[2]}},correction};
wire [7:0] high_note = {1'b0,kcin} + {{3{coarse_delta[4]}},coarse_delta};
wire [5:0] skip_octave = high_note[7:2] + 6'd1;
wire [7:0] corrected_note = high_note[1:0]!=2'd3 ? high_note :
                             (add ? {skip_octave,2'b00} : {high_note[7:2],2'b10});
always @(*) begin
    if(carry || (add && corrected_note[7])) kcex={3'd7,4'd14,6'd63};
    else if(corrected_note[7]) kcex=13'd0;
    else kcex={corrected_note[6:0],frac_sum[5:0]};
end
endmodule
