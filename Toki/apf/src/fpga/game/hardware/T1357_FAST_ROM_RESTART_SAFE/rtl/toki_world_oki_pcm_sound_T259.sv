// Copyright (c) 2026 BAZSET. T257: ORIGINAL World Toki 9.m1
// ROM -> physical SDRAM burst -> one copy of BRAM -> 4 OKI6295
// ADPCM voices -> signed 16-bit PCM. No embedded copyrighted ROM.
// 60MHz unified clock, input ce_oki_sample from 1MHz/132 fractional CE.
// Not complete arcade soundtrack: YM3812 still absent; amp/FM mix pending.
module toki_world_oki_pcm_sound_T259_T985(
    input wire toki_step_en,
 input wire clk_sys,reset,rom_ready,game_reset,
 input wire upload_valid,input wire [23:0] upload_addr,input wire [15:0] upload_data,
 input wire ce_oki_sample,
 input wire z80_oki_write,
 input wire [7:0] z80_oki_data,
 output wire [7:0] status,
 output wire signed [15:0] pcm16,
 output wire pcm_valid,
 output wire [3:0] voice_busy,
 output wire rom_cache_ready,rom_cache_error,
 output wire [3:0] current_data_valid,
 output wire [31:0] rom_cache_words,rom_cache_bursts,
 output wire [24:1] phy_addr3,
 output wire [3:0] phy_len3,
 output wire phy_req3,
 input wire phy_ack3,phy_burst_valid,phy_burst_owner,
 input wire [15:0] phy_burst_data,
 output wire rom_crc_pass,rom_crc_fail,
 output wire [31:0] rom_crc_observed,
 output reg [31:0] skipped_unsafe_sample_ticks
);
 wire [6:0] sample_id;
 wire [17:0] sample_start,sample_end;
 wire [17:0] vaddr0,vaddr1,vaddr2,vaddr3;
 wire [7:0] vdata0,vdata1,vdata2,vdata3;
 wire words_ready,words_busy,words_error;
 wire [31:0] skipped_ignored,invalid_commands;
 wire clock_safe=words_ready && (&current_data_valid);
 wire chip_ce=ce_oki_sample && clock_safe;
 toki_world_oki_original_9m1_cache_T255_T985 original_pcm_ROM(
      .toki_step_en(toki_step_en),
 .clk_sys(clk_sys),.reset(reset),.rom_ready(rom_ready),.upload_valid(upload_valid),.upload_addr(upload_addr),.upload_data(upload_data),
 .sample_table_index(sample_id),
 .sample_table_start(sample_start),.sample_table_end(sample_end),
 .voice_addr0(vaddr0),.voice_addr1(vaddr1),
 .voice_addr2(vaddr2),.voice_addr3(vaddr3),
 .voice_data0(vdata0),.voice_data1(vdata1),
 .voice_data2(vdata2),.voice_data3(vdata3),
 .voice_data_valid(current_data_valid),
 .ready(words_ready),.busy(words_busy),.error(words_error),
 .original_words_loaded(rom_cache_words),
 .original_bursts_loaded(rom_cache_bursts),
 .phy_addr3(phy_addr3),.phy_len3(phy_len3),
 .phy_req3(phy_req3),.phy_ack3(phy_ack3),
 .phy_burst_valid(phy_burst_valid),.phy_burst_owner(phy_burst_owner),
 .phy_burst_data(phy_burst_data),.rom_crc_pass(rom_crc_pass),.rom_crc_fail(rom_crc_fail),.rom_crc_observed(rom_crc_observed)
 );
 toki_okim6295_4voice_T985 original_ADPCM(
      .toki_step_en(toki_step_en),
  .clk_sys(clk_sys),.reset(game_reset),
  .sample_enable(chip_ce),
  .command_write(z80_oki_write),.command(z80_oki_data),
  .sample_table_index(sample_id),
  .sample_table_start(sample_start),.sample_table_end(sample_end),
  .voice_rom_addr0(vaddr0),.voice_rom_addr1(vaddr1),
  .voice_rom_addr2(vaddr2),.voice_rom_addr3(vaddr3),
  .voice_rom_data0(vdata0),.voice_rom_data1(vdata1),
  .voice_rom_data2(vdata2),.voice_rom_data3(vdata3),
  .status(status),.mixed_pcm16(pcm16),.mix_valid(pcm_valid),
  .voice_busy(voice_busy),
  .ignored_busy_starts(),.rejected_invalid_commands()
 );
 assign rom_cache_ready=words_ready;
 assign rom_cache_error=words_error;
 always @(posedge clk_sys)begin
  if(game_reset)skipped_unsafe_sample_ticks<=0;
  else if(toki_step_en && ce_oki_sample && !clock_safe)
   skipped_unsafe_sample_ticks<=skipped_unsafe_sample_ticks+1'b1;
 end
endmodule
