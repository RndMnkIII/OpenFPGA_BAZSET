// SPDX-License-Identifier: GPL-3.0-only
// PB089 isolated passive monitor. No output to CPU, memory or game timing.
module pb090_cpu_progress_detail #(
    parameter [15:0] COUNT_MAX = 16'hffff
)(
    input wire clk,
    input wire reset_cpu,
    input wire frame_boundary,
    input wire paused,
    input wire cycle_active,
    input wire iack,
    input wire dtack_n,
    input wire read_n,
    input wire [2:0] function_code,
    input wire [23:0] byte_addr,
    input wire [15:0] read_data,
    output wire [1:0] state,
    output wire [63:0] words,
    output reg [15:0] last_fetch_data=0,
    output reg [15:0] last_reads=0,
    output reg [15:0] last_writes=0,
    output reg [31:0] last_max_wait_clocks=0,
    output wire detail_valid
);
    reg accept_held=0, frame_open=0, frame_valid=0;
    reg [15:0] accepted=0, fetched=0, last_accepted=0, last_fetched=0;
    reg [23:0] last_fetch_addr=0;
    reg address_valid=0, nonvector_seen=0, read_seen=0, write_seen=0;
    wire accept = !reset_cpu && cycle_active && !iack && !dtack_n && !accept_held;
    // 68000 FC=2 user program, FC=6 supervisor program. Bus prefetch, not PC.
    wire fetch = accept && read_n && (function_code==3'b010 || function_code==3'b110);
    wire waiting = cycle_active && !iack && dtack_n && !reset_cpu;
    // Counts refer to the previous complete native frame. Current event belongs
    // to the new frame at a frame boundary; no event is lost or counted twice.
    // First incomplete frame after reset is intentionally never published.
    always @(posedge clk) begin
        if (reset_cpu) begin
            accept_held<=0; frame_open<=0; frame_valid<=0;
            accepted<=0; fetched<=0; last_accepted<=0; last_fetched<=0;
            last_fetch_addr<=0; last_fetch_data<=0; address_valid<=0; nonvector_seen<=0;
            read_seen<=0; write_seen<=0;
        end else begin
            if (!cycle_active) accept_held<=0;
            else if (accept) accept_held<=1;

            if (accept) begin
                if (read_n) read_seen<=1; else write_seen<=1;
            end
            if (fetch) begin
                last_fetch_addr<=byte_addr; last_fetch_data<=read_data;
                address_valid<=1;
                if (byte_addr>24'h000008) nonvector_seen<=1;
            end

            if (frame_boundary) begin
                if (frame_open) begin
                    last_accepted<=accepted; last_fetched<=fetched;
                    frame_valid<=1;
                end
                frame_open<=1;
                accepted<={15'd0,accept};
                fetched<={15'd0,fetch};
            end else begin
                if (accept && accepted<COUNT_MAX) accepted<=accepted+16'd1;
                if (fetch && fetched<COUNT_MAX) fetched<=fetched+16'd1;
            end
        end
    end
    // Detail uses the exact legacy acceptance and waiting witness. Each
    // native frame owns only clocks/events inside that frame. A wait crossing
    // frame boundary is deliberately split; this is not transaction latency.
    reg [15:0] reads=0, writes=0;
    reg [23:0] wait_run=0, max_wait=0;
    wire [23:0] wait_next=(wait_run==24'hffffff)?wait_run:wait_run+24'd1;
    assign detail_valid=!reset_cpu && frame_valid;
    always @(posedge clk) begin
        if(reset_cpu) begin
            reads<=0; writes<=0; wait_run<=0; max_wait<=0;
            last_reads<=0; last_writes<=0; last_max_wait_clocks<=0;
        end else if(frame_boundary) begin
            if(frame_open) begin
                last_reads<=reads; last_writes<=writes;
                last_max_wait_clocks<={8'd0,max_wait};
            end
            reads<={15'd0,(accept && read_n)};
            writes<={15'd0,(accept && !read_n)};
            wait_run<={23'd0,waiting};
            max_wait<={23'd0,waiting};
        end else begin
            if(accept && read_n && reads<COUNT_MAX) reads<=reads+16'd1;
            if(accept && !read_n && writes<COUNT_MAX) writes<=writes+16'd1;
            if(waiting) begin
                wait_run<=wait_next;
                if(wait_next>max_wait) max_wait<=wait_next;
            end else wait_run<=0;
        end
    end

    // OBSERVED means actual accepted bus activity, not correctness or PASS.
    // Last address is live sticky evidence since CPU reset, not a retired PC.
    // flags [7:0] = full frame valid, address valid, nonvector seen,
    // write seen, read seen, currently waiting, paused, reset.
    wire [7:0] flags={frame_valid,address_valid,nonvector_seen,write_seen,
                      read_seen,waiting,paused,reset_cpu};
    assign state=(!reset_cpu && frame_valid && last_accepted!=0) ? 2'd1 : 2'd0;
    assign words={last_accepted,last_fetched,last_fetch_addr[23:16],flags,last_fetch_addr[15:0]};
endmodule



