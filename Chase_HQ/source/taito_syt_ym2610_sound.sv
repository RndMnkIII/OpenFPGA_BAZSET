// =============================================================================
// taito_syt_ym2610_sound.sv
// Shared Taito sound island: TC0140SYT + Z80 map ports + YM2610 hooks
// =============================================================================
// Author: bazset (MiSTer FPGA Taito cores)
// USED BY (cores in this project):
//   - Superman                          (primary / template wiring)
//   - Gigandes                          (same SYT+YM2610 path)
//   - Balloon Brothers                  (same SYT+YM2610 path)
// SHARED / ADAPTABLE TO:
//   - Operation Thunderbolt
//   - S.C.I. / Special Criminal Investigation
//   - Chase H.Q. family
// Depends on: tc0140syt.sv
// Schematics: Superman_Schematics.md (sound section)
//
// Instantiated by Superman and Chase H.Q. (same Z80 map shape).
//
// This module does NOT include T80 or JT2610 cores — it provides:
//   - TC0140SYT mailbox
//   - Z80 address decode for YM + SYT + bank
//   - ROM bank register
// Wire external: T80, JT2610, program ROM, ADPCM ROMs.
//
// Z80 map (MAME taitoz / taito_x sound_map):
//   0000-3FFF  ROM fixed
//   4000-7FFF  ROM bank
//   C000-DFFF  RAM
//   E000-E003  YM2610
//   E200/E201  TC0140SYT slave
//   E400-E403  pan (optional stubs)
//   F200       bankswitch
// =============================================================================

