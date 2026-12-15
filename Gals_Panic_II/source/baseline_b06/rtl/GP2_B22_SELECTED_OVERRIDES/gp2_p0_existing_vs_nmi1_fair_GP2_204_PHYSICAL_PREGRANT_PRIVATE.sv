// B13 source-only: protect real physical SDRAM port0 through game reset.
// Owner reset is independent of the controller rst_n=pll_locked.
// A handshake abort is permitted ONLY after the controller explicitly
// invalidates outstanding transactions and guarantees no stale ACK.
// This is NOT in selected files.qip, and no fake protection ACK is emitted.
module gp2_p0_existing_vs_nmi1_fair(
 input wire clk,reset,
 input wire old_req,old_we,input wire[25:1]old_addr,
 input wire[15:0]old_din,input wire[1:0]old_be,
 output wire old_ack,output wire[63:0]old_dout,
 input wire n_req,n_we,input wire[25:1]n_addr,
 input wire[15:0]n_din,input wire[1:0]n_be,
 output wire n_ack,output wire[63:0]n_dout,
 output wire p_req,p_we,output wire[25:1]p_addr,
 output wire[15:0]p_din,output wire[1:0]p_be,
 input wire p_ack,input wire[63:0]p_dout,
 // Not connected in production; owner must supply genuine epoch-idle proof.
 input wire p_owner_epoch_idle
);
localparam[1:0] IDLE=0,EXEC=1,ACK_WAIT_CLIENT=2,ACK_WAIT_PHY=3;
reg[1:0]state=IDLE;
reg choose_n=0,last_n=0,aborting=0;
reg held_we=0;
reg[25:1] held_addr=0;
reg[15:0] held_din=0;
reg[1:0] held_be=0;
wire owner_req=choose_n?n_req:old_req;
// GP2-204 SOURCE-ONLY: the existing B13 client AS/valid request is
// already stable in the same 48MHz domain. During B13 IDLE, present
// its *chosen* address/data/byte lanes to B15 one clock earlier.
// At the SAME rising edge, original B13 registers capture identical
// held addr/data/we/be/round-robin choice and transition IDLE->EXEC.
// Once physical request has started, state==EXEC retains the ORIGINAL
// unconditional p_req/held values across cancelled owner requests.
// Physical ACK still travels through original B15/SDRAM, no fake ACK.
wire g204_direct=(state==IDLE) && !reset && !p_ack &&
 (old_req||n_req);
wire g204_early_choose_n=n_req && (!old_req || !last_n);
assign p_req=(state==EXEC) || (state==ACK_WAIT_CLIENT && owner_req) ||
 g204_direct;
assign p_we=g204_direct ? (g204_early_choose_n?n_we:old_we):held_we;
assign p_addr=g204_direct ? (g204_early_choose_n?n_addr:old_addr):held_addr;
assign p_din=g204_direct ? (g204_early_choose_n?n_din:old_din):held_din;
assign p_be=g204_direct ? (g204_early_choose_n?n_be:old_be):held_be;
// Game reset and cancellation invalidate the client even if physical
// ACK arrives during the reset cycle. Drain without forwarding an ACK.
wire client_ack_allowed=!reset&&!aborting&&owner_req;
assign old_ack=(state==EXEC||state==ACK_WAIT_CLIENT)&&
                !choose_n&&p_ack&&client_ack_allowed;
assign n_ack=(state==EXEC||state==ACK_WAIT_CLIENT)&&
              choose_n&&p_ack&&client_ack_allowed;
assign old_dout=p_dout;
assign n_dout=p_dout;
always @(posedge clk)begin
 case(state)
 IDLE:begin
  if(reset)begin last_n<=0;choose_n<=0;aborting<=0;end
  else if(!p_ack&&(old_req||n_req))begin
   choose_n<=n_req&&(!old_req||!last_n);
   if(n_req&&(!old_req||!last_n))begin
    held_we<=n_we;held_addr<=n_addr;held_din<=n_din;held_be<=n_be;
   end else begin
    held_we<=old_we;held_addr<=old_addr;held_din<=old_din;held_be<=old_be;
   end
   aborting<=0;
   state<=EXEC;
  end
 end
 EXEC:begin
  if(reset||!owner_req)aborting<=1;
  if((reset||aborting||!owner_req)&&p_owner_epoch_idle&&!p_ack)begin
   // Controller explicitly proved no old ACK can ever arrive.
   state<=IDLE;aborting<=0;
  end else if(p_ack)begin
   if(reset||aborting||!owner_req)state<=ACK_WAIT_PHY;
   else state<=ACK_WAIT_CLIENT;
  end
 end
 ACK_WAIT_CLIENT:if(reset||!owner_req)begin
  last_n<=choose_n;
  if(reset)aborting<=1;
  state<=ACK_WAIT_PHY;
 end
 ACK_WAIT_PHY:if(!p_ack)begin
  state<=IDLE;
  aborting<=0;
 end
 default:state<=IDLE;
 endcase
end
endmodule
