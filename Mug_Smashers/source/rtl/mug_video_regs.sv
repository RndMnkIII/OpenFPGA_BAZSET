// Original RTL based on documented M68000 video register semantics.
// Reference: MAME src/mame/edevices/mugsmash.cpp (BSD-3-Clause).
module mug_video_regs (
    input  logic        clk,
    input  logic        rst,
    input  logic        wr,
    input  logic [1:0]  word_addr,
    input  logic [15:0] wr_data,
    output logic [8:0]  layer0_x,
    output logic [8:0]  layer0_y,
    output logic [8:0]  layer1_x,
    output logic [8:0]  layer1_y
);
    logic [8:0] reg0, reg1, reg2, reg3;

    // A write to one layer's register commits the matching axis of the other
    // layer, using the latter's previously written register. Only low nine
    // bits affect modulo-512 map position; retain the separate committed state.
    // Upstream model accepts whole words; byte strobes should be resolved by
    // the parent bus interface according to its chosen byte-write semantics.
    always_ff @(posedge clk) begin
        if (rst) begin
            reg0 <= '0; reg1 <= '0; reg2 <= '0; reg3 <= '0;
            layer0_x <= '0; layer0_y <= '0;
            layer1_x <= '0; layer1_y <= '0;
        end else if (wr) begin
            case (word_addr)
                2'd0: begin reg0 <= wr_data[8:0]; layer1_x <= reg2 + 9'd7; end
                2'd1: begin reg1 <= wr_data[8:0]; layer1_y <= reg3 + 9'd4; end
                2'd2: begin reg2 <= wr_data[8:0]; layer0_x <= reg0 + 9'd3; end
                2'd3: begin reg3 <= wr_data[8:0]; layer0_y <= reg1 + 9'd4; end
            endcase
        end
    end
endmodule
