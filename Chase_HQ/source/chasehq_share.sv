// =============================================================================
// chasehq_share.sv
// Taito Z dual-68000 shared RAM + soft control (Chase H.Q.)
// =============================================================================
// MAME: share "share1" at $108000-$10BFFF on both CPUs (16 KB).
// Main also has cpua_ctrl_w at $800000 (halt / reset / irq related to sub).
//
// Registered BRAM ports with shared-bus arbitration and completion-qualified
// DTACK. A granted 68000 bus cycle owns the RAM until its chip select drops.
// =============================================================================

`timescale 1ns / 1ps

module chasehq_share #(
    parameter int WORDS = 8192  // 16 KB
)(
    input  logic        clk,
    input  logic        reset,

    // Main 68000
    input  logic        a_cs,
    input  logic        a_we,
    input  logic [1:0]  a_ds,
    input  logic [12:0] a_addr,     // word address
    input  logic [15:0] a_din,
    output logic [15:0] a_dout,
    output logic        a_dtack,

    // Sub 68000
    input  logic        b_cs,
    input  logic        b_we,
    input  logic [1:0]  b_ds,
    input  logic [12:0] b_addr,
    input  logic [15:0] b_din,
    output logic [15:0] b_dout,
    output logic        b_dtack,

    // Main $800000 control (cpua_ctrl_w)
    input  logic        ctrl_cs,
    input  logic        ctrl_we,
    input  logic [1:0]  ctrl_ds,
    input  logic [15:0] ctrl_din,
    output logic [15:0] ctrl_dout,

    // Sub CPU control outputs
    output logic        sub_reset_n,
    output wire         sub_halt_n
);

    (* ramstyle = "no_rw_check" *) logic [7:0] mem_lo [0:WORDS-1];
    (* ramstyle = "no_rw_check" *) logic [7:0] mem_hi [0:WORDS-1];
    logic [15:0] ctrl_r;
    // See the MAME reference in the ctrl write below.
    wire  [7:0]  ctrl_byte = (ctrl_ds == 2'b10) ? ctrl_din[15:8] : ctrl_din[7:0];
    // Real hardware has no halt line for the sub CPU -- MAME's
    // parse_cpu_control only ever drives INPUT_LINE_RESET. Holding this at 1
    // keeps chasehq_cpu68k's `pause` deasserted, matching the board.
    assign sub_halt_n = 1'b1;
    logic [15:0] a_dout_r, b_dout_r;

    // Zero-init is a SIMULATION-ONLY need: real hardware SRAM powers up
    // undefined (see the gating-logic comment below), so this isn't
    // something that should exist in the synthesized design at all -- not
    // a synchronous reset loop (that pattern is what made Quartus try to
    // build main_work as discrete registers earlier this session, see
    // codex_changes.md 2026-08-20), and NOT an `initial` for-loop either:
    // Quartus hit the identical 5000-iteration elaboration limit on THAT
    // form too, twice (`ifndef SYNTHESIS` doesn't help -- Quartus 17.0
    // doesn't predefine SYNTHESIS the way Xilinx/Synplify tools do, so it
    // saw the loop regardless). CHQ_SIM_MEM_INIT is opt-in, not opt-out --
    // Quartus never defines it, so it never sees this loop; the Verilator
    // sim scripts pass +define+CHQ_SIM_MEM_INIT explicitly.
`ifdef CHQ_SIM_MEM_INIT
    initial for (int ii = 0; ii < WORDS; ii = ii + 1) begin
        mem_lo[ii] = 8'h00;
        mem_hi[ii] = 8'h00;
    end
