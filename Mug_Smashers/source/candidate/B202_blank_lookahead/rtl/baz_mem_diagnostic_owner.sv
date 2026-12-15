// Generic same-clock exclusive pre-load / post-load memory diagnostic owner.
// Backend ready/ack/idle are synchronous. All resets must cancel backend,
// producer, BIST and verifier together. No physical timing assumptions.
// verify_request is a level or pulse from an upstream *drained* upload epoch.
// From its assertion onward normal acceptance stops. Any already accepted
// normal request receives its ACK before verifier grant; no held ACK crosses
// owners. Both normal and verifier request strobes need a low interval to rearm.
module baz_mem_diagnostic_owner #(
 parameter integer TIMEOUT=2048,
 parameter bit RETRY_APERTURE=0
)(
 input wire clk,rst,
 input wire backend_operational,backend_idle,backend_fault,b_ready,b_ack,
 input wire [63:0] b_rdata,
 output wire b_req,b_write,
 output wire [22:0] b_word_addr,
 output wire [1:0] b_we,
 output wire [15:0] b_wdata,
 input wire n_req,n_write,
 input wire [22:0] n_word_addr,
 input wire [1:0] n_we,
 input wire [15:0] n_wdata,
 output wire n_ready,n_ack,
 output wire [63:0] n_rdata,
 input wire v_req,v_write,
 input wire [22:0] v_word_addr,
 input wire [1:0] v_we,
 input wire [15:0] v_wdata,
 output wire v_ready,v_ack,
 output wire [63:0] v_rdata,
 input wire verify_request,verify_done,verify_pass,verify_fault,external_fault,
 output wire verify_grant,verify_start,normal_owner,
 output reg preload_pass,run_allowed,quarantine,
 output reg [3:0] owner_reason,
 output reg bist_valid,bist_pass,
 output reg [3:0] bist_reason,
 output reg [22:0] bist_addr,
 output reg [63:0] bist_expected,bist_observed,
 output reg [7:0] bist_completed,
 output reg capture_early
);
 localparam [3:0] WAIT_OP=0,PRETEST=1,PRE_DRAIN=2,LOAD=3,
                   UP_DRAIN=4,VER_START=5,VERIFY=6,VER_DRAIN=7,RUN=8,LOCKED=9,RETRY_DRAIN=10,RETRY_ARM=11;
 localparam integer TW=$clog2(TIMEOUT+1);
 reg [3:0] state;
 reg [TW-1:0] timer;
 reg bist_start, n_pending, v_pending, n_seen, v_seen, ack_hold;
 wire t_req,t_write,t_busy,t_done,t_pass;
 wire [22:0] t_addr,t_fail_addr;
 wire [1:0] t_we;
 wire [15:0] t_wdata;
 wire [3:0] t_reason;
 wire [63:0] t_expected,t_observed;
 wire [7:0] t_completed;
 wire healthy=!rst&&backend_operational&&!backend_fault&&!external_fault;
 wire drained=healthy&&backend_idle&&!b_ack&&!n_pending&&!v_pending;
 wire test_access=healthy&&(state==PRETEST||state==RETRY_ARM);
 wire normal_access=healthy&&(state==LOAD||state==UP_DRAIN||state==RUN);
 wire verify_access=healthy&&(state==VER_START||state==VERIFY||state==VER_DRAIN);
 wire transaction_available=b_ready&&backend_idle&&!b_ack&&!n_pending&&!v_pending;
 assign normal_owner=normal_access;
 assign verify_grant=verify_access;
 assign verify_start=verify_access&&state==VER_START;
 // Refuse new normal requests immediately when starting upload handoff.
 assign n_ready=normal_access&&(state==RUN||(state==LOAD&&!verify_request))&&transaction_available&&!n_seen;
 // Writes are structurally rejected for the post-load read-only verifier.
 assign v_ready=verify_access&&state==VERIFY&&transaction_available&&!v_seen&&!verify_done&&!verify_fault;
 wire n_accept=n_req&&n_ready;
 wire v_accept=v_req&&v_ready&&!v_write;
 assign b_req=test_access?t_req:(n_accept||v_accept);
 // No unselected command/data leakage; physical payload accompanies req only.
 assign b_write=test_access?t_write:(n_accept?n_write:1'b0);
 assign b_word_addr=test_access?t_addr:(n_accept?n_word_addr:(v_accept?v_word_addr:23'd0));
 assign b_we=test_access?t_we:(n_accept?n_we:(v_accept?v_we:2'd0));
 assign b_wdata=test_access?t_wdata:(n_accept?n_wdata:16'd0);
 assign n_ack=normal_access&&n_pending&&b_ack;
 assign v_ack=verify_access&&v_pending&&b_ack;
 assign n_rdata=n_ack?b_rdata:64'd0;
 assign v_rdata=v_ack?b_rdata:64'd0;
 baz_sdr_preload_bist #(.TIMEOUT(TIMEOUT)) bist(
  .clk,.rst,.start(bist_start),.backend_operational(healthy),
  .b_ready(test_access&&b_ready),.b_ack(test_access&&b_ack),.b_rdata,
  .b_req(t_req),.b_write(t_write),.b_word_addr(t_addr),.b_we(t_we),.b_wdata(t_wdata),
  .busy(t_busy),.done(t_done),.passed(t_pass),.fail_reason(t_reason),.fail_addr(t_fail_addr),
  .expected_line(t_expected),.observed_line(t_observed),.completed(t_completed)
 );
 task automatic lock_owner(input [3:0] why);
  begin state<=LOCKED;quarantine<=1;owner_reason<=why;run_allowed<=0;
        n_pending<=0;v_pending<=0;timer<=0;end
 endtask
 // Timeout is per outstanding transaction or handoff, not total upload,
 // entire verifier scan or physical initialization.
 wire monitor_timeout=n_pending||v_pending||state==PRE_DRAIN||state==UP_DRAIN||
                      state==VER_DRAIN||state==RETRY_DRAIN||state==RETRY_ARM||(ack_hold&&b_ack);
 always @(posedge clk) begin
  if(rst) begin
   state<=WAIT_OP; timer<=0; bist_start<=0; n_pending<=0;v_pending<=0;
   n_seen<=0;v_seen<=0;ack_hold<=0;preload_pass<=0;run_allowed<=0;
   quarantine<=0;owner_reason<=0;
   bist_valid<=0;bist_pass<=0;bist_reason<=0;bist_addr<=0;
   bist_expected<=0;bist_observed<=0;bist_completed<=0;capture_early<=0;
  end else begin
   bist_start<=0;
   if(!n_req)n_seen<=0;
   if(!v_req)v_seen<=0;
   if(!b_ack)ack_hold<=0;
   if(n_accept)begin n_pending<=1;n_seen<=1;end
   if(v_accept)begin v_pending<=1;v_seen<=1;end
   if(n_ack)begin n_pending<=0;ack_hold<=1;end
   if(v_ack)begin v_pending<=0;ack_hold<=1;end
   if(!monitor_timeout||n_ack||v_ack)timer<=0;
   else if(timer<TIMEOUT)timer<=timer+1'b1;
   if(state==LOCKED)state<=LOCKED;
   else if(external_fault)lock_owner(10);
   else if(state!=WAIT_OP&&!healthy)begin
    if(state==PRETEST)begin
     bist_valid<=1;bist_pass<=0;bist_reason<=6;bist_addr<=t_addr;
     bist_expected<=t_expected;bist_observed<=t_observed;bist_completed<=t_completed;
    end
    lock_owner(1);
   end
   // Stray ACK is illegal except BIST and its explicitly drained final ACK.
   else if((normal_access||verify_access)&&b_ack&&!n_pending&&!v_pending&&!ack_hold)lock_owner(2);
   else if(monitor_timeout&&timer>=TIMEOUT-1&&!(n_ack||v_ack)&&!drained)lock_owner(3);
   else begin
    case(state)
     WAIT_OP:if(backend_fault)begin
       bist_valid<=1;bist_pass<=0;bist_reason<=6;lock_owner(1);
     end else if(drained&&b_ready)begin state<=PRETEST;bist_start<=1;end
     PRETEST:if(t_done)begin
       bist_valid<=1;bist_pass<=t_pass;bist_reason<=t_reason;bist_addr<=t_fail_addr;
       bist_expected<=t_expected;bist_observed<=t_observed;bist_completed<=t_completed;
       if(t_pass)state<=PRE_DRAIN;
       else if(RETRY_APERTURE&&!capture_early&&t_reason==3&&t_completed==33)begin
        // One controlled pre-upload retry for first read compare failure.
        // Never rewrite read data; repeat every BIST write/read in new aperture.
        state<=RETRY_DRAIN;timer<=0;
       end else lock_owner(4);
     end
     RETRY_DRAIN:if(drained&&!t_busy&&!t_req)begin
       capture_early<=1;bist_start<=1;state<=RETRY_ARM;timer<=0;
     end
     RETRY_ARM:if(t_busy)begin state<=PRETEST;timer<=0;end
     PRE_DRAIN:if(drained&&!t_busy&&!t_req)begin state<=LOAD;preload_pass<=1;end
     LOAD:if(verify_request)begin state<=UP_DRAIN;timer<=0;end
     UP_DRAIN:if(verify_fault)lock_owner(5);
        else if(drained)begin state<=VER_START;timer<=0;end
     VER_START:if(verify_fault)lock_owner(5);
        else state<=VERIFY;
     VERIFY:if(verify_fault)lock_owner(5);
        else if(v_req&&v_write)lock_owner(6);
        else if(verify_done)begin
         if(!verify_pass)lock_owner(7);
         else if(v_pending)lock_owner(8);
         else begin state<=VER_DRAIN;timer<=0;end
        end
     VER_DRAIN:if(verify_fault)lock_owner(5);
        else if(drained)begin state<=RUN;run_allowed<=1;end
     RUN:state<=RUN; // One destructive/preload + postverify epoch per reset.
     default: lock_owner(9);
    endcase
   end
  end
 end
 initial if(TIMEOUT<2)$fatal(1,"invalid owner timeout");
endmodule
