// Copyright (c) 2026 BAZSET. Original source, no Jotego dependencies.
// Address map / register extraction researched from MAME toki.cpp.
// Register writes are modeled; hardware DMA and scanline-latching TBD.
module toki_scroll_regs(
    input  wire        clk,
    input  wire        reset,
    input  wire        wr,
    input  wire [5:0]  index,
    input  wire [15:0] wr_data,
    input  wire [1:0]  byte_en, // [1]=upper byte, [0]=lower byte
    output wire [8:0]  bg_x,
    output wire [8:0]  bg_y,
    output wire [8:0]  fg_x,
    output wire [8:0]  fg_y,
    output wire        bg_opaque_base,
    output wire        flip_screen
);
    reg [15:0] r [0:47];
    integer i;
    always @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < 48; i = i + 1) r[i] <= 16'h0000;
        end else if (wr && index < 6'd48) begin
            if (byte_en[1]) r[index][15:8] <= wr_data[15:8];
            if (byte_en[0]) r[index][7:0]  <= wr_data[7:0];
        end
    end
    assign bg_x = {r[5][4], r[6][6:0], r[6][7]};
    assign bg_y = {r[13][4],r[14][6:0],r[14][7]};
    assign fg_x = {r[21][4],r[22][6:0],r[22][7]};
    assign fg_y = {r[29][4],r[30][6:0],r[30][7]};
    assign bg_opaque_base = r[40][8];
    assign flip_screen    = ~r[40][15];
endmodule
