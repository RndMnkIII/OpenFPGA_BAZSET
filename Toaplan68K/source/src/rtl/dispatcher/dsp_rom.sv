//============================================================================
//  dsp_rom - TMS320C10 program words from the byte-wide aux ROM store. Copyright (C) 2026 Rodimus
//  SPDX-License-Identifier: MIT
//
//  nib = 0: word n = bytes 2n (high), 2n + 1. nib = 1 (bootlegs): eight 1K x 4 PROMs, 400 bytes apart: PROMs 0-3 =
//  nibbles 15-12, 11-8, 7-4, 3-0 of words 000-3FF, 4-7 of words 400-7FF. A word is complete 6 clocks after a changes.
//============================================================================
module dsp_rom
(
    input  logic        clk,
    input  logic        nib,
    input  logic [11:0] a,
    output logic [15:0] q,
    output logic [13:0] rom_a,
    input  logic  [7:0] rom_d
);
logic [11:0] ad;
logic  [1:0] n, n_d;
logic        go_d;
wire         chg = a != ad;
wire   [1:0] ns  = chg ? 2'd0 : n;
assign rom_a = nib ? {1'b0, a[10], ns, a[9:0]} : {2'd0, a[10:0], ns[0]};
always_ff @(posedge clk) begin
    ad   <= a;
    n    <= ns + 2'd1;
    n_d  <= ns;
    go_d <= nib;
    if (go_d) q[{~n_d, 2'b00} +: 4] <= rom_d[3:0];
    else if (n_d[0]) q[7:0] <= rom_d;
    else q[15:8] <= rom_d;
end
endmodule
