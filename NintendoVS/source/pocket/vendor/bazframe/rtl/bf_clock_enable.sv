// Single-domain rational clock enable; NUM/DEN must be reduced by profile tool.
// Use tick as a synchronous enable, NEVER as a clock. Pause preserves phase.
// Long-term pulse count is floor(active cycles * NUM / DEN).
module bf_clock_enable #(
    parameter integer NUM = 1,
    parameter integer DEN = 8
) (
    input wire clk, rst, run,
    output reg tick
);
    generate
        if (NUM < 1 || DEN < 1 || NUM > DEN) begin : g_bad
            initial $fatal(1, "bf_clock_enable requires 1 <= NUM <= DEN");
            always @(posedge clk) tick <= 1'b0;
        end else if (NUM == DEN) begin : g_full
            always @(posedge clk) tick <= !rst && run;
        end else begin : g_fractional
            localparam integer W = (DEN <= 2) ? 1 : $clog2(DEN);
            localparam [W-1:0] STEP = W'(NUM);
            localparam [W-1:0] LIMIT = W'(DEN - NUM);
            reg [W-1:0] phase;
            always @(posedge clk) begin
                if (rst) begin
                    phase <= 0;
                    tick <= 1'b0;
                end else if (!run) begin
                    tick <= 1'b0;
                end else if (phase >= LIMIT) begin
                    phase <= phase - LIMIT;
                    tick <= 1'b1;
                end else begin
                    phase <= phase + STEP;
                    tick <= 1'b0;
                end
            end
        end
    endgenerate
endmodule
