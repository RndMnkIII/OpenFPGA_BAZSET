// Eight-way banked sprite descriptor memory, not an extra copy or cache.
// Bank i holds word i of every eight-word descriptor. One CPU word port and
// one record-wide scan port share the same single-clock storage.
// CPU byte enable/readback and same-word mixed-port write-first semantics
// inherit exactly from mug_local_ram. Both read ports hold when disabled.
// Descriptor-wide reads are atomic at one clock; this does not imply that
// a multi-write CPU descriptor update is atomic. No BRAM reset/init.
module mug_sprite_record_ram #(
    parameter integer RECORD_ADDR_WIDTH = 10
) (
    input  logic clk,
    input  logic cpu_en,
    input  logic [RECORD_ADDR_WIDTH+2:0] cpu_addr,
    input  logic [1:0] cpu_we,
    input  logic [15:0] cpu_wdata,
    output wire [15:0] cpu_rdata,
    input  logic scan_en,
    input  logic [RECORD_ADDR_WIDTH-1:0] scan_record,
    output wire [127:0] scan_rdata
);
    logic [2:0] cpu_bank_q;
    wire [15:0] cpu_bank_rdata [0:7];
    wire [2:0] cpu_bank=cpu_addr[2:0];
    wire [RECORD_ADDR_WIDTH-1:0] cpu_record=cpu_addr[RECORD_ADDR_WIDTH+2:3];

    // Select the bank corresponding to the synchronous completed read,
    // not the next live CPU address. Holds CPU readback when disabled.
    always_ff @(posedge clk)
        if (cpu_en) cpu_bank_q <= cpu_bank;
    assign cpu_rdata=cpu_bank_rdata[cpu_bank_q];

    genvar bank;
    generate
    for (bank=0;bank<8;bank=bank+1) begin: banks
        localparam logic [2:0] BANK_IDX = bank;
        mug_local_ram #(.ADDR_WIDTH(RECORD_ADDR_WIDTH)) storage (
            .clk(clk),
            .cpu_en(cpu_en && (cpu_bank==BANK_IDX)),
            .cpu_addr(cpu_record),
            .cpu_we(cpu_we),
            .cpu_wdata(cpu_wdata),
            .cpu_rdata(cpu_bank_rdata[bank]),
            .scan_en(scan_en),
            .scan_addr(scan_record),
            .scan_rdata(scan_rdata[bank*16+:16])
        );
    end
    endgenerate
endmodule
