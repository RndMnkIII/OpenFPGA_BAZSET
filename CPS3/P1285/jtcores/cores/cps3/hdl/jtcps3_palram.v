/*  This file is part of the unofficial CPS3 core.
    License: GPL-3.0-or-later

    Dual-port palette RAM (16-bit, byte write enables) with explicit mixed-port
    collision bypass.

    The CPU/DMA writes colour RAM while video performs one lookup per pixel.
    jtframe_dual_ram16 uses `no_rw_check`, so an M10K mixed-port collision is
    undefined.  Asking Quartus to infer OLD_DATA duplicates this 2-Mbit RAM and
    does not fit on SoCKit.  Keep the compact RAM and bypass only colliding byte
    lanes with the just-written value.  This is deterministic NEW_DATA behaviour,
    matches MAME's immediate palette update, and costs only two comparators/muxes.

    128K colours x 16 bits.
*/

module jtcps3_palram(
    input             clk,
    // port 0: CPU read/write (byte enables)
    input      [16:0] addr0,
    input      [15:0] data0,
    input      [ 1:0] we0,
    output     [15:0] q0,
    // port 1: video read
    input      [16:0] addr1,
    output     [15:0] q1
);

wire [15:0] ram_q1;
reg  [ 1:0] bypass_we;
reg  [15:0] bypass_data;

jtframe_dual_ram16 #(.AW(17)) u_ram(
    .clk0   ( clk      ),
    .data0  ( data0    ),
    .addr0  ( addr0    ),
    .we0    ( we0      ),
    .q0     ( q0       ),
    .clk1   ( clk      ),
    .data1  ( 16'd0    ),
    .addr1  ( addr1    ),
    .we1    ( 2'd0     ),
    .q1     ( ram_q1   )
);

always @(posedge clk) begin
    bypass_we   <= we0 & {2{addr0==addr1}};
    bypass_data <= data0;
end

assign q1[ 7:0] = bypass_we[0] ? bypass_data[ 7:0] : ram_q1[ 7:0];
assign q1[15:8] = bypass_we[1] ? bypass_data[15:8] : ram_q1[15:8];

endmodule
