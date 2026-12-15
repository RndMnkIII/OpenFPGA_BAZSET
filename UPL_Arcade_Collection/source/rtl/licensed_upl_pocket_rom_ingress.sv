// SPDX-License-Identifier: BSD-3-Clause
// P002 original APF ROM ingress. A slot is accepted only while game reset is
// asserted. Sequential aligned writes are byte-swapped into the ROM mux's
// little-endian word format. Async FIFO decouples host and board clocks.
module licensed_upl_pocket_rom_ingress #(
 parameter integer WORDS=565248, FIFO_AB=12
)(
 input wire host_clk,board_clk,reset_n,host_reset_n,
 input wire slot_req,
 input wire [15:0] slot_id,
 input wire [31:0] slot_size,
 output reg slot_ack,slot_ok,
 input wire allcomplete,bridge_wr,
 input wire [31:0] bridge_addr,bridge_data,
 output wire write_req,
 input wire write_ready,
 output wire [21:0] write_addr,
 output wire [31:0] write_data,
 output reg [2:0] game_mode,
 output wire setup_done,load_error,game_reset
);
 localparam [31:0] BASE=32'h10000000;
 reg [FIFO_AB:0] wp,wg,rp,rg;
 (* async_reg="true" *) reg [FIFO_AB:0] rg1,rg2,wg1,wg2;
 reg [31:0] fifo[0:(1<<FIFO_AB)-1];
 wire [FIFO_AB:0] wp_next=wp+1'b1,rp_next=rp+1'b1;
 wire [FIFO_AB:0] wgray=(wp_next>>1)^wp_next,rgray=(rp_next>>1)^rp_next;
 wire full=wg=={~rg2[FIFO_AB:FIFO_AB-1],rg2[FIFO_AB-2:0]};
 wire empty=rg==wg2;
 reg active,committed,failed,seen,has_trailer,rearm;
 wire valid_slot_size=slot_size==WORDS*4||slot_size==WORDS*4+4;
 reg [31:0] received;
 wire host_write=bridge_wr&&bridge_addr[31:24]==BASE[31:24]&&active;
 wire trailer_word=has_trailer&&received==WORDS;
 wire valid_mode=bridge_data==32'h55504c00||bridge_data==32'h55504c01||bridge_data==32'h55504c02||bridge_data==32'h55504c03||bridge_data==32'h55504c05;
 wire bad_write=host_write&&(bridge_addr!=BASE+received*4||received>=WORDS+has_trailer||(trailer_word?!valid_mode:full));
 reg [21:0] written;
 (* async_reg="true" *) reg [1:0] commit_sync,fail_sync,run_sync,done_sync;
 reg done,holding;
 // Unreset, load-clock registered RAM read. Pointer remains stable during
 // backpressure; holding is the validity bit, never the RAM contents.
 reg [31:0] hold_word;
 always @(posedge board_clk) hold_word<=fifo[rp[FIFO_AB-1:0]];
 (* async_reg="true" *) reg [1:0] load_reset_sync=0;
 always @(posedge board_clk or negedge reset_n)
  if(!reset_n)load_reset_sync<=0;else load_reset_sync<={load_reset_sync[0],1'b1};
 wire load_reset_n=load_reset_sync[1];
 assign write_req=holding&&!fail_sync[1];
 assign write_addr=written;
 assign write_data=hold_word;
 assign setup_done=done_sync[1]&&!failed;
 assign load_error=failed;
 assign game_reset=!done||fail_sync[1]||!run_sync[1];
 always @(posedge host_clk or negedge reset_n)begin
  if(!reset_n)begin
   wp<=0;wg<=0;rg1<=0;rg2<=0;slot_ack<=0;slot_ok<=0;
   active<=0;committed<=0;failed<=0;seen<=0;received<=0;done_sync<=0;has_trailer<=0;game_mode<=2;rearm<=0;
  end else begin
   rg1<=rg;rg2<=rg1;done_sync<={done_sync[0],done};
   if(!slot_req)begin slot_ack<=0;slot_ok<=0;seen<=0;end
   // A second valid slot can replace a committed image only while APF
   // holds the core reset. The board must acknowledge the old completed
   // epoch has been discarded before the new write request is accepted.
   // FIFO pointers are not independently reset: the previous epoch drained.
   if(rearm)begin
    if(!done_sync[1])begin
     rearm<=0;
     if(slot_req)begin
      seen<=1;slot_ack<=1;
      slot_ok<=slot_id==16&&valid_slot_size&&!host_reset_n&&!active&&!failed;
      if(slot_id==16&&valid_slot_size&&!host_reset_n&&!active&&!failed)begin active<=1;received<=0;has_trailer<=slot_size==WORDS*4+4;end
     end
    end
   end else if(slot_req&&!seen)begin
    if(slot_id==16&&valid_slot_size&&!host_reset_n&&!active&&committed&&!failed&&done_sync[1])begin
     committed<=0;rearm<=1;slot_ack<=0;slot_ok<=0;
    end else begin
     seen<=1;slot_ack<=1;
     slot_ok<=slot_id==16&&valid_slot_size&&!host_reset_n&&!active&&!committed&&!failed;
     if(slot_id==16&&valid_slot_size&&!host_reset_n&&!active&&!committed&&!failed)begin active<=1;received<=0;has_trailer<=slot_size==WORDS*4+4;end
    end
   end
   if(host_write)begin
    if(bad_write)failed<=1;
    else if(trailer_word)begin received<=received+1;game_mode<=bridge_data[2:0];end
    else begin
     fifo[wp[FIFO_AB-1:0]]<={bridge_data[7:0],bridge_data[15:8],bridge_data[23:16],bridge_data[31:24]};
     wp<=wp_next;wg<=wgray;received<=received+1;
    end
   end
   if(allcomplete&&active)begin
    active<=0;
    if(received+(host_write&&!bad_write?32'd1:32'd0)==WORDS+has_trailer&&!failed&&!bad_write)committed<=1;else failed<=1;
   end
  end
 end
 always @(posedge board_clk or negedge load_reset_n)begin
  if(!load_reset_n)begin rp<=0;rg<=0;wg1<=0;wg2<=0;commit_sync<=0;fail_sync<=0;run_sync<=0;done<=0;holding<=0;written<=0;end
  else begin
   wg1<=wg;wg2<=wg1;commit_sync<={commit_sync[0],committed};fail_sync<={fail_sync[0],failed};run_sync<={run_sync[0],host_reset_n};
   // Deasserting commit after a completed epoch invalidates setup and
   // resets the physical write offset. Host waits for synchronized done=0
   // before submitting more FIFO entries, keeping the CDC pointers coherent.
   if(!commit_sync[1]&&done)begin
    done<=0;written<=0;holding<=0;
   end else begin
    if(!holding&&!empty&&!fail_sync[1])begin holding<=1;end
    else if(write_req&&write_ready)begin
     holding<=0;rp<=rp_next;rg<=rgray;written<=written+22'd4;
    end
    if(commit_sync[1]&&empty&&!holding&&written==WORDS*4&&!fail_sync[1])done<=1;
   end
  end
 end
endmodule




