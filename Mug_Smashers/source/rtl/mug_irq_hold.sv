// 68000 IRQ6 held from the active vblank edge through matching acknowledge.
// Inputs are synchronous to clk; iack_valid denotes an accepted acknowledge
// rather than raw AS. Active-low level code on 68000 is complemented binary.
// Video timing is deliberately separate; physical blanking totals are unverified.
module mug_irq_hold (
    input  logic       clk,
    input  logic       reset,
    input  logic       vblank,
    input  logic       iack_valid,
    input  logic [2:0] iack_level,
    output logic       pending,
    output logic [2:0] ipl_n
);
    logic vblank_d;
    always_ff @(posedge clk) begin
        if (reset) begin
            pending  <= 1'b0;
            vblank_d <= 1'b0;
        end else begin
            vblank_d <= vblank;
            if (vblank && !vblank_d)
                pending <= 1'b1;  // a new event wins over coincident acknowledge
            else if (iack_valid && (iack_level == 3'd6))
                pending <= 1'b0;
        end
    end
    assign ipl_n = pending ? 3'b001 : 3'b111;
endmodule
