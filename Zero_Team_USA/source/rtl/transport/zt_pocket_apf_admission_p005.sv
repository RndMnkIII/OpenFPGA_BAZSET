// SPDX-License-Identifier: GPL-3.0-or-later
// Host-clock-only P005 cold image admission. No asset layout is assumed.
// All inputs synchronous to clk_host; reset asserted until common epoch valid.
// Requests are held until destination ACCEPTANCE ACK synchronized back to host.
// FIFO host_empty means every accepted word has reached loader, NOT native drain.
module zt_pocket_apf_admission_p005 #(
 parameter integer IMAGE_WORDS=0,
 parameter [15:0] SLOT_ID=0,
 parameter integer TIMEOUT_CYCLES=1000000000
)(
 input wire clk_host,cold_reset,transport_ready,host_reset_n,
 input wire dataslot_requestwrite,
 input wire [15:0] dataslot_requestwrite_id,
 input wire [31:0] dataslot_requestwrite_size,
 output wire dataslot_requestwrite_ack,dataslot_requestwrite_ok,
 input wire dataslot_allcomplete,
 output wire dataslot_allcomplete_ack,dataslot_allcomplete_ok,
 output wire begin_req,
 input wire begin_commit_ack,
 output wire finish_req,
 input wire finish_commit_ack,
 input wire stream_word_accepted,stream_fault,fifo_host_empty,
 input wire ingress_source_pending,
 input wire loader_asset_valid,loader_fault,
 output wire stream_permit,status_boot_done,status_setup_done,status_running,
 output wire reset_exit_allowed,
 output wire admission_fault
);
 localparam integer COUNT_W=(IMAGE_WORDS<1)?1:$clog2(IMAGE_WORDS+1);
 localparam integer WD_W=(TIMEOUT_CYCLES<2)?1:$clog2(TIMEOUT_CYCLES);
 localparam [COUNT_W-1:0] WORD_LIMIT=IMAGE_WORDS;
 localparam [31:0] BYTE_LIMIT=32'd2*IMAGE_WORDS;
 localparam [WD_W-1:0] WATCH_MAX=TIMEOUT_CYCLES-1;
 // 27-bit byte address permits at most 2^26 aligned words.
 localparam CONFIG_OK=(IMAGE_WORDS>=1)&&(IMAGE_WORDS<=67108864)&&(TIMEOUT_CYCLES>=2);
 localparam [3:0] IDLE=0, WAIT_BEGIN=1, WRITE_REPLY=2, STREAM=3,
                  WAIT_FIFO=4, WAIT_FINISH=5, WAIT_ASSET=6, COMPLETE=7, FAULT=8;
 reg [3:0] state=IDLE,next_state;
 reg [COUNT_W-1:0] word_count=0;
 reg [WD_W-1:0] watchdog=0;
 wire active=(state!=IDLE)&&(state!=COMPLETE)&&(state!=FAULT);
 wire safe=!cold_reset&&transport_ready&&!loader_fault&&!stream_fault&&(state!=FAULT);
 assign status_boot_done=safe;
 assign reset_exit_allowed=safe&&(state==COMPLETE)&&loader_asset_valid;
 assign status_setup_done=reset_exit_allowed&&!host_reset_n;
 assign status_running=reset_exit_allowed&&host_reset_n;
 assign admission_fault=(state==FAULT);
 assign begin_req=safe&&(state==WAIT_BEGIN);
 assign finish_req=safe&&(state==WAIT_FINISH);
 assign stream_permit=safe&&!host_reset_n&&
                ((state==WRITE_REPLY)||(state==STREAM))&&(word_count<WORD_LIMIT);
 // Keep ACK/OK paired while command request is held. Reject on fault or reset;
 // reset asserted alone is not an acknowledgment; parser must be idle at cold reset.
 assign dataslot_requestwrite_ack=!cold_reset&&dataslot_requestwrite&&
                ((state==WRITE_REPLY)||(state==FAULT));
 assign dataslot_requestwrite_ok=dataslot_requestwrite_ack&&safe&&
                (state==WRITE_REPLY)&&!host_reset_n&&
                (dataslot_requestwrite_id==SLOT_ID)&&(dataslot_requestwrite_size==BYTE_LIMIT);
 assign dataslot_allcomplete_ack=!cold_reset&&dataslot_allcomplete&&
                ((state==COMPLETE)||(state==FAULT));
 assign dataslot_allcomplete_ok=dataslot_allcomplete_ack&&reset_exit_allowed;
 wire count_exact=(word_count==WORD_LIMIT)||
     (stream_word_accepted&&stream_permit&&(word_count==(WORD_LIMIT-1'b1)));
 wire malformed=(dataslot_requestwrite_id!=SLOT_ID)||
                (dataslot_requestwrite_size!=BYTE_LIMIT);
 // Same-epoch single image only. Source must hold descriptor stable
 // until ACK. Word-accept is a pulse only for actual host FIFO enqueue.
 always @* begin
   next_state=state;
   case(state)
   IDLE: begin
     if(dataslot_allcomplete) next_state=FAULT;
     else if(dataslot_requestwrite) begin
       if(!safe||!CONFIG_OK||host_reset_n||malformed||begin_commit_ack||
          finish_commit_ack||loader_asset_valid||!fifo_host_empty) next_state=FAULT;
       else next_state=WAIT_BEGIN;
     end
   end
   WAIT_BEGIN: begin
     if(!dataslot_requestwrite||malformed||dataslot_allcomplete) next_state=FAULT;
     else if(begin_commit_ack) next_state=WRITE_REPLY;
   end
   WRITE_REPLY: begin
     if((dataslot_requestwrite&&malformed)||dataslot_allcomplete) next_state=FAULT;
     else if(!dataslot_requestwrite) next_state=STREAM;
   end
   STREAM: begin
     if(dataslot_requestwrite) next_state=FAULT;
     // A physical dword may still be staged after 008F. No new raw writes
     // are permitted by the serializer; allow that staged data to enqueue.
     else if(dataslot_allcomplete&&!ingress_source_pending) next_state=count_exact?WAIT_FIFO:FAULT;
   end
   WAIT_FIFO: begin
     if(dataslot_requestwrite||!dataslot_allcomplete) next_state=FAULT;
     else if(fifo_host_empty&&!finish_commit_ack) next_state=WAIT_FINISH;
   end
   WAIT_FINISH: begin
     if(dataslot_requestwrite||!dataslot_allcomplete) next_state=FAULT;
     else if(finish_commit_ack) next_state=WAIT_ASSET;
   end
   WAIT_ASSET: begin
     if(dataslot_requestwrite||!dataslot_allcomplete) next_state=FAULT;
     else if(loader_asset_valid) next_state=COMPLETE;
   end
   COMPLETE: if(dataslot_requestwrite||!loader_asset_valid) next_state=FAULT;
   FAULT: next_state=FAULT;
   default: next_state=FAULT;
   endcase
   // Global faults, including clock/storage/epoch loss after admission,
   // no valid transfer outside permit, or host early reset release.
   if(loader_fault||stream_fault||(stream_word_accepted&&!stream_permit)||
      ((state!=IDLE)&&(state!=FAULT)&&!transport_ready)||
      (active&&host_reset_n)||
      ((state<WAIT_FINISH)&&loader_asset_valid))
     next_state=FAULT;
   if(active&&(state==next_state)&&!stream_word_accepted&&(watchdog==WATCH_MAX))
     next_state=FAULT;
 end
 always @(posedge clk_host) begin
   if(cold_reset) begin
     state<=IDLE;
     word_count<=0;
     watchdog<=0;
   end else begin
     state<=next_state;
     if(stream_word_accepted&&stream_permit) word_count<=word_count+1'b1;
     if(!active||(state!=next_state)||stream_word_accepted) watchdog<=0;
     else watchdog<=watchdog+1'b1;
   end
 end
endmodule