`timescale 1ns / 1ps

module taito_syt_ym2610_sound (
    input  logic        clk,           // audio domain (e.g. 32M / derived)
    input  logic        reset,

    // ---- 68000 master side (low byte of SYT window) ----
    // Superman: $800001 port, $800003 comm
    // Chase HQ: $820001 port, $820003 comm
    input  logic        m68_syt_port_cs,
    input  logic        m68_syt_comm_cs,
    input  logic        m68_syt_we,
    input  logic [7:0]  m68_syt_din,
    output logic [7:0]  m68_syt_dout,

    // ---- Z80 bus ----
    input  logic [15:0] z80_addr,
    input  logic [7:0]  z80_din,
    output logic [7:0]  z80_dout,
    input  logic        z80_mreq_n,
    input  logic        z80_rd_n,
    input  logic        z80_wr_n,
    output logic        z80_nmi_n,
    output logic        z80_int_n,     // from YM2610
    output logic        syt_audio_reset_n, // mode-4 reset control to Z80

    // ---- Z80 ROM ----
    output logic [17:0] rom_addr,      // 4-bit bank x 16K window = 256K
    input  logic [7:0]  rom_data,

    // ---- YM2610 host (connect to JT2610 or equiv) ----
    output logic        ym_cs,
    output logic        ym_wr,
    output logic        ym_rd,
    output logic [1:0]  ym_addr,       // A0,A1
    output logic [7:0]  ym_din,
    input  logic [7:0]  ym_dout,
    input  logic        ym_irq_n,

    // Chase H.Q. exposes the YM2610's four external ADPCM gain/pan controls
    // at E400-E403 (MAME z80_sound_map/pancontrol_w).
    output logic [7:0]  pan_gain [0:3],

    // ---- Work RAM (external 8KB or internal) ----
    output logic        ram_cs,
    output logic        ram_we,
    output logic [12:0] ram_addr,
    output logic [7:0]  ram_din,
    input  logic [7:0]  ram_dout
);

    // Bank register (F200)
    logic [3:0] z80_bank;
    logic [7:0] pan_gain_r [0:3];

    wire z80_rd = ~z80_mreq_n & ~z80_rd_n;
    wire z80_wr = ~z80_mreq_n & ~z80_wr_n;

    // REVERTED 2026-08-21: a raw one-clk_sys-cycle pulse (edge-detected off
    // z80_wr) made real hardware audio go from "clicking but audible" to
    // pure static -- the pulse almost certainly landed on clk_sys cycles
    // not aligned with cen_ym, so jt12_top.v's internal cen-gated FM logic
    // sampled `write` on the wrong cycle and never saw a valid strobe at
    // all for most writes. Reverting to the plain level (original
    // behavior, proven working-with-clicking on real hardware) until a
    // correctly cen_ym-aligned pulse can be built and verified -- see
    // codex_changes.md for the real next step (gate the edge-detect on
    // cen_ym, not raw clk_sys).
    logic z80_wr_d;
    always_ff @(posedge clk) z80_wr_d <= z80_wr;
    wire z80_wr_pulse = z80_wr & ~z80_wr_d;  // no longer used for ym_wr, kept for reference

    // Decode
    wire cs_rom0   = ~z80_mreq_n && (z80_addr[15:14] == 2'b00);       // 0000-3FFF
    wire cs_rom1   = ~z80_mreq_n && (z80_addr[15:14] == 2'b01);       // 4000-7FFF
    wire cs_ram    = ~z80_mreq_n && (z80_addr[15:13] == 3'b110);       // C000-DFFF
    wire cs_ym     = ~z80_mreq_n && (z80_addr[15:2]  == 14'h3800);     // E000-E003
    wire cs_syt_p  = ~z80_mreq_n && (z80_addr == 16'hE200);
    wire cs_syt_c  = ~z80_mreq_n && (z80_addr == 16'hE201);
    wire cs_bank   = ~z80_mreq_n && (z80_addr == 16'hF200);
    wire cs_pan    = ~z80_mreq_n && (z80_addr[15:2] == 14'h3900); // E400-E403

    always_ff @(posedge clk) begin
        if (reset) begin
            pan_gain_r[0] <= 8'hff; pan_gain_r[1] <= 8'hff;
            pan_gain_r[2] <= 8'hff; pan_gain_r[3] <= 8'hff;
        end else if (cs_pan && z80_wr)
            pan_gain_r[z80_addr[1:0]] <= z80_din;
    end
    assign pan_gain = pan_gain_r;

    always_ff @(posedge clk) begin
        if (reset)
            z80_bank <= 4'd0;
        else if (cs_bank && z80_wr)
            z80_bank <= z80_din[3:0];
    end

    // ROM address: fixed low 16K; bank window 16K at 4000
    assign rom_addr = cs_rom0 ? {4'b0000, z80_addr[13:0]} :
                                {z80_bank, z80_addr[13:0]};

    // YM2610
    assign ym_cs   = cs_ym;
    assign ym_wr   = cs_ym & z80_wr;
    assign ym_rd   = cs_ym & z80_rd;
    assign ym_addr = z80_addr[1:0];
    assign ym_din  = z80_din;
    assign z80_int_n = ym_irq_n;

    // RAM
    assign ram_cs   = cs_ram;
    assign ram_we   = cs_ram & z80_wr;
    assign ram_addr = z80_addr[12:0];
    assign ram_din  = z80_din;

    // SYT
    logic [7:0] syt_slave_dout;
    logic [7:0] syt_master_dout;
    // Keep SYT telemetry wired inside the island.  These signals are
    // intentionally hierarchical probe points for Verilator/SignalTap;
    // leaving the ports open hid useful diagnostics and produced PINMISSING
    // warnings in every sound build.
    logic       dbg_syt_nmi_en, dbg_syt_pending, dbg_syt_nmi_arm;
    logic       dbg_syt_nmi_fall, dbg_syt_mport_wr, dbg_syt_mcomm_wr;
    logic       dbg_syt_full_set;
    logic [3:0] dbg_syt_last_mode;

    tc0140syt u_syt (
        .clk, .reset,
        .slave_reset_n  (~reset && syt_audio_reset_n),
        .master_port_cs (m68_syt_port_cs),
        .master_comm_cs (m68_syt_comm_cs),
        .master_we      (m68_syt_we),
        .master_din     (m68_syt_din),
        .master_dout    (syt_master_dout),
        .slave_port_cs  (cs_syt_p & z80_wr),
        // MUST be qualified by the actual access strobe, not MREQ alone.
        // tc0140syt turns slave_comm_cs into a ONE-CYCLE rising-edge strobe
        // (sc_stb). On a real Z80 bus cycle MREQ asserts a full T-state
        // before WR -- ~24 clk_sys cycles at cen_z80 = 96MHz/24 -- so an
        // MREQ-only gate made sc_stb fire while slave_we (which needs WR)
        // was still low. The module then took its READ path and the
        // one-shot strobe was spent, so the WRITE path could never fire:
        // EVERY Z80 write to $E201 was silently executed as a read.
        // Consequences that were live until this fix: submode 5/6 could
        // never change nmi_enabled (so the SYT NMI never worked at all),
        // the Z80 could never hand data back to the 68000, and each lost
        // write still ran the read path's side effects (advancing submode
        // and clearing PORT01/23_FULL), corrupting the mailbox handshake.
        // Proven in sim/tb_syt_z80write.sv, which drives this module with
        // realistic MREQ-before-WR timing.
        .slave_comm_cs  (cs_syt_c & (z80_wr | z80_rd)),
        // slave_we is a plain write strobe (matching the 68k side's
        // unscoped master_we); the read/write selection is made by whether
        // slave_we is high at the moment the strobe above fires.
        .slave_we       (z80_wr),
        .slave_din      (z80_din),
        .slave_dout     (syt_slave_dout),
        .nmi_n          (z80_nmi_n),
        .audio_reset_n  (syt_audio_reset_n),
        .dbg_syt_nmi_en,
        .dbg_syt_pending,
        .dbg_syt_nmi_arm,
        .dbg_syt_nmi_fall,
        .dbg_syt_mport_wr,
        .dbg_syt_mcomm_wr,
        .dbg_syt_full_set,
        .dbg_syt_last_mode
    );

    assign m68_syt_dout = syt_master_dout;

    // Z80 data mux
    always_comb begin
        z80_dout = 8'hFF;
        if (cs_rom0 || cs_rom1) z80_dout = rom_data;
        else if (cs_ram)        z80_dout = ram_dout;
        else if (cs_ym)         z80_dout = ym_dout;
        else if (cs_syt_c)      z80_dout = syt_slave_dout;
    end

endmodule
