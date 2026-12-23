/* This file is part of JT12.


    JT12 program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    JT12 program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with JT12.  If not, see <http://www.gnu.org/licenses/>.

    Author: Jose Tejada Gomez. Twitter: @topapate
    Version: 1.0
    Date: 21-03-2019
*/

// Adds all 6 channels and apply linear interpolation to rise
// sampling frequency to 55.5 kHz

// ADPCM-A specialization only: 12-bit input, six channel scheduler.
module jt10_adpcm_acc #(parameter NARROW_ADPCMA=0)(
    input           rst_n,
    input           clk,        // CPU clock
    input           cen,        // 111 kHz
    // pipeline channel
    input   [5:0]   cur_ch,
    input   [5:0]   en_ch,
    input           match,

    input           en_sum,
    input  signed [15:0] pcm_in,    // 18.5 kHz
    output reg signed [15:0] pcm_out    // 55.5 kHz
);

// Six signed 12-bit samples sum to [-12288,12282], fitting signed15.
localparam AW=NARROW_ADPCMA ? 15 : 18;
localparam DW=NARROW_ADPCMA ? 16 : 18;
localparam PW=NARROW_ADPCMA ? 22 : 23;
localparam SW=NARROW_ADPCMA ? 15 : 18;
wire signed [AW-1:0] pcm_in_long;
// Explicit operand widths: same low-bit projection of the original signed ternary.
generate if (NARROW_ADPCMA) begin : g_narrow_input
    assign pcm_in_long = en_sum ? pcm_in[14:0] : 15'd0;
end else begin : g_generic_input
    assign pcm_in_long = en_sum ? {{2{pcm_in[15]}},pcm_in} : 18'd0;
end endgenerate
reg signed [AW-1:0] acc, last, pcm_full;
reg signed [SW-1:0] step;
reg signed [DW-1:0] diff;
reg signed [PW-1:0] diff_ext, step_full; 

always @(*) begin
    diff = acc-last;
    diff_ext = {{(PW-DW){diff[DW-1]}}, diff};
    step_full = diff_ext        // 1/128
        + ( diff_ext << 1 )     // 1/64
        + ( diff_ext << 3 )     // 1/16
        + ( diff_ext << 5 );    // 1/4

end

wire adv = en_ch[0] & cur_ch[0];

always @(posedge clk or negedge rst_n)
    if( !rst_n ) begin
        step <= 'd0;
        acc  <= {AW{1'b0}};
        last <= {AW{1'b0}};
    end else if(cen) begin
        if( match )
            acc <= cur_ch[0] ? pcm_in_long : ( pcm_in_long + acc );
        if( adv ) begin
            // step = diff * (1/4+1/16+1/64+1/128)
            step <= {{(SW-PW+7){step_full[PW-1]}}, step_full[PW-1:7]}; // >>>7;
            last <= acc;
        end
    end
// Under the ADPCM-A scheduler, interpolation is last+k*floor(43*diff/128),
 // k=0,1,2. Both endpoints are in 15 bits and rounding costs <2 LSB.
 // Sign-extension preserves original saturation logic and generic contract.
wire signed [17:0] pcm_full_ext = {{(18-AW){pcm_full[AW-1]}},pcm_full};
wire overflow = |pcm_full_ext[17:15] & ~&pcm_full_ext[17:15];

always @(posedge clk or negedge rst_n)
    if( !rst_n ) begin
        pcm_full <= {AW{1'b0}};
        // pcm_out feeds the audio mixer directly. Without a reset it powers
        // up holding an arbitrary FPGA register state and sums that garbage
        // into the output until ADPCM activity first overwrites it. Matches
        // the working Superman core's copy of this file.
        pcm_out  <= 16'd0;
    end else if(cen && cur_ch[0]) begin
        case( en_ch )
            6'b000_001: pcm_full <= last;
            6'b000_100,
            6'b010_000: pcm_full <= pcm_full + step;
            default:;
        endcase
        if( overflow )
            pcm_out <= pcm_full_ext[17] ? 16'h8000 : 16'h7fff; // saturate
        else
            pcm_out <= pcm_full_ext[15:0];
    end

endmodule // jt10_adpcm_acc