// =============================================================================
// chasehq_burst_mux.sv
// N-way round-robin arbiter multiplexing several logical burst-read clients
// onto ONE physical SDRAM burst port (sdram.sv's toggle-protocol req2/ack2/
// len2/addr2, or req3/ack3/len3/addr3).
//
// WHY THIS EXISTS: sdram.sv (ported verbatim from Superman, proven on real
// hardware) only exposes 2 burst-capable physical ports. Superman needed
// exactly 2 burst clients (gfx, sound) and wired them 1:1. Chase HQ has 4
// video gfx clients (TC0100SCN, sprites, spritemap, road) plus 2 low-
// bandwidth CPU program fetches (sub CPU, audio CPU) -- 6 logical clients,
// 2 physical ports. This module is the piece neither sibling core needed:
// N clients sharing 1 physical burst port, each getting the whole port for
// the duration of its own request before the next client is served.
//
// PROTOCOL (matches sdram.sv's req/ack convention exactly, see its own
// header comment): req/ack are TOGGLE signals -- a client asks for a new
// transfer by inverting its up_req bit; the transfer is complete when
// up_ack matches up_req again. Only one client owns the downstream port at
// a time; that client's up_dout_valid pulses once per beat, addressed by
// index so an idle client's up_dout_valid never asserts.
// =============================================================================

