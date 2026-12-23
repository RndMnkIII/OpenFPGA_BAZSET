/*  This file is part of the unofficial CPS3 core.
    License: GPL-3.0-or-later

    Dual-port SS RAM (byte-wide) with explicit mixed-port collision bypass.

    The CPS3 CPU rewrites the text tilemap while the video fetch reads it.
    `no_rw_check` permits Quartus to use one true-dual-port M10K-backed memory
    instead of duplicating all 256 kbits to preserve an internal OLD_DATA
    result.  The internal result is intentionally ignored on an exact
    cross-port collision: a registered bypass supplies NEW_DATA to the video
    port.  The CPU-side q0 result during a write is not consumed by the SH-2
    bus; normal reads and read-after-write cycles remain defined.

    This matches an immediate CPU write for every SS consumer (descriptor,
    rowscroll and character byte) and keeps simulation/silicon behavior
    deterministic at the module output.
*/

module jtcps3_ssram(
    input             clk,
    // port 0: CPU read/write
    input      [14:0] addr0,
    input      [ 7:0] data0,
    input             we0,
    output reg [ 7:0] q0,
    // port 1: video read
    input      [14:0] addr1,
    output     [ 7:0] q1,
    output            collision1
);

(* ramstyle = "no_rw_check" *) reg [7:0] mem [0:32767];
reg [7:0] ram_q1;
reg [7:0] bypass_data;
reg       bypass;
assign collision1 = we0 && addr0==addr1;
assign q1 = bypass ? bypass_data : ram_q1;

always @(posedge clk) begin
    q0 <= mem[addr0];
    if( we0 ) mem[addr0] <= data0;
end

always @(posedge clk) begin
    ram_q1      <= mem[addr1];
    bypass      <= collision1;
    bypass_data <= data0;
end

endmodule
