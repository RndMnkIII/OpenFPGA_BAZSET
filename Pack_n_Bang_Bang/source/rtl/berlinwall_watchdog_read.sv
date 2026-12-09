// SPDX-License-Identifier: GPL-3.0-only
// Kaneko BW-002 watchdog read strober, matched to original MAME 0.289:
// kaneko16_berlwall_state::berlwall_map 0x780000-0x780001 reset16_r.
// A read KICKS the watchdog ONCE per accepted 68000 bus transaction.
// MAME reset16_r returns space.unmap() on the bus: 0xffff is a
// provisional unconnected-bus model, not a measured original PCB resistor.
// Actual watchdog timer expiration/reset is NOT integrated yet.
`timescale 1ns/1ps
module berlinwall_watchdog_read (
    input  wire        clk_sys,
    input  wire        reset,
    input  wire        as_n,
    input  wire        uds_n,
    input  wire        lds_n,
    input  wire        read_n,
    input  wire [23:0] cpu_byte_addr,
    output wire        selected,
    output reg         kick,
    output wire [15:0] read_data
);
    assign selected = !as_n && (!uds_n || !lds_n) && read_n &&
                      (cpu_byte_addr==24'h780000);
    assign read_data = 16'hffff; // MAME generic space.unmap() default
    reg transaction_held=1'b0;
    always @(posedge clk_sys) begin
        kick<=1'b0;
        if(reset || as_n || (uds_n && lds_n)) transaction_held<=1'b0;
        else if(selected && !transaction_held)begin
            kick<=1'b1;
            transaction_held<=1'b1;
        end
    end
endmodule