`timescale 1ns / 1ps

module chasehq_burst_mux #(
    parameter integer N = 3,
    parameter logic [N-1:0] PRIORITY_MASK = '0
)(
    input  logic              clk,
    input  logic              reset,

    // ---- upstream: N logical clients --------------------------------------
    input  logic [N-1:0]       up_req,        // toggle per client
    // Keep the unpacked index direction identical to chasehq_top's p3_addr
    // and p3_len declarations ([0:N-1]).  A [N-1:0] unpacked port reverses
    // positional array connections in some simulators/synthesis flows,
    // causing client 0 (sprites) to receive client 4's ADPCM-B address.
    input  logic [24:1]        up_addr [0:N-1],
    input  logic [3:0]         up_len  [0:N-1],
    output logic [N-1:0]       up_ack,        // toggle, mirrors up_req when done
    output logic [15:0]        up_dout,       // shared bus, valid per up_dout_valid
    output wire  [N-1:0]       up_dout_valid, // one-hot pulse, current owner only (combinational)

    // ---- downstream: one physical burst port of sdram.sv ------------------
    output logic [24:1] sd_raddr,
    output logic [3:0]  sd_rlen,
    output logic        sd_rreq,
    input  logic        sd_rack,
    input  logic [15:0] burst_dout,
    input  logic        burst_dout_valid
);

    typedef enum logic [1:0] { M_IDLE, M_WAIT_ACCEPT, M_STREAM, M_DRAIN } mstate_t;
    mstate_t mstate;

    logic [$clog2(N)-1:0] owner, scan_ptr;
    logic [3:0]            beats_left;
    logic [N-1:0]           req_seen;   // last-serviced snapshot, for edge detect
    logic                   sd_rreq_r;

    logic                   sd_ack_before;

    assign sd_rreq  = sd_rreq_r;
    assign up_dout  = burst_dout;
    // up_dout is a combinational passthrough of burst_dout, so its valid
    // pulse must also be combinational and same-cycle -- registering it
    // (as up_dout_valid[owner] <= burst_dout_valid did originally) delays
    // the valid flag by one cycle relative to the data it's supposed to
    // qualify, so by the time a client sees up_dout_valid, burst_dout has
    // already advanced to the NEXT beat. Confirmed by tb_chasehq_burst_mux
    // showing every received word one beat ahead of expected before this
    // fix (hw-bringup-discipline sec.2: caught in the standalone testbench,
    // never wired into chasehq_top.sv).
    logic [N-1:0] up_dout_valid_comb;
    always_comb begin
        up_dout_valid_comb = '0;
        // SDRAM streams data before toggling ack; ack is changed on the
        // final beat, not before the first beat.  Therefore the owner must
        // be enabled throughout M_WAIT_ACCEPT as well as M_STREAM.
        if ((mstate == M_WAIT_ACCEPT || mstate == M_STREAM) && burst_dout_valid)
            up_dout_valid_comb[owner] = 1'b1;
    end
    assign up_dout_valid = up_dout_valid_comb;

    always_ff @(posedge clk) begin
        if (reset) begin
            mstate        <= M_IDLE;
            sd_rreq_r     <= 1'b0;
            sd_ack_before <= 1'b0;
            up_ack        <= '0;
            req_seen      <= '0;
            scan_ptr      <= '0;
        end else begin
            case (mstate)
            M_IDLE: begin
                automatic logic [$clog2(N)-1:0] idx;
                automatic logic                 found;
                // Recovery invariant: M_IDLE owns no physical transfer. If
                // the external SDRAM toggle pair is nevertheless mismatched,
                // the previous owner completed without the mux observing its
                // final ack edge. Re-align the request toggle before issuing
                // a new video request; otherwise the next request can reuse
                // the old edge forever.
                if (sd_rack != sd_rreq_r) begin
                    sd_rreq_r <= sd_rack;
                end
                // round-robin scan starting just after the last-served client
                found = 1'b0;
                idx   = scan_ptr;
                // Sample ROM reads have a shorter deadline than a scanline:
                // JT10 consumes the next ADPCM-A nibble every 144 clk_sys
                // cycles and cannot wait. Unconditional video priority can
                // starve them indefinitely, feeding stale bytes to the
                // differential decoder. Serve PRIORITY_MASK clients first,
                // with round-robin order within both groups. Arbitration
                // remains between complete bursts; no transfer is preempted.
                for (int phase = 0; phase < 2; phase++) begin
                for (int i = 0; i < N; i++) begin
                    // scan_ptr + i wrapped via fixed-width ($clog2(N)-bit)
                    // addition is only equal to (scan_ptr+i) mod N when N is
                    // an exact power of 2 -- for any other N (3 originally,
                    // 5 after the ADPCM-A/B clients were added) it can
                    // generate a candidate index >= N (e.g. N=5,
                    // scan_ptr=3,i=4 -> raw sum 7, a 3-bit wraparound still
                    // gives 7, which is out of range for a 5-entry array).
                    // up_req[cand]/up_addr[cand] with cand>=N is an
                    // out-of-bounds access -- undefined in sim (reads X per
                    // IEEE 1800 out-of-range bit-select rules) and
                    // implementation-defined in synthesis, on every client
                    // sharing this arbiter (sprites, road, spritemap, and
                    // the two ADPCM channels). Do the wraparound as real
                    // integer math with an explicit mod-N correction
                    // instead of relying on the width happening to match N.
                    automatic int cand_full = int'(scan_ptr) + i;
                    automatic logic [$clog2(N)-1:0] cand =
                        $clog2(N)'(cand_full >= N ? cand_full - N : cand_full);
                    if (!found && ((phase == 0) ? PRIORITY_MASK[cand] : !PRIORITY_MASK[cand]) &&
                        (up_req[cand] != req_seen[cand])) begin
                        idx   = cand;
                        found = 1'b1;
                    end
                end
                end
                // The physical SDRAM port must be idle before a new toggle
                // is launched. A logical client may have completed from its
                // own point of view while the previous physical burst is
                // still draining; launching here would reuse the old ack
                // edge and falsely complete the next client.
                if (found && (sd_rack == sd_rreq_r)) begin
                    owner      <= idx;
                    sd_raddr   <= up_addr[idx];
                    sd_rlen    <= up_len[idx];
                    sd_ack_before <= sd_rack;
                    sd_rreq_r  <= ~sd_rreq_r;
                    beats_left <= (up_len[idx] == 4'd0) ? 4'd1 : up_len[idx];
                    scan_ptr   <= idx + 1'b1;
                    mstate     <= M_WAIT_ACCEPT;
                end
            end

            M_WAIT_ACCEPT: if (burst_dout_valid) begin
                beats_left <= beats_left - 4'd1;
                mstate <= M_STREAM;
                if (beats_left == 4'd1) begin
                    req_seen[owner] <= up_req[owner];
                    up_ack[owner]   <= up_req[owner];
                    mstate          <= M_DRAIN;
                end
            end

            M_STREAM: begin
                if (burst_dout_valid) begin
                    beats_left            <= beats_left - 4'd1;
                    if (beats_left == 4'd1) begin
                        req_seen[owner] <= up_req[owner];
                        up_ack[owner]   <= up_req[owner];
                        mstate          <= M_DRAIN;
                    end
                end
            end

            M_DRAIN: begin
                // burst_dout_valid is registered by sdram.sv. Keep the
                // logical owner pinned until the final return pulse has
                // disappeared; otherwise the next client can see the old
                // client's data under its own owner number.
                if (!burst_dout_valid && (sd_rack == sd_rreq_r))
                    mstate <= M_IDLE;
            end
            endcase
        end
    end

endmodule
