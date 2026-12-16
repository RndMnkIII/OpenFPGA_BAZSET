// SPDX-License-Identifier: GPL-3.0-or-later
// Isolated one-game-clock transport guard. No APF pin/SPI nor CDC logic.
// Source presents valid only inside an image; hold address/data stable until
// in_ready. begin_load and finish_load are separate one-clock control events;
// finish_load may coincide with the last *accepted* word. A stalled final
// word must be accepted before finish_load, or the image fails closed.
// No byte reordering: native logical byte address and little-endian word.
module zt_pocket_word_loader #(
    parameter integer TOTAL_WORDS=1
)(
    input  wire clk, reset, storage_ready,
    input  wire begin_load, finish_load,
    input  wire in_valid,
    output wire in_ready,
    input  wire [26:0] in_address,
    input  wire [15:0] in_data,
    input  wire native_wait, native_busy,
    output wire download,
    output reg  word_wr=0,
    output reg  [26:0] word_address=0,
    output reg  [15:0] word_data=0,
    output reg  asset_valid=0,
    output reg  fault=0
);
    // 27-bit byte address supports at most 2^26 aligned 16-bit words.
    localparam integer CW=(TOTAL_WORDS<1) ? 1 : $clog2(TOTAL_WORDS+1);
    localparam [CW-1:0] COUNT_LIMIT=TOTAL_WORDS;
    localparam [CW-1:0] LAST_COUNT=TOTAL_WORDS-1;
    localparam CONFIG_OK=TOTAL_WORDS>0 && TOTAL_WORDS<=67108864;
    reg [CW-1:0] accepted_count=0;
    reg active=0, closing=0;
    wire [26:0] expected_addr={accepted_count,1'b0};
    wire room=accepted_count<COUNT_LIMIT;
    // Native download_wait includes word_wr. The pulse is a REGISTER so
    // it cannot make a combinational wait/word_wr loop. Only issue if idle.
    // Inhibit native runtime ROM reads even before the first admission.
    // At success this drops only after complete_count and native drain.
    assign download=!asset_valid;
    assign in_ready=!reset && active && !closing && !fault && !begin_load &&
                    storage_ready && room && !word_wr && !native_wait &&
                    !native_busy;
    wire incoming=in_valid && in_ready;
    wire valid_word=incoming && (in_address==expected_addr);
    wire complete_count=(accepted_count==COUNT_LIMIT) ||
                        (valid_word && accepted_count==LAST_COUNT);
    wire bad_begin=begin_load &&
                   (active || finish_load || in_valid || !CONFIG_OK || !storage_ready);
    wire bad_word=in_valid && !begin_load &&
                  (!active || closing || !room ||
                   (incoming && in_address!=expected_addr));
    wire bad_finish=finish_load && !begin_load &&
                    (!active || closing || !complete_count);
    wire readiness_lost=(active || asset_valid) && !storage_ready;
    wire bad=bad_begin || bad_word || bad_finish || readiness_lost;
    always @(posedge clk) begin
        word_wr<=0;
        if(reset) begin
            accepted_count<=0;
            active<=0;
            closing<=0;
            asset_valid<=0;
            fault<=0;
            word_address<=0;
            word_data<=0;
        end else if(!fault) begin
            if(bad) begin
                // Sticky until reset; block runtime reads and never claim
                // an asset is valid after malformed/truncated/late traffic.
                fault<=1;
                asset_valid<=0;
                active<=0;
                closing<=0;
            end else if(begin_load) begin
                accepted_count<=0;
                asset_valid<=0;
                active<=1;
                closing<=0;
            end else begin
                if(valid_word) begin
                    word_address<=in_address;
                    word_data<=in_data;
                    word_wr<=1;
                    accepted_count<=accepted_count+1'b1;
                end
                if(finish_load)
                    closing<=1;
                // Closing is registered. The final pulse has had at least
                // one edge to reach native; busy/wait reflect its retirement.
                if(closing && !word_wr && !native_wait && !native_busy) begin
                    active<=0;
                    closing<=0;
                    asset_valid<=1;
                end
            end
        end
    end
endmodule
