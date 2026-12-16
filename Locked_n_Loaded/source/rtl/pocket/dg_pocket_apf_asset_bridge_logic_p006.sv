// APF command-normalized ingress: synchronous to dg_pocket_memory_stage.
// SPI decoder must retain each command/data write until host_ready and wait for
// host_done before sending another. No direct raw asynchronous APF wiring.
// BEGIN_SESSION, BEGIN_SLOT, WRITE32, COMPLETE_ALL, ABORT = 0..4.
module dg_pocket_apf_asset_bridge #(
 parameter [15:0] APF_SLOT_BASE=16'd16,
 parameter bit BRIDGE_LITTLE_ENDIAN=1'b1
)(
 input wire clk,reset,
 input wire host_valid,
 input wire [2:0] host_op,
 input wire [15:0] host_slot_id,
 input wire [47:0] host_size_bytes,
 input wire [31:0] host_byte_offset,host_wdata,
 input wire host_auth_ok,
 output wire host_ready,
 output reg host_done,host_error,
 input wire load_ready,load_busy,load_fault,
 input wire [8:0] loaded_slots,
 input wire assets_loaded,slot_done,
 output wire session_begin,
 output reg session_abort,session_commit,
 output reg slot_begin,
 output wire slot_end,
 output reg [3:0] slot_id,
 output wire [24:0] slot_size_bytes,
 output reg asset_auth_ok,
 output wire in_valid,
 output wire [24:0] in_byte_offset,
 output wire [15:0] in_word,
 input wire in_ready
);
 localparam [2:0] OP_BEGIN=0,OP_SLOT=1,OP_WRITE=2,OP_COMPLETE=3,OP_ABORT=4;
 localparam [3:0] IDLE=0,SESSION=1,ACTIVE=2,LO=3,HI=4,END_SLOT=5,
                  DRAIN_SLOT=6,COMMIT=7,ABORTING=8,STARTING=9,OPENING=10;
 reg [3:0] state;
 reg [22:0] offset_words;
 reg [21:0] slot_size_chunks;
 assign slot_size_bytes={slot_size_chunks,3'b0};
 reg [31:0] word32;
 reg abort_error, abort_has_reply;
 wire [15:0] mapped_id=host_slot_id-APF_SLOT_BASE;
 wire slot_ok=(host_slot_id>=APF_SLOT_BASE && mapped_id<16'd9);
 wire size_ok=(host_size_bytes[47:25]==0 &&
               host_size_bytes[24:0]!=0 && host_size_bytes[2:0]==0);
 wire write_ok=(host_byte_offset=={7'd0,offset_words,2'b0} &&
                offset_words<{slot_size_chunks,1'b0});
 wire final_word=(offset_words=={slot_size_chunks,1'b0}-23'd1);
 assign host_ready=(state==IDLE && (host_op!=OP_BEGIN || load_ready)) ||
                   ((state==SESSION || state==ACTIVE) && !load_fault);
 assign session_begin=(state==IDLE)&&host_valid&&host_ready&&(host_op==OP_BEGIN);
 assign in_valid=(state==LO || state==HI) && !load_fault;
 assign in_byte_offset={offset_words,(state==HI),1'b0};
 // Loader expects a little-endian HALFWORD. In a big-endian APF word,
 // byte lanes [31:24] and [23:16] are the first and second file bytes.
 wire [31:0] little_word=BRIDGE_LITTLE_ENDIAN ? word32 :
                   {word32[7:0],word32[15:8],word32[23:16],word32[31:24]};
 assign in_word=(state==HI)?little_word[31:16]:little_word[15:0];
 assign slot_end=(state==END_SLOT)&&!load_fault;
 task automatic abort_request(input bit is_error,input bit has_reply);
 begin
  session_abort<=1;abort_error<=is_error;abort_has_reply<=has_reply;
  state<=ABORTING;
 end endtask
 always @(posedge clk) begin
  if(reset) begin
   state<=IDLE;offset_words<=0;word32<=0;slot_id<=0;slot_size_chunks<=0;
   host_done<=0;host_error<=0;session_abort<=0;
   session_commit<=0;slot_begin<=0;asset_auth_ok<=0;abort_error<=0;abort_has_reply<=0;
  end else begin
   host_done<=0;host_error<=0;session_abort<=0;
   session_commit<=0;slot_begin<=0;asset_auth_ok<=0;
   // A memory fault can surface asynchronously to the command sequence.
   // DRAIN_SLOT, LO/HI, OPENING, COMMIT and STARTING own an outstanding reply.
   // SESSION and ACTIVE may have no command pending: report via load_fault.
   if(load_fault && state!=IDLE && state!=ABORTING && state!=STARTING)
    abort_request(1'b1,state!=SESSION && state!=ACTIVE);
   else case(state)
    IDLE:if(host_valid&&host_ready) begin
     if(host_op==OP_BEGIN) state<=STARTING;
     else begin host_done<=1;host_error<=1;end
    end
    // BEGIN is pulsed on the accepted host edge, not one cycle late.
    // Confirm that the loader accepted the session and cleared old faults.
    STARTING:if(load_busy&&!load_fault) begin
     state<=SESSION;host_done<=1;
    end else begin
     abort_request(1'b1,1'b1);
    end
    SESSION:if(host_valid&&host_ready) begin
     case(host_op)
      OP_SLOT:if(slot_ok&&size_ok&&!loaded_slots[mapped_id[3:0]]) begin
       slot_id<=mapped_id[3:0];slot_size_chunks<=host_size_bytes[24:3];
       offset_words<=0;slot_begin<=1;state<=OPENING;
      end else abort_request(1'b1,1'b1);
      OP_COMPLETE:if((&loaded_slots)&&host_auth_ok) begin
       session_commit<=1;asset_auth_ok<=1;state<=COMMIT;
      end else abort_request(1'b1,1'b1);
      OP_ABORT:abort_request(1'b0,1'b1);
      default:abort_request(1'b1,1'b1);
     endcase
    end
    OPENING:if(in_ready) begin state<=ACTIVE;host_done<=1;end
    ACTIVE:if(host_valid&&host_ready) begin
     if(host_op==OP_WRITE&&write_ok) begin word32<=host_wdata;state<=LO;end
     else if(host_op==OP_ABORT) abort_request(1'b0,1'b1);
     else abort_request(1'b1,1'b1);
    end
    LO:if(in_ready) state<=HI;
    HI:if(in_ready) begin
     if(final_word) state<=END_SLOT;
     else begin offset_words<=offset_words+23'd1;state<=ACTIVE;host_done<=1;end
    end
    END_SLOT:state<=DRAIN_SLOT;
    // Last word ACK waits beyond halfword acceptance for the final SDRAM
    // write and loader slot-done. This is also the sole per-slot end.
    DRAIN_SLOT:if(slot_done) begin state<=SESSION;host_done<=1;end
    COMMIT:if(assets_loaded) begin state<=IDLE;host_done<=1;end
    ABORTING:if(!load_busy&&!session_abort) begin
     state<=IDLE;host_done<=abort_has_reply;host_error<=abort_has_reply&&abort_error;
    end
    default:state<=IDLE;
   endcase
  end
 end
endmodule
