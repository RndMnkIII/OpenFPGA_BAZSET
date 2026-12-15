// SPDX-License-Identifier: GPL-3.0-or-later
// 32-bit image writer and board-clock read mailbox for SDRAM x16 burst port.
// Ingress is already in mem_clk. One outstanding 32-bit board read.
module m77_sdram_transport #(
 parameter integer WORDS=245760
)(
 input wire mem_clk,board_clk,reset_n,mem_ready,
 input wire write_valid,input wire [31:0] write_index,write_data,
 output wire write_ready,write_idle,
 input wire read_req,input wire [17:0] read_addr,output wire read_accept,
 output reg read_valid,output reg [31:0] read_data,
 output reg port_req,input wire port_ack,output reg port_we,
 output reg [22:0] port_addr,output reg [15:0] port_data,input wire [31:0] port_q,
 output reg fault
);
 (* async_reg="true" *) reg [1:0] mr,br;
 always @(posedge mem_clk or negedge reset_n)
  if(!reset_n)mr<=0;else mr<={mr[0],1'b1};
 always @(posedge board_clk or negedge reset_n)
  if(!reset_n)br<=0;else br<={br[0],1'b1};
 wire mrst_n=mr[1],brst_n=br[1];
 reg [17:0] read_hold;
 reg read_toggle,read_busy,read_settle;
 reg response_toggle;
 reg [31:0] response_hold;
 (* async_reg="true" *) reg [1:0] resp_b,ready_b,fault_b,req_m;
 assign read_accept=brst_n&&ready_b[1]&&!fault_b[1]&&!read_busy;
 always @(posedge board_clk or negedge brst_n)begin
  if(!brst_n)begin
   read_hold<=0;read_toggle<=0;read_busy<=0;read_settle<=0;
   resp_b<=0;ready_b<=0;fault_b<=0;read_valid<=0;read_data<=0;
  end else begin
   resp_b<={resp_b[0],response_toggle};ready_b<={ready_b[0],mem_ready};fault_b<={fault_b[0],fault};
   read_valid<=0;
   if(read_req&&read_accept)begin read_hold<=read_addr;read_toggle<=~read_toggle;read_busy<=1;end
   if(read_busy&&resp_b[1]==read_toggle)begin
    if(read_settle)begin read_data<=response_hold;read_valid<=1;read_busy<=0;read_settle<=0;end
    else read_settle<=1;
   end
  end
 end
 localparam [2:0] IDLE=0,LOW=1,HIGH=2,READ_SETTLE=3,READ_WAIT=4;
 reg [2:0] state;
 reg [15:0] hi_data;
 reg [10:0] timeout_count;
 assign write_ready=mrst_n&&mem_ready&&!fault&&state==IDLE&&req_m[1]==response_toggle;
 assign write_idle=state==IDLE;
 always @(posedge mem_clk or negedge mrst_n)begin
  if(!mrst_n)begin
   req_m<=0;response_toggle<=0;response_hold<=0;state<=IDLE;hi_data<=0;
   port_req<=0;port_we<=0;port_addr<=0;port_data<=0;timeout_count<=0;fault<=0;
  end else begin
   req_m<={req_m[0],read_toggle};
   if(state!=IDLE)begin
    if(&timeout_count)fault<=1;else timeout_count<=timeout_count+1'b1;
   end else timeout_count<=0;
   if(!mem_ready&&state!=IDLE)fault<=1;
   if(!fault)case(state)
    IDLE:if(mem_ready)begin
     if(req_m[1]!=response_toggle)state<=READ_SETTLE;
     else if(write_valid&&write_ready)begin
      if(write_index>=WORDS)fault<=1;
      else begin
       port_addr<={4'b0,write_index[17:0],1'b0};port_data<=write_data[15:0];hi_data<=write_data[31:16];
       port_we<=1;port_req<=~port_req;state<=LOW;
      end
     end
    end
    LOW:if(port_ack==port_req)begin
     port_addr<=port_addr+1'b1;port_data<=hi_data;port_req<=~port_req;state<=HIGH;
    end
    HIGH:if(port_ack==port_req)begin port_we<=0;state<=IDLE;end
    READ_SETTLE:begin
     if({14'b0,read_hold}>=WORDS)fault<=1;
     else begin port_addr<={4'b0,read_hold,1'b0};port_we<=0;port_req<=~port_req;state<=READ_WAIT;end
    end
    READ_WAIT:if(port_ack==port_req)begin response_hold<=port_q;response_toggle<=req_m[1];state<=IDLE;end
    default:fault<=1;
   endcase
  end
 end
endmodule
