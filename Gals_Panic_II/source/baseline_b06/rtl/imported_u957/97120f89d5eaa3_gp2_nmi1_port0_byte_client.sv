// U871 PRIVATE NMI1 physical port0 client: CPU1 MAIN 0x100000 bank,
// CPU2 SUB 0x100000 bank, original 64MiB JEDEC physical word address.
// Queue words use MAIN RAM; byte DMA uses original 16bit byte lanes.
// THIS IS NOT a runnable GP2 core or production QIP.
module gp2_nmi1_port0_byte_client #(
 parameter BAD_MAIN_AS_SUB=0
)(
 input wire clk,reset,
 input wire q_rd_req,input wire [15:0]q_rd_word,
 output reg q_rd_ack,output reg[15:0]q_rd_data,
 input wire q_wr_req,input wire[15:0]q_wr_word,q_wr_data,
 input wire[1:0]q_wr_be,output reg q_wr_ack,
 input wire r1_req,r1_we,input wire[15:0]r1_addr,input wire[7:0]r1_wdata,
 output reg[7:0]r1_rdata,output reg r1_ack,
 input wire r2_req,r2_we,input wire[15:0]r2_addr,input wire[7:0]r2_wdata,
 output reg[7:0]r2_rdata,output reg r2_ack,
 output reg s_req,s_we,output reg[25:1]s_addr,
 output reg[15:0]s_din,output reg[1:0]s_be,
 input wire s_ack,input wire[63:0]s_dout
);
localparam IDLE=0,PHY=1,CLIENT_RELEASE=2,PHY_RELEASE=3;
localparam QR=0,QW=1,R1=2,R2=3;
reg[1:0]state=IDLE,owner=QR;
reg byte_odd=0;
reg[1:0]read_lane=0;
wire [3:0]pending={r2_req,r1_req,q_wr_req,q_rd_req};
wire req_for_owner = owner==QR ? q_rd_req:
 owner==QW ? q_wr_req:owner==R1?r1_req:r2_req;
wire [15:0]chosen_byte_addr=r1_req?r1_addr:r2_addr;
wire[24:0]selected_word = q_rd_req?25'h1f00000+{9'd0,q_rd_word}:
 q_wr_req?25'h1f00000+{9'd0,q_wr_word}:
 r1_req?(BAD_MAIN_AS_SUB?25'h1f08000:25'h1f00000)+{10'd0,r1_addr[15:1]}:
 25'h1f08000+{10'd0,r2_addr[15:1]};
wire [1:0]selected = q_rd_req?QR : q_wr_req?QW :r1_req?R1:R2;
wire write_active=selected==QW ? 1'b1 : selected==R1 ? r1_we : selected==R2 ? r2_we:1'b0;
wire [15:0]write_word=selected==QW?q_wr_data:
 selected==R1?{r1_wdata,r1_wdata}:{r2_wdata,r2_wdata};
wire [1:0]write_lanes=selected==QW?q_wr_be:
 selected==R1?(r1_addr[0]?2'b01:2'b10):
 (r2_addr[0]?2'b01:2'b10);
reg[15:0]returned_word;
always @(posedge clk)begin
 if(reset)begin
  state<=IDLE;owner<=QR;s_req<=0;s_we<=0;s_addr<=0;
  s_din<=0;s_be<=0;byte_odd<=0;read_lane<=0;
  q_rd_ack<=0;q_wr_ack<=0;r1_ack<=0;r2_ack<=0;
  q_rd_data<=0;r1_rdata<=0;r2_rdata<=0;returned_word<=0;
 end else case(state)
 IDLE:begin
  q_rd_ack<=0;q_wr_ack<=0;r1_ack<=0;r2_ack<=0;s_req<=0;
  if(pending!=0&&!s_ack)begin
   owner<=selected;read_lane<=selected_word[1:0];
   byte_odd<=selected==R1?r1_addr[0]:r2_addr[0];
   s_addr<={1'b0,write_active?selected_word:(selected_word&25'h1fffffc)};
   s_we<=write_active;s_din<=write_word;s_be<=write_lanes;
   s_req<=1;state<=PHY;
  end
 end
 PHY:if(s_ack)begin
  s_req<=0;
  returned_word<=s_dout[{read_lane,4'b0}+:16];
  case(owner)
   QR:begin q_rd_data<=s_dout[{read_lane,4'b0}+:16];q_rd_ack<=1;end
   QW:q_wr_ack<=1;
   R1:begin r1_rdata<=byte_odd?
     s_dout[{read_lane,4'b0}+:8]:
     s_dout[{read_lane,4'b0}+8+:8];r1_ack<=1;end
   R2:begin r2_rdata<=byte_odd?
     s_dout[{read_lane,4'b0}+:8]:
     s_dout[{read_lane,4'b0}+8+:8];r2_ack<=1;end
  endcase
  state<=CLIENT_RELEASE;
 end
 CLIENT_RELEASE:if(!req_for_owner)begin
  q_rd_ack<=0;q_wr_ack<=0;r1_ack<=0;r2_ack<=0;
  state<=PHY_RELEASE;
 end
 PHY_RELEASE:if(!s_ack)state<=IDLE;
 default:state<=IDLE;
 endcase
end
endmodule
