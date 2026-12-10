// SPDX-License-Identifier: GPL-3.0-only
// Pocket-specific CALC3 direct EEPROM path, based on the donor Kaneko core.
// B.Rap hardwires serial CS low. Pocket currently never writes through the
// backup port, but it is retained for future save/restore integration.
// INVARIANT: bk_we and int_we do not overlap at different addresses.
// Same-address overlap preserves donor internal-write priority.
module brap_pocket_eeprom (
    input wire clk, rst,
    input wire [5:0] bk_addr,
    input wire [15:0] bk_din,
    input wire bk_we,
    output logic [15:0] bk_q,
    input wire int_we,
    input wire [5:0] int_addr,
    input wire [15:0] int_din,
    output logic dirty,
    input wire dirty_clr
);
    (* ramstyle = "M10K" *) logic [15:0] mem [0:63];
    initial begin
        for (int k=0; k<64; k++) mem[k]=16'hffff;
        $readmemh("rtl/io/brapboys_eeprom.hex", mem);
    end
    wire we = bk_we | int_we;
    wire [5:0] waddr = int_we ? int_addr : bk_addr;
    wire [15:0] wdata = int_we ? int_din : bk_din;
    always_ff @(posedge clk) begin
        if (we) mem[waddr] <= wdata;
        bk_q <= mem[bk_addr];
        if (rst) dirty <= 1'b0;
        else if (int_we) dirty <= 1'b1;
        else if (dirty_clr) dirty <= 1'b0;
    end
endmodule
