// P096 isolated memory side lane: constant PSRAM device, aligned 16-byte reads.
// Payload is bundled data: source address held until completion; destination
// readback stays unchanged until next request. Physical ownership MUST be reserved
// until source idle. Explicit cross-domain timing constraints required before fit.
module p098_locked_read(
 input logic s_clk,d_clk,rst,
 input logic s_req,s_allow,input logic [23:0] s_addr,
 output wire s_ready,s_idle,output logic s_done,s_fault,
 output wire [127:0] s_dout,
 output logic d_req,output wire [23:0] d_addr,
 input logic d_ready,d_done,d_error,
 input logic [127:0] d_dout,
 output wire d_idle,d_lock,output logic d_fault
);
(* async_reg="true", preserve *) logic [1:0] s_release,d_release;
always_ff @(posedge s_clk or posedge rst) if(rst)s_release<=0;else s_release<={s_release[0],1'b1};
always_ff @(posedge d_clk or posedge rst) if(rst)d_release<=0;else d_release<={d_release[0],1'b1};
wire sr=!s_release[1],dr=!d_release[1];
logic token,ack,release_token,canceled;
(* async_reg="true", preserve *) logic [1:0] release_sync;
logic [19:0] address_hold;
(* async_reg="true", preserve *) logic [1:0] req_sync,ack_sync,online_sync,fault_sync;
always_ff @(posedge d_clk or posedge dr) if(dr)begin req_sync<=0;release_sync<=0;end else begin req_sync<={req_sync[0],token};release_sync<={release_sync[0],release_token};end
always_ff @(posedge s_clk or posedge sr) begin
 if(sr)begin ack_sync<=0;online_sync<=0;fault_sync<=0;end
 else begin ack_sync<={ack_sync[0],ack};online_sync<={online_sync[0],d_release[1]};fault_sync<={fault_sync[0],d_fault};end
end
typedef enum logic [1:0] {ARM,IDLE,WAIT_ACK,DROP} st_t;
st_t s_state;
assign s_idle=s_state==IDLE&&online_sync[1]&&!sr;
assign s_ready=s_idle&&!s_fault&&!fault_sync[1];
assign d_addr={address_hold,4'b0};
assign s_dout=d_dout; // stable device holding register, sampled only on s_done
assign d_lock=!dr&&(d_req||req_sync[1]!=ack||req_sync[1]!=release_sync[1]);
assign d_idle=!dr&&!d_lock&&(req_sync[1]==ack);
// P780X4: capture unpublished payload in IDLE, independent of late
// permission/fault/alignment admission; token remains the only publisher.
// WAIT_ACK and DROP hold address stable; entering IDLE follows destination ACK.
always_ff @(posedge s_clk or posedge sr)
 if(sr) address_hold<=0;
 else if(s_state==IDLE) address_hold<=s_addr[23:4];
always_ff @(posedge s_clk or posedge sr)begin
 if(sr)begin s_state<=ARM;token<=0;release_token<=0;s_done<=0;s_fault<=0;canceled<=0;end
 else begin
  s_done<=0;
  if(fault_sync[1])s_fault<=1;
  case(s_state)
   ARM:if(online_sync[1]&&(!s_req||!s_allow))s_state<=IDLE;
   IDLE:if(s_req&&s_ready&&s_allow)begin
    if(s_addr[3:0]!=0)s_fault<=1;
    else begin token<=!token;canceled<=0;s_state<=WAIT_ACK;end
   end
   WAIT_ACK:begin
    // Source cancellation drains the already accepted physical transaction.
    if(!s_allow)canceled<=1;
    else if(!canceled&&(!s_req||s_addr!={address_hold,4'b0}))begin s_fault<=1;canceled<=1;end
    if(ack_sync[1]==token&&!fault_sync[1])begin
     if(s_allow&&!canceled&&!s_fault&&s_req&&s_addr=={address_hold,4'b0})s_done<=1;
     s_state<=DROP;
    end
   end
   DROP:if(!s_req||!s_allow||canceled)begin release_token<=token;s_state<=IDLE;end
  endcase
 end
end
always_ff @(posedge d_clk or posedge dr)begin
 if(dr)begin d_req<=0;ack<=0;d_fault<=0;end
 else begin
  if(d_error||(!d_req&&d_done))d_fault<=1;
  if(d_req)begin
   if(d_done)begin d_req<=0;if(!d_error)ack<=req_sync[1];end
  end else if(req_sync[1]!=ack&&d_ready&&!d_fault&&!d_error)d_req<=1;
 end
end
endmodule