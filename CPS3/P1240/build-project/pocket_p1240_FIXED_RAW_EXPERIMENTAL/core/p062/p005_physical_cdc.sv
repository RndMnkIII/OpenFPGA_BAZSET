// Independent source-only bridge: one bundled-data mailbox on each direction.
// Common reset, asynchronous assertion / per-domain synchronous release.
// Contract: reset only after idle/drain, source req held through done then drops,
// destination done is a one-cycle pulse only with durable completed transaction.
module p005_physical_cdc #(parameter bit ENABLE_STREAM=0, ENABLE_SHORT_STREAM=0)(
 input logic s_clk, d_clk, rst,
 input logic s_req,s_wr,s_stream,
 input logic [1:0] s_bank,
 input logic [25:0] s_addr,
 input logic [127:0] s_din,
 input logic [15:0] s_dsn,
 output logic s_ready,s_idle,s_done,s_fault,s_stream_admit,
 output logic [127:0] s_dout,
 output logic d_req,d_wr,d_stream,d_stream_admit,
 output logic [1:0] d_bank,
 output logic [25:0] d_addr,
 output logic [127:0] d_din,
 output logic [15:0] d_dsn,
 input logic d_done,
 input logic [127:0] d_dout,
 output logic d_idle,d_fault
);
(* async_reg="true", preserve *) logic [1:0] s_release,d_release;
wire s_rst=!s_release[1],d_rst=!d_release[1];
always_ff @(posedge s_clk or posedge rst)
 if(rst) s_release<=0; else s_release<={s_release[0],1'b1};
always_ff @(posedge d_clk or posedge rst)
 if(rst) d_release<=0; else d_release<={d_release[0],1'b1};
logic request_token, response_token;
(* async_reg="true", preserve *) logic req_meta,req_sync;
(* async_reg="true", preserve *) logic ack_meta,ack_sync,online_meta,online_sync,fault_meta,fault_sync;
logic [173:0] request_mailbox; // stream flag, bank, write, addr, data, active-low byte mask
wire s_stream_eff=ENABLE_STREAM&&s_stream;
logic [127:0] response_mailbox;
always_ff @(posedge s_clk or posedge s_rst) begin
 if(s_rst) begin ack_meta<=0;ack_sync<=0;online_meta<=0;online_sync<=0;fault_meta<=0;fault_sync<=0;end
 else begin ack_meta<=response_token;ack_sync<=ack_meta;online_meta<=d_release[1];online_sync<=online_meta;
 fault_meta<=d_fault;fault_sync<=fault_meta;end
end
always_ff @(posedge d_clk or posedge d_rst) begin
 if(d_rst) begin req_meta<=0;req_sync<=0;end
 else begin req_meta<=request_token;req_sync<=req_meta;end
end
typedef enum logic [1:0] { S_ARM,S_IDLE,S_WAIT,S_DROP } s_state_t;
s_state_t s_state;
assign s_idle=(s_state==S_IDLE)&&online_sync&&!s_rst;
assign s_ready=s_idle&&!s_fault&&!fault_sync;
always_ff @(posedge s_clk or posedge s_rst) begin
 if(s_rst) begin
  s_state<=S_ARM;request_token<=0;request_mailbox<=0;s_done<=0;s_stream_admit<=0;s_dout<=0;s_fault<=0;
 end else begin
  s_done<=0;s_stream_admit<=0;
  if(fault_sync) s_fault<=1;
  case(s_state)
   S_ARM: if(online_sync&&!s_req) s_state<=S_IDLE;
   S_IDLE: if(s_req&&s_ready) begin
    if(s_bank==3||s_addr[3:1]!=0||(s_addr[0]&&(s_wr||s_bank!=0||s_addr[4]))||(s_stream_eff&&((!s_addr[0]&&!ENABLE_SHORT_STREAM)||s_wr||s_bank!=0))) s_fault<=1;
    else begin
     request_mailbox<={s_stream_eff,s_bank,s_wr,s_addr,s_din,s_dsn};request_token<=!request_token;s_stream_admit<=s_stream_eff;
     s_state<=S_WAIT;
    end
   end
   S_WAIT: begin
    // Producer must not drop or change admitted request before completion.
    // Preserve the immutable admitted transaction despite protocol violation.
    if(!s_req||{s_stream_eff,s_bank,s_wr,s_addr,s_din,s_dsn}!=request_mailbox) s_fault<=1;
    if(ack_sync==request_token) begin
     s_dout<=response_mailbox;s_done<=1;s_state<=S_DROP;
    end
   end
   S_DROP: if(!s_req) s_state<=S_IDLE;
   default: s_state<=S_ARM;
  endcase
 end
end
assign d_idle=!d_req&&(req_sync==response_token)&&!d_rst;
always_ff @(posedge d_clk or posedge d_rst) begin
 if(d_rst) begin
  d_req<=0;d_wr<=0;d_stream<=0;d_stream_admit<=0;d_bank<=0;d_addr<=0;d_din<=0;d_dsn<=16'hffff;
  response_mailbox<=0;response_token<=0;d_fault<=0;
 end else begin
  d_stream_admit<=0;
  if(d_req) begin
   if(d_done) begin
    response_mailbox<=d_dout;response_token<=req_sync;d_req<=0;
   end
  end else if(d_done) d_fault<=1;
  else if(req_sync!=response_token&&!d_fault) begin
   {d_stream,d_bank,d_wr,d_addr,d_din,d_dsn}<=request_mailbox;
   d_stream_admit<=request_mailbox[173];
   d_req<=1;
  end
 end
end
endmodule

