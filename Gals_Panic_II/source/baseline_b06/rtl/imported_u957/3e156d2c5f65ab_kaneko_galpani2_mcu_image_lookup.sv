// SPDX-License-Identifier: BSD-3-Clause
// BAZSET Gals Panic II NMI2 MCU image-index -> sub-ROM byte-address lookup.
// Exact 794-entry table recorded from MAME galpani2_state::galpani2_mcu_nmi2
// (src/mame/kaneko/galpani2.cpp, Luca Elia), preserved without changing
// the parent game's original ROM bits.
// MAME command 0x0c: read image index; return 32-bit address to RAM2 request.
// This module handles ONLY the lookup. MCU NMI2 queue parsing, command
// acknowledgement, image decompression and other MCU behavior require
// additional hardware and independent gameplay validation.
// 1-cycle synchronous ROM to encourage FPGA RAM-block inference.
module kaneko_galpani2_mcu_image_lookup (
    input  wire        clk,
    input  wire        request,
    input wire special_profile,
    input wire quiz_profile,
    input  wire [15:0] image_index,
    output reg         response_valid,
    output reg         index_in_range,
    output reg [31:0]  image_rom_addr
);
    // Every original table address is even and below 2^25.
    // One synchronous read port, aligned profile partitions, no extra cycle.
    (* ramstyle="M10K" *) reg [23:0] image_words[0:1535];
    initial $readmemh("rtl/galpani2/gp2_m2384_packed_image_words.mem",image_words);
    wire profile_ok=!(special_profile&&quiz_profile);
    wire [15:0] limit=quiz_profile?16'd235:special_profile?16'd170:16'd794;
    wire qualified=request&&profile_ok&&(image_index<limit);
    wire [10:0] table_addr=(special_profile||quiz_profile)?
       {1'b1,1'b0,quiz_profile,image_index[7:0]} : {1'b0,image_index[9:0]};
    reg [23:0] word_q;
    always @(posedge clk) begin
      response_valid<=request;
      index_in_range<=qualified;
      word_q<=image_words[qualified?table_addr:11'd0];
    end
    always @* image_rom_addr=index_in_range?{7'd0,word_q,1'b0}:32'd0;
endmodule
