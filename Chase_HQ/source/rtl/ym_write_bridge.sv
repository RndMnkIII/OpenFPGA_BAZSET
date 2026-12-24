`timescale 1ns / 1ps

// Hold a Z80 YM write until the clock-enable-driven jt10 core can sample it.
module ym_write_bridge (
    input  logic       clk,
    input  logic       reset,
    input  logic       cen_ym,
    input  logic       ym_cs,
    input  logic       z80_wr_n,
    input  logic [1:0] z80_addr,
    input  logic [7:0] z80_data,

    output logic [1:0] jt_addr,
    output logic [7:0] jt_data,
    output logic       jt_cs_n,
    output logic       jt_wr_n,
    output logic       write_captured
);
    wire write_level = ym_cs && !z80_wr_n;
    logic write_level_d;
    logic pending;
    logic [1:0] addr_latched;
    logic [7:0] data_latched;

    wire write_edge = write_level && !write_level_d;

    always_ff @(posedge clk) begin
        if (reset) begin
            write_level_d <= 1'b0;
            pending       <= 1'b0;
            addr_latched  <= 2'b00;
            data_latched  <= 8'h00;
        end else begin
            write_level_d <= write_level;
            if (write_edge) begin
                pending      <= 1'b1;
                addr_latched <= z80_addr;
                data_latched <= z80_data;
            end else if (cen_ym && pending) begin
                pending <= 1'b0;
            end
        end
    end

    assign jt_addr        = pending ? addr_latched : z80_addr;
    assign jt_data        = pending ? data_latched : z80_data;
    assign jt_cs_n        = ~(ym_cs || pending);
    assign jt_wr_n        = ~pending;
    assign write_captured = write_edge;
endmodule
