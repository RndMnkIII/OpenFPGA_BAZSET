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

module jt10_adpcmb_interpol(
    input           rst_n,
    input           clk,
    input           cen,      // 8MHz cen
    input           cen55,    // clk & cen55  =  55 kHz
    input           adv,
    input  signed [15:0] pcmdec,
    output signed [15:0] pcmout
);

localparam stages=6;

reg signed [15:0] pcmlast, delta_x;
reg signed [16:0] pre_dx;
reg start_div=1'b0;
reg [3:0] deltan, pre_dn;
reg [stages-1:0] adv2;
reg signed [15:0] pcminter;
reg [15:0] next_step;
reg [15:0] step;
reg step_sign, next_step_sign;

assign pcmout = pcminter;

// One carry chain for signed-direction modulo-16-bit stepping.
// The low concatenated addition bit injects the subtract carry-in.
wire [16:0] shared_pcm_sum =
    {pcminter,1'b1} + {(step ^ {16{step_sign}}),step_sign};
reg [15:0] pcm_adjusted;
always @(*) case(step_sign)
    1'b0, 1'b1: pcm_adjusted = shared_pcm_sum[16:1];
    // No binary selector reaches default; retain the original Verilog
    // four-state merge before step_sign has a defined simulation value.
    default: pcm_adjusted = step_sign ? pcminter - step : pcminter + step;
endcase

always @(posedge clk) if(cen) begin
    adv2 <= {adv2[stages-2:0], cen55 & adv }; // give some time to get the data from memory
end

always @(posedge clk) if(cen55) begin
    if ( adv ) begin
        pre_dn  <= 'd1;
        deltan  <= pre_dn;
    end else if ( pre_dn != 4'hF )
        pre_dn <= pre_dn + 1'd1;
end


always @(posedge clk) if(cen) begin
    start_div <= 1'b0;
    if(adv2[1]) begin
        pcmlast <= pcmdec;
    end
    if(adv2[4]) begin
        pre_dx <= { pcmdec[15], pcmdec } - { pcmlast[15], pcmlast };
    end
    if( adv2[5] ) begin
        start_div <= 1'b1;
        delta_x <= pre_dx[16] ? ~pre_dx[15:0]+1'd1 : pre_dx[15:0];
        next_step_sign <= pre_dx[16];
    end        
end

always @(posedge clk) if(cen55) begin
    if( adv ) begin
        step <= next_step;
        step_sign <= next_step_sign;
        pcminter <= pcmlast;
    end
    else pcminter <= ( (pcminter < pcmlast) == step_sign ) ? pcminter : pcm_adjusted;
end

// B is always 4 bits and only the quotient is observed. Retain a 4-bit
// remainder plus a sticky high bit: when r >= 16, 2*r+bit-b >= 17,
// so all subsequent quotient bits are one. Starting r=0, there
// are only 16 steps; the old 16-bit remainder cannot wrap before
// the last step. This also holds if deltan changes during division.
reg [4:0] div_cycle;
reg [3:0] div_rem;
reg div_rem_high;
wire [4:0] div_trial = {div_rem, next_step[15]};
wire [5:0] div_sub   = {1'b0, div_trial} - {2'b00, deltan};
wire div_take = div_rem_high | ~div_sub[5];

always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
        div_cycle <= 0;
    end else if (cen) begin
        if (start_div) begin
            div_cycle    <= 5'd16;
            div_rem      <= 0;
            div_rem_high <= 0;
            next_step    <= delta_x;
        end else if (div_cycle != 5'd0) begin
            div_cycle <= div_cycle - 5'd1;
            next_step <= {next_step[14:0], div_take};
            if (!div_rem_high) begin
                div_rem      <= div_sub[5] ? div_trial[3:0] : div_sub[3:0];
                div_rem_high <= !div_sub[5] && div_sub[4];
            end
        end
    end


endmodule // jt10_adpcmb_interpol
