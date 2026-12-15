// SPDX-License-Identifier: GPL-3.0-only
// CALC3 arcade data-byte transform primitive, matching pinned MAME 0.289.
`timescale 1ns/1ps
`default_nettype none
module kaneko_calc3_transform (
    input  wire       inline_mode,
    input  wire [1:0] subtract_type,
    input  wire [1:0] alternate_swaps,
    input  wire [3:0] shift,
    input  wire       index_odd,
    input  wire       inline_group_odd,
    input  wire       inline_pos_odd,
    input  wire [7:0] src,
    input  wire [7:0] table_byte,
    input  wire [7:0] inline_dat,
    input  wire [7:0] extra,
    input  wire [7:0] extra2,
    output logic [7:0] transformed
);
    function automatic [7:0] rot8(input [7:0] v,input [3:0] bits);
        logic [2:0] b;
        begin
            b=bits[2:0];
            if(b==0) rot8=v;
            else rot8=(v<<b)|(v>>(8-b));
        end
    endfunction

    logic [7:0] d;
    always_comb begin
        d=src;
        if(!inline_mode) begin
            case(subtract_type)
                2'd1: d=index_odd ? (d+table_byte) : (d-table_byte);
                2'd2: d=index_odd ? (d-table_byte) : (d+table_byte);
                2'd3: d=d-table_byte;
                default: ;
            endcase
            case(alternate_swaps)
                2'd1: d=rot8(d,4'd8-shift);
                2'd2: d=rot8(d,shift);
                default: d=rot8(d,index_odd ? shift : (4'd8-shift));
            endcase
        end else if(subtract_type==2'd3 && alternate_swaps==2'd0) begin
            d=src-inline_dat;
            if(!inline_pos_odd) d=d-extra;
        end else if(!inline_group_odd) begin
            if(inline_pos_odd)
                d=rot8(src-inline_dat,shift);
            else begin
                d=(subtract_type==2'd2) ? (src+inline_dat+extra) : (src-inline_dat-extra);
                d=rot8(d,4'd8-shift);
            end
        end else begin
            if(!inline_pos_odd)
                d=rot8(src-inline_dat,shift);
            else begin
                d=(subtract_type==2'd2) ? (src+extra2) : (src-extra2);
                d=rot8(d,4'd8-shift);
            end
        end
        transformed=d;
    end
endmodule
`default_nettype wire
