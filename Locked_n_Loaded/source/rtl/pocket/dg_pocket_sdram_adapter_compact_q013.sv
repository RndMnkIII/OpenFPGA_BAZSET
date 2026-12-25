// Adapter from Pocket memory bank held requests to GP2 P012 mobile SDRAM
// controller's native aligned 4-word read / single-word masked write port.
// One native burst per aligned line, two only on unaligned crossing. Uses
// single-word writes to preserve exact byte enables. Donor ACK must drop
// between requests. Clock must be same 96MHz domain as donor port.
// Q013 Pocket-specific held-register reuse. The normal bank CDC request_hold
// remains the source of the immutable payload until this adapter completes.
// The donor's single used port holds its p_dout until the next completed read,
// and only this adapter can issue that read. COPY therefore reads p_dout directly.
// Keep all native request/ACK cycles and all response data at every edge exact.
module dg_pocket_sdram_adapter #(parameter integer PREVALID=0, parameter integer NATIVE_HELD_DATA=0)(
 input wire clk,cold_reset,initialized,
 input wire req,write,
 input wire [24:0] addr,
 input wire [2:0] words,
 input wire [63:0] wdata,
 input wire [7:0] mask,
 output reg done,fault,
 output reg [63:0] rdata,
 output wire native_req,native_write,
 output wire [24:0] native_addr,
 output wire [15:0] native_wdata,
 output wire [1:0] native_be,
 input wire native_ack,
 input wire [63:0] native_rdata,
 input wire request_prevalid
);
 localparam IDLE=3'd0,ISSUE=3'd1,BACK=3'd2,DROP=3'd3,
            COPY=3'd4,ADVANCE=3'd5,WAIT_DROP=3'd6;
 reg [2:0] state;
 reg [24:0] current;
 reg [2:0] size;
 reg [1:0] lane;
 reg saved_write;
 // Q152: single-native-burst reads return on the ACK edge, not after
 // ACK drop and serial word copying. Preserve old crossing/write path.
 // One coherent last-quad latch reuses physically fetched adjacent halves.
 reg last_valid;
 reg [22:0] last_tag;
 // Q165: the exclusive native held-read port already stores the full
 // quad. Keep a private copy only for generic adapters that do not
 // guarantee that port-data lifetime. Never consume it while a native
 // transfer is active; cache hits remain IDLE-only after ACK drop.
 wire [63:0] cached_quad;
 wire [22:0] cached_tag;
 generate if(NATIVE_HELD_DATA!=0) begin:held_native
  assign cached_quad=native_rdata;
  // In native mode valid idle data belongs to current, which is unchanged
  // by cache hits/invalid requests. Writes and crossing misses invalidate it.
  assign cached_tag=current[24:2];
 end else begin:private_quad
  reg [63:0] last_quad;
  assign cached_quad=last_quad;
  assign cached_tag=last_tag;
  always @(posedge clk) begin
   if(cold_reset)last_quad<=0;
   else if(state==BACK&&native_ack&&!saved_write&&lane==0&&first_quad_single)last_quad<=native_rdata;
  end
 end endgenerate
 // Q157: exact 32-case Boolean form of offset+length <= 4.
 function automatic quad_single(input [1:0] a,input [2:0] n);
  quad_single=n[2]?!(|{n[1:0],a}):(!n[1]||!a[1]||(!n[0]&&!a[0]));
 endfunction
 wire request_single=quad_single(addr[1:0],words);
 reg first_quad_single;
 function automatic [63:0] select_quad(input [63:0] q,input [1:0] start,input [2:0] n);
  reg [63:0] shifted;
  begin
   case(start)
    0:shifted=q;
    1:shifted={16'b0,q[63:16]};
    2:shifted={32'b0,q[63:32]};
    default:shifted={48'b0,q[63:48]};
   endcase
   case(n)
    1:select_quad={48'b0,shifted[15:0]};
    2:select_quad={32'b0,shifted[31:0]};
    default:select_quad=shifted;
   endcase
  end
 endfunction
 // Exactly equivalent terminal window checks for legal 1/2/4 sizes.
 wire too_far=(words==2&&(&addr)) ||
              (words==4&&(&addr[24:2])&&(|addr[1:0]));
 // Q090: use the bank-clock registered validity from the existing bundled CDC.
 // Legacy standalone users retain their local check when PREVALID=0.
 wire valid_request=(PREVALID!=0)?request_prevalid:((words==1||words==2||words==4)&&!too_far);
 wire [1:0] lane_mask=mask[lane*2+:2];
 assign native_req=state==BACK&&!cold_reset;
 assign native_write=saved_write;
 assign native_addr=saved_write?current:{current[24:2],2'b0};
 assign native_wdata=wdata[lane*16+:16];
 assign native_be=saved_write?lane_mask:2'b11;
 always @(posedge clk)begin
  if(cold_reset)begin
   state<=IDLE;current<=0;size<=0;lane<=0;saved_write<=0;first_quad_single<=0;
   done<=0;fault<=0;rdata<=0;last_valid<=0;last_tag<=0;
  end else case(state)
   IDLE:if(req&&initialized)begin
    if(!valid_request)begin done<=1;fault<=1;rdata<=0;state<=WAIT_DROP;end
    else if(!write&&request_single&&last_valid&&cached_tag==addr[24:2])begin
     rdata<=select_quad(cached_quad,addr[1:0],words);fault<=0;done<=1;state<=WAIT_DROP;
    end else begin current<=addr;size<=words;lane<=0;saved_write<=write;first_quad_single<=request_single;
     // Any admitted write invalidates reuse, including masked writes.
     // A crossing read overwrites the native output in two pieces; the
     // generic private-copy profile still preserves its old cached quad.
     // Native-held cache invalidates on any crossing miss, and its
     // original COPY/DROP/ISSUE data path remains exactly unchanged.
     if(write||(NATIVE_HELD_DATA!=0&&!request_single))last_valid<=0;
     rdata<=0;fault<=0;
     // Q153 read admission: payload and native request launch from the same
     // bank-clock edge; only bypass ISSUE when old ACK is already low.
     if(!write&&!native_ack)state<=BACK;else state<=ISSUE;end
   end
   ISSUE:if(saved_write&&lane_mask==0)state<=ADVANCE;
         else if(!native_ack)state<=BACK;
   BACK:if(native_ack)begin
    if(!saved_write&&lane==0&&first_quad_single)begin
     last_tag<=current[24:2];last_valid<=1;
     rdata<=select_quad(native_rdata,current[1:0],size);
     done<=1;state<=WAIT_DROP;
    end else state<=DROP;
   end
   DROP:if(!native_ack)state<=saved_write?ADVANCE:COPY;
   COPY:begin
    rdata[lane*16+:16]<=native_rdata[current[1:0]*16+:16];
    if(({1'b0,lane}+3'd1)==size)begin done<=1;state<=WAIT_DROP;end
    else begin lane<=lane+1'b1;current<=current+1'b1;if(current[1:0]==3)state<=ISSUE;end
   end
   ADVANCE:if(({1'b0,lane}+3'd1)==size)begin done<=1;state<=WAIT_DROP;end
           else begin lane<=lane+1'b1;current<=current+1'b1;state<=ISSUE;end
   WAIT_DROP:if(!req&&!native_ack)begin done<=0;fault<=0;state<=IDLE;end
   default:state<=IDLE;
  endcase
 end
endmodule
