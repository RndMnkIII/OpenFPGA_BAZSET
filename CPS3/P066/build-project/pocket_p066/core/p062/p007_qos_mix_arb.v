/*  This file is part of JTFRAME.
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
    Date: 23-5-2026 */

module p007_qos_mix_arb(
    input            rst,
    input            clk,
    input            pcm_guard,
    input            pcm_budget_valid,
    input      [4:0] pcm_remaining,
    input      [11:0] pcm_slack,
    input      [11:0] short_cost_bound,long_cost_bound,

    input      [7:0] ext_req,
    input      [7:0] ext_rd,
    input      [7:0] ext_wr,
    input            ack,
    input            dst,
    input            dok,
    input            rdy,

    output reg       active,
    output reg [2:0] active_sel,
    output     [7:0] ext_ack,
    output     [7:0] ext_dst,
    output     [7:0] ext_dok,
    output     [7:0] ext_rdy,
    output           rd,
    output           wr
);

reg        next_valid;
reg [2:0]  next_sel;
reg [7:0]  active_onehot;
reg [2:0]  rr_ptr, guard_rr;
reg [2:0]  scan_sel;
reg [11:0] scan_cost;
integer i;

// One-hot distribution of ack/dst/dok/rdy to the selected port â€” 1 LUT level
assign ext_ack = {8{ack}} & active_onehot;
assign ext_dst = {8{dst}} & active_onehot;
assign ext_dok = {8{dok}} & active_onehot;
assign ext_rdy = {8{rdy}} & active_onehot;

// One-hot mux for rd/wr from the selected port â€” 2 LUT levels (AND+reduction)
assign rd = |(active_onehot & ext_rd);
assign wr = |(active_onehot & ext_wr);

// CPS3 integration assigns PCM native cache lane 1. Guard is external:
 // assert before sample start by >= a qualified maximum residual owner duration.
 // During a guard admit PCM only. Do not modify the owner/replay state machine.
always @(*) begin
    next_valid = 1'b0;
    next_sel   = 3'd0;
    scan_sel   = 3'd0;
    scan_cost  = 12'd0;
    if( pcm_guard && ext_req[1] ) begin
        next_valid = 1'b1;
        next_sel = 3'd1;
    end else if( !pcm_guard || pcm_budget_valid ) begin
        for( i=0; i<8; i=i+1 ) begin
            scan_sel = (pcm_guard ? guard_rr : rr_ptr) + i[2:0];
            // CPS3 64B native main/map lanes 3/4, 16B others.
            scan_cost = (scan_sel==3'd0) ? 12'd104 : (scan_sel==3'd3 || scan_sel==3'd4) ? long_cost_bound : short_cost_bound;
            if( !next_valid && ext_req[scan_sel] &&
                (!pcm_guard || pcm_remaining==5'd0 || pcm_slack>=scan_cost) ) begin
                next_valid = 1'b1;
                next_sel   = scan_sel;
            end
        end
    end
end

always @(posedge clk) begin
    if( rst ) begin
        active        <= 1'b0;
        active_sel    <= 3'd0;
        active_onehot <= 8'd0;
        rr_ptr        <= 3'd0;
        guard_rr      <= 3'd0;
    end else begin
        if( active ) begin
            if( rdy ) begin
                active        <= 1'b0;
                active_onehot <= 8'd0;
            end
        end else if( next_valid ) begin
            active        <= 1'b1;
            active_sel    <= next_sel;
            active_onehot <= 8'd1 << next_sel;
            if( !pcm_guard ) rr_ptr <= next_sel + 3'd1;
            else if(next_sel!=3'd1) guard_rr <= next_sel + 3'd1;
        end
    end
end

endmodule