`endif

    // The game sorts object pointers in shared RAM with longword swaps. Losing
    // either word of a swap can remove an object permanently from that list.
    // The old b_cs & ~a_cs write gate suppressed CPU-B's write on ANY overlap,
    // while the top-level DTACK completed the cycle anyway. Main may win an
    // idle-bus tie, but it must never preempt an already granted CPU-B cycle.
    typedef enum logic [1:0] { SHARE_IDLE, SHARE_A, SHARE_B } share_owner_t;
    share_owner_t share_owner;
    logic a_ready, b_ready;
    wire a_access = !reset && (share_owner == SHARE_A) && a_cs;
    wire b_access = !reset && (share_owner == SHARE_B) && b_cs;

    always_ff @(posedge clk) begin
        if (reset) begin
            share_owner <= SHARE_IDLE;
            a_ready <= 1'b0;
            b_ready <= 1'b0;
        end else begin
            case (share_owner)
                SHARE_IDLE: begin
                    if (a_cs)      share_owner <= SHARE_A;
                    else if (b_cs) share_owner <= SHARE_B;
                end
                SHARE_A: if (!a_cs) begin
                    if (b_cs) share_owner <= SHARE_B;
                    else      share_owner <= SHARE_IDLE;
                end
                SHARE_B: if (!b_cs) begin
                    if (a_cs) share_owner <= SHARE_A;
                    else      share_owner <= SHARE_IDLE;
                end
                default: share_owner <= SHARE_IDLE;
            endcase

            // AS/chip select precedes DS on a 68000 write. Acknowledge only
            // AFTER a granted data-strobe edge has clocked the read result or
            // committed the selected write lanes. Keep the grant through the
            // whole AS cycle, including a read/modify/write's DS gap.
            a_ready <= a_access && (|a_ds);
            b_ready <= b_access && (|b_ds);
        end
    end

    // Traced via ModelSim + unidasm: main's boot code (routine at $32E,
    // called from the VBlank ISR) gates the real cpua_ctrl_w release write
    // on a countdown at work-RAM (-$68E2,A5) that only gets seeded when it
    // detects a change in a byte read from THIS shared RAM ($A7 offset,
    // compared against $2 offset for a gating mask). Neither CPU's ROM
    // code writes those shared-RAM bytes anywhere in the disassembled
    // image, so on real hardware their value comes from SRAM power-on
    // state; MAME (and most FPGA BRAM in practice) initializes RAM to zero
    // rather than leaving it undefined, and this sim previously left `mem`
    // completely uninitialized, so those reads were X -- an X-driven
    // compare never reliably signals "changed", so the release path could
    // never trigger. Clearing to a determinate 0 on reset matches the
    // MAME/real-hardware-adjacent assumption and lets the gating logic
    // actually evaluate instead of hanging indefinitely on X.
    always_ff @(posedge clk) begin
        if (reset) begin
            // MAME taitoz_state::machine_reset initializes cpua_ctrl to
            // $ff.  Bit 0 therefore releases CPU-B at power-up; waiting for
            // a later $800000 write leaves the road/sprite CPU permanently
            // reset and makes the game appear to have a graphics failure.
            ctrl_r      <= 16'h00ff;
            sub_reset_n <= 1'b1;
        end else begin
            if (ctrl_cs && ctrl_we) begin
                // Byte-lane selection, copied from MAME taito_z.cpp
                // cpua_ctrl_w (line 1296):
                //     if (mem_mask == 0xff00) data >>= 8;
                //     data &= 0xff;
                // i.e. an UPPER-byte-only write (UDS asserted, LDS not) takes
                // D15-D8; a lower-byte-only OR a full word write takes D7-D0.
                // This RTL previously used ctrl_din[0] unconditionally, so a
                // `MOVE.B #1,$800000` (even address -> UDS -> data on the high
                // lane) released nothing and the sub CPU stayed in reset
                // forever -- sub_running=0, and with it no sprites, no road
                // and no sound, because all three are the sub CPU's job.
                ctrl_r <= {8'h00, ctrl_byte};
                // MAME parse_cpu_control: bit0 enables cpu B (CLEAR reset)
                sub_reset_n <= ctrl_byte[0];
            end

        end
    end

    // ---- Shared RAM: two registered ports, one per CPU ---------------------
    // This is the same shape Superman's x1_001.sv uses for code_lo/code_hi:
    // each port does its own write and its own `q <= mem[addr]` in its own
    // always_ff, which is what lets Quartus infer a true dual-port M10K.
    // Previously both reads were `assign a_dout = mem[a_addr];` -- 8192x16 =
    // 131,072 bits that Quartus could not infer and built from logic instead
    // (the same defect class as the six arrays fixed on 2026-08-20).
    //
    // The exclusive grant prevents simultaneous writes to either byte lane.
    // Registered completion below covers the RAM's one-clock read latency and
    // write commit; chasehq_top uses it to hold an unserved CPU in wait states.
    // Four blocks = one per (byte lane x port). This is Superman's
    // x1_001.sv template verbatim: plain `always`, not `always_ff` -- the
    // latter asserts single-driver semantics and blocks the dual-port
    // inference -- and one optional write plus one read per block, both at
    // that port's single address.
    always @(posedge clk) begin                    // port A low  : main 68000
        if (a_access && a_we && a_ds[0]) mem_lo[a_addr] <= a_din[7:0];
        a_dout_r[7:0]  <= mem_lo[a_addr];
    end

    always @(posedge clk) begin                    // port A high : main 68000
        if (a_access && a_we && a_ds[1]) mem_hi[a_addr] <= a_din[15:8];
        a_dout_r[15:8] <= mem_hi[a_addr];
    end

    always @(posedge clk) begin                    // port B low  : sub 68000
        if (b_access && b_we && b_ds[0]) mem_lo[b_addr] <= b_din[7:0];
        b_dout_r[7:0]  <= mem_lo[b_addr];
    end

    always @(posedge clk) begin                    // port B high : sub 68000
        if (b_access && b_we && b_ds[1]) mem_hi[b_addr] <= b_din[15:8];
        b_dout_r[15:8] <= mem_hi[b_addr];
    end

    assign a_dout  = a_dout_r;
    assign b_dout  = b_dout_r;
    assign a_dtack = a_access && a_ready && (|a_ds);
    assign b_dtack = b_access && b_ready && (|b_ds);
    assign ctrl_dout = ctrl_r;

endmodule
