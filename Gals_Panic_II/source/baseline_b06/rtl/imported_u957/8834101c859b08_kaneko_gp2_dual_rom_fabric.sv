`timescale 1ns/1ps
`default_nettype none
// ONE native GP2 dual-68000 program-ROM fabric:
 // CPU domain ~54 MHz, HPS MiSTer SDRAM port domain ~96 MHz.
 // Matches original MAME 0.289 main(0x000000-0x0FFFFF) and
 // sub(0x100000-0x13FFFF) regions within the unchanged parent ROM MRA.
 // No board-wide enables, CPU/cache or MAME game code clocks modified.
 // This is a donor module until the real top routes SDRAM and CPUs.
module kaneko_gp2_dual_rom_fabric(
 input wire clk_cpu,input wire clk_sdram,
 input wire reset,input wire gp2_active,input wire rom_loaded,
 input wire main_req,input wire [23:1] main_word_addr,
 input wire sub_req,input wire [23:1] sub_word_addr,
 input wire subdata_req,input wire[26:0]subdata_abs_byte,
 output wire subdata_invalid,subdata_ack,
 output wire[63:0]subdata_raw_burst,
 output wire[1:0]subdata_word_lane,
 output wire main_invalid,output wire sub_invalid,
 output wire main_ack,output wire sub_ack,
 output wire [63:0] main_raw_burst,output wire [63:0] sub_raw_burst,
 output wire [1:0] main_word_lane,output wire [1:0] sub_word_lane,
 output wire sdram_req,output wire [26:0] sdram_byte_addr_aligned,
 input wire sdram_ack,input wire [63:0] sdram_raw_burst,
 output wire busy,output wire cpu_response_waiting,
 output wire sdram_cdc_busy
);
 wire cpu_to_cdc_req,cdc_to_cpu_ack;
 wire [26:0] cpu_to_cdc_byte_addr;
 wire [63:0] cdc_to_cpu_raw_data;
 gp2_three_client_port9_rom_arbiter u775_exact_three_ROM_clients(
 .clk(clk_cpu),.reset(reset),.gp2_active(gp2_active),
 .rom_loaded(rom_loaded),.main_req(main_req),.main_word_addr(main_word_addr),
 .sub_req(sub_req),.sub_word_addr(sub_word_addr),
 .subdata_req(subdata_req),.subdata_abs_byte(subdata_abs_byte),
 .subdata_invalid(subdata_invalid),.subdata_ack(subdata_ack),
 .subdata_raw_burst(subdata_raw_burst),.subdata_lane(subdata_word_lane),
 .main_invalid(main_invalid),.sub_invalid(sub_invalid),
 .main_ack(main_ack),.sub_ack(sub_ack),
 .main_raw_burst(main_raw_burst),.sub_raw_burst(sub_raw_burst),
 .main_word_lane(main_word_lane),.sub_word_lane(sub_word_lane),
 .sdram_req(cpu_to_cdc_req),
 .sdram_byte_addr_aligned(cpu_to_cdc_byte_addr),
 .sdram_ack(cdc_to_cpu_ack),.sdram_raw_burst(cdc_to_cpu_raw_data),
 .busy(busy),.owner_debug());
 assign cpu_response_waiting=main_ack||sub_ack||subdata_ack;
 kaneko_gp2_sdram_cdc_bridge u_gp2_54_to_96_one_request(
 .clk_cpu(clk_cpu),.clk_sdram(clk_sdram),
 .reset(reset),.gp2_active(gp2_active),.rom_loaded(rom_loaded),
 .cpu_req(cpu_to_cdc_req),.cpu_aligned_addr(cpu_to_cdc_byte_addr),
 .cpu_ack(cdc_to_cpu_ack),.cpu_data(cdc_to_cpu_raw_data),
 .cpu_busy(sdram_cdc_busy),
 .sdram_req(sdram_req),.sdram_addr(sdram_byte_addr_aligned),
 .sdram_ack(sdram_ack),.sdram_data(sdram_raw_burst));
endmodule
`default_nettype wire
