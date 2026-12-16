// SPDX-License-Identifier: GPL-3.0-or-later
// P005 optional dedicated immutable 64KiB program SRAM transport.
// Synthetic/unit qualification, not yet routed. Existing cache/controller unchanged.
// Same clock and common cold epoch for this module, cache, controller, and ingress.
// Reserved top 32768 words; sequential, little-endian, full-word cold load only.
// No runtime write sharing, CE stretching, or automatic fallback.
module zt_p005_sound_sram_bridge #(
    parameter [26:0] ROM_BASE=27'h560000,
    parameter [16:0] WORD_BASE=17'h18000,
    parameter integer READ_CYCLES=8, WE_CYCLES=6
)(
    input wire clk, epoch_reset,
    input wire load_begin, load_valid,
    input wire [26:0] load_byte_addr,
    input wire [15:0] load_word,
    output wire load_ready,
    output reg load_retired,
    output reg [15:0] retired_words,
    output wire program_online, program_mem_reset,
    input wire program_fault,
    output wire fatal_fault,
    input wire program_req_valid,
    output wire program_req_ready,
    input wire [16:0] program_word_addr,
    output wire program_rsp_valid,
    input wire program_rsp_ready,
    output wire program_rsp_error, program_rsp_write,
    output wire [15:0] program_rsp_data,
    output wire [16:0] sram_a,
    inout wire [15:0] sram_dq,
    output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
    localparam WAIT_BEGIN=2'd0, LOAD=2'd1, RUN=2'd2;
    reg [1:0] state=WAIT_BEGIN;
    reg pending=0, sticky=0;

    wire ctl_ready, ctl_valid, ctl_error, ctl_write;
    wire [15:0] ctl_data;
    wire [26:0] expected_addr=ROM_BASE+{10'b0,retired_words,1'b0};
    wire expected_load=load_byte_addr==expected_addr;
    wire in_region=(program_word_addr>=WORD_BASE) &&
                    ({1'b0,program_word_addr}<({1'b0,WORD_BASE}+18'd32768));

    assign program_mem_reset=epoch_reset || sticky;
    assign fatal_fault=sticky || program_fault;
    assign load_ready=state==LOAD && !pending && !fatal_fault &&
                      !program_mem_reset && ctl_ready && retired_words<16'd32768;
    wire accept_load=load_valid && load_ready;
    assign program_online=state==RUN && !fatal_fault && !program_mem_reset;

    // All controller responses have exactly one owner. Never route a write
    // completion to the program cache.
    wire load_req=accept_load && expected_load;
    wire read_req=program_online && program_req_valid && in_region;
    wire ctl_req=load_req || read_req;
    wire ctl_rsp_ready=(state==LOAD && pending && !program_mem_reset) ||
                       (program_online && program_rsp_ready);

    assign program_req_ready=program_online && in_region && ctl_ready;
    assign program_rsp_valid=program_online && ctl_valid;
    assign program_rsp_error=ctl_error;
    assign program_rsp_write=ctl_write;
    assign program_rsp_data=ctl_data;

    zt_pocket_sram16 #(.READ_CYCLES(READ_CYCLES),.WE_CYCLES(WE_CYCLES)) ctrl(
        .clk(clk),.reset(program_mem_reset),
        .req_valid(ctl_req),.req_ready(ctl_ready),
        .req_write(load_req),.req_addr(load_req ? WORD_BASE+{2'b00,retired_words[14:0]} : program_word_addr),
        .req_wdata(load_word),.req_be(2'b11),
        .resp_valid(ctl_valid),.resp_ready(ctl_rsp_ready),
        .resp_write(ctl_write),.resp_error(ctl_error),.resp_rdata(ctl_data),
        .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),
        .sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n)
    );

    always @(posedge clk or posedge epoch_reset) begin
        if(epoch_reset) begin
            state<=WAIT_BEGIN; pending<=0; sticky<=0;
            retired_words<=0;load_retired<=0;
        end else begin
            load_retired<=0;
            if(!sticky) begin
                if(program_fault || (load_begin && (state!=WAIT_BEGIN || load_valid)) ||
                   (load_valid && state!=LOAD) ||
                   (accept_load && !expected_load) ||
                   (program_online && program_req_valid && !in_region) ||
                   (state==RUN && ctl_valid && (ctl_error || ctl_write))) sticky<=1;
                else case(state)
                    WAIT_BEGIN: if(load_begin) state<=LOAD;
                    LOAD: begin
                        if(load_req) pending<=1;
                        if(ctl_valid) begin
                            if(!pending || !ctl_write || ctl_error) sticky<=1;
                            else begin
                                pending<=0; retired_words<=retired_words+1'b1;
                                load_retired<=1;
                                if(retired_words==16'd32767) state<=RUN;
                            end
                        end
                    end
                    RUN: ; // Only cache reads until the next cold epoch.
                    default: sticky<=1;
                endcase
            end
        end
    end
`ifndef SYNTHESIS
    initial begin
        if(WORD_BASE>17'h18000) $fatal(1,"SRAM program window exceeds physical word space");
        if(ROM_BASE[0] || ROM_BASE>27'h7ff0000) $fatal(1,"Invalid aligned program byte window");
    end
`endif
endmodule
