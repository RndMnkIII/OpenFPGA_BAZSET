// SPDX-License-Identifier: MIT
// One outstanding block command crossing two unrelated clocks. No bulk
// duplicate buffer: command, payload and response use closed-loop bundled
// mailboxes. Data must be constrained stable at destination sync arrival.
// Common transport reset must overlap both clocks. Guest cancellation is
// a separate acknowledged level; it never resets an accepted APF operation.
module block_cdc_mailbox(
 input wire nclk,hclk,n_reset,h_reset,
 input wire n_cancel,
 input wire n_req_valid,n_req_write,
 input wire [31:0] n_req_lba,
 output wire n_req_ready,n_busy,
 input wire n_payload_valid,n_payload_last,
 input wire [31:0] n_payload_data,
 output wire n_payload_ready,
 output wire n_rsp_valid,n_rsp_last,n_rsp_error,
 output wire [31:0] n_rsp_data,
 input wire n_rsp_ready,
 output wire h_cancel,
 output wire h_req_valid,h_req_write,
 output wire [31:0] h_req_lba,
 input wire h_req_ready,h_busy,
 output wire h_payload_valid,h_payload_last,
 output wire [31:0] h_payload_data,
 input wire h_payload_ready,
 input wire h_rsp_valid,h_rsp_last,h_rsp_error,
 input wire [31:0] h_rsp_data,
 output wire h_rsp_ready
);
 reg active,cmd_t,p_t,r_ack,cancel_latch;
 reg [32:0] command;
 reg [32:0] payload;
 reg finish_t,start_t,p_ack,r_t;
 reg [33:0] response;
 // Held source is qualified by the two-stage response toggle; sample locally without extra handshake latency.
 reg [33:0] n_response;
 (* async_reg="true" *) reg [1:0] n_finish,n_start,n_p_ack,n_r,n_cancel_ack;
 (* async_reg="true" *) reg [1:0] h_cmd,h_p,h_r_ack,h_cancel_sync;
 wire n_r_pending=n_r[1]!=r_ack;
 assign n_busy=active;
 assign n_req_ready=!n_reset&&!active&&!n_cancel&&!cancel_latch&&!n_cancel_ack[1];
 assign n_payload_ready=active&&command[32]&&!n_cancel&&!cancel_latch&&n_start[1]==cmd_t&&n_finish[1]!=cmd_t&&p_t==n_p_ack[1];
 assign n_rsp_valid=active&&n_r_pending&&!n_cancel&&!cancel_latch;
 assign {n_rsp_error,n_rsp_last,n_rsp_data}=n_response;
 always @(posedge nclk)begin
   if(n_reset)begin
     active<=0;cmd_t<=0;p_t<=0;r_ack<=0;cancel_latch<=0;n_response<=0;
     command<=0;payload<=0;n_finish<=0;n_start<=0;n_p_ack<=0;n_r<=0;n_cancel_ack<=0;
   end else begin
     n_finish<={n_finish[0],finish_t};n_start<={n_start[0],start_t};n_p_ack<={n_p_ack[0],p_ack};
     n_response<=response; n_r<={n_r[0],r_t};n_cancel_ack<={n_cancel_ack[0],h_cancel_sync[1]};
     if(n_cancel)cancel_latch<=1;
     else if(n_cancel_ack[1]&&!active)cancel_latch<=0;
     if(n_req_valid&&n_req_ready)begin command<={n_req_write,n_req_lba};cmd_t<=~cmd_t;active<=1;end
     if(n_payload_valid&&n_payload_ready)begin payload<={n_payload_last,n_payload_data};p_t<=~p_t;end
     if(n_r_pending&&((n_rsp_valid&&n_rsp_ready)||n_cancel||cancel_latch))r_ack<=n_r[1];
     // Do not retire until every mailbox is acknowledged, even on cancel.
     if(active&&n_finish[1]==cmd_t&&p_t==n_p_ack[1]&&r_ack==n_r[1])active<=0;
   end
 end
 localparam H_IDLE=0,H_START=1,H_ACTIVE=2;
 reg [1:0] state;
 reg cmd_seen,terminal_sent;
 reg [32:0] host_command;
 assign h_cancel=h_cancel_sync[1];
 assign {h_req_write,h_req_lba}=host_command;
 assign h_req_valid=state==H_START&&!h_cancel;
 assign {h_payload_last,h_payload_data}=payload;
 assign h_payload_valid=state==H_ACTIVE&&!h_cancel&&!terminal_sent&&h_p[1]!=p_ack;
 assign h_rsp_ready=state==H_ACTIVE&&!h_cancel&&!terminal_sent&&r_t==h_r_ack[1];
 always @(posedge hclk)begin
   if(h_reset)begin
     finish_t<=0;start_t<=0;p_ack<=0;r_t<=0;response<=0;state<=H_IDLE;
     cmd_seen<=0;terminal_sent<=0;host_command<=0;
     h_cmd<=0;h_p<=0;h_r_ack<=0;h_cancel_sync<=0;
   end else begin
     h_cmd<={h_cmd[0],cmd_t};h_p<={h_p[0],p_t};
     h_r_ack<={h_r_ack[0],r_ack};h_cancel_sync<={h_cancel_sync[0],cancel_latch};
     // Ended/aborted operation discards any last payload that was already in flight.
     if(h_p[1]!=p_ack&&((h_payload_valid&&h_payload_ready)||h_cancel||terminal_sent))
       p_ack<=h_p[1];
     if(h_rsp_valid&&h_rsp_ready) begin response<={h_rsp_error,h_rsp_last,h_rsp_data};r_t<=~r_t;if(h_rsp_last)terminal_sent<=1;end
     case(state)
       H_IDLE: if(h_cmd[1]!=cmd_seen)begin
         cmd_seen<=h_cmd[1];host_command<=command;terminal_sent<=0;state<=H_START;
       end
       H_START: if(h_cancel)begin terminal_sent<=1;finish_t<=cmd_seen;state<=H_IDLE;end
                else if(h_req_ready)begin start_t<=cmd_seen;state<=H_ACTIVE;end
       H_ACTIVE: if(!h_busy&&(terminal_sent||h_cancel)&&r_t==h_r_ack[1])begin
         terminal_sent<=1;finish_t<=cmd_seen;state<=H_IDLE;
       end
       default: state<=H_IDLE;
     endcase
   end
 end
endmodule


