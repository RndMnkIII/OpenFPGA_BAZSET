// Narrow, host-written APF metadata endpoint for the single-image pilot.
// Public interface reference:
// https://www.analogue.co/developer/docs/openfpga/host-target-commands
// Address/word layout follows the documented 32-entry slot-size table and
// read-only build information registers.  No firmware implementation copied.
// Same decoded synchronous bus clock as the command mailboxes; caller owns CDC,
// bridge endian selection and address selection. Target query is observational
// only (no target updating this read-only-image pilot table).
//
// A slot_valid indication means both words have been written since platform
// reset.  It does NOT establish a coherent update across multiple host writes,
// that the ID is unique, that an image exists, or that it has loaded.  Trusted
// manifest constants, grant, CRC and durable memory commit qualify boot.
// BUILD_* constants must come from the actual build; all-zero defaults mean
// unspecified synthetic build, not invented date/time/identity.
module bf_apf_slot_table #(
    parameter [31:0] BUILD_DATE=0,BUILD_TIME=0,BUILD_ID=0
)(
    input wire clk,rst,bus_write,
    input wire [31:0] bus_addr,bus_wdata,
    output wire bus_selected,
    output reg [31:0] bus_rdata,
    input wire [4:0] slot_index,
    output wire slot_valid,
    output wire [15:0] slot_id,
    output wire [47:0] slot_bytes,
    output reg write_rejected
);
    wire table_selected=bus_addr[31:8]==24'hf80020;
    wire build_selected=bus_addr[31:4]==28'hf800238 && bus_addr[3:2]!=2'b11;
    wire aligned=bus_addr[1:0]==0;
    wire [4:0] host_index=bus_addr[7:3];
    assign bus_selected=table_selected || build_selected;
    // RAM data is not reset; validity flags gate all unwritten reads to zero.
    // A synchronous RAM alternative may be needed after actual fitting.
    reg [31:0] slot_info[0:31],slot_size[0:31];
    reg [31:0] info_seen,size_seen;
    assign slot_valid=!rst && info_seen[slot_index] && size_seen[slot_index];
    assign slot_id=slot_valid ? slot_info[slot_index][15:0] : 16'b0;
    assign slot_bytes=slot_valid ? {slot_info[slot_index][31:16],slot_size[slot_index]} : 48'b0;
    always @* begin
        bus_rdata=0;
        if(table_selected && aligned && !rst) begin
            if(!bus_addr[2] && info_seen[host_index]) bus_rdata=slot_info[host_index];
            if(bus_addr[2] && size_seen[host_index]) bus_rdata=slot_size[host_index];
        end
        else if(build_selected && aligned) begin
            case(bus_addr[3:2])
              2'd0: bus_rdata=BUILD_DATE;
              2'd1: bus_rdata=BUILD_TIME;
              2'd2: bus_rdata=BUILD_ID;
              default: bus_rdata=0;
            endcase
        end
    end
    always @(posedge clk) begin
        if(!rst && bus_write && table_selected && aligned) begin
            if(bus_addr[2]) slot_size[host_index]<=bus_wdata;
            else slot_info[host_index]<=bus_wdata;
        end
    end
    always @(posedge clk) begin
        if(rst) begin
            info_seen<=0;size_seen<=0;write_rejected<=0;
        end
        else if(bus_write && bus_selected) begin
            if(table_selected && aligned) begin
                if(bus_addr[2]) size_seen[host_index]<=1;
                else info_seen[host_index]<=1;
            end
            else write_rejected<=1;
        end
    end
endmodule
