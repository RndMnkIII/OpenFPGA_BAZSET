// Isolated Monster Land high-score candidate (P001). No game ROM bytes.
// The 9 raw score bytes and address/readiness order are from identical retained
// WBML Japanese/English index-3 MRA records. Do not expose until exact ROM identity.
// APF host/CDC wrapper is NOT part of this module. Inputs synchronized to sys clk.
// Staged 16-byte big-endian envelope: 57 42 variant 09, 9 payload bytes, 00,
// CRC16-CCITT-FALSE of first 14 bytes. A missing FF-filled slot is not a save.
module pocket_wbml_hiscore_candidate #(
 parameter integer START_WAIT=1048575, RETRY_WAIT=255, PROBE_RETRY_WAIT=40000,
 parameter integer READ_SETTLE=2, WRITE_HOLD=2
)(
 input wire clk, reset, session_start, transport_fault,
 input wire [1:0] rom_identity, // 1 Japanese MC8123, 2 English VC; separate CRC guard
 input wire board_ready,
 input wire load_begin, load_word_valid, load_end,
 input wire [31:0] load_bytes,
 input wire [1:0] load_word_index,
 input wire capture_request,
 input wire ram_quiescent, // actual CPU-port pause must be granted before RAM access
 input wire [7:0] ram_read,
 output wire ram_pause_request, ram_write,
 output wire [15:0] ram_address,
 output wire [7:0] ram_write_data,
 output reg restore_done, restore_rejected, session_abort_required,
 output wire save_ready,
 output reg capture_complete, // pulse for each newly committed snapshot
 output wire [127:0] save_record
);
 localparam [3:0] WAIT_BOOT=0,WAIT_DELAY=1,CRC_LOAD=2,WAIT_GRANT=3,CHECK_SET=4,
 CHECK_READ=5,RESTORE_SET=6,RESTORE_WRITE=7,CAPTURE_SET=8,CAPTURE_READ=9,
 CRC_SAVE=10,IDLE=11;
 reg [3:0] state;
 reg [127:0] stage;
 reg [2:0] load_count;
 reg load_active,load_bad,load_pending,load_validated;
 reg [1:0] epoch_identity;
 reg [3:0] byte_index;
 reg [15:0] crc;
 reg [31:0] timer;
 reg [71:0] captured;
 reg for_restore, request_latched, ready_seen;
 reg [15:0] addr_r;
 reg [7:0] write_r;
 reg we;
 reg save_valid_r; reg [127:0] saved_r;
 wire compatible=rom_identity==1||rom_identity==2;
 wire run_ok=board_ready&&compatible&&epoch_identity==rom_identity&&
             !reset&&!session_start&&!transport_fault;
 wire locked=state==WAIT_GRANT||state==CHECK_SET||state==CHECK_READ||
             state==RESTORE_SET||state==RESTORE_WRITE||
             state==CAPTURE_SET||state==CAPTURE_READ;
 assign save_ready=run_ok&&save_valid_r;
 assign save_record=save_ready?saved_r:128'd0;
 assign ram_pause_request=run_ok&&locked;
 assign ram_write=run_ok&&ram_quiescent&&we&&state==RESTORE_WRITE;
 assign ram_address=ram_pause_request?addr_r:16'd0;
 assign ram_write_data=ram_write?write_r:8'd0;
 function automatic [15:0] score_address(input [3:0] i);
  score_address=i==0?16'hc101:16'hc178+{12'd0,i};
 endfunction
 function automatic [7:0] init_value(input [3:0] i);
  init_value=i==0?8'h24:i==5?8'h03:8'h00;
 endfunction
 function automatic [15:0] crc_byte(input [15:0] c,input [7:0] d);
  reg [15:0] v; integer j;
  begin v=c^{d,8'd0}; for(j=0;j<8;j=j+1)
   v=v[15]?(v<<1)^16'h1021:v<<1; crc_byte=v; end
 endfunction
 wire [127:0] building={16'h5742,6'b0,epoch_identity,8'h09,captured,8'h00,16'h0};
 wire [7:0] crc_input=state==CRC_SAVE?building[127-8*byte_index -:8]:stage[127-8*byte_index -:8];
 wire [15:0] crc_next=crc_byte(crc,crc_input);
 always @(posedge clk) begin
  if(reset||session_start||transport_fault)begin
   state<=WAIT_BOOT;stage<=0;load_count<=0;load_active<=0;load_bad<=0;
   load_pending<=0;load_validated<=0;epoch_identity<=0;byte_index<=0;crc<=16'hffff;
   timer<=0;captured<=0;for_restore<=0;request_latched<=0;addr_r<=0;write_r<=0;we<=0;
   restore_done<=0;restore_rejected<=0;session_abort_required<=0;ready_seen<=0;save_valid_r<=0;saved_r<=0;capture_complete<=0;
  end else begin
   capture_complete<=0;
   // Optional data slot arrives before ROM identity becomes visible at Reset Exit.
   // Accept one strictly contiguous transfer in pre-run state; no partial commit.
   if(state==WAIT_BOOT&&!board_ready)begin
    if(load_begin)begin stage<=0;load_count<=0;load_bad<=0;load_active<=1;load_pending<=0;end
    if(load_word_valid)begin
     if(!load_active||load_count>=4||load_word_index!=load_count[1:0])load_bad<=1;
     else begin stage[127-32*load_word_index -:32]<=load_bytes;load_count<=load_count+1'b1;end
    end
    if(load_end)begin
     load_active<=0;
     load_pending<=load_active&&!load_bad&&load_count==4;
     if(!load_active||load_bad||load_count!=4)restore_rejected<=1;
    end
   end
   if(capture_request&&run_ok)request_latched<=1;
   // Identity change, board unload or grant loss must never perform stale writes.
   if(epoch_identity!=0&&(!board_ready||rom_identity!=epoch_identity))begin
    state<=WAIT_BOOT;epoch_identity<=0;stage<=0;load_pending<=0;load_active<=0;
    load_validated<=0;request_latched<=0;restore_done<=0;restore_rejected<=0;session_abort_required<=0;ready_seen<=0;
    save_valid_r<=0;saved_r<=0;capture_complete<=0;we<=0;
   end else if(locked&&state!=WAIT_GRANT&&!ram_quiescent)begin
    // Integration must maintain grant for full transaction. On violation, abort
    // and invalidate. A partial restore is not recoverable in a live board;
    // integration must also reset session after this reported error.
    we<=0;restore_rejected<=1;session_abort_required<=1;load_pending<=0;load_validated<=0;save_valid_r<=0;ready_seen<=0;state<=IDLE;
   end else case(state)
    WAIT_BOOT:if(board_ready&&compatible)begin
     epoch_identity<=rom_identity;
     if(load_pending)begin byte_index<=0;crc<=16'hffff;state<=CRC_LOAD;end
     else begin timer<=START_WAIT;state<=WAIT_DELAY;end
    end
    CRC_LOAD:begin
     crc<=crc_next;
     if(byte_index==13)begin
      if(stage[127:96]=={16'h5742,6'b0,epoch_identity,8'h09}&&stage[23:16]==0&&
         crc_next==stage[15:0])load_validated<=1;
      else if(stage!={128{1'b1}})restore_rejected<=1;
      timer<=START_WAIT;state<=WAIT_DELAY;
     end else byte_index<=byte_index+1'b1;
    end
    WAIT_DELAY:if(timer!=0)timer<=timer-1'b1;
      else if(load_validated)begin for_restore<=1;byte_index<=0;state<=WAIT_GRANT;end
      else if(!ready_seen)begin for_restore<=0;byte_index<=0;state<=WAIT_GRANT;end
      else if(request_latched)begin for_restore<=0;byte_index<=0;request_latched<=0;state<=WAIT_GRANT;end
      else state<=IDLE;
    IDLE:if(request_latched&&ready_seen)begin
      request_latched<=0;for_restore<=0;byte_index<=0;state<=WAIT_GRANT;
    end
    WAIT_GRANT:if(ram_quiescent)state<=ready_seen&&!for_restore?CAPTURE_SET:CHECK_SET;
    CHECK_SET:begin addr_r<=score_address(byte_index);timer<=READ_SETTLE;state<=CHECK_READ;end
    CHECK_READ:if(timer!=0)timer<=timer-1'b1;
      else if(ram_read!==init_value(byte_index))begin
       // Before first restore only: original all-nine initial readiness bytes.
       // A restored/played game naturally differs; do not repeat those checks.
       timer<=for_restore?RETRY_WAIT:PROBE_RETRY_WAIT;
       state<=WAIT_DELAY;
      end else if(byte_index==8)begin
       byte_index<=0;ready_seen<=1;
       if(for_restore)state<=RESTORE_SET;
       else if(request_latched)begin request_latched<=0;state<=CAPTURE_SET;end
       else state<=IDLE;
      end else begin byte_index<=byte_index+1'b1;state<=CHECK_SET;end
    RESTORE_SET:begin addr_r<=score_address(byte_index);write_r<=stage[95-8*byte_index -:8];
       timer<=WRITE_HOLD-1;we<=1;state<=RESTORE_WRITE;end
    RESTORE_WRITE:if(timer!=0)timer<=timer-1'b1;
      else begin
       we<=0;
       if(byte_index==8)begin restore_done<=1;load_validated<=0;state<=IDLE;end
       else begin byte_index<=byte_index+1'b1;state<=RESTORE_SET;end
      end
    CAPTURE_SET:begin addr_r<=score_address(byte_index);timer<=READ_SETTLE;state<=CAPTURE_READ;end
    CAPTURE_READ:if(timer!=0)timer<=timer-1'b1;
      else begin captured[71-8*byte_index -:8]<=ram_read;
       if(byte_index==8)begin byte_index<=0;crc<=16'hffff;state<=CRC_SAVE;end
       else begin byte_index<=byte_index+1'b1;state<=CAPTURE_SET;end
      end
    CRC_SAVE:begin crc<=crc_next;
      if(byte_index==13)begin saved_r<={building[127:16],crc_next};save_valid_r<=1;capture_complete<=1;state<=IDLE;end
      else byte_index<=byte_index+1'b1;
    end
    default:state<=WAIT_BOOT;
   endcase
   // Following a successful restore or fresh readiness observation, later
   // captures must allow changed score bytes; readiness is latched per epoch.
  end
 end
endmodule






