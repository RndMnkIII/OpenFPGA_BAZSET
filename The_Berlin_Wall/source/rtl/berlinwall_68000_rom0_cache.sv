// SPDX-License-Identifier: GPL-3.0-only
// 68000 ORIGINAL 16bit ROM reads via one physical 64bit SDRAM burst port.
// Unlike gfx: the 68000 sees bytes in big-endian word order.
// HPS downloader places STREAM byte0 in SDRAM dout[7:0], byte1 in [15:8],
// so CPU read 0x000000 returns 0x0020, 0x000002 returns 0xDFF0.
// Cacheline covers four 16bit bus words = 8 original ROM bytes.
// ROM is read only; game executable must never be patched.
module berlinwall_68000_rom0_cache #(
 parameter integer SDR_AW=25
)(
 input wire clk_sys,reset,
 input wire cpu_req,
 input wire [17:0] cpu_rom_byte_addr,
 output wire cpu_ready,
 output wire [15:0] cpu_word,
 output reg [63:0] bw1103_first_burst=64'd0,
 output reg bw1103_burst_seen=0,
 output reg sdr_req=0,
 output reg [SDR_AW:1] sdr_addr=0,
 input wire sdr_ack,
 input wire [63:0] sdr_dout
);
 // BW144 original MAME measured 8x8-byte original program ROM true-LRU cache.
 // 2.2sec REAL MAME0.289 5,082,527 CPU program reads:
 // 4 lines miss91,918; 8 lines miss35,629;16 lines miss35,448.
 // Independent single SDRAM burst miss interface and correct native
 // 68000 word big-endian order; NO changes to original ROM/chip clocks.
 reg [7:0] valid=8'b00000000;
 reg [14:0] cached_tag[0:7];
 reg [63:0] cached_data[0:7];
 reg [2:0] age[0:7];  // 0 most recently used,7 least recently used
 reg waiting=0;
 reg [2:0] miss_way=0;
 reg [14:0] miss_tag=0;
 wire [14:0]tag=cpu_rom_byte_addr[17:3];
 // BW351 experimental only: look ahead one 8-byte original ROM line.
 wire [14:0]next_tag=tag+15'd1;
 reg nextline_cached;
 always @* begin
   nextline_cached=1'b0;
   for(integer q=0;q<8;q=q+1)
     if(valid[q] && cached_tag[q]==next_tag)nextline_cached=1'b1;
 end
 reg hit;
 reg [2:0]hit_way;
 reg [63:0]hit_line;
 reg [2:0]victim_way;
 reg victim_found;
 // BW357: one 1bit history flag per existing 8-byte cache way; zero extra
 // SDRAM storage. Only after a previously accepted CPU hit can the last word
 // of this cached ROM line launch speculative next-line fetch.
 reg [7:0]way_previously_read=8'd0;
 integer i;
 always @* begin
   hit=1'b0;hit_way=0;hit_line=0;
   for(integer j=0;j<8;j=j+1)begin
     if(valid[j] && cached_tag[j]==tag && !hit)begin
       hit=1'b1;hit_way=3'(j);hit_line=cached_data[j];
     end
   end
   victim_way=0;victim_found=1'b0;
   // Choose first invalid, otherwise oldest (age=7).
   for(integer k=0;k<8;k=k+1)begin
     if(!valid[k] && !victim_found)begin
       victim_way=3'(k);victim_found=1'b1;
     end
   end
   if(!victim_found)begin
     for(integer k=0;k<8;k=k+1)begin
       if(age[k]==3'd7 && !victim_found)begin
         victim_way=3'(k);victim_found=1'b1;
       end
     end
   end
 end
 // P013: acknowledge a 68000 read only with a stable transaction word.
 // A previous speculative SDRAM refill can retire into a way that the
 // CPU has begun using meanwhile. The hit is valid when DTACK is sampled
 // but can disappear before FX68K's S7 data capture. Preserve that word
 // (and ready) through the entire request, even while refill evicts it.
 reg held=0;
 reg [17:0] held_addr=0;
 reg [15:0] held_word=0;
 wire held_match=held&&(cpu_rom_byte_addr==held_addr);
 wire [15:0] raw_word=hit_line[{cpu_rom_byte_addr[2:1],4'b0000}+:16];
 wire [15:0] hit_word={raw_word[7:0],raw_word[15:8]};
 assign cpu_ready=held_match||hit;
 assign cpu_word=held_match?held_word:hit_word;
 always @(posedge clk_sys)begin
   if(reset||!cpu_req)held<=0;
   else if(hit&&!held_match)begin
     held<=1;held_addr<=cpu_rom_byte_addr;held_word<=hit_word;
   end
 end
 always @(posedge clk_sys)begin
   if(reset)begin
     bw1103_first_burst<=64'd0;bw1103_burst_seen<=0;
     valid<=8'b00000000;
     way_previously_read<=8'd0;
     waiting<=0;
     sdr_req<=0;
     miss_way<=0;
     miss_tag<=0;
     for(integer k=0;k<8;k=k+1)begin
       age[k]<=0;cached_tag[k]<=0;
     end
   end else if(waiting)begin
     if(sdr_ack)begin
       // Observational only: latch physical SDRAM first-cache-line reply.
       // The CPU cache still consumes sdr_dout exactly as before.
       if(miss_tag==15'd0)begin
         bw1103_first_burst<=sdr_dout;bw1103_burst_seen<=1'b1;
       end
       cached_data[miss_way]<=sdr_dout;
       cached_tag[miss_way]<=miss_tag;
       valid[miss_way]<=1'b1;
       way_previously_read[miss_way]<=1'b0;
       for(integer k=0;k<8;k=k+1)begin
         if(k != int'(miss_way) && valid[k] && age[k]<3'd7)
           age[k]<=age[k]+2'd1;
       end
       age[miss_way]<=0;
       sdr_req<=0;
       waiting<=0;
     end
   end else if(cpu_req&&(!held_match||hit))begin
     if(hit)begin
       for(integer k=0;k<8;k=k+1)begin
         if(k!=int'(hit_way) && valid[k] && age[k]<age[hit_way])
           age[k]<=age[k]+2'd1;
       end
       age[hit_way]<=0;
       way_previously_read[hit_way]<=1'b1;
       // Trigger prefetch only on a confirmed 68000 read of last 16bit
       // word, never displacing the line the CPU is currently using.
       // sdr_req remains handshake-held until ack, as regular demand miss.
       // Actual CPU demand read may still wait if prediction is late.
       if(cpu_rom_byte_addr[2:1]==2'd3 &&
          way_previously_read[hit_way] &&
          tag!=15'h7fff && !nextline_cached &&
          victim_way!=hit_way)begin
         sdr_addr<=SDR_AW'({next_tag,2'b00});
         sdr_req<=1'b1;
         waiting<=1'b1;
         miss_tag<=next_tag;
         miss_way<=victim_way;
       end
     end else begin
       sdr_addr<=SDR_AW'({cpu_rom_byte_addr[17:3],2'b00});
       sdr_req<=1;
       waiting<=1;
       miss_tag<=tag;
       miss_way<=victim_way;
     end
   end
 end
endmodule
