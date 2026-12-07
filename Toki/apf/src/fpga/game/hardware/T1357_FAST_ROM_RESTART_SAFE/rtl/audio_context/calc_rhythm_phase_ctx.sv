/*******************************************************************************
#   +html+<pre>
#
#   FILENAME: calc_rhythm_phase.sv
#   AUTHOR: Greg Taylor     CREATION DATE: 25 July 2015
#
#   DESCRIPTION:
#   Does additional transformations to the phase for certain rhythm instruments.
#   Simply passes through the unmodified phase otherwise.
#
#   CHANGE HISTORY:
#   3 June 2024     Greg Taylor
#       Refactored to match implementation in https://github.com/nukeykt/Nuked-OPL3
#
#   25 July 2015    Greg Taylor
#       Initial version
#
#   Copyright (C) 2014 Greg Taylor <gtaylor@sonic.net>
#
#   This file is part of OPL3 FPGA.
#
#   OPL3 FPGA is free software: you can redistribute it and/or modify
#   it under the terms of the GNU Lesser General Public License as published by
#   the Free Software Foundation, either version 3 of the License, or
#   (at your option) any later version.
#
#   OPL3 FPGA is distributed in the hope that it will be useful,
#   but WITHOUT ANY WARRANTY; without even the implied warranty of
#   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#   GNU Lesser General Public License for more details.
#
#   You should have received a copy of the GNU Lesser General Public License
#   along with OPL3 FPGA.  If not, see <http://www.gnu.org/licenses/>.
#
#   Original Java Code:
#   Copyright (C) 2008 Robson Cozendey <robson@cozendey.com>
#
#   Original C++ Code:
#   Copyright (C) 2013-2020 Nuke.YKT
#
#   Some code based on forum posts in:
#   http://forums.submarine.org.uk/phpBB/viewforum.php?f=9,
#   Copyright (C) 2010-2013 by carbon14 and opl3
#
#******************************************************************************/
`timescale 1ns / 1ps
`default_nettype none
/* altera message_off 10230 */
/* altera message_off 10958 */

module calc_rhythm_phase_T985_ctx
    import opl2_pkg::*;
(input wire context_capture,context_restore,context_reset,

    input wire toki_step_en,
    input wire clk,
    input wire sample_clk_en,
    input wire [OP_NUM_WIDTH-1:0] op_num,
    input wire [PHASE_FINAL_WIDTH-1:0] phase_p2,
    input var operator_t op_type_p0,
    output logic [PHASE_FINAL_WIDTH-1:0] rhythm_phase_p3 = 0
);
    localparam PIPELINE_DELAY = 3;
    localparam RAND_POLYNOMIAL = 'h800302; // verified on real opl3
    localparam RAND_NUM_WIDTH = $clog2(RAND_POLYNOMIAL);

    logic [PHASE_FINAL_WIDTH-1:0] hh_phase_friend = 0;
    logic [PHASE_FINAL_WIDTH-1:0] tc_phase_friend = 0;
    logic [PHASE_FINAL_WIDTH-1:0] hh_phase_p2;
    logic [PHASE_FINAL_WIDTH-1:0] tc_phase_p2;
    logic rm_xor_p2;
    logic [RAND_NUM_WIDTH-1:0] rand_num = 1;
    logic [PIPELINE_DELAY:1] sample_clk_en_p;
    logic [PIPELINE_DELAY:1] [$bits(operator_t)-1:0] op_type_p;
    logic [PIPELINE_DELAY:1] [OP_NUM_WIDTH-1:0] op_num_p;

    pipeline_sr_T985_ctx #(
        .ENDING_CYCLE(PIPELINE_DELAY)
    ) sample_clk_en_sr (.context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),

            .toki_step_en(toki_step_en),
        .clk,
        .in(sample_clk_en),
        .out(sample_clk_en_p)
    );

    pipeline_sr_T985_ctx #(
        .DATA_WIDTH($bits(operator_t)),
        .ENDING_CYCLE(PIPELINE_DELAY),
        .POR_VALUE(OP_NORMAL)
    ) op_type_sr (.context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),

            .toki_step_en(toki_step_en),
        .clk,
        .in(op_type_p0),
        .out(op_type_p)
    );

    pipeline_sr_T985_ctx #(
        .DATA_WIDTH(OP_NUM_WIDTH),
        .ENDING_CYCLE(PIPELINE_DELAY)
    ) op_num_sr (.context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),

            .toki_step_en(toki_step_en),
        .clk,
        .in(op_num),
        .out(op_num_p)
    );

    always_ff @(posedge clk) begin : ctx_save_block_3420
 logic [$bits(hh_phase_friend)-1:0] ctx_saved_hh_phase_friend;
 logic [$bits(tc_phase_friend)-1:0] ctx_saved_tc_phase_friend;
 if(context_capture&&!context_reset)begin
 ctx_saved_hh_phase_friend <= hh_phase_friend;
 ctx_saved_tc_phase_friend <= tc_phase_friend;
 end else if(context_restore&&!context_reset)begin
 hh_phase_friend <= ctx_saved_hh_phase_friend;
 tc_phase_friend <= ctx_saved_tc_phase_friend;
 end else begin
