// Sound bus/address decode and command latch for a documented arcade PCB.
// Original implementation. No ROM data, game software, or game assets.
// Reference facts: mamedev/mame src/mame/edevices/mugsmash.cpp,
// blob 1470ccf9ea7d1705f2a5aa6e2e16385554bff8fb; gen_latch.cpp.
module mug_sound_glue (
    input  logic        clk,
    input  logic        rst,
    // Exactly one assertion per accepted main-CPU sound-command write.
    // Upstream decode: 0x140002 byte/word register, low eight data bits.
    input  logic        main_cmd_commit,
    input  logic [7:0]  main_cmd_data,

    // Z80 memory bus. z_accept acknowledges precisely one transaction
    // once its data is ready. Decoder outputs are valid for the full cycle.
    input  logic [15:0] z_addr,
    input  logic [7:0]  z_dout,
    input  logic        z_mreq_n,
    input  logic        z_rd_n,
    input  logic        z_wr_n,
    input  logic        z_rfsh_n,
    input  logic        z_accept,
    output logic [7:0]  z_din,
    output logic        z_ready,
    output logic        z_nmi_n,
    input  logic        ym_irq_n,
    output logic        z_int_n,

    output logic [14:0] zrom_addr,
    output logic        zrom_cs,
    input  logic [7:0]  zrom_data,
    input  logic        zrom_ok,
    output logic [10:0] zram_addr,
    output logic        zram_cs,
    input  logic [7:0]  zram_data,
    output logic        zram_write,

    output logic        ym_cs_n,
    output logic        ym_wr_n,
    output logic        ym_a0,
    input  logic [7:0]  ym_dout,
    output logic        oki_wr_n,
    input  logic [7:0]  oki_dout,
    output logic [7:0]  peripheral_din,

    // Debug/trace flags. Counters intentionally live in simulation harness
    // or optional diagnostics, not in the baseline production datapath.
    output logic        latch_pending,
    output logic [7:0]  latch_value,
    output logic        latch_read,
    output logic        latch_overwrite,
    output logic        latch_collision
);
    logic z_mem, z_read, z_write, ym_sel, oki_sel, latch_sel;
    assign z_mem   = !z_mreq_n && z_rfsh_n;
    assign z_read  = z_mem && !z_rd_n && z_wr_n;
    assign z_write = z_mem && !z_wr_n && z_rd_n;

    assign zrom_cs = z_read && !z_addr[15];
    assign zrom_addr = z_addr[14:0];
    assign zram_cs = (z_read || z_write) && z_addr[15:11]==5'b10000;
    assign zram_addr = z_addr[10:0];
    assign zram_write = zram_cs && z_write && z_accept;

    assign ym_sel    = (z_read || z_write) && z_addr[15:1]==15'h4400;
    assign oki_sel   = (z_read || z_write) && z_addr==16'h9800;
    assign latch_sel = z_read && z_addr==16'ha000;

    // YM/OKI strobes retain full bus-cycle duration; chip wrappers must
    // sample each assertion once. CPU accept qualifier is used for RAM
    // writes and latch side effects rather than retriggering held strobes.
    assign ym_cs_n = !ym_sel;
    assign ym_wr_n = !(ym_sel && z_write);
    assign ym_a0 = z_addr[0];
    assign oki_wr_n = !(oki_sel && z_write);
    assign peripheral_din = z_dout;

    // No I/O-space, refresh, or unmapped-memory peripheral effects.
    // Unmapped reads are modeled as FF; verify original open-bus value.
    always_comb begin
        z_din = 8'hff;
        if (zrom_cs)        z_din = zrom_data;
        else if (zram_cs && z_read) z_din = zram_data;
        else if (ym_sel && z_read) z_din = ym_dout;
        else if (oki_sel && z_read) z_din = oki_dout;
        else if (latch_sel) z_din = latch_value;
    end
    assign z_ready = !zrom_cs || zrom_ok;
    assign latch_read = latch_sel && z_accept;
    assign latch_overwrite = main_cmd_commit && latch_pending && !latch_read;
    assign latch_collision = main_cmd_commit && latch_read;
    assign z_nmi_n = !latch_pending;
    assign z_int_n = ym_irq_n;  // FM timer interrupt independent of NMI

    // Generic latch semantics: reading clears pending, not stored byte;
    // a second write before read replaces previous data, not a FIFO.
    // Simultaneous accepted read/write: read returns previous byte,
    // producer writes new byte and leaves pending asserted. MAME does
    // not specify hardware arbitration at exact coincidence; trace
    // latch_collision and validate against CPU/PCB timing before release.
    always_ff @(posedge clk) begin
        if (rst) begin
            latch_value <= 8'h00;
            latch_pending <= 1'b0;
        end else if (main_cmd_commit) begin
            latch_value <= main_cmd_data;
            latch_pending <= 1'b1;
        end else if (latch_read) begin
            latch_pending <= 1'b0;
        end
    end
endmodule
