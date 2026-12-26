// Optional qualification of asynchronous board PLL lock levels. This module
// runs on the continuously available bridge clock and never drives a clock
// or reset. rst is a synchronous, active-high LOCAL copy of the common board
// cold reset, not a video/audio PLL reset or a response to clock_fault.
//
// A level must be observable by the two-stage synchronizer; no short-pulse
// capture or frequency/phase validation is implied. Qualification begins at
// the first bridge edge that SAMPLES both synchronized lock levels high and
// completes on the STABLE_CYCLES-th consecutive such edge. After qualification,
// any sampled lock loss is fatal for the current cold-reset epoch. Consumers
// must quiesce/mute safely and never independently reset a CDC endpoint because
// of clock_fault. No signal here physically guarantees an external clock.
module bf_board_clock_guard #(
    parameter integer STABLE_CYCLES=3
) (
    input wire bridge_clk,rst,video_pll_locked,audio_pll_locked,
    output wire video_locked_sync,audio_locked_sync,
    output reg clocks_ready,clock_fault
);
    localparam integer COUNT_W = (STABLE_CYCLES<=1) ? 1 : $clog2(STABLE_CYCLES);
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg video_lock1,video_lock2;
    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg audio_lock1,audio_lock2;
    reg [COUNT_W-1:0] stable_count;
    assign video_locked_sync=video_lock2;
    assign audio_locked_sync=audio_lock2;
    wire both_locked=video_locked_sync&&audio_locked_sync;

    initial if(STABLE_CYCLES<1) $fatal(1,"Invalid board clock guard STABLE_CYCLES");

    always @(posedge bridge_clk) begin
        if(rst) begin
            video_lock1<=0; video_lock2<=0;
            audio_lock1<=0; audio_lock2<=0;
            stable_count<=0; clocks_ready<=0; clock_fault<=0;
        end else begin
            video_lock1<=video_pll_locked; video_lock2<=video_lock1;
            audio_lock1<=audio_pll_locked; audio_lock2<=audio_lock1;
            if(clock_fault) begin
                // Sticky safe shutdown until common cold-reset epoch.
                clocks_ready<=0; stable_count<=0;
            end else if(both_locked) begin
                if(!clocks_ready) begin
                    if(stable_count==COUNT_W'(STABLE_CYCLES-1)) begin
                        clocks_ready<=1; stable_count<=0;
                    end else stable_count<=stable_count+1'b1;
                end
            end else begin
                // Only an affirmative high pair qualifies. Unknown levels
                // in RTL simulation are not positive lock evidence.
                stable_count<=0;
                if(clocks_ready) begin
                    clocks_ready<=0;clock_fault<=1;
                end
            end
        end
    end
endmodule
