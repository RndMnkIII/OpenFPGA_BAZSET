// Generic immutable 16-bit direct-mapped eight-word cache.
// Same held-request and reset/flush/drain contract as B31. Full caller
// word-address identity is preserved by compact tag plus physical slot.
module b43_immutable_word_cache8 #(
 parameter integer TAG_W=18,
 parameter integer INDEX_SHIFT=0
)(
 input logic clk,rst,flush,u_req,
 input logic [TAG_W-1:0] u_addr,
 output logic u_ack,
 output logic [15:0] u_rdata,
 output logic d_req,
 output logic [TAG_W-1:0] d_addr,
 input logic d_ack,
 input logic [15:0] d_rdata
);
 typedef enum logic [1:0] {IDLE,MISS,RESP,GAP} state_t;
 state_t state;
 logic [7:0] valid;
 logic [TAG_W-4:0] tag[0:7];
 logic [15:0] data[0:7];
 logic [TAG_W-1:0] held_addr;
 logic [15:0] response;
 logic fill_ok,abandoned;
 wire [2:0] slot=u_addr[INDEX_SHIFT+:3];
 wire [2:0] held_slot=held_addr[INDEX_SHIFT+:3];
 function automatic logic [TAG_W-4:0] compact_tag(input logic [TAG_W-1:0] a);
  for(integer i=0;i<TAG_W-3;i=i+1)
   compact_tag[i]=a[i+((i>=INDEX_SHIFT)?3:0)];
 endfunction
 wire hit=valid[slot]&&tag[slot]==compact_tag(u_addr);
 assign u_ack=state==RESP&&!rst;
 assign u_rdata=response;
 assign d_req=state==MISS&&!rst;
 assign d_addr=held_addr;
 always_ff @(posedge clk)begin
  if(rst)begin
   state<=IDLE;valid<=0;fill_ok<=0;abandoned<=0;
   held_addr<=0;response<=0;
  end else begin
   if(flush)begin valid<=0;fill_ok<=0;end
   case(state)
    IDLE:if(u_req&&!flush&&!d_ack)begin
     if(hit)begin response<=data[slot];state<=RESP;end
     else begin held_addr<=u_addr;fill_ok<=1;abandoned<=0;state<=MISS;end
    end
    MISS:begin
     if(!u_req)begin abandoned<=1;fill_ok<=0;end
     if(d_ack)begin
      if(fill_ok&&!flush&&!abandoned&&u_req)begin
       valid[held_slot]<=1;tag[held_slot]<=compact_tag(held_addr);data[held_slot]<=d_rdata;
      end
      response<=d_rdata;
      if(!abandoned&&u_req)state<=RESP;
      else state<=GAP;
     end
    end
    RESP:if(!u_req)state<=GAP;
    GAP:if(!d_ack)state<=IDLE;
    default:state<=IDLE;
   endcase
  end
 end
 initial if(TAG_W<4||INDEX_SHIFT<0||INDEX_SHIFT+3>TAG_W)
  $fatal(1,"invalid direct-cache geometry");
endmodule
