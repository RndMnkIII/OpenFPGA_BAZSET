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

module p007_qos_mix_arb #(parameter FIXED_PROFILE_COSTS=0, parameter PREDECODE_FIXED=0, SPLIT_STREAM_LANE0=0, SPLIT_STREAM_LANE3=0) (
    input            rst,
    input            clk,
    input            pcm_guard,
    input            render_first, // P1246 RE-only: lane0 (renderer tiles) wins over other lanes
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
    output           wr,
    input [4:0] pcm_accept_fixed,
    input            legacy_ack,legacy_dok,legacy_rdy
);

wire       next_valid;
wire [2:0] next_sel;
reg [7:0]  active_onehot;
reg [7:0] rr_mask, guard_mask;

// One-hot distribution of ack/dst/dok/rdy to the selected port â€” 1 LUT level
assign ext_ack = (SPLIT_STREAM_LANE0 ? {{4{legacy_ack}},(SPLIT_STREAM_LANE3?ack:legacy_ack),{2{legacy_ack}},ack} : {8{ack}}) & active_onehot;
assign ext_dst = {8{dst}} & active_onehot;
assign ext_dok = (SPLIT_STREAM_LANE0 ? {{4{legacy_dok}},(SPLIT_STREAM_LANE3?dok:legacy_dok),{2{legacy_dok}},dok} : {8{dok}}) & active_onehot;
assign ext_rdy = (SPLIT_STREAM_LANE0 ? {{4{legacy_rdy}},(SPLIT_STREAM_LANE3?rdy:legacy_rdy),{2{legacy_rdy}},rdy} : {8{rdy}}) & active_onehot;

// One-hot mux for rd/wr from the selected port â€” 2 LUT levels (AND+reduction)
assign rd = |(active_onehot & ext_rd);
assign wr = |(active_onehot & ext_wr);

// CPS3 integration assigns PCM native cache lane 1. Guard is external:
 // assert before sample start by >= a qualified maximum residual owner duration.
 // During a guard admit PCM only. Do not modify the owner/replay state machine.
wire force_eligible = !pcm_guard || pcm_remaining==5'd0;
// Production bounds are {73,320} and {225,320}; compare constants
// in parallel and select the threshold result rather than build a wide operand.
wire short_eligible,long_eligible,render_eligible;
generate if(FIXED_PROFILE_COSTS && PREDECODE_FIXED) begin: profile_predecode
    wire high_short = short_cost_bound[8];
    wire high_long = long_cost_bound[8];
    assign short_eligible = force_eligible || (pcm_accept_fixed[0] && (!short_cost_bound[5] || pcm_accept_fixed[1]) && (!high_short || pcm_accept_fixed[3]));
    assign long_eligible = force_eligible || (pcm_accept_fixed[2] && (!high_long || pcm_accept_fixed[3]));
    assign render_eligible = force_eligible || (pcm_accept_fixed[1] && (!high_short || pcm_accept_fixed[4]));
 end else if(FIXED_PROFILE_COSTS) begin: profile_cost
    wire high_short = short_cost_bound[8];
    wire high_long = long_cost_bound[8];
    assign short_eligible = force_eligible || ((pcm_slack>=12'd73) && (!short_cost_bound[5] || pcm_slack>=12'd104) && (!high_short || pcm_slack>=12'd320));
    assign long_eligible = force_eligible || ((pcm_slack>=12'd225) && (!high_long || pcm_slack>=12'd320));
    assign render_eligible = force_eligible || ((pcm_slack>=12'd104) && (!high_short || pcm_slack>=12'd600));
end else begin: generic_cost
    assign short_eligible = force_eligible || pcm_slack>=short_cost_bound;
    assign long_eligible = force_eligible || pcm_slack>=long_cost_bound;
    assign render_eligible = force_eligible || pcm_slack>=((short_cost_bound>12'd104)?12'd600:12'd104);
end endgenerate
wire [7:0] eligible = ext_req & {short_eligible,short_eligible,short_eligible,
                                      long_eligible,long_eligible,short_eligible,short_eligible,render_eligible};
wire [7:0] scan_mask = pcm_guard ? guard_mask : rr_mask;

// P1067: every candidate lane has an exact circular predecessor mask
// independent of request eligibility. A masked lane is before all
// unmasked lanes; within either set, lower indexes precede higher.
// Collapse blockers by the three production cost classes. This removes
// the serial eligible-mask -> two priority encoders -> fallback mux,
// without adding an arbiter stage or changing a single selected owner.
localparam [7:0] PRIOR_SHORT = 8'b1110_0110;
localparam [7:0] PRIOR_LONG  = 8'b0001_1000;
localparam [7:0] PRIOR_RENDER= 8'b0000_0001;
wire [7:0] winner;
genvar i;
generate for(i=0;i<8;i=i+1) begin: predecessor_pick
    localparam [7:0] LOWER = (8'd1 << i)-8'd1;
    wire [7:0] prior = scan_mask[i] ? (scan_mask & LOWER) : (scan_mask | LOWER);
    wire [7:0] prior_req = ext_req & prior;
    wire block_short = short_eligible && (|(prior_req & PRIOR_SHORT));
    wire block_long = long_eligible && (|(prior_req & PRIOR_LONG));
    wire block_render = render_eligible && (|(prior_req & PRIOR_RENDER));
    assign winner[i] = eligible[i] && !(block_short || block_long || block_render);
end endgenerate
wire force_pcm = pcm_guard && ext_req[1];
wire render_win = render_first && eligible[0];
wire [7:0] selected = force_pcm ? 8'h02 : ((!pcm_guard || pcm_budget_valid) ? (render_win ? 8'h01 : winner) : 8'h00);
wire [7:0] next_mask;
assign next_mask[0] = selected[7];
genvar j;
generate for(j=1;j<8;j=j+1) begin: advance
    assign next_mask[j] = selected[7] | (|selected[j-1:0]);
end endgenerate
// Any eligible lane implies exactly one circular winner.
assign next_valid = force_pcm || ((!pcm_guard || pcm_budget_valid) && (|eligible));
assign next_sel = {|(selected & 8'hf0), |(selected & 8'hcc), |(selected & 8'haa)};

always @(posedge clk) begin
    if( rst ) begin
        active        <= 1'b0;
        active_sel    <= 3'd0;
        active_onehot <= 8'd0;
        rr_mask       <= 8'hff;
        guard_mask    <= 8'hff;
    end else begin
        if( active ) begin
            if( rdy ) begin
                active        <= 1'b0;
                active_onehot <= 8'd0;
            end
        end else if( next_valid ) begin
            active        <= 1'b1;
            active_sel    <= next_sel;
            active_onehot <= selected;
            if( !pcm_guard ) rr_mask <= next_mask;
            else if(!selected[1]) guard_mask <= next_mask;
        end
    end
end

endmodule