if (toki_step_en) begin
        // Store the hi hat phase when it comes by
        if (sample_clk_en_p[2] && op_num_p[2] == 13)
            hh_phase_friend <= phase_p2;

        // Store the top cymbal phase when it comes by
        if (sample_clk_en_p[2] && op_num_p[2] == 17)
            tc_phase_friend <= phase_p2;
    end
 end
end


    always_comb begin
        hh_phase_p2 = op_type_p[2] == OP_HI_HAT ? phase_p2 : hh_phase_friend;
        tc_phase_p2 = op_type_p[2] == OP_TOP_CYMBAL ? phase_p2 : tc_phase_friend;
        rm_xor_p2 = (hh_phase_p2[2] ^ hh_phase_p2[7]) ||
                    (hh_phase_p2[3] ^ tc_phase_p2[5]) ||
                    (tc_phase_p2[3] ^ tc_phase_p2[5]);
    end

    always_ff @(posedge clk) begin : ctx_save_block_4137
 logic [$bits(rhythm_phase_p3)-1:0] ctx_saved_rhythm_phase_p3;
 if(context_capture&&!context_reset)begin
 ctx_saved_rhythm_phase_p3 <= rhythm_phase_p3;
 end else if(context_restore&&!context_reset)begin
 rhythm_phase_p3 <= ctx_saved_rhythm_phase_p3;
 end else begin
if (toki_step_en) begin
        unique case (op_type_p[2])
        OP_HI_HAT:     rhythm_phase_p3 <= (rm_xor_p2 << 9) | ((rm_xor_p2 ^ rand_num[0]) ? 'hd0 : 'h34);
        OP_SNARE_DRUM: rhythm_phase_p3 <= (hh_phase_p2[8] << 9) | ((hh_phase_p2[8] ^ rand_num[0]) << 8);
        OP_TOP_CYMBAL: rhythm_phase_p3 <= (rm_xor_p2 << 9) | 'h80;
        default:       rhythm_phase_p3 <= phase_p2; // all others pass through
        endcase
    end
 end
end


    always_ff @(posedge clk) begin : ctx_save_block_4605
 logic [$bits(rand_num)-1:0] ctx_saved_rand_num;
 if(context_capture&&!context_reset)begin
 ctx_saved_rand_num <= rand_num;
 end else if(context_restore&&!context_reset)begin
 rand_num <= ctx_saved_rand_num;
 end else begin
if (toki_step_en)
        /*
         * Only update once per sample, not every operator time slot
         */
        if (sample_clk_en && op_num == 0)
            if (rand_num & 1)
                rand_num <= (rand_num ^ RAND_POLYNOMIAL) >> 1;
            else
                rand_num <= rand_num >> 1;
 end
end

endmodule
`default_nettype wire
