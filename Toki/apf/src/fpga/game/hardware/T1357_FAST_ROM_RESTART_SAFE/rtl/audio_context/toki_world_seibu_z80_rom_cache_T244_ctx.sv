// Copyright (c) 2026 BAZSET.
// T244: ROM-backed REAL original TAD World Seibu Z80 sound CPU immutable
// zero-wait cache. Original user MAME toki.zip HPS SDRAM image is sole source.
// 8.m3 8KiB encrypted Z80 program at physical word 0x158000,
// 7.m7 64KiB 2-bank audio program at physical word 0x160000.
// 0xe000 bytes intentionally skipped per original MAME audiocpu gap.
// 8-word bursts on existing MiSTer SDRAM port3, no ROM contents in HDL.
// Source only until integrated with authentic TV80, Seibu command IRQ,
// coin, YM3812/OKIM6295 and original 68000 CPU sound reads.
module toki_world_seibu_z80_rom_cache_T244_T985_ctx(input wire context_capture,context_restore,context_reset,

    input wire toki_step_en,
 input wire clk_sys,reset,rom_ready,
 input wire upload_valid,input wire [23:0] upload_addr,input wire [15:0] upload_data,

 input wire [12:0] z80_encrypted_addr,
 output wire [7:0] z80_encrypted_data,
 input wire [15:0] z80_bank_addr,
 output wire [7:0] z80_bank_data,
 output reg ready,busy,error,
 output reg [31:0] words_loaded,
 output reg [31:0] bursts_loaded,
 output reg [24:1] phy_addr3,
 output wire [3:0] phy_len3,
 output reg phy_req3,
 input wire phy_ack3,phy_burst_valid,phy_burst_owner,
 input wire [15:0] phy_burst_data,
 output wire rom_crc_pass,rom_crc_fail,
 output wire [31:0] rom_crc_observed
);
 localparam [23:0] ENCRYPTED_PHYS=24'h158000;
 localparam [23:0] BANKED_PHYS=24'h160000;
 (* ramstyle="M10K" *) reg [15:0] encrypted[0:2559];
 (* ramstyle="M10K" *) reg [15:0] bank_rom[0:19455];
 // Lossless uniform tail representation. Every uploaded word still enters CRC.
 // Capture actual tail words; reject any nonuniform unsupported image.
 reg [15:0] enc_tail_word=0,bank_tail_word=0;
 // Pure synchronous BRAM read registers; context restoration is an
 // external output mux, never an alternate assignment to the RAM output.
 reg [15:0] enc_mem_raw=0,bank_mem_raw=0;
 reg enc_tail_read=0,bank_tail_read=0;
 wire [15:0] enc_raw=enc_tail_read?enc_tail_word:enc_mem_raw;
 wire [15:0] bank_raw=bank_tail_read?bank_tail_word:bank_mem_raw;
 reg [15:0] enc_saved,bank_saved;
 reg use_saved=0;
 wire [15:0] enc_read=use_saved?enc_saved:enc_raw;
 wire [15:0] bank_read=use_saved?bank_saved:bank_raw;
 wire restore_read=context_restore&&!context_reset;
 wire capture_read=context_capture&&!context_reset;
 wire read_en=!capture_read&&!restore_read&&(toki_step_en||reset||!ready);
 wire segment=upload_addr>=24'h160000;
 wire in_range=(upload_addr>=24'h158000 && upload_addr<24'h159000) || (upload_addr>=24'h160000 && upload_addr<24'h168000);
 wire burst_word=!reset && upload_valid && in_range;
 wire [15:0] write_index=segment ? upload_addr-24'h160000 : upload_addr-24'h158000;
 wire [23:0] expected_addr=words_loaded<4096 ? 24'h158000+words_loaded : 24'h160000+(words_loaded-4096);
 assign phy_len3=4'd8;
 always @(posedge clk_sys)begin
   if(read_en)begin
     if(z80_encrypted_addr[12:1]<12'ha00)enc_mem_raw<=encrypted[z80_encrypted_addr[12:1]];
     enc_tail_read<=z80_encrypted_addr[12:1]>=12'ha00;
   end
 end
 always @(posedge clk_sys)begin
   if(read_en)begin
     if(z80_bank_addr[15:1]<15'h4c00)bank_mem_raw<=bank_rom[z80_bank_addr[15:1]];
     bank_tail_read<=z80_bank_addr[15:1]>=15'h4c00;
   end
 end
 always @(posedge clk_sys)begin
   if(capture_read)begin enc_saved<=enc_read;bank_saved<=bank_read;end
   else if(restore_read)use_saved<=1;
   else if(read_en)use_saved<=0;
 end

 assign z80_encrypted_data=ready ?
    (z80_encrypted_addr[0] ? enc_read[7:0]:enc_read[15:8]):8'hff;
 assign z80_bank_data=ready ?
    (z80_bank_addr[0] ? bank_read[7:0]:bank_read[15:8]):8'hff;
 // Separate clean BRAM write processes are critical for CycloneV inference.
 always @(posedge clk_sys)
    if(burst_word && !segment && write_index<16'd2560)
       encrypted[write_index[11:0]]<=upload_data;
 always @(posedge clk_sys)
    if(burst_word && segment && write_index<16'd19456)
       bank_rom[write_index[14:0]]<=upload_data;
 always @(posedge clk_sys)begin
 if(reset)begin ready<=0;busy<=0;error<=0;words_loaded<=0;bursts_loaded<=0;phy_addr3<=0;phy_req3<=0;enc_tail_word<=0;bank_tail_word<=0;end
 else begin
  if(burst_word)begin
   if(!segment)begin
     if(write_index==16'd2560)enc_tail_word<=upload_data;
     else if(write_index>16'd2560 && upload_data!=enc_tail_word)error<=1;
   end else begin
     if(write_index==16'd19456)bank_tail_word<=upload_data;
     else if(write_index>16'd19456 && upload_data!=bank_tail_word)error<=1;
   end
   if(upload_addr!=expected_addr || words_loaded>=36864)error<=1;
   else words_loaded<=words_loaded+1;
   busy<=1;
  end
  if(rom_ready)begin
   ready<=words_loaded==36864 && !error;
   busy<=0;
   if(words_loaded!=36864)error<=1;
  end
 end
 end
 


toki_sound_rom_crc_probe_ctx #(.WORDS(36864),.EXPECTED_CRC(32'h5103517b)) diagnostic_crc(.context_capture(context_capture),.context_restore(context_restore),.context_reset(context_reset),
.clk(clk_sys),.reset(reset),.accept_word(burst_word),.ready(ready),.data(upload_data),.passed(rom_crc_pass),.failed(rom_crc_fail),.observed_crc(rom_crc_observed));
endmodule
