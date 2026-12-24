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
	Date: 1-31-2017
	*/


// stages must be greater than 2
module jt12_sh_rst #(parameter width=5, stages=32, rstval=1'b0 )
(
	input					rst,	
	input 					clk,
	input					clk_en /* synthesis direct_enable */,
	input		[width-1:0]	din,
   	output		[width-1:0]	drop
);

wire [width-1:0] din_mx = rst ? {width{rstval[0]}} : din;

genvar i;
// The ring holds the most recent stages accepted words. Read next
// address (not the active write address) and register that word.
// drop has identical stages-edge latency, independent of stalls.
// rst (where present) still modifies the incoming word only.
generate
    if ((width==44 && stages==12) || (width==20 && stages==24)) begin: long_history
        localparam ADDR_W = $clog2(stages);
        localparam [ADDR_W-1:0] LAST = stages-1;
        reg [ADDR_W-1:0] ptr = 0;
        wire [ADDR_W-1:0] ptr_next = ptr==LAST ? {ADDR_W{1'b0}} : ptr + 1'b1;
        (* ramstyle = "MLAB, no_rw_check" *) reg [width-1:0] ring[0:stages-1];
        (* dont_retime *) reg [width-1:0] rd;
        always @(posedge clk) if(clk_en) begin
            ring[ptr] <= din_mx;
            rd <= ring[ptr_next];
            ptr <= ptr_next;
        end
        assign drop=rd;
    end else begin: original_shift
        (* dont_retime *) reg [stages-1:0] bits[width-1:0];
        for (i=0;i<width;i=i+1) begin: bit_shifter
            always @(posedge clk) if(clk_en)
                bits[i] <= {bits[i][stages-2:0], din_mx[i]};
            assign drop[i]=bits[i][stages-1];
        end
    end
endgenerate

endmodule
