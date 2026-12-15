// Diamond Run initial authentic 6809 CPU frontend.
// Uses pinned external Greg Miller mc6809i.v (JTFRAME reference GPL context).
// Source-only bring-up: 6MHz CPU master enable, E/Q 1.5MHz cycles at 48MHz sys.
// External memory supplies asynchronous reads. NO SDRAM wait/recovery yet.
// This module is not a CRT/video/complete-game or production-approved core.
module diamrun_cpu_frontend (
    input wire clk_sys,
    input wire reset,
    input wire cen_6mhz,
    input wire irq_n,
    input wire firq_n,
    input wire nmi_n,
    input wire [7:0] ram_data,
    input wire [7:0] rom_data,
    input wire [7:0] system_in,
    input wire [7:0] p1_in,
    input wire [7:0] p2_in,
    input wire [7:0] dsw1_in,
    input wire [7:0] dsw2_in,
    output wire [15:0] cpu_addr,
    output wire [7:0] cpu_wdata,
    output wire [7:0] cpu_rdata,
    output wire [16:0] rom_addr,
    output wire [2:0] bank_entry,
    output wire ram_read, ram_write, rom_read,
    output wire fg_write, bg_write,
    output wire palette_ext_write, palette_write,
    output wire sound_write, scrollx_write, scrolly_write,
    output wire sprite_copy, bank_write, noop_write,
    output wire cpu_rnw,
    output wire cpu_vma,
    output wire opcode_fetch,
    output wire ce_e, ce_q,
    output wire irq_ack,
    output wire [111:0] debug_regdata
);
    reg [1:0] phase = 2'd0;
    always @(posedge clk_sys)
        if(reset) phase <= 2'd0;
        else if(cen_6mhz) phase <= phase + 2'd1;
    assign ce_e = cen_6mhz && phase == 2'd0 && !reset;
    assign ce_q = cen_6mhz && phase == 2'd2 && !reset;

    wire avma;
    wire cpu_bs, cpu_ba;
    reg vma = 1'b0;
    always @(posedge clk_sys)
        if (reset) vma <= 1'b0;
        else if (ce_e) vma <= avma;
    assign cpu_vma = vma;
    // MAME irq0_line_hold clears only when the CPU actually acknowledges IRQ.
    // mc6809i BS=1/BA=0 marks an interrupt vector access. Qualify with
    // accepted Q-phase FFF8 high-byte read; SYNC alone must NOT clear IRQ.
    assign irq_ack = !reset && !irq_n && ce_q && cpu_vma && cpu_rnw &&
                     cpu_bs && !cpu_ba && (cpu_addr == 16'hfff8);

    mc6809i cpu (
        .D(cpu_rdata), .DOut(cpu_wdata), .ADDR(cpu_addr), .RnW(cpu_rnw),
        .clk(clk_sys), .cen_E(ce_e), .cen_Q(ce_q),
        .BS(cpu_bs), .BA(cpu_ba), .nIRQ(irq_n), .nFIRQ(firq_n), .nNMI(nmi_n),
        .AVMA(avma), .BUSY(), .LIC(), .nHALT(1'b1),
        .nRESET(~reset), .nDMABREQ(1'b1), .OP(opcode_fetch),
        .RegData(debug_regdata)
    );

    diamrun_main_map decode (
        .clk(clk_sys), .reset(reset),
        .bus_valid(cpu_vma), .bus_write(~cpu_rnw), .accept(ce_q),
        .cpu_addr(cpu_addr), .cpu_wdata(cpu_wdata),
        .ram_data(ram_data), .rom_data(rom_data),
        .system_in(system_in), .p1_in(p1_in), .p2_in(p2_in),
        .dsw1_in(dsw1_in), .dsw2_in(dsw2_in),
        .cpu_rdata(cpu_rdata), .rom_addr(rom_addr), .bank_entry(bank_entry),
        .ram_read(ram_read), .ram_write(ram_write), .rom_read(rom_read),
        .fg_write(fg_write), .bg_write(bg_write),
        .palette_ext_write(palette_ext_write), .palette_write(palette_write),
        .sound_write(sound_write), .scrollx_write(scrollx_write), .scrolly_write(scrolly_write),
        .sprite_copy(sprite_copy), .bank_write(bank_write), .noop_write(noop_write)
    );
endmodule
