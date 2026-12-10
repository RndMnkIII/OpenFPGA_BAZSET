// Quartus-17-friendly single-clock FIR coefficient/history RAM.
// JT6295's FIR drives both logical ports from clk_sys, so a generic
// two-clock wrapper is unnecessary and prevents Cyclone-V BRAM inference here.
module jtframe_fir_ram_q17 #(
    parameter COEFFS = "jt6295_up4_soft.hex"
)(
    input             clk,
    input      [15:0] din,
    input      [8:0]  waddr,
    input             we,
    input      [8:0]  raddr,
    output reg [15:0] q
);
    (* ramstyle = "M10K, no_rw_check" *) reg [15:0] mem [0:511];
    initial $readmemh(COEFFS, mem);

    always @(posedge clk) begin
        if (we) mem[waddr] <= din;
        q <= mem[raddr];
    end
endmodule
