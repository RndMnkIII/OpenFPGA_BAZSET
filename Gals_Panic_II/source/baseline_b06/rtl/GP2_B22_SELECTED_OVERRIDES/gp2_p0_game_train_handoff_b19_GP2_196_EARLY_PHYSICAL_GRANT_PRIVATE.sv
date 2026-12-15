// GP2 B16 SOURCE-ONLY: physical Port0 game vs ROM train handshake.
// This module is never enabled in files.qip until controller epoch proof.
// "owner_epoch_invalidated" must mean the *real SDRAM controller* has
// discarded all prior transactions AND guarantees no delayed ACK.
// It is NOT allowed to be an arbitrary reset pulse or a timeout.
module gp2_p0_game_train_handoff_b19(
 input wire clk,
 input wire game_eligible, train_eligible,
 input wire owner_ready, owner_epoch_invalidated,
 input wire game_req,game_we,
 input wire[25:1]game_addr,
 input wire[15:0]game_din,input wire[1:0]game_be,
 output wire handoff_busy,
 output wire game_ack,output wire[63:0]game_dout,
 input wire train_req,input wire[25:1]train_addr,
 output wire train_ack,output wire[63:0]train_dout,
 output wire p_req,p_we,output wire[25:1]p_addr,
 output wire[15:0]p_din,output wire[1:0]p_be,
 input wire p_ack,input wire[63:0]p_dout,
 output wire p_commit_write,output wire[25:1]p_commit_addr,
 output wire[15:0]p_commit_data,output wire[1:0]p_commit_be
);
localparam [1:0]IDLE=0,WAIT_ACK=1,WAIT_CLIENT_DROP=2;
reg [1:0]state=IDLE;
assign handoff_busy=(state!=IDLE);
reg selected_train=0,held_we=0;
reg[25:1]held_addr=0;
reg[15:0]held_din=0;
reg[1:0]held_be=0;
wire selected_req=selected_train?train_req:game_req;
wire real_ack=(state==WAIT_ACK)&&p_ack&&!owner_epoch_invalidated;
// Never present an old physical ACK as success to a newly reset client.
// Internal real physical completion travels to B13, including on
// game-reset cancel; B13 separately blocks stale CPU/NMI ACK to clients.
// Suppressing this ACK *here* deadlocked B13 EXEC and B15 WAIT_CLIENT_DROP.
assign game_ack=real_ack&&!selected_train;
assign train_ack=real_ack&&selected_train&&train_eligible&&train_req;
assign game_dout=p_dout;
assign train_dout=p_dout;
// GP2-196 PRIVATE: physically present the already B13-committed stable
// transaction in B15 IDLE's LAST cycle instead of inserting another
// idle SDRAM-controller request cycle. The same active posedge latches
// the *exact* address/data/be into B15's original WAIT_ACK registers.
// The real 96MHz physical controller must STILL complete before any
// ACK can reach the CPU; no posted/early/fake ACK is emitted.
wire g196_direct_game=(state==IDLE)&&owner_ready&&
 !owner_epoch_invalidated&&!p_ack&&game_req;
wire g196_direct_train=(state==IDLE)&&owner_ready&&
 !owner_epoch_invalidated&&!p_ack&&!game_req&&
 train_eligible&&train_req&&!game_eligible;
assign p_req=(state==WAIT_ACK)||g196_direct_game||g196_direct_train;
// M2716: payload selection does not need late admission inputs.
 // In IDLE without p_req the payload is unobservable by the controller.
 // Preserve the exact original request gate, ACK, held payload and state.
 wire payload_game=(state==IDLE)&&game_req;
 wire payload_train=(state==IDLE)&&!game_req&&train_req;
 assign p_we=payload_game?game_we:
            payload_train?1'b0:held_we;
 assign p_addr=payload_game?game_addr:
             payload_train?train_addr:held_addr;
 assign p_din=payload_game?game_din:
            payload_train?16'd0:held_din;
 assign p_be=payload_game?game_be:
           payload_train?2'b11:held_be;
// M2655: completed transaction observer, independent of early request mux.
 // Physical ACK and original state still required, no posted write.
 assign p_commit_write=(state==WAIT_ACK)&&held_we&&p_ack;
 assign p_commit_addr=held_addr;
 assign p_commit_data=held_din;
 assign p_commit_be=held_be;
always @(posedge clk)begin
 case(state)
 IDLE:begin
  if(owner_ready&&!owner_epoch_invalidated&&!p_ack)begin
   // Game arbiter already accepted this request a cycle earlier.
   // Its asserted game_req is a transaction commitment, even if
   // eligibility has since dropped because game reset/download began.
   if(game_req)begin
    selected_train<=0;
    held_we<=game_we;held_addr<=game_addr;
    held_din<=game_din;held_be<=game_be;
    state<=WAIT_ACK;
   end else if(train_eligible&&train_req&&!game_eligible)begin
    selected_train<=1;
    held_we<=0;held_addr<=train_addr;
    held_din<=0;held_be<=2'b11;
    state<=WAIT_ACK;
   end
  end
 end
 WAIT_ACK:begin
  if(owner_epoch_invalidated&&!p_ack)
   state<=WAIT_CLIENT_DROP;
  else if(p_ack)
   state<=WAIT_CLIENT_DROP;
 end
 WAIT_CLIENT_DROP:if(!p_ack&&!selected_req)
  state<=IDLE;
 default:state<=IDLE;
 endcase
end
endmodule
