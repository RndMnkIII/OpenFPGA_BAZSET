`timescale 1ns/1ps
// YM2610 sample-byte address to MiSTer SDRAM word address/lane adapter.
module spacegun_sample_sdram #(
    parameter logic [23:0] BASE_WORD = 24'h000000
) (
    input  logic [18:0] byte_addr,
    input  logic [15:0] word_data,
    output logic [24:1] word_addr,
    output logic [7:0]  sample_data
);
    assign word_addr   = BASE_WORD + {{6{1'b0}}, byte_addr[18:1]};
    assign sample_data = byte_addr[0] ? word_data[15:8] : word_data[7:0];
endmodule
