// Copyright (c) 2026 BAZSET. T255 authentic 1989 TAD World OKI sample cache.
// 9.m1 128KiB ROM: physical word address 0x030000 (byte offset 0x060000)
// in the original normal World 15-chip MAME toki.zip HPS upload.
// Native port3 8-word SDRAM page bursts, 65,536 words = 8,192 bursts.
// One single-M10K read port TIME-MULTIPLEXED across FOUR OKI voices
// at 60MHz, no 4-way copied 128KiB ROM and no copyrighted ROM in HDL.
// A byte changes at most four sys clocks after voice address changes.
// Important: caller must not tick OKI ADPCM when any data_valid is low.
// Original 0x40000-byte OKI address space has only 0x20000 bytes populated,
// above that this candidate returns zero (PCB bus hole still to be verified).
module toki_world_oki_original_9m1_cache_T255_T985(
    input wire toki_step_en,
 input wire clk_sys,reset,rom_ready,
 input wire upload_valid,input wire [23:0] upload_addr,input wire [15:0] upload_data,

 input wire [6:0] sample_table_index,
 output wire [17:0] sample_table_start,sample_table_end,
 input wire [17:0] voice_addr0,voice_addr1,voice_addr2,voice_addr3,
 output reg [7:0] voice_data0,voice_data1,voice_data2,voice_data3,
 output wire [3:0] voice_data_valid,
 output reg ready,busy,error,
 output reg [31:0] original_words_loaded,
 output reg [31:0] original_bursts_loaded,
 output reg [24:1] phy_addr3,
 output wire [3:0] phy_len3,
 output reg phy_req3,
 input wire phy_ack3,phy_burst_valid,phy_burst_owner,
 input wire [15:0] phy_burst_data,
 output wire rom_crc_pass,rom_crc_fail,
 output wire [31:0] rom_crc_observed
);
 localparam [23:0] ROM_PHYSICAL_WORD_BASE=24'h030000;
 (* ramstyle="M10K" *) reg [15:0] rom_words[0:65535];
 reg [17:0] table_start[0:127],table_end[0:127];
 reg [15:0] header_word0,header_word1;
 wire in_range=upload_addr>=24'h030000 && upload_addr<24'h040000;
 wire [16:0] capture_index=upload_addr-24'h030000;
 wire do_write=!reset && upload_valid && in_range;
 assign phy_len3=4'd8;
 assign sample_table_start=ready ? table_start[sample_table_index]:18'd0;
 assign sample_table_end=ready ? table_end[sample_table_index]:18'd0;
 // ROM is a single READ plus WRITE BRAM port, across four voice decoders.
 // Registered synchronous read port preserves CycloneV M10K inference.
 reg [1:0] read_slot=0,read_slot_q=0;
 wire [17:0] requested_addr=(read_slot==0)?voice_addr0:
    (read_slot==1)?voice_addr1:
    (read_slot==2)?voice_addr2:voice_addr3;
 reg [17:0] addr_q=0;
 reg [15:0] word_q=0;
 reg [17:0] voice_tag0,voice_tag1,voice_tag2,voice_tag3;
 reg [3:0] tag_valid=0;
 assign voice_data_valid={
      tag_valid[3] && voice_tag3==voice_addr3,
      tag_valid[2] && voice_tag2==voice_addr2,
      tag_valid[1] && voice_tag1==voice_addr1,
      tag_valid[0] && voice_tag0==voice_addr0
 };
 always @(posedge clk_sys)if(toki_step_en||reset||!ready)begin
  read_slot<=read_slot+2'd1;
  read_slot_q<=read_slot;
  addr_q<=requested_addr;
  // The Toki World PCB wires sample address A13 to ROM A15 and A15 to A13.
  word_q<=rom_words[{requested_addr[16],requested_addr[13],requested_addr[14],
                   requested_addr[15],requested_addr[12:1]}];
 end
 always @(posedge clk_sys)begin
  if(reset)begin
   voice_data0<=0;voice_data1<=0;voice_data2<=0;voice_data3<=0;
   tag_valid<=0;
   voice_tag0<=0;voice_tag1<=0;voice_tag2<=0;voice_tag3<=0;
  end else if(ready&&toki_step_en)begin
   case(read_slot_q)
    2'd0:begin
       voice_data0<=addr_q[17]?8'h00:(addr_q[0]?word_q[7:0]:word_q[15:8]);
       voice_tag0<=addr_q;tag_valid[0]<=1;
    end
    2'd1:begin
       voice_data1<=addr_q[17]?8'h00:(addr_q[0]?word_q[7:0]:word_q[15:8]);
       voice_tag1<=addr_q;tag_valid[1]<=1;
    end
    2'd2:begin
       voice_data2<=addr_q[17]?8'h00:(addr_q[0]?word_q[7:0]:word_q[15:8]);
       voice_tag2<=addr_q;tag_valid[2]<=1;
    end
    2'd3:begin
       voice_data3<=addr_q[17]?8'h00:(addr_q[0]?word_q[7:0]:word_q[15:8]);
       voice_tag3<=addr_q;tag_valid[3]<=1;
    end
   endcase
  end
 end
 // Separate clean synchronous port to infer one shared ROM M10K.
 always @(posedge clk_sys)
  if(do_write)
   rom_words[capture_index[15:0]]<=upload_data;
 always @(posedge clk_sys)begin
 if(reset)begin ready<=0;busy<=0;error<=0;original_words_loaded<=0;original_bursts_loaded<=0;phy_addr3<=0;phy_req3<=0;header_word0<=0;header_word1<=0;end
 else begin
 if(do_write)begin
  busy<=1;
  if(capture_index!=original_words_loaded || original_words_loaded>=65536)error<=1;
  else original_words_loaded<=original_words_loaded+1;
  if(capture_index<512)case(capture_index[1:0])
  0:header_word0<=upload_data;
  1:header_word1<=upload_data;
  2:begin table_start[capture_index[8:2]]<={header_word0,header_word1[15:8]} & 24'h03ffff;table_end[capture_index[8:2]]<={header_word1[7:0],upload_data} & 24'h03ffff;end
  endcase
 end
 if(rom_ready)begin ready<=original_words_loaded==65536 && !error;busy<=0;if(original_words_loaded!=65536)error<=1;end
 end
 end

toki_sound_rom_crc_probe #(.WORDS(65536),.EXPECTED_CRC(32'hae7a6b8b)) diagnostic_crc(.clk(clk_sys),.reset(reset),.accept_word(do_write),.ready(ready),.data(upload_data),.passed(rom_crc_pass),.failed(rom_crc_fail),.observed_crc(rom_crc_observed));
endmodule
