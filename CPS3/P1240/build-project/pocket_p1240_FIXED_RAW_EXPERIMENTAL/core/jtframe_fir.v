/* This file is part of JTFRAME.


    JTFRAME program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    JTFRAME program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with JTFRAME.  If not, see <http://www.gnu.org/licenses/>.

    Author: Jose Tejada Gomez. Twitter: @topapate
    Version: 1.0
    Date: 22-11-2020

*/

// Generic FIR filter for stereo signals
// Max 127 coefficients

// Parameters
// KMAX = number of coefficients (8 bit value)
// COEFFS = hex file with filter coefficients

module jtframe_fir(
    input             rst,
    input             clk,
    input             sample,
    input      signed [15:0] l_in,
    input      signed [15:0] r_in,
    output reg signed [15:0] l_out,
    output reg signed [15:0] r_out
);

parameter [7:0] KMAX = 8'd68;
parameter COEFFS = "filter.hex";

// Coefficients occupy words 0..127 (low half); stereo history occupies
// 128..255. Packing both channels makes every active cycle a single read and
// lets Quartus infer one 256x32 block instead of replicating a multi-port RAM.
// Split coefficient ROM and history SDP: separate ports permit M10K inference.
(* ramstyle = "M10K" *) reg signed [15:0] coeff_rom[0:255];
(* ramstyle = "M10K, no_rw_check" *) reg signed [31:0] history[0:127];
integer hist_i;
initial for(hist_i=0;hist_i<128;hist_i=hist_i+1) history[hist_i]=0;
always @(posedge clk) begin
    if (!rst_l && sample) history[pt_wr] <= {l_in,r_in};
    sample_pair <= history[pt_rd];
    coeff <= coeff_rom[cnt[6:0]];
end
reg [6:0] pt_wr, pt_rd;
reg [7:0] cnt;
reg       rd_valid, mul_valid;
reg signed [35:0] acc_l, acc_r;
reg signed [15:0] coeff;
reg signed [31:0] sample_pair;
reg signed [31:0] p_l, p_r;
// Keep the board-wide game reset out of the high-fanout accumulator/product
// input muxes. Reset is asserted for many clocks; a one-clock local copy
// preserves initialization while giving the filter a nearby timing boundary.
reg rst_l;
wire       [ 7:0] ram_idx, sample_ptr; // wires prevent false Quartus warnings

assign ram_idx    = {1'b0, cnt[6:0]};
assign sample_ptr = {1'b1, pt_rd};

function signed [35:0] ext;
    input signed [31:0] p;
    ext = { {4{p[31]}}, p };
endfunction

function [6:0] loop_inc;
    input [6:0] s;
    loop_inc = s == KMAX[6:0]-7'd1 ? 7'd0 : s+7'd1;
endfunction

function signed [15:0] sat;
    input [35:0] a;
    sat = a[35:32] == {4{a[31]}} ? a[31:16] : { a[35], {15{~a[35]}} };
endfunction

always@(posedge clk) begin
    rst_l <= rst;
    if( rst_l ) begin
        l_out <= 0;
        r_out <= 0;
        pt_rd <= 0;
        pt_wr <= 0;
        cnt   <= 0;
        acc_l <= 0;
        acc_r <= 0;
        p_l   <= 0;
        p_r   <= 0;
        rd_valid <= 0;
        mul_valid <= 0;
    end else begin
        if( sample ) begin
            pt_rd <= pt_wr;
            cnt   <= 0;
            pt_wr <= loop_inc( pt_wr );
            acc_l <= 0;
            acc_r <= 0;
            p_l   <= 0;
            p_r   <= 0;
            rd_valid <= 0;
            mul_valid <= 0;
        end else begin
            rd_valid  <= 0;
            mul_valid <= rd_valid;
            if( cnt < KMAX ) begin
                // The two RAM ports fetch coefficient and packed stereo
                // history together. The multiply/accumulate pipeline then
                // sustains one complete stereo tap per clock.
                cnt        <= cnt+8'd1;
                pt_rd      <= loop_inc( pt_rd );
                rd_valid   <= 1;
            end
            if( rd_valid ) begin
                p_l <= $signed(sample_pair[31:16]) * coeff;
                p_r <= $signed(sample_pair[15: 0]) * coeff;
            end
            if( mul_valid ) begin
                acc_l <= acc_l + ext(p_l);
                acc_r <= acc_r + ext(p_r);
            end
            if( cnt >= KMAX && !rd_valid && mul_valid ) begin
                // Include the final pending product while the accumulator
                // still contains all preceding taps.
                l_out <= sat(acc_l + ext(p_l));
                r_out <= sat(acc_r + ext(p_r));
            end
        end
    end
end

initial begin
    if( COEFFS!="" ) $readmemh( COEFFS, coeff_rom );
end
endmodule
