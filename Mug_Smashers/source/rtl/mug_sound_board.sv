// Z80 subsystem composition: single-clock CPU adapter, local 2 KiB RAM,
// documented sound address decode, one accepted peripheral event per cycle.
// Original glue; ROM/sample contents and FM/ADPCM engines are external.
module mug_sound_board (
    input  logic        clk,
    input  logic        rst,
    input  logic        z80_cen_req,
    input  logic        main_cmd_commit,
    input  logic [7:0]  main_cmd_data,

    output logic [14:0] zrom_addr,
    output logic        zrom_cs,
    input  logic [7:0]  zrom_data,
    input  logic        zrom_ok,

    input  logic [7:0]  ym_dout,
    input  logic        ym_irq_n,
    input  logic [7:0]  oki_dout,
    output logic        ym_a0,
    output logic        ym_write,
    output logic        ym_read,
    output logic        oki_write,
    output logic        oki_read,
    output logic [7:0]  peripheral_din,

    // Trace-visible status and accepted transaction strobes.
    output logic        halted,
    output logic        waiting,
    output logic        z80_cen,
    output logic        accept,
    output logic [15:0] bus_addr,
    output logic        latch_pending,
    output logic [7:0]  latch_value,
    output logic        latch_read,
    output logic        latch_overwrite,
    output logic        latch_collision
);
    logic m1_n, mreq_n, iorq_n, rd_n, wr_n, rfsh_n, halt_n, busak_n;
    logic z_nmi_n,z_int_n,ready;
    logic read_accept,write_accept;
    logic [7:0] z_dout,decoded_din,cpu_din;
    logic [10:0] ram_addr;
    logic [7:0] ram_q;
    logic ram_cs,ram_wr,ram_read_ready;
    logic ym_cs_n,ym_wr_n,oki_wr_n;
    logic [7:0] sound_ram[0:2047];

    mug_tv80_ce cpu (
        .reset_n(!rst), .clk(clk), .ce(z80_cen), .wait_n(1'b1),
        .int_n(z_int_n), .nmi_n(z_nmi_n), .busrq_n(1'b1),
        .di(cpu_din), .m1_n(m1_n), .mreq_n(mreq_n),
        .iorq_n(iorq_n), .rd_n(rd_n), .wr_n(wr_n),
        .rfsh_n(rfsh_n), .halt_n(halt_n), .busak_n(busak_n),
        .A(bus_addr), .dout(z_dout)
    );

    mug_sound_glue decode (
        .clk(clk), .rst(rst), .main_cmd_commit(main_cmd_commit), .main_cmd_data(main_cmd_data),
        .z_addr(bus_addr), .z_dout(z_dout), .z_mreq_n(mreq_n),
        .z_rd_n(rd_n), .z_wr_n(wr_n), .z_rfsh_n(rfsh_n),
        .z_accept(accept), .z_din(decoded_din), .z_ready(ready),
        .z_nmi_n(z_nmi_n), .ym_irq_n(ym_irq_n), .z_int_n(z_int_n),
        .zrom_addr(zrom_addr), .zrom_cs(zrom_cs), .zrom_data(zrom_data), .zrom_ok(zrom_ok),
        .zram_addr(ram_addr), .zram_cs(ram_cs), .zram_data(ram_q), .zram_write(ram_wr),
        .ym_cs_n(ym_cs_n), .ym_wr_n(ym_wr_n), .ym_a0(ym_a0), .ym_dout(ym_dout),
        .oki_wr_n(oki_wr_n), .oki_dout(oki_dout), .peripheral_din(peripheral_din),
        .latch_pending(latch_pending), .latch_value(latch_value), .latch_read(latch_read),
        .latch_overwrite(latch_overwrite), .latch_collision(latch_collision)
    );

    mug_z80_bus_accept once (
        .clk(clk), .rst(rst), .cpu_cen_req(z80_cen_req),
        .mreq_n(mreq_n), .rd_n(rd_n), .wr_n(wr_n), .rfsh_n(rfsh_n),
        .device_ready(ready && (!(ram_cs && !rd_n) || ram_read_ready)),
        .device_din(decoded_din), .cpu_cen(z80_cen),
        .bus_active(), .accept(accept), .read_accept(read_accept),
        .write_accept(write_accept), .cpu_din(cpu_din), .waiting(waiting)
    );

    // Block-RAM-compatible synchronous read. No 2048-byte reset loop:
    // arcade work RAM power-up state is not documented. At least one
    // sampled inactive cycle between read cycles is required by bus helper.
    always_ff @(posedge clk) begin
        if (ram_cs && !rd_n) ram_q <= sound_ram[ram_addr];
        if (ram_wr) sound_ram[ram_addr] <= z_dout;
        if (rst) ram_read_ready <= 1'b0;
        else ram_read_ready <= ram_cs && !rd_n;
    end

    assign halted    = !halt_n;
    assign ym_write  = write_accept && !ym_wr_n;
    assign ym_read   = read_accept && !ym_cs_n;
    assign oki_write = write_accept && !oki_wr_n;
    assign oki_read  = read_accept && bus_addr==16'h9800;
endmodule
