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


// B103 isolated selected-constant detune addition.
module b103_jt51_dt2(
 input [12:0] keycode,
 input [1:0] dt2,
 output [13:0] keycode_next
);
 reg [13:0] offset;
 always @(*) begin
  case(dt2)
   2'd0: offset=keycode[7:6]==2'd3 ?14'd64:14'd0;
   2'd1: offset=keycode[7:6]==2'd3 ?14'd576:14'd512;
   2'd2: offset=keycode[7:0]>8'd75 ?14'd692:14'd628;
   2'd3: offset=keycode[7:0]>8'd95 ?14'd864:14'd800;
  endcase
 end
 assign keycode_next={1'b0,keycode}+offset;
endmodule
