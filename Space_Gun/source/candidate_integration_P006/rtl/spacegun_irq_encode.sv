`timescale 1ns/1ps
module spacegun_irq_encode(
    input  logic irq4,
    input  logic irq5,
    output logic [2:0] ipln
);
    always_comb begin
        if (irq5)      ipln = 3'b010; // active-low encoding of level 5
        else if (irq4) ipln = 3'b011; // active-low encoding of level 4
        else           ipln = 3'b111; // no interrupt
    end
endmodule
