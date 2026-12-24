// P517 direct-shadow gate: P516 admission protocol without any sparse ownership RAM.
// Drop-in interface for isolated integration; renderer/COW publication not modified.
// All 2048 pages map directly. used_count=0 denotes no sparse allocations tracked.
// A and B wait one cycle before grant; no memory lookup or inter-lane allocator.
module p517_direct_shadow_gate (
 input logic clk,rst,input logic [1:0] profile,input logic abort,
 input logic lane2_rd,lane2_wr,input logic [26:0] lane2_addr,input logic [15:0] lane2_mask,
 input logic cache_ok,output logic lane2_cache_rd,lane2_cache_wr,lane2_ok,
 input logic backend_req,input logic [2:0] backend_owner,input logic backend_wr,
 input logic [26:0] backend_addr,input logic backend_done,
 output logic backend_ready,shadow_slot_valid,output logic [10:0] shadow_slot,shadow_slot_page,
 output logic init_done,output logic [10:0] used_count,
 output logic fault,output logic [26:0] fault_addr,output logic [2:0] fault_owner,fault_status,
 output logic fault_wr
);
 typedef enum logic [2:0]{A_IDLE,A_WAIT,A_GRANT,A_ACK,A_RETIRE,A_DROP} ast_t;
 typedef enum logic [1:0]{B_IDLE,B_WAIT,B_GRANT,B_DROP} bst_t;
 ast_t ast; bst_t bst;
 logic [26:0] a_addr,b_addr;
 logic [15:0] a_mask;
 logic [2:0] b_owner;
 logic b_wr;
 wire p3=profile==2'd3;
 function automatic logic shadow_range(input logic [26:0] addr);
  shadow_range=addr>=27'h0800000 && addr<27'h1000000;
 endfunction
 wire a_shadow=shadow_range(lane2_addr),b_shadow=shadow_range(backend_addr);
 wire a_match=lane2_wr && !lane2_rd && lane2_addr==a_addr && lane2_mask==a_mask;
 wire b_match=backend_req && backend_addr==b_addr && backend_owner==b_owner && backend_wr==b_wr;
 wire a_malformed=lane2_rd || lane2_addr[3:0]!=0;
 wire b_malformed=backend_addr[3:0]!=0 || !(backend_owner==3'd2 || (backend_owner==3'd0&&!backend_wr));
 assign init_done=!rst;
 assign used_count=11'd0;
 wire want_a=p3&&!fault&&init_done&&ast==A_IDLE&&lane2_wr&&a_shadow&&!a_malformed&&!abort&&!cache_ok;
 wire want_b=p3&&!fault&&init_done&&bst==B_IDLE&&backend_req&&b_shadow&&!b_malformed;
 always_comb begin
  // Profiles 0-2 preserve exact P516 gate identity even while reset asserted.
  lane2_cache_rd=lane2_rd;lane2_cache_wr=lane2_wr;lane2_ok=cache_ok;
  backend_ready=1;shadow_slot_valid=0;shadow_slot=0;shadow_slot_page=0;
  if(p3)begin
   lane2_cache_rd=0;lane2_cache_wr=0;lane2_ok=0;backend_ready=0;
   if(init_done&&!fault)begin
    if(ast==A_IDLE)begin
     lane2_cache_rd=lane2_rd&&!lane2_wr;
     lane2_cache_wr=lane2_wr&&!a_shadow;
     lane2_ok=(!lane2_wr||!a_shadow)?cache_ok:1'b0;
    end else if((ast==A_GRANT||ast==A_ACK)&&a_match)begin
     lane2_cache_wr=1;lane2_ok=cache_ok;
    end
    if(bst==B_IDLE&&(!backend_req||!b_shadow))backend_ready=1;
    else if(bst==B_GRANT&&b_match)begin
     backend_ready=1;shadow_slot_valid=1;shadow_slot=b_addr[22:12];shadow_slot_page=b_addr[22:12];
    end
   end
  end
 end
 logic fail_now,fail_wr;
 logic [26:0] fail_addr;
 logic [2:0] fail_owner,fail_status;
 always_comb begin
  fail_now=0;fail_addr=0;fail_owner=0;fail_status=0;fail_wr=0;
  if(p3&&!fault)begin
   if(bst==B_IDLE&&backend_req&&b_shadow&&b_malformed)begin
    fail_now=1;fail_addr=backend_addr;fail_owner=backend_owner;fail_wr=backend_wr;fail_status=3'd3;
   end else if(ast==A_IDLE&&lane2_wr&&a_shadow&&a_malformed&&!abort)begin
    fail_now=1;fail_addr=lane2_addr;fail_owner=3'd2;fail_wr=1;fail_status=3'd3;
   end else if((bst==B_GRANT&&!b_match)||(bst==B_WAIT&&backend_req&&!b_match&&!abort))begin
    fail_now=1;fail_addr=b_addr;fail_owner=b_owner;fail_wr=b_wr;fail_status=3'd4;
   end else if((ast==A_GRANT&&!a_match&&(!cache_ok||lane2_wr))||(ast==A_WAIT&&lane2_wr&&!a_match&&!abort)||
               (ast==A_ACK&&lane2_wr&&!a_match))begin
    fail_now=1;fail_addr=a_addr;fail_owner=3'd2;fail_wr=1;fail_status=3'd4;
   end else if(backend_done&&backend_req&&b_shadow&&!(bst==B_GRANT&&b_match))begin
    fail_now=1;fail_addr=backend_addr;fail_owner=backend_owner;fail_wr=backend_wr;fail_status=3'd4;
   end
  end
 end
 always_ff @(posedge clk) begin
  if(rst)begin
   ast<=A_IDLE;bst<=B_IDLE;
   a_addr<=0;a_mask<=0;b_addr<=0;b_owner<=0;b_wr<=0;
   fault<=0;fault_addr<=0;fault_owner<=0;fault_status<=0;fault_wr<=0;
  end else if(p3)begin
   if(fail_now)begin fault<=1;fault_addr<=fail_addr;fault_owner<=fail_owner;fault_status<=fail_status;fault_wr<=fail_wr;end
   if(want_a)begin ast<=A_WAIT;a_addr<=lane2_addr;a_mask<=lane2_mask;end
   if(want_b)begin bst<=B_WAIT;b_addr<=backend_addr;b_owner<=backend_owner;b_wr<=backend_wr;end
   case(ast)
    A_IDLE: if(lane2_wr&&a_shadow&&abort)ast<=A_DROP;
    A_WAIT: begin
     if(!abort&&a_match&&!fault&&!fail_now)ast<=A_GRANT;
     else ast<=A_DROP;
    end
    A_GRANT: if(cache_ok)begin if(a_match)ast<=A_ACK; else if(!lane2_wr)ast<=A_RETIRE; end
    A_ACK: if(!lane2_wr)ast<=A_RETIRE;
    A_RETIRE: if(!cache_ok)ast<=A_IDLE;
    A_DROP: if(!lane2_wr&&!cache_ok)ast<=A_IDLE;
    default: ast<=A_IDLE;
   endcase
   case(bst)
    B_IDLE: ;
    // P516 abort does not cancel a matched backend request; upstream already
    // admitted it (dirty cache victim/read). If it drops, discard the lookup.
    B_WAIT: if(b_match&&!fault&&!fail_now)bst<=B_GRANT;else bst<=B_DROP;
    B_GRANT: if(backend_done&&b_match)bst<=B_DROP;
    B_DROP: if(!backend_req&&!backend_done)bst<=B_IDLE;
    default: bst<=B_IDLE;
   endcase
  end
 end
endmodule

