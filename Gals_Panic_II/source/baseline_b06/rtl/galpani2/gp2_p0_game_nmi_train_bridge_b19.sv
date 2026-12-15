// GP2 B16 SOURCE ONLY: joins B13 old/NMI1 fair arbiter to
// B15 physical owner/ROM train handoff. No selected FPGA wiring.
// Required external contract: owner_ready after real SDRAM init;
// owner_epoch_invalidated ONLY after all old SDRAM requests and
// return ACKs have been invalidated by actual controller reset.
module gp2_p0_game_nmi_train_bridge_b19(
 input wire clk,game_reset,game_eligible,train_eligible,
 input wire owner_ready,owner_epoch_invalidated,
 input wire old_req,old_we,input wire[25:1]old_addr,
 input wire[15:0]old_din,input wire[1:0]old_be,
 output wire old_ack,output wire[63:0]old_dout,
 input wire n_req,n_we,input wire[25:1]n_addr,
 input wire[15:0]n_din,input wire[1:0]n_be,
 output wire n_ack,output wire[63:0]n_dout,
 input wire train_req,input wire[25:1]train_addr,
 output wire train_ack,output wire[63:0]train_dout,
 output wire p0_fence_busy,
 output wire p_req,p_we,output wire[25:1]p_addr,
 output wire[15:0]p_din,output wire[1:0]p_be,
 input wire p_ack,input wire[63:0]p_dout,
 output wire p_commit_write,output wire[25:1]p_commit_addr,
 output wire[15:0]p_commit_data,output wire[1:0]p_commit_be
);
wire game_req,game_we,game_ack;
wire[25:1]game_addr;
wire[15:0]game_din;
wire[1:0]game_be;
wire[63:0]game_dout;
wire handoff_busy;
// Include B13's one-cycle-early commitment, before handoff capture.
assign p0_fence_busy=game_req||handoff_busy;
gp2_p0_existing_vs_nmi1_fair u_b13(
 .clk(clk),.reset(game_reset),
 .old_req(old_req),.old_we(old_we),.old_addr(old_addr),
 .old_din(old_din),.old_be(old_be),.old_ack(old_ack),.old_dout(old_dout),
 .n_req(n_req),.n_we(n_we),.n_addr(n_addr),
 .n_din(n_din),.n_be(n_be),.n_ack(n_ack),.n_dout(n_dout),
 .p_req(game_req),.p_we(game_we),.p_addr(game_addr),
 .p_din(game_din),.p_be(game_be),
 .p_ack(game_ack),.p_dout(game_dout),
 .p_owner_epoch_idle(owner_epoch_invalidated)
);
gp2_p0_game_train_handoff_b19 u_b15(
 .handoff_busy(handoff_busy),
 .clk(clk),.game_eligible(game_eligible),.train_eligible(train_eligible),
 .owner_ready(owner_ready),.owner_epoch_invalidated(owner_epoch_invalidated),
 .game_req(game_req),.game_we(game_we),.game_addr(game_addr),
 .game_din(game_din),.game_be(game_be),
 .game_ack(game_ack),.game_dout(game_dout),
 .train_req(train_req),.train_addr(train_addr),
 .train_ack(train_ack),.train_dout(train_dout),
 .p_req(p_req),.p_we(p_we),.p_addr(p_addr),
 .p_din(p_din),.p_be(p_be),
 .p_ack(p_ack),.p_dout(p_dout),
 .p_commit_write(p_commit_write),.p_commit_addr(p_commit_addr),
 .p_commit_data(p_commit_data),.p_commit_be(p_commit_be)
);
endmodule
