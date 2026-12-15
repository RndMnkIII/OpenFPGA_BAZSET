// Generic memory-cycle handshake helper for a CE-driven Z80 on one sys clock.
// No assets or game logic. Caller provides memory strobes and data readiness.
module mug_z80_bus_accept (
    input  logic        clk,
    input  logic        rst,
    input  logic        cpu_cen_req,
    input  logic        mreq_n,
    input  logic        rd_n,
    input  logic        wr_n,
    input  logic        rfsh_n,
    input  logic        device_ready,
    input  logic [7:0]  device_din,
    output logic        cpu_cen,
    output logic        bus_active,
    output logic        accept,
    output logic        read_accept,
    output logic        write_accept,
    output logic [7:0]  cpu_din,
    output logic        waiting
);
    logic accepted;
    logic [7:0] read_hold;
    logic mem_read, mem_write;

    assign mem_read = !mreq_n && rfsh_n && !rd_n && wr_n;
    assign mem_write = !mreq_n && rfsh_n && !wr_n && rd_n;
    assign bus_active = mem_read || mem_write;
    assign waiting = !rst && bus_active && !accepted && !device_ready;
    assign cpu_cen = !rst && cpu_cen_req && !waiting;
    assign accept = cpu_cen && bus_active && !accepted && device_ready;
    assign read_accept = accept && mem_read;
    assign write_accept = accept && mem_write;

    // Hold accepted data through every remaining T-state of this cycle,
    // including cases where the original memory-ready pulse has gone away.
    assign cpu_din = (bus_active && accepted && mem_read) ? read_hold : device_din;

    always_ff @(posedge clk) begin
        if (rst) begin
            accepted <= 1'b0;
            read_hold <= 8'hff;
        end else if (!bus_active) begin
            accepted <= 1'b0;
        end else if (accept) begin
            accepted <= 1'b1;
            if (mem_read) read_hold <= device_din;
        end
    end
endmodule
