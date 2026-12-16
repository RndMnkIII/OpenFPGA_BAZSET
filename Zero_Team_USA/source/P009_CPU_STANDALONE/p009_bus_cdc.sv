// SPDX-License-Identifier: GPL-3.0-or-later
// BAZSET independent two-clock held-payload bus bridge. One transaction outstanding.
// Requires common asynchronous reset across both domains; no unilateral warm reset.
// Payload paths must be constrained and verified against destination capture delay.
module p009_bus_cdc(
 input logic s_clk,d_clk,reset,
 input logic s_valid,output logic s_ready,
 input logic [19:0] s_addr,input logic s_wr,s_io,
 input logic [1:0] s_be,input logic [15:0] s_wdata,output logic [15:0] s_rdata,
 output logic d_valid,input logic d_ready,
 output logic [19:0] d_addr,output logic d_wr,d_io,
 output logic [1:0] d_be,output logic [15:0] d_wdata,input logic [15:0] d_rdata
);
 (* ASYNC_REG="TRUE" *) logic [1:0] s_rel,d_rel;
 always_ff @(posedge s_clk or posedge reset) if(reset)s_rel<=0;else s_rel<={s_rel[0],1'b1};
 always_ff @(posedge d_clk or posedge reset) if(reset)d_rel<=0;else d_rel<={d_rel[0],1'b1};
 wire sr=~s_rel[1], dr=~d_rel[1];
 logic req_t,ack_t;
 (* ASYNC_REG="TRUE" *) logic [1:0] req_sync,ack_sync;
 logic [39:0] payload;
 logic [15:0] response;
 typedef enum logic [1:0] {IDLE,WAIT_ACK,S_RESPONSE} s_state_t;
 s_state_t st;
 assign s_ready=st==S_RESPONSE && !sr && !reset;
 always_ff @(posedge s_clk or posedge sr) begin
  if(sr) begin req_t<=0;payload<=0;ack_sync<=0;st<=IDLE;s_rdata<=0;end
  else begin
   ack_sync<={ack_sync[0],ack_t};
   case(st)
    IDLE:if(s_valid) begin payload<={s_addr,s_wr,s_io,s_be,s_wdata};req_t<=~req_t;st<=WAIT_ACK;end
    WAIT_ACK:if(ack_sync[1]==req_t)begin s_rdata<=response;st<=S_RESPONSE;end
    S_RESPONSE:if(s_valid)st<=IDLE;
    default:st<=IDLE;
   endcase
  end
 end
 logic active;
 assign d_valid=active && !dr && !reset;
 always_ff @(posedge d_clk or posedge dr) begin
  if(dr)begin req_sync<=0;ack_t<=0;active<=0;{d_addr,d_wr,d_io,d_be,d_wdata}<=0;response<=0;end
  else begin
   req_sync<={req_sync[0],req_t};
   if(!active && req_sync[1]!=ack_t)begin
    {d_addr,d_wr,d_io,d_be,d_wdata}<=payload;active<=1;
   end else if(active && d_ready)begin response<=d_rdata;ack_t<=req_sync[1];active<=0;end
  end
 end
endmodule
