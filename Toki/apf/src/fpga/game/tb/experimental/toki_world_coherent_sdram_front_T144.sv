// Copyright (c) 2026 BAZSET. Independently authored original
// 1989 TAD World FPGA-facing SDRAM coherent CPU + VIDEO DMA front.
// Does not embed/copy Sorgelig GPLv3 physical SDRAM controller.
//
// CPU: FX68K original 68000 ASn/UDSn/LDSn read/write cycles
// at 060000..06ffff held by T069 external RAM wait until
// physical SDRAM donor port0 req0/ack0 toggles.
// Video/ROM/sample: original T106 four-owner READ burst
// (original ROM, tile A0040, sprite A0048, Seibu 9m1 sample)
// mapped by T140 from old virtual source to ONE physical
// SDRAM layout. T134 splits unaligned 1..16 word stream into
// aligned page-mode 1..8-word donor port3 req3/ack3 bursts,
// with 16-word staging and owner isolation/backpressure.
// Both donor ports address the SAME original 68000 work RAM
// at physical WORD 40000..47fff, not two replicated RAMs.
//
// Clock contract for THIS stage: clk_sys SAME as donor controller.
// Physical 60MHz sys to faster SDRAM clock CDC, actual SDRAM
// IO/refresh/PLL, HPS ROM download, ROM cache reset and other
// original TAD arcade IO/music are STILL NOT IMPLEMENTED.
// This is not a full MiSTer top nor a playable RBF.
module toki_world_coherent_sdram_front_T144 (
 input wire clk_sys,reset,
 input wire cpu_as_n,cpu_rw_n,cpu_uds_n,cpu_lds_n,
 input wire [23:1] cpu_68k_address,
 input wire [15:0] cpu_68k_write_data,
 output wire cpu_dtack_n,
 output wire [15:0] cpu_68k_read_data,
 output wire cpu_sdram_wait_pending,
 output wire [24:1] phy_addr0,
 output wire phy_wrl0,phy_wrh0,
 output wire [15:0] phy_din0,
 output wire phy_req0,
 input wire phy_ack0,
 input wire [15:0] phy_dout0,
 // Original T106 virtual FOUR-OWNER read-only physical bus.
 input wire memory_request,memory_write,
 input wire [19:0] memory_address,
 input wire [4:0] memory_length,
 output wire memory_accept,
 output wire memory_beat_valid,
 output wire [15:0] memory_beat_data,
 output wire memory_beat_last,
 input wire memory_beat_ready,
 // MiSTer donor physical SDRAM burst port3 / shared owner data.
 output wire [24:1] phy_addr3,
 output wire [3:0] phy_len3,
 output wire phy_req3,
 input wire phy_ack3,
 input wire phy_burst_valid,phy_burst_owner,
 input wire [15:0] phy_burst_data,
 output wire phy_read_port_busy,
 output wire [31:0] cpu_bus_cycles_started,
 output wire [31:0] cpu_bus_cycles_completed,
 output wire [31:0] cpu_donor_reads_completed,
 output wire [31:0] cpu_donor_writes_completed,
 output wire [31:0] read_commands_accepted,
 output wire [31:0] read_commands_completed,
 output wire [31:0] physical_read_subbursts,
 output wire [31:0] invalid_physical_read_offers,
 output reg [31:0] invalid_source_regions
);
 wire [23:0] original_cpu_byte_address=
     {cpu_68k_address,1'b0};
 wire ram_selected=
    (original_cpu_byte_address>=24'h060000 &&
     original_cpu_byte_address<=24'h06ffff);
 wire wait_client_request,wait_client_write;
 wire [19:0] wait_client_address;
 wire [15:0] wait_client_write_data;
 wire [1:0] wait_client_byte_enable;
 wire wait_client_accept,wait_client_response_valid;
 wire [15:0] wait_client_response_data;
 wire [31:0] unused_t069_unexpected;
 toki_68k_external_wait_T069 #(.ADDR_W(20)) wait68k(
  .clk_sys(clk_sys),.reset(reset),
  .cpu_as_n(cpu_as_n),.cpu_rw_n(cpu_rw_n),
  .cpu_uds_n(cpu_uds_n),.cpu_lds_n(cpu_lds_n),
  .external_memory_select(ram_selected),
  .cpu_address(cpu_68k_address[20:1]),
  .cpu_write_data(cpu_68k_write_data),
  .client_request(wait_client_request),
  .client_write(wait_client_write),
  .client_address(wait_client_address),
  .client_write_data(wait_client_write_data),
  .client_byte_en(wait_client_byte_enable),
  .client_accept(wait_client_accept),
  .client_response_valid(wait_client_response_valid),
  .client_response_data(wait_client_response_data),
  .cpu_dtack_n(cpu_dtack_n),
  .cpu_read_data(cpu_68k_read_data),
  .cycle_completed(),
  .requests_started(cpu_bus_cycles_started),
  .requests_completed(cpu_bus_cycles_completed),
  .unexpected_responses(unused_t069_unexpected),
  .pending(cpu_sdram_wait_pending)
 );
 wire [19:0] physical_burst_address,physical_cpu_address;
 wire burst_region_valid,latched_cpu_region_valid;
 toki_world_coherent_word_layout_T140 layout(
  .burst_virtual_address(memory_address),
  .burst_length(memory_length),
  .burst_physical_address(physical_burst_address),
  .burst_region_valid(burst_region_valid),
  .cpu_68k_word_address({3'd0,wait_client_address}),
  .cpu_physical_word_address(physical_cpu_address),
  .cpu_workram_selected(latched_cpu_region_valid)
 );
 wire [31:0] unused_cpu_accepted_r,unused_cpu_accepted_w,
  unused_cpu_invalid,unused_cpu_ack;
 toki_world_cpu_ram_port0_T141 cpu0(
  .clk_sys(clk_sys),.reset(reset),
  .client_request(wait_client_request&&latched_cpu_region_valid),
  .client_write(wait_client_write),
  .client_address(physical_cpu_address),
  .client_write_data(wait_client_write_data),
  .client_byte_en(wait_client_byte_enable),
  .client_accept(wait_client_accept),
  .client_response_valid(wait_client_response_valid),
  .client_response_data(wait_client_response_data),
  .addr0(phy_addr0),.wrl0(phy_wrl0),
  .wrh0(phy_wrh0),.din0(phy_din0),
  .req0(phy_req0),.ack0(phy_ack0),
  .dout0(phy_dout0),.busy(),
  .accepted_reads(unused_cpu_accepted_r),
  .accepted_writes(unused_cpu_accepted_w),
  .completed_reads(cpu_donor_reads_completed),
  .completed_writes(cpu_donor_writes_completed),
  .rejected_offers(unused_cpu_invalid),
  .unexpected_acks(unused_cpu_ack)
 );
 wire [31:0] unused_physical_words,unused_returned_words,
  unused_foreign_beats,unused_wrong_beat_sequences,
  unused_split_bursts;
 wire memory_offer_allowed=memory_request && 
          burst_region_valid && !memory_write;
 toki_mister_sdram3_burst_bridge_T134 #(.ADDR_W(20)) read3(
  .clk_sys(clk_sys),.reset(reset),
  .memory_request(memory_offer_allowed),
  .memory_write(memory_write),
  .memory_address(physical_burst_address),
  .memory_length(memory_length),
  .memory_accept(memory_accept),
  .memory_beat_valid(memory_beat_valid),
  .memory_beat_data(memory_beat_data),
  .memory_beat_last(memory_beat_last),
  .memory_beat_ready(memory_beat_ready),
  .addr3(phy_addr3),.len3(phy_len3),.req3(phy_req3),
  .ack3(phy_ack3),
  .burst_dout_valid(phy_burst_valid),
  .burst_dout(phy_burst_data),
  .burst_owner(phy_burst_owner),
  .busy(phy_read_port_busy),
  .accepted_reads(read_commands_accepted),
  .completed_reads(read_commands_completed),
  .physical_subbursts(physical_read_subbursts),
  .physical_words(unused_physical_words),
  .returned_words(unused_returned_words),
  .invalid_offers(invalid_physical_read_offers),
  .foreign_burst_words_ignored(unused_foreign_beats),
  .bad_physical_beat_sequences(unused_wrong_beat_sequences),
  .split_commands(unused_split_bursts)
 );
 always @(posedge clk_sys)begin
  if(reset)invalid_source_regions<=0;
  else if(memory_request && (!burst_region_valid ||
                               memory_write))
    invalid_source_regions<=invalid_source_regions+1'b1;
 end
endmodule
