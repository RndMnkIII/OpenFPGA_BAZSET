// SPDX-License-Identifier: GPL-3.0-only
// GP2 source-only: M445 big-endian MAME MAIN RAM bitmap dword ->
// two REAL acknowledged 16-bit P0 physical writes. Production UNSELECTED.
// Address map verified from selected u1718 main RAM1 owner:
// 0x100000 MAIN byte -> P0 word 0x1f00000;
// 0x10e000 MAIN bitmap -> P0 word 0x1f07000.
// Never claim fully authentic undumped PISCES firmware or live 0x43.
// No made-up ACK; each high/low physical transfer requires p_ack and
// complete B13/B19 fence drain. An abort suppresses upstream wr_ack.
module gp2_pisces_bitmap_p0_writer16_sourceonly (
 input wire clk,reset,active,
 input wire bitmap_valid,
 input wire[23:0] bitmap_byte_addr,
 input wire[31:0] bitmap_big_endian_data,
 output reg bitmap_ack=0,
 output wire p_req,p_we,
 output wire[25:1]p_addr,
 output wire[15:0]p_din,
 output wire[1:0]p_be,
 input wire p_ack,
 input wire p0_fence_busy,
 output reg[15:0]physical_16bit_acks=0,
 output reg[15:0]dwords_committed=0,
 output reg cancelled=0,
 output reg bad_address=0
);
localparam[2:0]IDLE=0,HI=1,HI_DROP=2,LO=3,LO_DROP=4,
 UPSTREAM_ACK=5,WAIT_UPSTREAM_DROP=6,DRAIN=7;
reg[2:0]state=IDLE;
reg[10:0]held_dword=0;
reg[31:0]held_data=0;
// All legal bitmap addresses are in a fixed 8 KiB window, with
// 1792 aligned dwords. Keep only the 11-bit dword offset.
wire address_valid=(bitmap_byte_addr[23:13]==11'h087 &&
                    bitmap_byte_addr[12:2]<11'd1792 &&
                    bitmap_byte_addr[1:0]==2'b00);
wire same_transaction=bitmap_valid &&
                      bitmap_byte_addr=={11'h087,held_dword,2'b00} &&
                      bitmap_big_endian_data==held_data;
wire offer=(state==HI||state==LO)&&active&&!reset&&same_transaction;
assign p_req=offer;
assign p_we=1'b1;
assign p_be=2'b11;
assign p_addr={13'h1f07,held_dword,(state==LO)};
assign p_din=(state==LO)?held_data[15:0]:held_data[31:16];
always @(posedge clk)begin
 bitmap_ack<=0;
 if(reset||!active)begin
  if(state!=IDLE)begin state<=DRAIN;cancelled<=1;end
 end else case(state)
 IDLE:begin
  cancelled<=0;bad_address<=0;
  if(bitmap_valid)begin
   if(address_valid)begin
    held_dword<=bitmap_byte_addr[12:2];
    held_data<=bitmap_big_endian_data;
    state<=HI;
   end else begin bad_address<=1;state<=WAIT_UPSTREAM_DROP;end
  end
 end
 HI:begin
  if(!same_transaction)begin state<=DRAIN;cancelled<=1;end
  else if(p_ack)begin
   physical_16bit_acks<=physical_16bit_acks+1'b1;
   state<=HI_DROP;
  end
 end
 HI_DROP:begin
  if(!same_transaction)begin state<=DRAIN;cancelled<=1;end
  else if(!p_ack&&!p0_fence_busy)state<=LO;
 end
 LO:begin
  if(!same_transaction)begin state<=DRAIN;cancelled<=1;end
  else if(p_ack)begin
   physical_16bit_acks<=physical_16bit_acks+1'b1;
   state<=LO_DROP;
  end
 end
 LO_DROP:begin
  if(!same_transaction)begin state<=DRAIN;cancelled<=1;end
  else if(!p_ack&&!p0_fence_busy)state<=UPSTREAM_ACK;
 end
 UPSTREAM_ACK:begin
  if(same_transaction)begin
   bitmap_ack<=1;
   dwords_committed<=dwords_committed+1'b1;
   state<=WAIT_UPSTREAM_DROP;
  end else begin state<=DRAIN;cancelled<=1;end
 end
 WAIT_UPSTREAM_DROP:if(!bitmap_valid)state<=IDLE;
 DRAIN:if(!p0_fence_busy&&!p_ack&&!bitmap_valid)state<=IDLE;
 default:state<=DRAIN;
 endcase
end
endmodule
