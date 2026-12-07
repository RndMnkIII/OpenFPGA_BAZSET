// Copyright (c) 2026 BAZSET. Original independently written source.
// T134 MiSTer physical SDRAM port3 READ-ONLY burst shape adapter.
// Does NOT copy any third-party GPL SDRAM controller source.
//
// T106 original TAD World bus: 1..16 contiguous 16-bit read words,
// ready/valid/last stream and optional backpressure from four owners.
// The inspected Chase H.Q. MiSTer SDRAM port3 controller supports
// 1..8 words, req3/ack3 toggles, no beat backpressure, shared burst
// return bus with burst_owner=1 for port3. Its LINEAR_MAP=1 must be
// selected; legacy mapping puts consecutive addresses in other ROWS.
//
// This adapter greedily splits any Toki read <=16 words into aligned
// power-of-two (1,2,4,8)-word chunks, guaranteeing:
//   physical_start_word % chunk_length == 0,
//   no 512-word SDRAM row boundary crossed by a chunk.
// It stages ALL <=16 words before replaying them to T106 with ready,
// thereby safely absorbing a non-backpressurable PHY burst while a
// CPU/graphics/audio client stalls. No physical SDRAM pins/PLL/CDC,
// refresh, CPU working RAM writes or original HPS ROM loader here.
// Existing CPU A0040/A0048 DMA source remains the T129 simulator.
//
// IMPORTANT: physical controller clock domain == clk_sys assumed.
// For an actual 2x controller clock, add tested CDC FIFOs and
// original HPS boot/write memory coherence BEFORE FPGA fitting.
module toki_mister_sdram3_burst_bridge_T134 #(
 parameter integer ADDR_W=20
)(
 input wire clk_sys, reset,
 input wire memory_request,
 input wire memory_write,
 input wire [ADDR_W-1:0] memory_address,
 input wire [4:0] memory_length,
 output wire memory_accept,
 output wire memory_beat_valid,
 output wire [15:0] memory_beat_data,
 output wire memory_beat_last,
 input wire memory_beat_ready,
 // Port3 interface from inspected MiSTer SDRAM controller.
 output reg [24:1] addr3,
 output reg [3:0] len3,
 output reg req3,
 input wire ack3,
 input wire burst_dout_valid,
 input wire [15:0] burst_dout,
 input wire burst_owner,
 output wire busy,
 output reg [31:0] accepted_reads,
 output reg [31:0] completed_reads,
 output reg [31:0] physical_subbursts,
 output reg [31:0] physical_words,
 output reg [31:0] returned_words,
 output reg [31:0] invalid_offers,
 output reg [31:0] foreign_burst_words_ignored,
 output reg [31:0] bad_physical_beat_sequences,
 output reg [31:0] split_commands
);
 localparam [2:0] IDLE=0,ISSUE=1,WAIT_STREAM=2,
                   WAIT_ACK=3,REPLY=4;
 reg [2:0] state;
 reg [ADDR_W-1:0] saved_address;
 reg [4:0] saved_length;
 reg [4:0] received_words;
 reg [4:0] delivered_words;
 reg [3:0] chunk_words;
 reg [3:0] chunk_received;
 reg [15:0] staging[0:15];
 wire [ADDR_W-1:0] next_address=
     saved_address+ADDR_W'(received_words);
 wire [4:0] remaining_words=saved_length-received_words;
 function automatic [3:0] choose_chunk(
  input [ADDR_W-1:0] word_address,
  input [4:0] remaining
 );
  begin
   if(remaining>=8 && word_address[2:0]==3'b000)
      choose_chunk=4'd8;
   else if(remaining>=4 && word_address[1:0]==2'b00)
      choose_chunk=4'd4;
   else if(remaining>=2 && word_address[0]==1'b0)
      choose_chunk=4'd2;
   else choose_chunk=4'd1;
  end
 endfunction
 wire [ADDR_W:0] end_address =
   {1'b0,memory_address}+{ {(ADDR_W-4){1'b0}},memory_length}-1'b1;
 wire legal_offer=(memory_length>=1 && memory_length<=16) &&
          !memory_write && !end_address[ADDR_W];
 assign memory_accept=(state==IDLE && !reset &&
                       memory_request && legal_offer);
 assign memory_beat_valid=(state==REPLY && !reset &&
                           delivered_words<saved_length);
 assign memory_beat_data=staging[delivered_words[3:0]];
 assign memory_beat_last=(delivered_words==saved_length-1'b1);
 assign busy=(state!=IDLE);
 initial begin
  if(ADDR_W<4 || ADDR_W>24)
   $error("T134 requires ADDR_W 4..24; physically 24 word bits");
 end
 always @(posedge clk_sys)begin
  if(reset)begin
   state<=IDLE; saved_address<=0;saved_length<=0;
   received_words<=0;delivered_words<=0;
   chunk_words<=0;chunk_received<=0;
   addr3<=0;len3<=0;req3<=0;
   accepted_reads<=0;completed_reads<=0;
   physical_subbursts<=0;physical_words<=0;
   returned_words<=0;invalid_offers<=0;
   foreign_burst_words_ignored<=0;
   bad_physical_beat_sequences<=0;split_commands<=0;
  end else begin
   // Other SDRAM port2 traffic can emit burst_dout_valid while
   // the Toki T106 arbiter is idle or waiting. NEVER capture
   // a foreign beat, whatever the SDRAM shared-bus timing.
   if(burst_dout_valid && !burst_owner)
       foreign_burst_words_ignored<=
         foreign_burst_words_ignored+1'b1;
   if(state==IDLE && memory_request && !legal_offer)
       invalid_offers<=invalid_offers+1'b1;
   case(state)
    IDLE:if(memory_accept)begin
     saved_address<=memory_address;saved_length<=memory_length;
     received_words<=0;delivered_words<=0;
     accepted_reads<=accepted_reads+1'b1;
     state<=ISSUE;
    end
    ISSUE:if(req3==ack3)begin
     addr3<=24'(next_address);
     len3<=choose_chunk(next_address,remaining_words);
     chunk_words<=choose_chunk(next_address,remaining_words);
     chunk_received<=0;
     req3<=~req3;
     physical_subbursts<=physical_subbursts+1'b1;
     if(received_words!=0)split_commands<=split_commands+1'b1;
     state<=WAIT_STREAM;
    end
    WAIT_STREAM:begin
     if(burst_dout_valid && burst_owner)begin
      if(chunk_received>=chunk_words || received_words>=saved_length)begin
       bad_physical_beat_sequences<=
         bad_physical_beat_sequences+1'b1;
      end else begin
       staging[received_words[3:0]]<=burst_dout;
       received_words<=received_words+1'b1;
       chunk_received<=chunk_received+1'b1;
       physical_words<=physical_words+1'b1;
       if(chunk_received==chunk_words-1'b1)
         state<=WAIT_ACK;
      end
     end
    end
    WAIT_ACK:begin
     if(burst_dout_valid && burst_owner)
       bad_physical_beat_sequences<=
         bad_physical_beat_sequences+1'b1;
     if(req3==ack3)begin
      if(received_words==saved_length)state<=REPLY;
      else state<=ISSUE;
     end
    end
    REPLY:if(memory_beat_valid && memory_beat_ready)begin
      returned_words<=returned_words+1'b1;
      if(memory_beat_last)begin
       completed_reads<=completed_reads+1'b1;
       state<=IDLE;
      end else delivered_words<=delivered_words+1'b1;
    end
    default:state<=IDLE;
   endcase
  end
 end
endmodule
