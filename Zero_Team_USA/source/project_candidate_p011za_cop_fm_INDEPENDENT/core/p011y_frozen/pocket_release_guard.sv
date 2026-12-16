// Pocket platform reset interlock; no board-specific logic or game data.
// Inputs must already be synchronized to clk. Assertion occurs on the first
// clock observing a blocked state. Deassert only after consecutive good cycles.
module pocket_release_guard #(
    parameter integer HOLD_CYCLES=4194303,
    parameter integer CW=(HOLD_CYCLES>0 ? $clog2(HOLD_CYCLES+1) : 1)
)(
    input wire clk,
    input wire blocked,
    (* preserve, dont_merge *) output reg reset=1'b1,
    (* preserve, dont_merge *) output reg reset_audio=1'b1,
    (* preserve, dont_merge *) output reg reset_video=1'b1
);
    localparam [CW-1:0] HOLD_VALUE=CW'(HOLD_CYCLES);
    reg [CW-1:0] count=HOLD_VALUE;
    always @(posedge clk) begin
        if (blocked) begin
            count<=HOLD_VALUE;
            reset<=1'b1; reset_audio<=1'b1; reset_video<=1'b1;
        end else if(count!=0) begin
            count<=count-1'b1;
            reset<=1'b1; reset_audio<=1'b1; reset_video<=1'b1;
        end else begin
            reset<=1'b0; reset_audio<=1'b0; reset_video<=1'b0;
        end
    end
endmodule
