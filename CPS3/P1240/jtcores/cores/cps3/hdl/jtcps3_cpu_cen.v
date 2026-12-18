/*  This file is part of the unofficial CPS3 core.
    License: GPL-3.0-or-later

    Exact 25 MHz SH-2 phase enables in the 96 MHz CPS3 fabric domain.

    A modulo-96 accumulator emits exactly 25 CE_R pulses every 96 clocks.
    CE_F follows each CE_R exactly two clocks later.  Complete CPU cycles are
    therefore exact 25 MHz, while the deliberately asymmetric phase schedule
    preserves two clocks for the SH7604's PHASE_LONG_PATHS R-to-F datapaths.
    F-to-R gaps are one or two clocks and remain ordinary single-cycle timing.
*/

module jtcps3_cpu_cen(
    input      clk,
    input      rst,
    input      freeze_req,
    output reg ce_r,
    output reg ce_f,
    output reg frozen
);

reg [6:0] acc;
reg [1:0] f_delay;
wire [7:0] acc_sum = {1'b0,acc} + 8'd25;
wire       r_tick  = acc_sum >= 8'd96;
wire       f_tick  = f_delay == 2'd1;

always @(posedge clk, posedge rst) begin
    if( rst ) begin
        acc     <= 0;
        f_delay <= 0;
        ce_r    <= 0;
        ce_f    <= 0;
        frozen  <= 0;
    end else if( frozen ) begin
        // Stop both the pair scheduler and its fractional timebase.  A freeze
        // is acknowledged only after CE_F, so release always resumes between
        // complete pairs.
        ce_r <= 0;
        ce_f <= 0;
        if( !freeze_req ) frozen <= 0;
    end else if( ce_f && freeze_req ) begin
        // ce_f is the registered phase consumed on this edge.  Stop before
        // advancing the NCO: with the shortest F-to-R gap, r_tick may already
        // describe the next pair on this same edge and must remain pending
        // until release.
        ce_r   <= 0;
        ce_f   <= 0;
        frozen <= 1;
    end else begin
        // Isolate the wide modulo comparator/adder from every SH7604 clock-
        // enable mux.  Registering both phases shifts them equally and thus
        // preserves the exact 25/96 cadence and the two-clock R-to-F spacing.
        ce_r <= r_tick;
        ce_f <= f_tick;
        if( r_tick ) begin
            acc     <= acc_sum - 8'd96;
            f_delay <= 2'd2;
        end else begin
            acc <= acc_sum[6:0];
            if( f_delay != 0 ) f_delay <= f_delay - 2'd1;
        end
    end
end

endmodule
