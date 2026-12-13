// Diamond Run original sound Z80 frontend, source-only ideal memory bring-up.
// Audio ROM d2, 3MHz Z80, 240Hz vectored IM1 IRQ from pinned MAME gng.cpp.
// Uses external pinned JTFRAME GPL3 jtframe_z80/T80s; donor source unmodified.
// This does not include actual MiSTer SDRAM waits, dual YM2203 or verified audio.
module diamrun_sound_cpu_frontend #(
    parameter integer ROM_WAIT = 0
)(
    input  wire clk_sys,
    input  wire reset,
    input  wire cen_z80_3m,
    input  wire sound_irq_240hz,
    input  wire [7:0] rom_data,
    input  wire rom_ready,
    input  wire [7:0] ram_data,
    input  wire [7:0] sound_latch,
    output wire [15:0] z80_addr,
    output wire [7:0] z80_wdata,
    output wire [7:0] z80_rdata,
    output wire [14:0] rom_addr,
    output wire [10:0] ram_addr,
    output wire rom_read,
    output wire ram_read,
    output wire ram_write,
    output wire latch_read,
    output wire ym0_write,
    output wire ym1_write,
    output wire ym_reg_addr,
    output wire z80_opcode_fetch,
    output wire z80_inta,
    output reg [31:0] irq_request_count,
    output reg [31:0] irq_ack_count
);
    wire m1_n,mreq_n,iorq_n,rd_n,wr_n,rfsh_n;
    reg irq_pending;
    reg irq_ack_seen;
    wire int_ack_raw = !m1_n && !iorq_n;
    // T80 can hold M1+IORQ low across multiple Z80 clock enables.
    // Accept a transaction ONCE, not at every enabled edge.
    assign z80_inta = !reset && cen_z80_3m && int_ack_raw &&
                      !irq_ack_seen && irq_pending;
    always @(posedge clk_sys) begin
        if(reset || !int_ack_raw) irq_ack_seen <= 1'b0;
        else if(cen_z80_3m) irq_ack_seen <= 1'b1;
    end
    // IRQ holds until a SINGLE accepted Z80 M1+IORQ acknowledge event.
    // Reflects pinned MAME 240Hz IRQ0 HOLD_LINE (not physical PCB proof).
    always @(posedge clk_sys) begin
        if(reset) begin
            irq_pending<=0;
            irq_request_count<=0;
            irq_ack_count<=0;
        end else begin
            if(sound_irq_240hz) begin
                irq_pending<=1;
                irq_request_count<=irq_request_count+1'b1;
            end else if (z80_inta)
                irq_pending<=0;
            if(z80_inta)
                irq_ack_count<=irq_ack_count+1'b1;
        end
    end
    jtframe_z80 #(.CLR_INT(0)) cpu(
        .rst_n(!reset),.clk(clk_sys),.cen(cen_z80_3m),
        .wait_n(ROM_WAIT ? (!rom_read || rom_ready) : 1'b1),.int_n(!irq_pending),.nmi_n(1'b1),
        .busrq_n(1'b1),.m1_n(m1_n),.mreq_n(mreq_n),
        .iorq_n(iorq_n),.rd_n(rd_n),.wr_n(wr_n),
        .rfsh_n(rfsh_n),.halt_n(),.busak_n(),
        .A(z80_addr),.din(z80_rdata),.dout(z80_wdata)
    );
    // EXCLUDE refresh cycles from memory mapping.
    wire mem_valid = !mreq_n && rfsh_n;
    wire mem_write = mem_valid && !wr_n;
    reg write_seen;
    always @(posedge clk_sys) begin
        if(reset || !mem_write) write_seen<=0;
        else if(cen_z80_3m && !write_seen) write_seen<=1;
    end
    wire write_accept = !reset && cen_z80_3m && mem_write && !write_seen;
    assign z80_opcode_fetch = !reset && cen_z80_3m && !m1_n &&
                              mem_valid && !rd_n;
    diamrun_sound_map decoder(
        .bus_valid(mem_valid && !reset),
        .bus_write(!wr_n),.accept(write_accept),
        .z80_addr(z80_addr),.rom_data(rom_data),.ram_data(ram_data),
        .sound_latch(sound_latch),.z80_rdata(z80_rdata),
        .rom_addr(rom_addr),.ram_addr(ram_addr),
        .rom_read(rom_read),.ram_read(ram_read),.ram_write(ram_write),
        .latch_read(latch_read),.ym0_write(ym0_write),
        .ym1_write(ym1_write),.ym_reg_addr(ym_reg_addr),.unhandled_read()
    );
endmodule
