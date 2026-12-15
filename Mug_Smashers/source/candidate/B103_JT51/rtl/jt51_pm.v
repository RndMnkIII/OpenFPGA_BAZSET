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


// B103 isolated exact arithmetic candidate; original license retained.
module jt51_pm(
 input [6:0] kc_I,
 input [5:0] kf_I,
 input [8:0] mod_I,
 input add,
 output [12:0] kcex
);
 // Exact modulo-64 factorization of the donor PM arithmetic.
 // The signed high-digit offset incorporates invalid-note cleaning,
 // skipped semitone thresholds and post-modulation note correction.
 wire [9:0] lim={1'b0,mod_I}+{4'b0,kf_I};
 wire [9:0] difference={4'b0,kf_I}-{1'b0,mod_I};
 wire [9:0] frac=add?lim:difference;
 reg [4:0] high_offset;
 always @(*) begin
  case ({add,kc_I[1:0],frac[9:6]})
   7'h00, 7'h10, 7'h20, 7'h40, 7'h50, 7'h60: high_offset=5'h00;
   7'h30, 7'h41, 7'h51, 7'h70: high_offset=5'h01;
   7'h42, 7'h61, 7'h71: high_offset=5'h02;
   7'h52, 7'h62, 7'h72: high_offset=5'h03;
   7'h43, 7'h53, 7'h63: high_offset=5'h04;
   7'h44, 7'h54, 7'h73: high_offset=5'h05;
   7'h45, 7'h64, 7'h74: high_offset=5'h06;
   7'h55, 7'h65, 7'h75: high_offset=5'h07;
   7'h46, 7'h56, 7'h66: high_offset=5'h08;
   7'h47, 7'h57, 7'h76: high_offset=5'h09;
   7'h48, 7'h67, 7'h77: high_offset=5'h0a;
   7'h58, 7'h68, 7'h78: high_offset=5'h0b;
   7'h08, 7'h18: high_offset=5'h15;
   7'h09, 7'h28, 7'h38: high_offset=5'h16;
   7'h19, 7'h29, 7'h39: high_offset=5'h17;
   7'h0a, 7'h1a, 7'h2a: high_offset=5'h18;
   7'h0b, 7'h1b, 7'h3a: high_offset=5'h19;
   7'h0c, 7'h2b, 7'h3b: high_offset=5'h1a;
   7'h1c, 7'h2c, 7'h3c: high_offset=5'h1b;
   7'h0d, 7'h1d, 7'h2d: high_offset=5'h1c;
   7'h0e, 7'h1e, 7'h3d: high_offset=5'h1d;
   7'h0f, 7'h2e, 7'h3e: high_offset=5'h1e;
   7'h1f, 7'h2f, 7'h3f: high_offset=5'h1f;
   default: high_offset=5'd0; // unreachable for 9-bit PM + 6-bit KF
  endcase
 end
 wire [7:0] high_code={1'b0,kc_I}+{{3{high_offset[4]}},high_offset};
 assign kcex=(&kc_I) ? {3'd7,4'd14,6'd63} :
             high_code[7] ? (add?{3'd7,4'd14,6'd63}:13'd0) :
             {high_code[6:0],frac[5:0]};
endmodule
