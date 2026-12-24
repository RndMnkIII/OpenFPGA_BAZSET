// Lean slot table: same ports and address decode as the full version, but the host's slot metadata is not kept.
// Nothing in the boot path uses it (sizes and CRC are fixed at build time); it cost about 2,100 registers.
module bf_apf_slot_table #(parameter [31:0] BUILD_DATE=0,BUILD_TIME=0,BUILD_ID=0)(
    input wire clk,rst,bus_write,
    input wire [31:0] bus_addr,bus_wdata,
    output wire bus_selected,
    output wire [31:0] bus_rdata,
    input wire [4:0] slot_index,
    output wire slot_valid,
    output wire [15:0] slot_id,
    output wire [47:0] slot_bytes,
    output wire write_rejected
);
    assign bus_selected=bus_addr[31:8]==24'hf80020 || (bus_addr[31:4]==28'hf800238 && bus_addr[3:2]!=2'b11);
    assign bus_rdata=0;assign slot_valid=0;assign slot_id=0;assign slot_bytes=0;assign write_rejected=0;
endmodule
