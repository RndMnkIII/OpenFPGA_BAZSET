// U73 ISOLATED EXPERIMENTAL CANDIDATE. Not wired into a MiSTer top or release.
// All request/profile/epoch inputs MUST be synchronized to clk96 before entry.
// Port9 must return exactly one ACK per accepted read, or provide a verified flush.
// No timeout can safely reassign an outstanding SDRAM response.
`timescale 1ns/1ps
`default_nettype none
module kaneko_unified_port9_epoch_guard #(parameter integer AW=25)(
 input wire clk96,input wire reset,input wire rom_loaded,
 input wire [7:0] game_id,input wire [15:0] rom_epoch,
 input wire calc3_req,input wire [AW:1] calc3_word_addr,
 output reg calc3_ack=0,output reg [63:0] calc3_data=0,
 input wire gp2_req,input wire [26:0] gp2_byte_addr_aligned,
 output reg gp2_ack=0,output reg [63:0] gp2_data=0,
 output wire port9_req,output wire [AW:1] port9_word_addr,
 input wire port9_ack,input wire [63:0] port9_data,
 output wire illegal_both_owners,output wire invalid_gp2_addr,
 output wire pending
);
 localparam [1:0] IDLE=0, WAIT_ACK=1, WAIT_RELEASE=2;
 reg [1:0] state=IDLE;
 reg owner_gp2=0, canceled=0;
 reg [7:0] owner_game=0;
 reg [15:0] owner_epoch=0;
 reg [AW:1] owner_addr=0;
 wire is_calc3=(game_id>=8'h10 && game_id<=8'h12);
 wire is_gp2=(game_id==8'h40);
 // The board game profile selects just one legal OWNER, but both request
// wires may simultaneously be high at a game transition or a faulty CDC
// boundary. The old U73 is_calc3 && is_gp2 expression was ALWAYS false.
assign illegal_both_owners=rom_loaded && !reset && calc3_req && gp2_req;
 wire gp_addr_good=!gp2_byte_addr_aligned[26] &&
                  gp2_byte_addr_aligned[2:0]==3'b000;
 wire can_calc=rom_loaded && !reset && is_calc3 && calc3_req && !illegal_both_owners;
 wire can_gp=rom_loaded && !reset && is_gp2 && gp2_req && gp_addr_good && !illegal_both_owners;
 assign invalid_gp2_addr=rom_loaded && !reset && is_gp2 && gp2_req && !gp_addr_good;
 wire [AW:1] gp_word_addr=gp2_byte_addr_aligned[AW:1];
 wire owner_request_matches=owner_gp2 ?
       (can_gp && gp_word_addr==owner_addr) :
       (can_calc && calc3_word_addr==owner_addr);
 wire same_transaction=owner_request_matches &&
       game_id==owner_game && rom_epoch==owner_epoch;
 assign port9_req=(state==WAIT_ACK);
 assign port9_word_addr=owner_addr;
 assign pending=(state!=IDLE);
 // Reset/unload/game-switch cancels the CLIENT, not the physical SDRAM beat.
 // We never drop a live beat or assign a new owner until its ACK is drained.
 always @(posedge clk96) begin
   calc3_ack<=0;
   gp2_ack<=0;
   case(state)
     IDLE: if(!port9_ack && !reset && rom_loaded &&
               (can_calc || can_gp)) begin
       owner_gp2<=can_gp;
       owner_game<=game_id;
       owner_epoch<=rom_epoch;
       owner_addr<=can_gp?gp_word_addr:calc3_word_addr;
       canceled<=0;
       state<=WAIT_ACK;
     end
     WAIT_ACK: begin
       if(!same_transaction) canceled<=1;
       if(port9_ack) begin
         if(!canceled && same_transaction) begin
           if(owner_gp2) begin gp2_ack<=1;gp2_data<=port9_data;end
           else begin calc3_ack<=1;calc3_data<=port9_data;end
         end
         state<=WAIT_RELEASE;
       end
     end
     WAIT_RELEASE: begin
       // Keep ACK-low guard and require original request to withdraw.
       // A changed/invalidated owner is already logically withdrawn.
       if(!port9_ack && (!same_transaction || canceled)) state<=IDLE;
     end
     default: state<=IDLE;
   endcase
 end
endmodule
`default_nettype wire
