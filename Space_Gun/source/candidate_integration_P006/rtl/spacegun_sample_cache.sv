`timescale 1ns/1ps
// One-word sample cache for JT10/YM2610 ROM reads.
// Cache hits are immediate. On a miss sample_ready drops while SDRAM fills
// the requested word; the parent gates JT10 cen so stale sample data cannot
// be consumed.
module spacegun_sample_cache #(
    parameter logic [23:0] BASE_WORD = 24'h000000
) (
    input  logic        clk,
    input  logic        reset,
    input  logic        sample_req,
    input  logic [18:0] byte_addr,
    output logic [7:0]  sample_data,
    output logic        sample_ready,
    output logic        sdram_req,
    output logic [24:1] sdram_addr,
    input  logic        sdram_done,
    input  logic [15:0] sdram_word
);
    logic        line_valid, fetching;
    logic [17:0] line_tag, fetch_tag;
    logic [15:0] line_data;
    wire [17:0] wanted_word = byte_addr[18:1];
    wire  [7:0] mapped_data;

    assign mapped_data = byte_addr[0] ? line_data[15:8] : line_data[7:0];
    assign sample_data  = mapped_data;
    // JT10 has no ROM wait input. The parent gates JT10's clock enable while
    // a requested byte is not resident, exactly as established MiSTer JT10
    // integrations do for SDRAM-backed ADPCM ROMs.
    assign sample_ready = !sample_req || (line_valid && line_tag == wanted_word);
    // Inactive implies fetch_tag==0 after reset. Gate only nonzero
    // BASE_WORD bits: every other bit of the sum is already zero then.
    wire [23:0] addr_sum = BASE_WORD + {6'b0, fetch_tag};
    assign sdram_addr = addr_sum & (~BASE_WORD | {24{line_valid || fetching}});

    always_ff @(posedge clk) begin
        if (reset) begin
            line_valid <= 1'b0;
            fetching   <= 1'b0;
            line_tag   <= '0;
            fetch_tag  <= '0;
            line_data  <= '0;
            sdram_req  <= 1'b0;
        end else begin
            if (fetching && sdram_done) begin
                line_data  <= sdram_word;
                line_tag   <= fetch_tag;
                line_valid <= 1'b1;
                fetching   <= 1'b0;
                sdram_req  <= 1'b0;
            end else if (!fetching && !sdram_done && sample_req &&
                         (!line_valid || line_tag != wanted_word)) begin
                fetch_tag <= wanted_word;
                fetching  <= 1'b1;
                sdram_req <= 1'b1;
            end
        end
    end
endmodule
