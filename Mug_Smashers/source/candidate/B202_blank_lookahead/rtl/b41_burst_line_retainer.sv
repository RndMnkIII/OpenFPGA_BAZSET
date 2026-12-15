// Generic parameterized fully associative BL4 retention.
// One pulse accepted only on u_ready; pulse falling is not cancellation.
// Already-admitted requests drain on flush (invalidate + poison fill).
// Common reset resets both endpoints. No speculative reads, write-through
// masked single words invalidate only their exact aligned line.
// d_ready is admission by default, not content validity. In legacy-valid
// mode its deassertion invalidates contents and poisons outstanding fills.
module b41_burst_line_retainer #(
 parameter integer LINES=2,
 parameter bit READY_IS_ADMISSION=1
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
 typedef enum logic [1:0] {IDLE,WAIT_ACK,GAP} state_t;
 state_t state;
 logic [LINES-1:0] valid;
 logic [20:0] tag[0:LINES-1];
 logic [63:0] payload[0:LINES-1];
 logic [20:0] held_tag;
 logic held_write,fill_ok;
 logic reg_ack;
 logic [63:0] reg_rdata;
 logic hit;
 // Exact tags, first invalid then round-robin replacement.
 localparam integer SW=LINES<=1?1:$clog2(LINES);
 logic [SW-1:0] hit_slot,victim,held_slot,next_victim;
 logic found_invalid;
 wire invalidate=flush||(!READY_IS_ADMISSION&&!d_ready);
 wire legal=(!u_write&&u_word_addr[1:0]==0)||(u_write&&u_we!=0);
 always_comb begin
  hit=0;hit_slot=0;victim=next_victim;found_invalid=0;
  for(integer i=0;i<LINES;i=i+1)begin
   if(valid[i]&&tag[i]==u_word_addr[22:2])begin hit=1;hit_slot=SW'(i);end
   if(!found_invalid&&!valid[i])begin victim=SW'(i);found_invalid=1;end
  end
 end
 assign u_ready=state==IDLE&&d_ready&&!d_ack&&!flush&&!rst;
 wire direct_issue=u_req&&u_ready&&legal&&(u_write||!hit);
 assign d_req=direct_issue;
 assign d_write=u_write;
 assign d_word_addr=u_word_addr;
 assign d_we=u_we;
 assign d_wdata=u_wdata;
 // Registered backend acknowledgement is consumed at the next edge.
 // GAP prohibits new ownership until a stale downstream ACK has fallen.
 wire direct_ack=state==WAIT_ACK&&d_ack&&!rst;
 assign u_ack=(reg_ack||direct_ack)&&!rst;
 assign u_rdata=direct_ack?(held_write?64'd0:d_rdata):reg_rdata;
 always_ff @(posedge clk)begin
  if(rst)begin
   state<=IDLE;valid<='0;next_victim<=0;held_slot<=0;held_tag<=0;
   held_write<=0;fill_ok<=0;reg_ack<=0;reg_rdata<=0;protocol_error<=0;
  end else begin
   reg_ack<=0;
   if(invalidate)begin valid<='0;fill_ok<=0;end
   if(u_req&&!u_ready)protocol_error<=1;
   case(state)
    IDLE:if(u_req&&u_ready)begin
     if(!legal)begin
      protocol_error<=1;reg_rdata<=64'hffffffffffffffff;reg_ack<=1;state<=GAP;
     end else if(!u_write&&hit)begin
      reg_rdata<=payload[hit_slot];reg_ack<=1;state<=GAP;
     end else begin
      // Direct issue is guaranteed on this edge; controls belong to
      // downstream after sampling. No deferred issue can deadlock flush.
      if(u_write)
       for(integer i=0;i<LINES;i=i+1)
        if(valid[i]&&tag[i]==u_word_addr[22:2])valid[i]<=0;
      held_slot<=victim;held_tag<=u_word_addr[22:2];held_write<=u_write;
      fill_ok<=!u_write;state<=WAIT_ACK;
     end
    end
    WAIT_ACK:if(d_ack)begin
     reg_rdata<=held_write?64'd0:d_rdata;
     if(fill_ok&&!held_write&&!invalidate)begin
      valid[held_slot]<=1;tag[held_slot]<=held_tag;
      payload[held_slot]<=d_rdata;next_victim<=held_slot==SW'(LINES-1)?SW'(0):held_slot+SW'(1);
     end
     state<=GAP;
    end
    GAP:if(!d_ack)state<=IDLE;
    default:state<=IDLE;
   endcase
  end
 end
 initial if(LINES<1||LINES>8)$fatal(1,"B41 requires 1 to 8 lines");
endmodule
