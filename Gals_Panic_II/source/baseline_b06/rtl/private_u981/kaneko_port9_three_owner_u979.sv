// PRIVATE U979 candidate; no integration or release. All inputs synchronous to clk96.
// Physical SDRAM ACK must correspond to exactly one accepted request.
// Owner/profile/epoch transitions invalidate delivery but NEVER abandon a live beat.
`timescale 1ns/1ps
`default_nettype none
module kaneko_port9_three_owner_u979 #(parameter integer AW=25)(
 input wire clk96, reset, rom_loaded,
 input wire [7:0] game_id, input wire [15:0] rom_epoch,
 input wire calc3_req, input wire [AW:1] calc3_word_addr,
 output reg calc3_ack=0, output reg [63:0] calc3_data=0,
 input wire gp2_req, input wire [26:0] gp2_byte_addr_aligned,
 output reg gp2_ack=0, output reg [63:0] gp2_data=0,
 input wire family_req, input wire [AW:1] family_word_addr,
 output reg family_ack=0, output reg [63:0] family_data=0,
 output wire port9_req, output wire [AW:1] port9_word_addr,
 input wire port9_ack, input wire [63:0] port9_data,
 output wire illegal_multiple_owners, output wire invalid_gp2_addr,
 output wire pending
);
 localparam [1:0] IDLE=0, WAIT_ACK=1, WAIT_RELEASE=2;
 localparam [1:0] OWN_CALC3=0, OWN_GP2=1, OWN_FAMILY=2;
 reg [1:0] state=IDLE, owner=OWN_CALC3;
 reg canceled=0;
 reg [7:0] owner_game=0;
 reg [15:0] owner_epoch=0;
 reg [AW:1] owner_addr=0;
 wire is_calc3=(game_id>=8'h10 && game_id<=8'h12);
 wire is_gp2=(game_id==8'h40 || game_id==8'h41 || game_id==8'h42);
 wire is_family=(game_id>=8'h30 && game_id<=8'h35);
 assign illegal_multiple_owners=rom_loaded && !reset &&
   ((calc3_req && gp2_req) || (calc3_req && family_req) ||
    (gp2_req && family_req));
 wire gp_addr_good=!gp2_byte_addr_aligned[26] &&
                   gp2_byte_addr_aligned[2:0]==3'b000;
 assign invalid_gp2_addr=rom_loaded && !reset && is_gp2 &&
                          gp2_req && !gp_addr_good;
 wire can_calc=rom_loaded && !reset && is_calc3 && calc3_req &&
               !illegal_multiple_owners;
 wire can_gp=rom_loaded && !reset && is_gp2 && gp2_req &&
             gp_addr_good && !illegal_multiple_owners;
 wire can_family=rom_loaded && !reset && is_family && family_req &&
                 !illegal_multiple_owners;
 wire [AW:1] gp_word_addr=gp2_byte_addr_aligned[AW:1];
 wire matching_req=(owner==OWN_GP2) ?
      (can_gp && gp_word_addr==owner_addr) :
      ((owner==OWN_FAMILY) ?
        (can_family && family_word_addr==owner_addr) :
        (can_calc && calc3_word_addr==owner_addr));
 wire same_transaction=matching_req &&
   (game_id==owner_game) && (rom_epoch==owner_epoch);
 assign port9_req=(state==WAIT_ACK);
 assign port9_word_addr=owner_addr;
 assign pending=(state!=IDLE);
 always @(posedge clk96) begin
   calc3_ack<=0; gp2_ack<=0; family_ack<=0;
   case(state)
    IDLE: if(!port9_ack && !reset && (can_calc || can_gp || can_family)) begin
      owner<=can_gp ? OWN_GP2 : (can_family ? OWN_FAMILY : OWN_CALC3);
      owner_game<=game_id;
      owner_epoch<=rom_epoch;
      owner_addr<=can_gp ? gp_word_addr :
                   (can_family ? family_word_addr : calc3_word_addr);
      canceled<=0;
      state<=WAIT_ACK;
    end
    WAIT_ACK: begin
      if(!same_transaction) canceled<=1;
      if(port9_ack) begin
        if(!canceled && same_transaction) begin
          case(owner)
           OWN_GP2: begin gp2_ack<=1; gp2_data<=port9_data; end
           OWN_FAMILY: begin family_ack<=1; family_data<=port9_data; end
           default: begin calc3_ack<=1; calc3_data<=port9_data; end
          endcase
        end
        state<=WAIT_RELEASE;
      end
    end
    WAIT_RELEASE: if(!port9_ack && (!same_transaction || canceled))
                    state<=IDLE;
    default: state<=IDLE;
   endcase
 end
endmodule
`default_nettype wire
