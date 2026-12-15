// GP2V2 M1070 ORIGINAL PHYSICAL-ACKED UDS/LDS join -> M1064 input.
// Based on selected authentic M1013 accepted/served_d semantics, NOT a
// speculative SDRAM write completion or CPU DTACK generator.
// Join only adjacent complementary acknowledged lanes at SAME original
// 68K BG15 word address AND SAME original A6. Full-word accepted too.
// Mismatched second half or A6 changes fail closed; no fake reply.
// PRIVATE source-only adapter, no Quartus source selected.
`timescale 1ns/1ps

module gp2_v2_m1070_UDSLDS_real_ACK_to_pixel(
 input wire clk,reset,active,pending,new_picture,
 input wire as_n,rw_n,dtack_n,cs_bg15,
 input wire[2:0]fc,
 input wire[23:1]word_addr,
 input wire[1:0]be,
 input wire[15:0]wdata,
 input wire[23:0]cpu_a6,
 output reg accepted_pixel=0,
 output reg[18:0]word_index=0,
 output reg pixel_present=0,
 output reg[23:0]pixel_task_a6=0,
 output reg pair_invalid=0,
 output wire pending_partial,
 output wire[23:0]partial_task_a6,
 output reg[15:0]pairs_completed=0,
 output reg[15:0]full_words_completed=0,
 output reg[15:0]invalid_pairs_count=0
);
reg served_d=0;
reg pending_half=0;
assign pending_partial=pending_half;
reg[23:1]held_addr=0;
reg[1:0]held_be=0;
reg[15:0]held_data=0;
reg[23:0]held_a6=0;
assign partial_task_a6=held_a6;
wire[23:0]byte_addr={word_addr,1'b0};
wire acked=active&&pending&&cs_bg15&&!as_n&&!rw_n&&!dtack_n&&
 (fc==3'b001||fc==3'b101)&&(|be)&&
 byte_addr>=24'h400000&&byte_addr<24'h500000;
wire fresh=acked&&!served_d;
wire is_partial=be==2'b10||be==2'b01;
wire join_valid=pending_half&&is_partial&&
 held_addr==word_addr&&held_a6==cpu_a6&&
 ((held_be==2'b10&&be==2'b01)||(held_be==2'b01&&be==2'b10));
wire full_word=!pending_half&&be==2'b11;
wire good_complete=fresh&&(join_valid||full_word);
wire bad=fresh&&(
 (pending_half&&!join_valid)||
 (!pending_half&&!is_partial&&(be!=2'b11)));
wire[15:0]merged=join_valid?
 (held_be==2'b10 ? {held_data[15:8],wdata[7:0]} :
  {wdata[15:8],held_data[7:0]})
 :wdata;
always @(posedge clk)begin
 accepted_pixel<=0;
 served_d<=acked;
 if(reset||!active||!pending||new_picture)begin
  served_d<=0;accepted_pixel<=0;
  pending_half<=0;held_addr<=0;held_be<=0;held_data<=0;
  held_a6<=0;word_index<=0;pixel_present<=0;
  pixel_task_a6<=0;pair_invalid<=0;pairs_completed<=0;
  full_words_completed<=0;invalid_pairs_count<=0;
  // An ACK on the EXACT new-picture clock belongs to the fresh image.
  if(new_picture&&active&&pending&&acked)begin
   served_d<=1;
   if(be==2'b11)begin
    accepted_pixel<=1;word_index<=word_addr[19:1];
    pixel_present<=((wdata&16'h7fff)>16'd1);
    pixel_task_a6<=cpu_a6;full_words_completed<=1;
   end else if(is_partial)begin
    pending_half<=1;held_addr<=word_addr;held_be<=be;
    held_data<=wdata;held_a6<=cpu_a6;
   end else begin
    pair_invalid<=1;invalid_pairs_count<=1;
   end
  end
 end else begin
  if(bad)begin
   pair_invalid<=1;
   if(invalid_pairs_count!=16'hffff)
    invalid_pairs_count<=invalid_pairs_count+1'b1;
  end
  if(good_complete&&!pair_invalid)begin
   accepted_pixel<=1;
   word_index<=word_addr[19:1];
   pixel_present<=((merged&16'h7fff)>16'd1);
   pixel_task_a6<=cpu_a6;
   if(join_valid && pairs_completed!=16'hffff)
    pairs_completed<=pairs_completed+1'b1;
   if(full_word && full_words_completed!=16'hffff)
    full_words_completed<=full_words_completed+1'b1;
  end
  if(fresh)begin
   if(join_valid)pending_half<=0;
   else if(!pending_half&&is_partial)begin
    pending_half<=1;held_addr<=word_addr;held_be<=be;
    held_data<=wdata;held_a6<=cpu_a6;
   end
   // On a mismatched byte, poison sticky and retain half for diagnosis.
  end
 end
end
endmodule
