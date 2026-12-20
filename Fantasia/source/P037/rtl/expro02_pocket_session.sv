// SPDX-License-Identifier: GPL-3.0-only
// Ordered re-load lifecycle. Never reset an in-flight external memory operation.
module expro02_pocket_session #(
 parameter logic [31:0] IMAGE_WORDS=32'h00580000
)(
 input logic clk,power_reset,memory_ready,run_enable,run_status,asset_start,
 input logic transport_idle,fill_busy,hist_busy,spr_busy,dl_busy,clear_busy,
 input logic history_drained,
 input logic stream_done,dl_complete,clear_done,prime_ready,
 input logic [31:0] dl_written,dl_accepted,
 input logic parser_fault,dl_fault,transport_fault,deadline_fault,
 output logic asset_start_ready,asset_start_ready_status,session_reset,parser_start,parser_abort,
 output logic clear_start,prime_valid,setup_ready,game_reset,fault,guest_reset_intent
);
 typedef enum logic [3:0] {EMPTY,RESET_SESSION,START_PARSER,LOAD,CLEAR_START,
    CLEAR_WAIT,PRIME_WAIT,PRIME_ACTIVE,READY,ERROR_HOLD} state_t;
 state_t state;
 logic run_d;
 wire raw_fault=parser_fault||dl_fault||transport_fault||deadline_fault;
 wire idle_all=transport_idle&&!fill_busy&&!hist_busy&&!spr_busy&&!dl_busy&&!clear_busy;
 // Status must not depend on the raw game-reset-gated history caller offer.
 wire idle_status_all=transport_idle&&!fill_busy&&history_drained&&!spr_busy&&!dl_busy&&!clear_busy;
 wire admitted=(state==EMPTY||state==READY||state==ERROR_HOLD);
 assign asset_start_ready=memory_ready&&!power_reset&&!run_enable&&admitted&&idle_all;
 // Coherent SYS run intent: raw run_enable remains the immediate functional safety gate.
 assign asset_start_ready_status=memory_ready&&!power_reset&&!run_status&&admitted&&idle_status_all;
 assign session_reset=power_reset||!memory_ready||state==RESET_SESSION;
 assign parser_start=(state==START_PARSER)&&memory_ready&&!power_reset;
 assign parser_abort=(state==ERROR_HOLD);
 assign clear_start=(state==CLEAR_START)&&memory_ready&&!raw_fault&&!power_reset;
 assign prime_valid=(state==PRIME_WAIT)&&idle_all&&prime_ready&&!raw_fault&&memory_ready&&!power_reset;
 assign setup_ready=(state==READY)&&memory_ready&&!power_reset&&!raw_fault;
 // Raw reset/request is a safety gate only, not a guest-wide synchronous D fanout.
 assign game_reset=power_reset||!setup_ready||!run_enable;
 // First local stage: use SYS-only run_status (no raw HOST POR or PLL lock).
 // power_reset is SYS-qualified async assertion/sync release from clock block.
 // Guest-side local branches sample this same stage, so all release coherently.
 (* preserve *) logic guest_reset_intent_q=1'b1;
 always_ff @(posedge clk or posedge power_reset) begin
  if(power_reset)guest_reset_intent_q<=1'b1;
  else guest_reset_intent_q<=!setup_ready||!run_status;
 end
 assign guest_reset_intent=guest_reset_intent_q;
 assign fault=(state==ERROR_HOLD)||((state!=RESET_SESSION&&state!=EMPTY)&&raw_fault);
 always_ff @(posedge clk)begin
  if(power_reset)begin state<=EMPTY;run_d<=0;end
  else begin
   run_d<=run_enable;
   // Losing a PHY invalidates the current image. Reset transaction endpoints
   // via session_reset and demand a new complete load after recovery.
   if(!memory_ready)begin
    if(state!=EMPTY||asset_start)state<=ERROR_HOLD;
   end else if(asset_start&&asset_start_ready)state<=RESET_SESSION;
   else if(asset_start)state<=ERROR_HOLD;
   else case(state)
    EMPTY:if(raw_fault)state<=ERROR_HOLD;
    RESET_SESSION:state<=START_PARSER;
    START_PARSER:if(raw_fault)state<=ERROR_HOLD;else state<=LOAD;
    LOAD:if(raw_fault)state<=ERROR_HOLD;
         else if(stream_done&&dl_complete&&!dl_busy)begin
           if(dl_written==IMAGE_WORDS&&dl_accepted==IMAGE_WORDS)state<=CLEAR_START;
           else state<=ERROR_HOLD;
         end
    CLEAR_START:if(raw_fault)state<=ERROR_HOLD;else state<=CLEAR_WAIT;
    CLEAR_WAIT:if(raw_fault)state<=ERROR_HOLD;else if(clear_done&&!clear_busy)state<=PRIME_WAIT;
    PRIME_WAIT:if(raw_fault)state<=ERROR_HOLD;else if(prime_valid)state<=PRIME_ACTIVE;
    PRIME_ACTIVE:if(raw_fault)state<=ERROR_HOLD;else if(idle_all)state<=READY;
    READY:if(raw_fault)state<=ERROR_HOLD;else if(run_d&&!run_enable)state<=PRIME_WAIT;
    ERROR_HOLD:state<=ERROR_HOLD;
    default:state<=ERROR_HOLD;
   endcase
  end
 end
endmodule
