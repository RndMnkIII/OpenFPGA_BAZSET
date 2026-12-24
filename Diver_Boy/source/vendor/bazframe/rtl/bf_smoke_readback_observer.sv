// Optional original neutral observer for a qualified current-session readback.
// Observation only: no requests, timing control, board binding, or fault guesses.
// The binder must supply actual compared-word events, excluding cancelled or
// failed transport responses, and assert a barrier at every session change.
module bf_smoke_readback_observer #(
    parameter integer VALUE_W=32,
    parameter integer WORD_BYTES=4
)(
    input wire clk, rst, invalidate_session,
    input wire compare_word_observed, compare_word_match, compare_word_last,
    input wire transport_terminated,
    output wire readback_observed, readback_match, readback_bytes_observed,
    output wire [VALUE_W-1:0] readback_compared_bytes,
    output wire readback_bytes_saturated
);
    initial begin
        if (VALUE_W<4 || VALUE_W>64 || WORD_BYTES<1 || WORD_BYTES>16)
            $fatal(1,"Invalid smoke readback observer dimensions");
    end

    localparam [1:0] OPEN=2'd0, COMPLETE=2'd1, TERMINATED=2'd2;
    localparam [VALUE_W:0] WORD_INCREMENT=(VALUE_W+1)'(WORD_BYTES);
    reg [1:0] state;
    reg [VALUE_W-1:0] compared_bytes;
    reg compare_saturated, completed_match;

    // Only completed evidence is offered. The count includes the actually
    // compared mismatching word; no inferred requested or transferred size.
    wire [VALUE_W:0] incremented_bytes={1'b0,compared_bytes}+WORD_INCREMENT;
    wire result_available=(state==COMPLETE) &&
                          !(rst || invalidate_session || transport_terminated);
    assign readback_observed=result_available;
    assign readback_match=result_available && completed_match;
    assign readback_bytes_observed=result_available;
    assign readback_compared_bytes=result_available ? compared_bytes : {VALUE_W{1'b0}};
    assign readback_bytes_saturated=result_available && compare_saturated;

    always @(posedge clk) begin
        if (rst || invalidate_session) begin
            state<=OPEN; compared_bytes<=0;
            compare_saturated<=0; completed_match<=0;
        end else if (transport_terminated) begin
            // Incomplete transport is not a comparator verdict. Ambiguous
            // simultaneous compare/termination also fails closed. Only a
            // distinct barrier can reopen an observation window.
            state<=TERMINATED; compared_bytes<=0;
            compare_saturated<=0; completed_match<=0;
        end else if (state==OPEN && compare_word_observed) begin
            if (incremented_bytes[VALUE_W]) begin
                compared_bytes<={VALUE_W{1'b1}};
                compare_saturated<=1'b1;
            end else begin
                compared_bytes<=incremented_bytes[VALUE_W-1:0];
            end
            if (!compare_word_match || compare_word_last) begin
                state<=COMPLETE;
                completed_match<=compare_word_match;
            end
        end
    end
endmodule
