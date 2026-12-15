// Generic optional burst read retention between a pulse-request adapter and
// an external four-word-read / single-word-write backend.
// Writes are always forwarded; matching cached lines are invalidated.
// Only clean, acknowledged reads fill a line. No BRAM intended for small SLOTS.
// Common transport reset is required if the backend loses an in-flight request.
module baz_burst_line_retainer #(
 parameter integer SLOT_BITS=2,
 parameter integer INDEX_SHIFT=14,
 parameter bit FAST_MISS=0,
 parameter bit FAST_ACK=0,
 // 1 only when ready means admission; content changes require flush/reset.
 parameter bit READY_IS_ADMISSION=0
)(
 input logic clk,rst,flush,
 input logic u_req,u_write,
 input logic [22:0] u_word_addr,
 input logic [1:0] u_we,
 input logic [15:0] u_wdata,
 output logic u_ready,u_ack,
 output logic [63:0] u_rdata,
 output logic protocol_error,
 input logic d_ready,
 output logic d_req,d_write,
 output logic [22:0] d_word_addr,
 output logic [1:0] d_we,
 output logic [15:0] d_wdata,
 input logic d_ack,
 input logic [63:0] d_rdata
);
 localparam integer SLOTS=1<<SLOT_BITS;
 typedef enum logic [1:0] {IDLE,ISSUE,WAIT_ACK,GAP} state_t;
 state_t state;
 logic [SLOTS-1:0] valid;
 logic [20:0] tag[0:SLOTS-1];
 logic [63:0] line[0:SLOTS-1];
 logic [SLOT_BITS-1:0] slot,chosen_slot;
 logic fill_ok;
 wire invalidate=flush||(!READY_IS_ADMISSION&&!d_ready);
 logic reg_ack;
 logic [63:0] reg_rdata;
 logic held_write;
 logic [22:0] held_addr;
 logic [1:0] held_we;
 logic [15:0] held_wdata;
 wire legal=(!u_write&&u_word_addr[1:0]==0)||(u_write&&u_we!=0);
 wire hit=!u_write&&valid[slot]&&tag[slot]==u_word_addr[22:2];
 // Combinational fast paths require synchronous, settled ready/ACK/data.
 wire direct_issue=FAST_MISS&&u_req&&u_ready&&legal&&!hit;
 wire direct_ack=FAST_ACK&&state==WAIT_ACK&&d_ack&&!rst;
 assign d_write=direct_issue?u_write:held_write;
 assign d_word_addr=direct_issue?u_word_addr:held_addr;
 assign d_we=direct_issue?u_we:held_we;
 assign d_wdata=direct_issue?u_wdata:held_wdata;
 assign u_ack=reg_ack||direct_ack;
 assign u_rdata=direct_ack?(held_write?64'd0:d_rdata):reg_rdata;
 assign slot=u_word_addr[INDEX_SHIFT+:SLOT_BITS];
 assign u_ready=state==IDLE&&d_ready&&!d_ack&&!flush&&!rst;
 assign d_req=direct_issue||(state==ISSUE&&d_ready&&!d_ack&&!flush&&!rst);
 always_ff @(posedge clk) begin
  if(rst) begin
   state<=IDLE;valid<='0;reg_ack<=0;reg_rdata<=0;
   protocol_error<=0;chosen_slot<=0;fill_ok<=0;
   held_write<=0;held_addr<=0;held_we<=0;held_wdata<=0;
  end else begin
   reg_ack<=0;
   if(invalidate) begin valid<='0;fill_ok<=0;end
   if(u_req&&!u_ready) protocol_error<=1;
   case(state)
    IDLE:if(u_req&&u_ready) begin
     if((!u_write&&u_word_addr[1:0]!=0)||(u_write&&u_we==0)) begin
      protocol_error<=1;reg_rdata<=64'hffffffffffffffff;reg_ack<=1;state<=GAP;
     end else if(!u_write&&valid[slot]&&tag[slot]==u_word_addr[22:2]) begin
      reg_rdata<=line[slot];reg_ack<=1;state<=GAP;
     end else begin
      if(u_write&&valid[slot]&&tag[slot]==u_word_addr[22:2])valid[slot]<=0;
      chosen_slot<=slot;fill_ok<=!u_write;
      held_write<=u_write;held_addr<=u_word_addr;
      held_we<=u_we;held_wdata<=u_wdata;state<=FAST_MISS?WAIT_ACK:ISSUE;
     end
    end
    ISSUE:if(d_req) state<=WAIT_ACK;
    WAIT_ACK:if(d_ack) begin
     reg_rdata<=held_write?64'd0:d_rdata;reg_ack<=!FAST_ACK;
     if(fill_ok&&!held_write&&!invalidate) begin
      valid[chosen_slot]<=1;tag[chosen_slot]<=held_addr[22:2];line[chosen_slot]<=d_rdata;
     end
     state<=GAP;
    end
    GAP:if(!d_ack)state<=IDLE;
    default:state<=IDLE;
   endcase
  end
 end
 // INDEX_SHIFT must select line-address bits, never the intra-line lane.
 initial begin
  if(SLOT_BITS<1||SLOT_BITS>4||INDEX_SHIFT<2||INDEX_SHIFT+SLOT_BITS>23)
   $fatal(1,"invalid cache geometry");
 end
endmodule
