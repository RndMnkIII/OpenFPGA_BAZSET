// SPDX-License-Identifier: GPL-3.0-only
// Gals Panic 2 B23 M598. Original MAME 0.289 selected girl photo:
// 18,228 upper-byte CPU2 BG15 writes immediately followed by 18,228
// complementary lower-byte CPU2 writes to the EXACT SAME 16bit address.
// This module consumes only the existing R11 FIFO's *physically ACKed*
// original CPU writes, never invents a CPU2 SDRAM write or DTACK.
// Full 16bit writes pass through without any modification.
// First half of a partial pair is withheld from M409 until both lanes
// have been fully committed. The second write passes unchanged, with the
// 16bit post-merge value reconstructed from both authentic bus bytes.
// Wrong address, repeated lane, unpaired release, or bad FC fails closed.
module gp2_pisces_real_ack_partial_pair_postmerge_m598_B23_SOURCEONLY(
 input wire clk,reset,active,request_new_picture,request_pending,
 input wire source_as_n,source_dtack_n,source_rw_n,
 input wire[2:0]source_fc,
 input wire[23:1]source_word_addr,
 input wire[1:0]source_be,
 input wire[15:0]source_wdata,
 output wire sub_as_n,sub_dtack_n,sub_rw_n,
 output wire[2:0]sub_fc,
 output wire[23:1]sub_word_addr,
 output wire[1:0]sub_be,
 output wire[15:0]sub_wdata,
 output wire postmerge_valid,
 output wire[15:0]postmerge_word,
 output reg unsafe_partial_sticky=0,
 output wire pending_partial,
 output reg[15:0]complete_pairs=0,full_words=0,invalid_pairs=0
);
 reg first_pending=0;
 reg[23:1]first_addr=0;
 reg[1:0]first_be=0;
 reg[15:0]first_wdata=0;
 reg original_edge_seen=0;
 wire qualified=active&&!reset&&request_pending&&
  !source_as_n&&!source_dtack_n&&!source_rw_n&&
  (source_fc==3'b001||source_fc==3'b101);
 wire fresh=qualified&&!original_edge_seen;
 wire is_full=source_be==2'b11;
 wire partial=source_be==2'b10||source_be==2'b01;
 wire matching_second=first_pending&&partial&&source_word_addr==first_addr&&
  ((first_be==2'b10&&source_be==2'b01)||
   (first_be==2'b01&&source_be==2'b10));
 // Unrelated true full-word physical ACK may safely pass while a
 // different pixel's partial pair is pending. Same address fails closed.
 wire accepted_single_full=qualified&&is_full&&
  (!first_pending||source_word_addr!=first_addr);
 wire accepted_complete_pair=qualified&&matching_second;
 // Output the event on the ORIGINAL SECOND physical accepted write
 // clock, never on a guessed ACK. It is a coverage-only replay,
 // not returned to the CPU or the SDRAM controller.
 wire event_ok=!unsafe_partial_sticky&&
  (accepted_single_full||accepted_complete_pair);
 assign sub_as_n=!event_ok;
 assign sub_dtack_n=!event_ok;
 assign sub_rw_n=source_rw_n;
 assign sub_fc=source_fc;
 assign sub_word_addr=source_word_addr;
 assign sub_be=source_be;
 assign sub_wdata=source_wdata;
 assign postmerge_valid=accepted_complete_pair&&!unsafe_partial_sticky;
 assign postmerge_word=first_be==2'b10 ?
  {first_wdata[15:8],source_wdata[7:0]} :
  {source_wdata[15:8],first_wdata[7:0]};
 assign pending_partial=first_pending;
 always @(posedge clk)begin
  original_edge_seen<=qualified;
  if(reset||!active||!request_pending||request_new_picture)begin
   first_pending<=0;first_addr<=0;first_be<=0;first_wdata<=0;
   unsafe_partial_sticky<=0;original_edge_seen<=0;
   complete_pairs<=0;full_words<=0;invalid_pairs<=0;
  end else if(fresh)begin
   if(first_pending)begin
    if(matching_second)begin
     first_pending<=0;
     if(complete_pairs!=16'hffff)complete_pairs<=complete_pairs+1'b1;
    end else if(is_full&&source_word_addr!=first_addr)begin
     // Different 16bit address cannot modify the pending pixel.
     if(full_words!=16'hffff)full_words<=full_words+1'b1;
    end else begin
     // Fail closed. A new full word or a partial at a different address
     // means we cannot prove post-merge content of the first partial.
     unsafe_partial_sticky<=1;
     if(invalid_pairs!=16'hffff)invalid_pairs<=invalid_pairs+1'b1;
    end
   end else if(partial)begin
    first_pending<=1;first_addr<=source_word_addr;
    first_be<=source_be;first_wdata<=source_wdata;
   end else if(is_full)begin
    if(full_words!=16'hffff)full_words<=full_words+1'b1;
   end else begin
    unsafe_partial_sticky<=1;
    if(invalid_pairs!=16'hffff)invalid_pairs<=invalid_pairs+1'b1;
   end
  end
 end
endmodule
