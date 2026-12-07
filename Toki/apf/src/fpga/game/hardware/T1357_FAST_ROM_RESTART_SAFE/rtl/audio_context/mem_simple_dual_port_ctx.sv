/*******************************************************************************
#   +html+<pre>
#
#   FILENAME: mem_simple_dual_port.sv
#   AUTHOR: Greg Taylor     CREATION DATE: 1 April 2024
#
#   DESCRIPTION:
#
#   CHANGE HISTORY:
#   1 April 2024    Greg Taylor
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
#   Copyright (C) 2012  Steffen Ohrendorf <steffen.ohrendorf@gmx.de>
#
#   Some code based on forum posts in:
#   http://forums.submarine.org.uk/phpBB/viewforum.php?f=9,
#   Copyright (C) 2010-2013 by carbon14 and opl3
#
#******************************************************************************/
`timescale 1ns / 1ps
`default_nettype none

module mem_simple_dual_port_T985_ctx #(
    parameter DATA_WIDTH = 0,
    parameter DEPTH = 0,
    parameter OUTPUT_DELAY = 0, // 0, 1, or 2
    parameter logic [DATA_WIDTH-1:0] DEFAULT_VALUE = 0
) (input wire context_capture,context_restore,context_reset,

    input wire toki_step_en,
    input wire clka,
    input wire clkb,
    input wire wea,
    input wire reb, // only used if OUTPUT_DELAY >0
    input wire [$clog2(DEPTH)-1:0] addra,
    input wire [$clog2(DEPTH)-1:0] addrb,
    input wire [DATA_WIDTH-1:0] dia,
    output logic [DATA_WIDTH-1:0] dob
);
    logic [DATA_WIDTH-1:0] dob_p0;


    localparam integer AW=$clog2(DEPTH);
    (* ramstyle="MLAB" *) logic [DATA_WIDTH-1:0] ram [0:(2<<AW)-1] = '{default: DEFAULT_VALUE};
    reg active_bank=0,saved_bank=0,saved_valid=0,copy_active=0;
    reg [AW-1:0] copy_addr=0;
    wire [AW:0] read_addr={active_bank,copy_active?copy_addr:addrb};
    wire [AW:0] write_addr=copy_active?{~active_bank,copy_addr}:{active_bank,addra};
    wire [DATA_WIDTH-1:0] read_word=ram[read_addr];
    wire [DATA_WIDTH-1:0] write_word=copy_active?read_word:dia;
    wire write_en=copy_active ? !context_reset : (toki_step_en&&wea&&!context_capture&&!context_restore);
    // Active bank survives reset: original FM parameter memories are not
    // globally cleared on game reset. Invalidate only the saved context.
    always_ff @(posedge clka)begin
      if(write_en)ram[write_addr]<=write_word;
      if(context_reset)begin
        copy_active<=0;saved_valid<=0;copy_addr<=0;
      end else if(context_capture&&!toki_step_en&&!copy_active)begin
        copy_active<=1;copy_addr<=0;saved_bank<=~active_bank;saved_valid<=0;
      end else if(copy_active)begin
        if(copy_addr==AW'(DEPTH-1))begin copy_active<=0;saved_valid<=1;end
        else copy_addr<=copy_addr+1'b1;
      end else if(context_restore&&!toki_step_en&&saved_valid)active_bank<=saved_bank;
    end

    always_comb dob_p0 = read_word;

    generate
    if (OUTPUT_DELAY != 0) begin
        logic [DATA_WIDTH-1:0] dob_p1 = DEFAULT_VALUE;

        always_ff @(posedge clkb) begin : ctx_save_block_2366
 logic [$bits(dob_p1)-1:0] ctx_saved_dob_p1;
 if(context_capture&&!context_reset)begin
 ctx_saved_dob_p1 <= dob_p1;
 end else if(context_restore&&!context_reset)begin
 dob_p1 <= ctx_saved_dob_p1;
 end else begin
if (toki_step_en)
            if (reb)
                dob_p1 <= dob_p0;
 end
end


        if (OUTPUT_DELAY == 1)
            always_comb dob = dob_p1;
        else if (OUTPUT_DELAY == 2) begin
            logic [DATA_WIDTH-1:0] dob_p2 = DEFAULT_VALUE;

            always_ff @(posedge clkb) begin : ctx_save_block_2649
 logic [$bits(dob_p2)-1:0] ctx_saved_dob_p2;
 if(context_capture&&!context_reset)begin
 ctx_saved_dob_p2 <= dob_p2;
 end else if(context_restore&&!context_reset)begin
 dob_p2 <= ctx_saved_dob_p2;
 end else begin
if (toki_step_en)
                dob_p2 <= dob_p1;
 end
end


            always_comb dob = dob_p2;
        end
        // else
        //     $fatal("OUTPUT_DELAY must be 0, 1, or 2"); unsupported by Quartus 17
    end
    else
        always_comb dob = dob_p0;
    endgenerate
endmodule
`default_nettype wire
