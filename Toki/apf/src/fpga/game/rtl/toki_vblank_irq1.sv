// Copyright (c) 2026 BAZSET. Independent original Toki VBlank IRQ1 latch.
// Pinned MAME toki.cpp: set_vblank_int(screen, irq1_line_hold).
// Candidate 68000 level-1 interrupt on IPL0n, cleared on CPU FC=111
// interrupt acknowledgement. VPAn must be driven low during autovector.
// This is a hardware proposal; exact original TAD PCB IRQ pulse timing
// and the FX68K bus acknowledge still require integration verification.
module toki_vblank_irq1(
    input wire clk_sys,reset,
    input wire vblank_rising,
    input wire interrupt_ack_active,
    output wire irq1_n,
    output reg irq_pending,
    output reg [15:0] vblank_events,
    output reg [15:0] irq_ack_events
);
    reg prev_iack;
    wire iack_edge=interrupt_ack_active && !prev_iack;
    assign irq1_n=!irq_pending;
    always @(posedge clk_sys)begin
        if(reset)begin
            prev_iack<=1'b0;
            irq_pending<=1'b0;
            vblank_events<=16'd0;
            irq_ack_events<=16'd0;
        end else begin
            prev_iack<=interrupt_ack_active;
            if(vblank_rising)begin
                irq_pending<=1'b1;
                vblank_events<=vblank_events+16'd1;
            end else if(iack_edge)begin
                irq_pending<=1'b0;
            end
            if(iack_edge)irq_ack_events<=irq_ack_events+16'd1;
        end
    end
endmodule
