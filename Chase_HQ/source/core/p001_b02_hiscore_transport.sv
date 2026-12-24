// Game-clock seam for frozen Oct6 B02 highscore controller, exact raw 160-byte
// slot2. Transport endpoints are abstract clock-domain-safe ready/valid;
// APF CDC, bridge aperture, native slot commands and metadata are separate.
module p001_b02_hiscore_transport #(
 // Wait only for an unaccepted begin. Default is a power of two.
 parameter integer SAVE_BEGIN_TIMEOUT_CYCLES=1048576
) (
 input wire clk,transport_reset_n,game_reset,
 input wire nv_absent,nv_begin,input wire [31:0] nv_size,
 input wire nv_valid,input wire [7:0] nv_offset,nv_data,output wire nv_ready,
 input wire nv_end,
 output reg boot_ready,load_fault,
 output wire hs_load_download,hs_load_wr,
 output wire [24:0] hs_load_addr,output wire [7:0] hs_load_dout,hs_load_index,
 input wire ui_save_req,
 output wire hs_save_req,
 input wire hs_upload_req,hs_busy_save,hs_save_refused,
 input wire [7:0] hs_din,
 output wire hs_upload,hs_addr_select,output wire [24:0] hs_upload_addr,
 output wire native_begin,input wire native_begin_ready,
 output wire [15:0] native_slot_id,output wire [31:0] native_length,
 output wire native_valid,input wire native_ready,output wire [7:0] native_offset,native_data,
 output wire native_finish,input wire native_finish_ready,
 input wire native_commit_valid,native_commit_ok,output wire native_commit_ready,
 output reg native_abort,
 output wire save_busy,output reg durable_save_done,save_failed,save_fault_sticky
);
 localparam [3:0] BOOT=0,COLLECT=1,REPLAY=2,READY=3,CAPTURE_ADDR=4,CAPTURE_DATA=5,
   SAVE_BEGIN=6,SAVE_STREAM=7,SAVE_FINISH=8,WAIT_COMMIT=9,ACK_UPLOAD=10,DROP_UPLOAD=11,FAIL=12;
 reg [3:0] state;
 reg [7:0] cursor;
 reg ui_save_req_d;
 localparam integer BEGIN_WAIT_WIDTH=SAVE_BEGIN_TIMEOUT_CYCLES>1?$clog2(SAVE_BEGIN_TIMEOUT_CYCLES):1;
 localparam [BEGIN_WAIT_WIDTH-1:0] BEGIN_WAIT_LAST=SAVE_BEGIN_TIMEOUT_CYCLES-1;
 reg [BEGIN_WAIT_WIDTH-1:0] begin_wait;
 reg [7:0] stage[0:159];
 assign nv_ready=(state==COLLECT)&&game_reset&&!load_fault&&cursor<8'd160;
 assign hs_load_download=(state==REPLAY)&&game_reset&&!nv_begin&&!nv_valid&&!nv_end&&!nv_absent;
 assign hs_load_wr=hs_load_download;
 assign hs_load_addr={17'd0,cursor};
 assign hs_load_dout=hs_load_download?stage[cursor]:8'd0;
 assign hs_load_index=8'd2;
 assign hs_save_req=(state==READY)&&boot_ready&&!game_reset&&ui_save_req&&!ui_save_req_d;
 assign hs_addr_select=(state==CAPTURE_ADDR||state==CAPTURE_DATA||state==ACK_UPLOAD||state==DROP_UPLOAD);
 assign hs_upload_addr={17'd0,cursor};
 assign hs_upload=(state==ACK_UPLOAD)&&!game_reset;
 assign native_begin=(state==SAVE_BEGIN)&&!game_reset&&hs_upload_req;
 assign native_slot_id=16'd2;
 assign native_length=32'd160;
 assign native_valid=(state==SAVE_STREAM)&&!game_reset&&hs_upload_req;
 assign native_offset=cursor;
 assign native_data=native_valid?stage[cursor]:8'd0;
 assign native_finish=(state==SAVE_FINISH)&&!game_reset&&hs_upload_req;
 assign native_commit_ready=state==WAIT_COMMIT;
 assign save_busy=hs_busy_save||(state>=CAPTURE_ADDR&&state<=DROP_UPLOAD);
 function automatic precommit(input [3:0] s);
  precommit=(s>=CAPTURE_ADDR&&s<=SAVE_FINISH);
 endfunction
 always @(posedge clk or negedge transport_reset_n) begin
  if(!transport_reset_n) begin
   state<=BOOT;cursor<=0;boot_ready<=0;load_fault<=0;ui_save_req_d<=0;begin_wait<=0;
   durable_save_done<=0;save_failed<=0;save_fault_sticky<=0;native_abort<=0;
  end else begin
   durable_save_done<=0;save_failed<=0;native_abort<=0;ui_save_req_d<=ui_save_req;
   if(state!=SAVE_BEGIN)begin_wait<=0;
   // The caller must keep game reset asserted through complete replay.
   // Before target-write submission, partial snapshot transport is discardable.
   if(precommit(state)&&(game_reset||!hs_upload_req)) begin
    state<=READY;save_failed<=1;save_fault_sticky<=1;
    // No owned native transaction exists before a begin handshake.
    if(state==SAVE_STREAM||state==SAVE_FINISH)native_abort<=1;
   end else case(state)
    BOOT: begin
     if(!game_reset||nv_valid||nv_end||(nv_absent&&nv_begin))begin state<=FAIL;load_fault<=1;end
     else if(nv_absent)begin boot_ready<=1;state<=READY;end
     else if(nv_begin)begin
      if(nv_size==32'd160)begin cursor<=0;state<=COLLECT;end
      else begin state<=FAIL;load_fault<=1;end
     end
    end
    COLLECT: begin
     if(!game_reset||nv_begin||nv_absent||(nv_end&&nv_valid))begin state<=FAIL;load_fault<=1;end
     else if(nv_valid)begin
      if(!nv_ready||nv_offset!=cursor)begin state<=FAIL;load_fault<=1;end
      else begin stage[cursor]<=nv_data;cursor<=cursor+1'b1;end
     end else if(nv_end)begin
      if(cursor==8'd160)begin cursor<=0;state<=REPLAY;end
      else begin state<=FAIL;load_fault<=1;end
     end
    end
    REPLAY: begin
     if(!game_reset||nv_begin||nv_valid||nv_end||nv_absent)begin state<=FAIL;load_fault<=1;end
     else if(cursor==8'd159)begin boot_ready<=1;cursor<=0;state<=READY;end
     else cursor<=cursor+1'b1;
    end
    READY: begin
     if(hs_save_refused)begin save_failed<=1;save_fault_sticky<=1;end
     // No runtime host download into the live score module. Platform may
     // reject such slot commands before they reach this game-domain seam.
     if(nv_begin||nv_valid||nv_end||nv_absent)load_fault<=1;
     if(!game_reset&&hs_upload_req)begin cursor<=0;state<=CAPTURE_ADDR;end
    end
    CAPTURE_ADDR:state<=CAPTURE_DATA;
    CAPTURE_DATA:begin
     // B02 hs_din is registered from trace_addr on prior CAPTURE_ADDR edge.
     stage[cursor]<=hs_din;
     if(cursor==8'd159)begin cursor<=0;state<=SAVE_BEGIN;end
     else begin cursor<=cursor+1'b1;state<=CAPTURE_ADDR;end
    end
    SAVE_BEGIN:begin
     if(native_begin_ready)state<=SAVE_STREAM; // ready wins on the deadline
     else if(begin_wait==BEGIN_WAIT_LAST)begin
      // Local failure retires the raw request, but is not APF durability.
      // No begin was accepted; do not abort or alter a target-owned export.
      state<=ACK_UPLOAD;save_failed<=1;save_fault_sticky<=1;
     end else begin_wait<=begin_wait+1'b1;
    end
    SAVE_STREAM:if(native_ready)begin
     if(cursor==8'd159)state<=SAVE_FINISH;
     else cursor<=cursor+1'b1;
    end
    SAVE_FINISH:if(native_finish_ready)state<=WAIT_COMMIT;
    WAIT_COMMIT:if(native_commit_valid)begin
     // Only actual target command completion with error=0 is durable.
     if(native_commit_ok)durable_save_done<=1;
     else begin save_failed<=1;save_fault_sticky<=1;end
     // On either result retire B02's local upload handshake so its FSM
     // cannot hang. Raw B02 save_done after DROP is NOT durable telemetry.
     if(!game_reset&&hs_upload_req)state<=ACK_UPLOAD;
     else state<=READY;
    end
    ACK_UPLOAD:state<=DROP_UPLOAD;
    DROP_UPLOAD:state<=READY;
    FAIL:begin boot_ready<=0;load_fault<=1;end
    default:begin state<=FAIL;load_fault<=1;end
   endcase
  end
 end
endmodule
