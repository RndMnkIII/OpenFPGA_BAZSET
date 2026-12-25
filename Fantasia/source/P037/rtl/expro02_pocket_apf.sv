// SPDX-License-Identifier: GPL-3.0-only
// EXPRO02: native host-bus mailbox and bounded asynchronous asset queue.
// APF reference physical io_bridge_peripheral is separate (vendor license).
// Generic Qix P036 BAZSET BSD-3-Clause host mailbox was inspected for ABI only.
// Host bridge has no wait output: reject overflow rather than drop or replay.
module expro02_pocket_apf #(
 parameter integer FIFO_AW=8,
 parameter integer START_TIMEOUT=65535,
 parameter [31:0] TOTAL_BYTES=32'h00b00010,
 parameter [15:0] SLOT_ID=0,
 parameter [31:0] ASSET_BASE=32'h00000000,
 parameter [31:0] BUILD_DATE=0, BUILD_TIME=0, BUILD_ID=0
)(
 input logic host_clk,sys_clk,config_reset,clock_ok,
 input logic [31:0] bridge_addr,bridge_wr_data,
 input logic bridge_wr,bridge_rd,
 output logic [31:0] bridge_rd_data,
 output logic bridge_endian_little,
 input logic memory_ready,board_start_ready,board_start_ready_status,board_setup_ready,board_fault,board_guest_reset_active,
 output logic asset_start,asset_word_valid,asset_end,run_enable,run_status,
 output logic [31:0] asset_word_addr,asset_word_data,
 input logic asset_word_ready,
 output logic host_fault,session_fault,
 output logic dip1_wr,dip2_wr,
 output logic [15:0] dip1_data,dip2_data,
 input logic [159:0] boot_diag
);
 localparam integer PTR=FIFO_AW+1, DEPTH=1<<FIFO_AW;
 localparam [PTR-1:0] FULL_XOR=PTR'(3)<<(PTR-2);
 function automatic [PTR-1:0] gray(input [PTR-1:0] b); gray=b^(b>>1); endfunction
 // Both pointer domains share asynchronous assertion and local synchronous release.
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [1:0] host_rel,sys_rel;
 always_ff @(posedge host_clk or posedge config_reset)
  if(config_reset)host_rel<=0;else host_rel<={host_rel[0],1'b1};
 always_ff @(posedge sys_clk or posedge config_reset)
  if(config_reset)sys_rel<=0;else sys_rel<={sys_rel[0],1'b1};
 wire host_reset=!host_rel[1],sys_reset=!sys_rel[1];
 logic [31:0] fifo[0:DEPTH-1];
 logic [PTR-1:0] head,tail,head_gray,tail_gray;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [PTR-1:0] tail_m,tail_s,head_m,head_s;
 logic start_seq,start_ack,end_seq,end_ack;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [1:0] start_ack_h,end_ack_h,start_s,end_s;
 logic session_open,session_ended,have_session,stream_error,run_request;
 logic [31:0] accepted,emitted;
 logic active,has_word;
 logic [31:0] buffered;
 logic clock_lost;
 // Capture even a short loss of PLL lock after admission; rearm only at POR.
 always_ff @(posedge host_clk or negedge clock_ok) begin
  if(!clock_ok)clock_lost<=1;
  else if(host_reset||!have_session)clock_lost<=0;
 end
 // Register composite status in its source domain before crossing. Raw local gates stay direct.
 (* preserve *) logic boot_src,ready_src,setup_src,running_src,board_fault_src; // SYS
 (* preserve *) logic stream_fault_src; // HOST
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [1:0] boot_h,clock_h,ready_h,setup_h,board_fault_h,running_h;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [1:0] stream_fault_s,run_s,clock_s;
 assign host_fault=stream_error||board_fault_h[1]||(have_session&&clock_lost);
 assign session_fault=stream_fault_s[1];
 wire fault_sys=session_fault||board_fault;
 wire full=head_gray==(tail_s^FULL_XOR);
 wire empty=head_s==tail_gray;
 wire asset_write=bridge_wr&&(bridge_addr[31:24]==ASSET_BASE[31:24]);
 wire good_word=asset_write&&session_open&&!session_ended&&!host_fault&&!full&&
                 bridge_addr==(ASSET_BASE+accepted)&&accepted<TOTAL_BYTES&&bridge_addr[1:0]==0;
 wire [31:0] accepted_next=accepted+(good_word?32'd4:32'd0);
 // Precompare old count before selecting the same-edge accepted-word result.
 wire accepted_eof_exact=good_word?(accepted==(TOTAL_BYTES-32'd4)):(accepted==TOTAL_BYTES);
 wire setup_vote=have_session&&session_ended&&(end_ack_h[1]==start_seq)&&setup_h[1]&&!host_fault;
 // APF command/DIP read data is current-address decoded, not delayed
 // until bridge_rd. Datatable reads are prefetched one host edge after address:
 // the SDK SPI peripheral captures the data before asserting the read strobe.
 assign bridge_endian_little=1'b0;
 logic [15:0] command;
 logic [31:0] status;
 // Independent target->host mailbox, Ready to Run (0140), no parameter/response words.
 // One request per admitted asset session; reset-enter alone retains its successful ACK.
 logic [31:0] target_status;
 logic rtr_pending,rtr_done;
 logic [31:0] params[0:3],response[0:3];
 // APF latches the current read address, then gives the core four host
 // clock periods before sampling bridge_rd_data. A one-cycle prefetch
 // preserves this hardware protocol while enabling M10K inference.
 (* ramstyle = "M10K" *) logic [31:0] table_words[0:63];
 logic [31:0] table_q;
 logic [63:0] table_valid;
 logic [31:0] dip_shadow,dip_held;
 logic [1:0] dip_dirty,dip_held_mask;
 logic dip_req,dip_ack;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [1:0] dip_req_s,dip_ack_h;
 typedef enum logic [1:0] {IDLE,EXEC,WAIT_READY,WAIT_START} cmd_state_t;
 localparam integer TW=$clog2(START_TIMEOUT+1);
 logic [TW-1:0] admission_timer;
 cmd_state_t cmd_state;
 wire command_region=(bridge_addr[31:16]==16'hf800);
 wire [15:0] offset=bridge_addr[15:0];
 wire table_access=command_region&&offset>=16'h2000&&offset<=16'h20fc&&offset[1:0]==0;
 wire table_we=!host_reset&&bridge_wr&&table_access;
 // No asynchronous array read, no array reset. table_valid invalidates
 // all entries on POR; the vendor SPI capture occurs well after this read.
 always_ff @(posedge host_clk) begin
  if(table_we)table_words[offset[7:2]]<=bridge_wr_data;
  table_q<=table_words[offset[7:2]];
 end
 // P020 boot diagnostic: quasi-static SYS/other-domain flags, 2FF into HOST.
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) logic [159:0] diag_m,diag_h;
 always_ff @(posedge host_clk) begin diag_m<=boot_diag; diag_h<=diag_m; end
 logic [3:0] diag_poll;
 task automatic finish(input [15:0] code);
  begin status<={16'h4f4b,code};cmd_state<=IDLE;end
 endtask
 always_comb begin
  bridge_rd_data=0;
  if(command_region)begin
   case(offset)
    16'h0000:bridge_rd_data=status;
    16'h0004:bridge_rd_data=32'h20;
    16'h0008:bridge_rd_data=32'h40;
    16'h1000:bridge_rd_data=target_status;
    16'h1004:bridge_rd_data=32'h20;
    16'h1008:bridge_rd_data=32'h40;
    16'h2380:bridge_rd_data=BUILD_DATE;
    16'h2384:bridge_rd_data=BUILD_TIME;
    16'h2388:bridge_rd_data=BUILD_ID;
    default:begin
     if(offset>=16'h20&&offset<=16'h2c&&offset[1:0]==0)bridge_rd_data=params[offset[3:2]];
     else if(offset>=16'h40&&offset<=16'h4c&&offset[1:0]==0)bridge_rd_data=response[offset[3:2]];
     else if(table_access&&table_valid[offset[7:2]])
      bridge_rd_data=table_q;
    end
   endcase
  end else if(bridge_addr==32'h10000000)bridge_rd_data={16'd0,dip_shadow[15:0]};
  else if(bridge_addr==32'h10000004)bridge_rd_data={16'd0,dip_shadow[31:16]};
 end
 // The bridge_rd signal has no side effects. Keep exact APF pin ABI.
 wire unused_rd=bridge_rd;
 integer i;
 always_ff @(posedge host_clk) begin
  if(host_reset)begin
   head<=0;head_gray<=0;tail_m<=0;tail_s<=0;
   boot_h<=0;clock_h<=0;ready_h<=0;setup_h<=0;board_fault_h<=0;running_h<=0;
   stream_fault_src<=0;
   start_ack_h<=0;end_ack_h<=0;
   start_seq<=0;end_seq<=0;session_open<=0;session_ended<=0;have_session<=0;
   stream_error<=0;run_request<=0;accepted<=0;
   status<=0;command<=0;cmd_state<=IDLE;admission_timer<=0;table_valid<=0;diag_poll<=0;
   target_status<=0;rtr_pending<=0;rtr_done<=0;
   for(i=0;i<4;i=i+1)begin params[i]<=0;response[i]<=0;end
  end else begin
   tail_m<=tail_gray;tail_s<=tail_m;
   stream_fault_src<=host_fault;
   boot_h<={boot_h[0],boot_src};clock_h<={clock_h[0],clock_ok};ready_h<={ready_h[0],ready_src};
   setup_h<={setup_h[0],setup_src};board_fault_h<={board_fault_h[0],board_fault_src};
   running_h<={running_h[0],running_src};start_ack_h<={start_ack_h[0],start_ack};end_ack_h<={end_ack_h[0],end_ack};
   if(asset_write&&!good_word)stream_error<=1;
   if(good_word)begin
    fifo[head[FIFO_AW-1:0]]<=bridge_wr_data;
    head<=head+1'b1;head_gray<=gray(head+1'b1);accepted<=accepted_next;
   end
   if(have_session&&clock_lost)stream_error<=1;
   // Publish only after the exact EOF has retired through the SYS token and
   // the board has actually cleared and primed. Do not confuse boot with setup.
   if(setup_vote&&boot_h[1]&&clock_h[1]&&!rtr_pending&&!rtr_done)begin
    target_status<=32'h636d0140;rtr_pending<=1;
   end
   if(bridge_wr&&command_region&&offset[1:0]==0)begin
    if(offset==0&&bridge_wr_data[31:16]==16'h434d&&cmd_state==IDLE)begin
     status<=32'h42550000;command<=bridge_wr_data[15:0];cmd_state<=EXEC;
     for(i=0;i<4;i=i+1)response[i]<=0;
    end else if(offset>=16'h20&&offset<=16'h2c&&cmd_state==IDLE)params[offset[3:2]]<=bridge_wr_data;
    else if(offset>=16'h2000&&offset<=16'h20fc)begin
     table_valid[offset[7:2]]<=1;
    end else if(offset==16'h1000&&rtr_pending)begin
     // Host may complete directly or report busy before completion.
     // Never accept an unsolicited or already retired result as readiness.
     if(bridge_wr_data[31:16]==16'h6275)target_status<=bridge_wr_data;
     else if(bridge_wr_data[31:16]==16'h6f6b)begin
      target_status<=bridge_wr_data;rtr_pending<=0;
      if(bridge_wr_data[15:0]==0)rtr_done<=1;
      else stream_error<=1; // Explicit unexpected result: fail closed until configuration POR.
     end
    end
   end
   case(cmd_state)
    EXEC:case(command)
     16'h0000:if(!(boot_h[1]&&clock_h[1]))begin
       // P026: every poll while memory is not ready returns slot diag_poll (bit15 set).
       case(diag_poll)
        4'd0:finish({1'b1,diag_h[14:0]});
        4'd1:finish({1'b1,diag_h[30:16]});
        4'd2:finish({1'b1,diag_h[46:32]});
        4'd3:finish({1'b1,diag_h[62:48]});
        4'd4:finish({1'b1,diag_h[78:64]});
        4'd5:finish({1'b1,diag_h[94:80]});
        4'd6:finish({1'b1,diag_h[110:96]});
        4'd7:finish({1'b1,diag_h[126:112]});
        4'd8:finish({1'b1,diag_h[142:128]});
        default:finish({1'b1,diag_h[158:144]});
       endcase
       diag_poll<=(diag_poll==4'd9)?4'd0:diag_poll+1'b1;
      end else begin
       finish(!(boot_h[1]&&clock_h[1])?16'd1:running_h[1]?16'd4:
                      (setup_vote&&(rtr_pending||rtr_done))?16'd3:16'd2);
      end
     16'h0010:begin run_request<=0;finish(0);end
     // Initial exit follows successful target Ready to Run. On a later warm
     // reset without reload the retained ACK allows an exit request during
     // reprime; the unchanged SYS vote still gates on actual setup_ready.
     16'h0011:begin
      if(have_session&&session_ended&&rtr_done&&!host_fault)begin run_request<=1;finish(0);end
      else finish(1);
     end
     16'h0080:finish(1); // no host readback
     16'h0082:begin
      if(params[0][31:16]!=0||params[0][15:0]!=SLOT_ID||params[1]!=TOTAL_BYTES||
         host_fault||run_request||
         (have_session&&(!session_ended||end_ack_h[1]!=start_seq||!rtr_done)))finish(1);
      else begin
       admission_timer<=0;cmd_state<=WAIT_READY;
      end
     end
     16'h008a:finish(0);
     16'h008f:begin
      if(session_open&&!session_ended&&accepted_eof_exact&&!host_fault)begin
       end_seq<=start_seq;session_ended<=1;session_open<=0;finish(0);
      end else begin stream_error<=1;finish(1);end
     end
     16'h0090:finish(0);
     16'h00a0,16'h00a4:finish(params[0][0]?16'd3:16'd0);
     16'h00b0,16'h00b1,16'h00b2,16'h00b8:finish(0);
     default:finish(1);
    endcase
    WAIT_READY:begin
     if(host_fault)finish(1);
     else if(boot_h[1]&&clock_h[1]&&ready_h[1])begin
      start_seq<=~start_seq;session_open<=0;session_ended<=0;accepted<=0;
      // Retire previous target result only when a new start token is issued.
      target_status<=0;rtr_pending<=0;rtr_done<=0;
      have_session<=1;cmd_state<=WAIT_START;
     end else if(admission_timer==TW'(START_TIMEOUT))finish(1);
     else admission_timer<=admission_timer+1'b1;
    end
    WAIT_START:begin
     if(host_fault)finish(1);
     else if(start_ack_h[1]==start_seq)begin session_open<=1;finish(0);end
     else if(admission_timer==TW'(START_TIMEOUT))begin stream_error<=1;finish(1);end
     else admission_timer<=admission_timer+1'b1;
    end
    default:;
   endcase
  end
 end
 // SYS run intent for status/lifecycle capture has no raw HOST POR or raw PLL lock on its D path.
 // P019: run/asset gates use only SYS-synchronized POR (sys_reset) and PLL lock (clock_s);
 // raw PLL loss still asserts board_reset asynchronously, dropping memory_ready.
 assign run_status=!sys_reset&&clock_s[1]&&memory_ready&&run_s[1]&&board_setup_ready&&!fault_sys;
 assign run_enable=!sys_reset&&clock_s[1]&&memory_ready&&run_s[1]&&
                   board_setup_ready&&!fault_sys;
 assign asset_start=!sys_reset&&!fault_sys&&clock_s[1]&&memory_ready&&
                    !run_enable&&!active&&start_s[1]!=start_ack&&board_start_ready;
 assign asset_word_valid=!sys_reset&&!fault_sys&&active&&has_word;
 assign asset_word_data=buffered;
 assign asset_word_addr=emitted;
 // End marks retirement of the entire host stream, including a final word
 // already staged in buffered; it can never overtake that word.
 assign asset_end=!sys_reset&&!fault_sys&&active&&
                  end_s[1]==start_ack&&empty&&!has_word&&emitted==TOTAL_BYTES;
 always_ff @(posedge sys_clk)begin
  if(sys_reset)begin
   tail<=0;tail_gray<=0;head_m<=0;head_s<=0;
   start_s<=0;end_s<=0;start_ack<=0;end_ack<=0;stream_fault_s<=0;run_s<=0;clock_s<=0;
   boot_src<=0;ready_src<=0;setup_src<=0;running_src<=0;board_fault_src<=0;
   active<=0;has_word<=0;emitted<=0;buffered<=0;
  end else begin
   head_m<=head_gray;head_s<=head_m;start_s<={start_s[0],start_seq};end_s<={end_s[0],end_seq};
   boot_src<=memory_ready;ready_src<=board_start_ready_status;setup_src<=board_setup_ready;
    // Report actual coherent guest release, not the earlier run intent.
 // run_status itself MUST remain the unacknowledged intent to avoid deadlock.
 running_src<=run_status&&!board_guest_reset_active;board_fault_src<=board_fault;
   stream_fault_s<={stream_fault_s[0],stream_fault_src};run_s<={run_s[0],run_request};clock_s<={clock_s[0],clock_ok};
   if(asset_start)begin start_ack<=start_s[1];active<=1;has_word<=0;emitted<=0;end
   else if(active&&!fault_sys)begin
    if(!has_word&&!empty)begin
     buffered<=fifo[tail[FIFO_AW-1:0]];tail<=tail+1'b1;tail_gray<=gray(tail+1'b1);has_word<=1;
    end
    if(asset_word_valid&&asset_word_ready)begin emitted<=emitted+4;has_word<=0;end
    if(asset_end)begin end_ack<=start_ack;active<=0;end
   end
  end
 end
 // Independent DIP shadow mailbox. A new host change during a crossing is
 // retained in the dirty map and forwarded next. No unrequested default writes.
 wire d1=bridge_wr&&bridge_addr==32'h10000000;
 wire d2=bridge_wr&&bridge_addr==32'h10000004;
 wire [1:0] dip_new={d2,d1};
 logic dip_settle;
 always_ff @(posedge host_clk)begin
  if(host_reset)begin
   dip_shadow<=32'h00ff00ff;dip_held<=0;dip_dirty<=0;dip_held_mask<=0;dip_req<=0;dip_ack_h<=0;
  end else begin
   dip_ack_h<={dip_ack_h[0],dip_ack};
   if(d1)dip_shadow[15:0]<={8'd0,bridge_wr_data[7:0]};
   if(d2)dip_shadow[31:16]<={8'd0,bridge_wr_data[7:0]};
   if(dip_req==dip_ack_h[1]&&dip_dirty!=0)begin
    dip_held<=dip_shadow;dip_held_mask<=dip_dirty;dip_dirty<=dip_new;dip_req<=~dip_req;
   end else dip_dirty<=dip_dirty|dip_new;
  end
 end
 always_ff @(posedge sys_clk)begin
  if(sys_reset)begin dip1_wr<=0;dip2_wr<=0;dip1_data<=0;dip2_data<=0;dip_ack<=0;dip_settle<=0;dip_req_s<=0;end
  else begin
   dip_req_s<={dip_req_s[0],dip_req};dip1_wr<=0;dip2_wr<=0;
   if(dip_req_s[1]!=dip_ack)begin
    if(dip_settle)begin
     dip1_data<=dip_held[15:0];dip2_data<=dip_held[31:16];
     dip1_wr<=dip_held_mask[0];dip2_wr<=dip_held_mask[1];
     dip_ack<=dip_req_s[1];dip_settle<=0;
    end else dip_settle<=1;
   end else dip_settle<=0;
  end
 end
endmodule

