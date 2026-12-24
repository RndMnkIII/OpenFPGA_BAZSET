// P001 experimental 96MHz asynchronous SRAM controller. Source-only, never enabled.
// Independent lane masked writes; no-bubble reads; posted writes + byte forwarding.
// 6*10.4167ns read slot gives only 7.5ns over 55ns SRAM tAA: physical STA REQUIRED.
// B wins simultaneous overlapping lane writes conservatively for the *model*;
// conflict is sticky and such traces block equivalence (baseline BRAM undefined).
`default_nettype none
module spacegun_pocket_sram_engine #(
 parameter integer READ_CYCLES=6, RD_TO_WR=3, W_SETUP=1, W_LOW=5, W_HOLD=1, WR_TO_RD=1,
 parameter integer QAW=3, PHASE_SCHEDULE=0, PREP_ADDR_WRITE=0
)(
 input wire clk, cold_reset, bus_reset, write_epoch,
 input wire a_req,b_req,
 input wire[15:0] a_addr,b_addr,a_data,b_data,
 input wire[1:0] a_mask,b_mask,
 input wire a_read_active,b_read_active,
 output wire a_accept,b_accept,a_done,b_done,
 output wire[15:0] a_rdata,b_rdata,
 output wire drained,
`ifndef SYNTHESIS
 output reg same_lane_conflict,
 output reg[QAW:0] peak_writes,
`else
 output wire same_lane_conflict,
 output wire[QAW:0] peak_writes,
`endif
 output wire[16:0] sram_a,
 inout wire[15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
`ifdef SYNTHESIS
 // Compatibility ports only; old development conflict/peak logic is simulation-only.
 assign same_lane_conflict=1'b0;
 assign peak_writes={(QAW+1){1'b0}};
`endif
 localparam integer QDEPTH=1<<QAW;
 localparam [3:0] IDLE=0, READ=1, R2W=2, WSET=3, WLOW=4, WHOLD=5, W2R=6;
 reg[3:0] state;
 // Counter widths specialize only when all delays remain in the original
 // positive 8-bit domain. Preserve 8-bit behavior for nonstandard delays
 // (including zero, where countdown underflow would be significant).
 function automatic integer max2(input integer a,b);
  max2=(a>b)?a:b;
 endfunction
 localparam integer CNTMAX=max2(max2(max2(READ_CYCLES,RD_TO_WR),max2(W_SETUP,W_LOW)),max2(W_HOLD,WR_TO_RD));
 localparam integer CNW=(READ_CYCLES>0&&RD_TO_WR>0&&W_SETUP>0&&W_LOW>0&&W_HOLD>0&&WR_TO_RD>0&&CNTMAX<=255)?max2(1,$clog2(CNTMAX+1)):8;
 localparam integer RAW=(RD_TO_WR>=0&&RD_TO_WR<=255)?max2(1,$clog2(RD_TO_WR+1)):8;
 reg[CNW-1:0] countdown;
 reg[15:0] waddr[0:QDEPTH-1],wdata[0:QDEPTH-1];
 reg[1:0] wmask[0:QDEPTH-1];
 reg[QAW-1:0] head,tail;
 // Isolated P076 experiment: registered per-slot live state. The
 // queue data, head, tail, count and lane forwarding order are unchanged.
 // A simultaneous retirement and refill of the same physical slot is live.
 reg[QDEPTH-1:0] queue_live;
 reg[RAW-1:0] read_release_age;
 
 reg[QAW:0] count;
 reg[15:0] out_word;
 wire capture=state==READ&&countdown==1;
 wire retire_write=state==WHOLD&&countdown==1;
 // P003b: direct registered pin functions, NOT binary-state decode at pin.
 // Preserve is a synthesis intent; routed implementation and timing still required.
 // P077: pin registers drive pads ONLY. addr_q/ub_q/lb_q are the internal
 // copies read back by the queue; dont_merge keeps the pairs separate.
 (* preserve, dont_merge *) reg pin_oe_n,pin_we_n,pin_ub_n,pin_lb_n;
 (* preserve, dont_merge *) reg [15:0] pin_drive;
 (* preserve, dont_merge *) reg [16:0] pin_a;
 (* preserve, dont_merge *) reg [16:0] addr_q;
 (* preserve, dont_merge *) reg ub_q,lb_q;
 assign sram_a=pin_a;
 assign sram_oe_n=pin_oe_n;
 assign sram_we_n=pin_we_n;
 assign sram_ub_n=pin_ub_n;
 assign sram_lb_n=pin_lb_n;
 genvar gv_dq;
 generate for(gv_dq=0;gv_dq<16;gv_dq=gv_dq+1)begin:g_dq_pad
  assign sram_dq[gv_dq]=pin_drive[gv_dq]?out_word[gv_dq]:1'bz;
 end endgenerate

 reg ap,bp,owner_b,prefer_b,prefer_bw;
 reg[15:0] araddr,braddr;
 // In READ, registered pin address equals last launched read address.
 // All active_addr consumers are gated by READ/capture; no pad-input feedback.
 wire [15:0] active_addr=addr_q[15:0];
 wire ax_read=a_req&&a_mask==0;
 wire bx_read=b_req&&b_mask==0;
 wire ax_write=a_req&&a_mask!=0;
 wire bx_write=b_req&&b_mask!=0;
 wire reading_a=state==READ&&!owner_b;
 wire reading_b=state==READ&&owner_b;
 wire a_read_ok=!cold_reset&&!bus_reset&&ax_read&&!ap&&!reading_a;
 wire b_read_ok=!cold_reset&&!bus_reset&&bx_read&&!bp&&!reading_b;
 // Count retiring entry as available at this edge. A then B order.
 // Count is always 0..QDEPTH; a retiring entry offers one free word.
 // Threshold comparisons avoid constructing QDEPTH-count+retire_write.
 wire not_full=count!=(QAW+1)'(QDEPTH);
 wire have_one=not_full||retire_write;
 wire have_two=count<(QAW+1)'(QDEPTH-1)||(not_full&&retire_write);
 wire a_wpush=!cold_reset&&!bus_reset&&ax_write&&have_one&&(have_two||!bx_write||!prefer_bw);
 wire b_wpush=!cold_reset&&!bus_reset&&bx_write&&(a_wpush?have_two:have_one);
 wire[QAW-1:0] b_tail=tail+QAW'(a_wpush);
 // At most one push per parity: with A+B accepted, B occupies A+1
 // (including wrap). Factor A/B payload selection once per parity bank;
 // each physical slot still independently holds and exposes its CAM data.
 wire [33:0] even_push_word=(b_wpush&&!b_tail[0])?{b_addr,b_data,b_mask}:{a_addr,a_data,a_mask};
 wire [33:0] odd_push_word=(b_wpush&&b_tail[0])?{b_addr,b_data,b_mask}:{a_addr,a_data,a_mask};
 genvar gv_queue_write_slot;
 generate
 for(gv_queue_write_slot=0;gv_queue_write_slot<QDEPTH;gv_queue_write_slot=gv_queue_write_slot+1)begin:queue_write_slot
  wire a_hit=a_wpush&&(tail==QAW'(gv_queue_write_slot));
  wire b_hit=b_wpush&&(b_tail==QAW'(gv_queue_write_slot));
  always @(posedge clk)begin
   if(cold_reset) queue_live[gv_queue_write_slot]<=1'b0;
   else if(a_hit||b_hit) queue_live[gv_queue_write_slot]<=1'b1;
   else if(retire_write&&head==QAW'(gv_queue_write_slot)) queue_live[gv_queue_write_slot]<=1'b0;
   if(!cold_reset&&(a_hit||b_hit))
    {waddr[gv_queue_write_slot],wdata[gv_queue_write_slot],wmask[gv_queue_write_slot]}<=(gv_queue_write_slot%2)?odd_push_word:even_push_word;
  end
 end
 endgenerate
 // A/B pushes minus retirement is only {-1,0,+1,+2}. Encode the
 // two's-complement delta directly and use one count carry chain.
 wire push_both=a_wpush&&b_wpush;
 wire push_odd=a_wpush^b_wpush;
 wire dec_only=retire_write&&!a_wpush&&!b_wpush;
 wire inc_two=push_both&&!retire_write;
 wire[QAW:0] count_delta={{(QAW-1){dec_only}},(dec_only||inc_two),(push_odd^retire_write)};
 wire [QAW:0] next_count=count+count_delta;
 assign a_accept=a_read_ok||a_wpush;
 assign b_accept=b_read_ok||b_wpush;
 wire a_want=!bus_reset&&(ap||a_read_ok);
 wire b_want=!bus_reset&&(bp||b_read_ok);
 // Same-edge restart, no bubble after a completed read. Writes only
 // when no reader is pending at grant; once started they are nonpreemptible.
 wire available=state==IDLE||capture||(state==W2R&&countdown==1);
 wire launch_read=available&&!cold_reset&&(a_want||b_want);
 wire new_owner_b=b_want&&(!a_want||prefer_b);
 wire[15:0] next_raddr=new_owner_b?(bp?braddr:b_addr):(ap?araddr:a_addr);
 wire launch_write=available&&!cold_reset&&!launch_read&&count!=0&&(!PHASE_SCHEDULE||
   (write_epoch&&state!=READ&&read_release_age>=RD_TO_WR));

 // Same next-state transition is shared by functional FSM and pin registers;
 // launch precedence, same-edge read restart and write countdowns are unchanged.
 reg [3:0] next_state;
 always @* begin
  if(launch_read)next_state=READ;
  else if(launch_write)next_state=(capture||read_release_age<RD_TO_WR)?R2W:WSET;
  else case(state)
   READ:next_state=capture?IDLE:READ;
   R2W:next_state=countdown==1?WSET:R2W;
   WSET:next_state=countdown==1?WLOW:WSET;
   WLOW:next_state=countdown==1?WHOLD:WLOW;
   WHOLD:next_state=countdown==1?W2R:WHOLD;
   W2R:next_state=countdown==1?IDLE:W2R;
   default:next_state=IDLE;
  endcase
 end
 wire next_drive=next_state==WSET||next_state==WLOW||next_state==WHOLD;
 // Phase-scheduled experiment: release BE at WE rise so WHOLD
 // has inactive BE before a subsequent preposition at W2R.
 wire prep_enabled=PREP_ADDR_WRITE&&PHASE_SCHEDULE;
 wire next_lane=next_state==R2W||next_state==WSET||next_state==WLOW||
                (next_state==WHOLD&&!prep_enabled);
 wire [QAW-1:0] prep_head=head+QAW'(retire_write);
 // Sharing one physical queue address read port: retirement requires WHOLD,
 // while a new write requires available (IDLE/READ capture/W2R).
 // Thus prep_head==head on every new write; preserve default non-PREP mux.
 wire [15:0] shared_waddr=waddr[prep_enabled?prep_head:head];
 wire prep_write_address=prep_enabled&&state!=READ&&(next_state==IDLE||next_state==W2R);
 // When a write continues into an active lane state without a new launch,
 // registered active-low BE already represents the selected lane mask.
 // When entering any fresh write, freshly selected head mask takes precedence.
 wire [1:0] next_mask=launch_write?wmask[head]:~{ub_q,lb_q};
 // Cold reset asynchronously deactivates pin controls and DQ output.
 // Require reset sampled by functional FSM before release; PLL-lock
 // recovery/removal and reset-induced write truncation need hardware qualification.
 always @(posedge clk or posedge cold_reset)begin
  if(cold_reset)begin
   pin_oe_n<=1'b1;pin_we_n<=1'b1;pin_ub_n<=1'b1;pin_lb_n<=1'b1;pin_drive<=16'd0;
   ub_q<=1'b1;lb_q<=1'b1;out_word<=16'd0;
  end else begin
   pin_oe_n<=next_state!=READ;
   pin_we_n<=next_state!=WLOW;
   pin_ub_n<=next_state==READ?1'b0:next_lane?!next_mask[1]:1'b1;
   pin_lb_n<=next_state==READ?1'b0:next_lane?!next_mask[0]:1'b1;
   ub_q<=next_state==READ?1'b0:next_lane?!next_mask[1]:1'b1;
   lb_q<=next_state==READ?1'b0:next_lane?!next_mask[0]:1'b1;
   pin_drive<={16{next_drive}};
   if(launch_write)out_word<=wdata[head];
  end
 end

 function automatic[15:0] overlay(input[15:0] oldword,newword,input[1:0] mask);
  overlay={mask[1]?newword[15:8]:oldword[15:8],mask[0]?newword[7:0]:oldword[7:0]};
 endfunction
 // Queue CAM evaluated at read launch, NOT on pin-data critical capture path.
 // Per accepted write the active overlay is updated while waiting for data.
 reg[15:0] initial_overlay;
 reg[1:0] initial_mask;
 // Constant physical-slot CAM; select newest matching slot independently
 // for each byte before touching data. Wrapped (<head) slots are newer than
 // unwrapped slots. Highest index in the newest nonempty segment wins.
 // Wide data then has one flat masked-OR reduction instead of two
 // serial priority-word overlay chains and a final segment overlay.
 wire[QDEPTH-1:0] lo_match,hi_match,lo_wrap,hi_wrap,before_head;
 wire[QDEPTH-1:0] lo_eligible=lo_match&(before_head|{QDEPTH{!(|lo_wrap)}});
 wire[QDEPTH-1:0] hi_eligible=hi_match&(before_head|{QDEPTH{!(|hi_wrap)}});
 wire[QDEPTH-1:0] lo_winner,hi_winner;
 genvar gv_forward_slot;
 generate
 for(gv_forward_slot=0;gv_forward_slot<QDEPTH;gv_forward_slot=gv_forward_slot+1)begin:forward_slot
  assign before_head[gv_forward_slot]=(QAW'(gv_forward_slot)<head);
  wire live=queue_live[gv_forward_slot];
  wire match=live&&waddr[gv_forward_slot]==active_addr;
  assign lo_match[gv_forward_slot]=match&&wmask[gv_forward_slot][0];
  assign hi_match[gv_forward_slot]=match&&wmask[gv_forward_slot][1];
  assign lo_wrap[gv_forward_slot]=lo_match[gv_forward_slot]&&before_head[gv_forward_slot];
  assign hi_wrap[gv_forward_slot]=hi_match[gv_forward_slot]&&before_head[gv_forward_slot];
  assign lo_winner[gv_forward_slot]=lo_eligible[gv_forward_slot]&&!(|(lo_eligible>>(gv_forward_slot+1)));
  assign hi_winner[gv_forward_slot]=hi_eligible[gv_forward_slot]&&!(|(hi_eligible>>(gv_forward_slot+1)));
 end
 endgenerate
 integer i;
 always @* begin
  initial_overlay=16'd0;
  initial_mask={|hi_match,|lo_match};
  for(i=0;i<QDEPTH;i=i+1)begin
   initial_overlay[7:0]=initial_overlay[7:0]|({8{lo_winner[i]}}&wdata[i][7:0]);
   initial_overlay[15:8]=initial_overlay[15:8]|({8{hi_winner[i]}}&wdata[i][15:8]);
  end
 end
 reg[15:0] active_overlay,delayed_overlay;
 reg[1:0] active_mask,delayed_mask;
 wire a_to_active=a_wpush&&a_addr==active_addr;
 wire b_to_active=b_wpush&&b_addr==active_addr;
 // Launch and READ continuation are mutually exclusive. Select forwarding
 // base and per-writer lane enables once, then share the wide overlay.
 // Keep launch procedural-if semantics (unknown compare means no overlay),
 // unlike continuation's conditional operator, which merges unknown bits.
 reg first_read;
 reg[15:0] forward_base;
 reg[1:0] forward_base_mask,forward_a_mask,forward_b_mask;
 always @* begin
  // P077: the queue is searched in the first READ cycle from the registered
  // address, not at launch. No slot retires during READ and a write accepted on
  // the launch edge is already in the queue, so the captured word is identical.
  forward_base=first_read?initial_overlay:active_overlay;
  forward_base_mask=first_read?initial_mask:active_mask;
  forward_a_mask=a_to_active?a_mask:2'd0;
  forward_b_mask=b_to_active?b_mask:2'd0;
 end
 wire[15:0] forward_overlay=overlay(overlay(forward_base,a_data,forward_a_mask),b_data,forward_b_mask);
 wire[1:0] forward_mask=forward_base_mask|forward_a_mask|forward_b_mask;
 // Board's RAM q is itself registered before its registered CPU mux.
 // Capture path presents pre-edge q (through t-2); held state becomes
 // current q (through t-1) after the same edge.
 wire[15:0] capture_data=overlay(sram_dq,delayed_overlay,delayed_mask);
 wire[15:0] capture_hold=overlay(sram_dq,active_overlay,active_mask);
 reg a_postack,b_postack;
 // Combinational response on final read cycle permits DTACK evaluation at
 // that same capture edge. Adapter must not insert an extra output register.
 assign a_done=!bus_reset&&!cold_reset&&(a_postack||(capture&&!owner_b));
 assign b_done=!bus_reset&&!cold_reset&&(b_postack||(capture&&owner_b));
 reg av,bv;
 reg[15:0] ah,bh,ahaddr,bhaddr;
 assign a_rdata=capture&&!owner_b?capture_data:ah;
 assign b_rdata=capture&&owner_b?capture_data:bh;
 assign drained=count==0&&state==IDLE&&!ap&&!bp;
 // Delayed forwarding preserves baseline synchronous old-data q at the
 // write edge: accepted write becomes visible to already-held reads NEXT edge.
 // Store only the predicate needed on the next held-read forwarding
 // edge. A same-edge capture may change the held address; override the
 // default old-held comparison with the already-computed active match.
 reg pa_to_ah,pb_to_ah,pa_to_bh,pb_to_bh;
 reg[15:0] pad,pbd;
 reg[1:0] pam,pbm;
 always @(posedge clk)begin
  if(cold_reset)begin
   state<=IDLE;first_read<=1'b0;countdown<=0;read_release_age<=RAW'(RD_TO_WR);head<=0;tail<=0;count<=0;pin_a<=0;addr_q<=0;
   ap<=0;bp<=0;owner_b<=0;prefer_b<=0;prefer_bw<=0;araddr<=0;braddr<=0;
   active_overlay<=0;active_mask<=0;delayed_overlay<=0;delayed_mask<=0;av<=0;bv<=0;ah<=0;bh<=0;ahaddr<=0;bhaddr<=0;
   a_postack<=0;b_postack<=0;pa_to_ah<=0;pb_to_ah<=0;pa_to_bh<=0;pb_to_bh<=0;pad<=0;pbd<=0;pam<=0;pbm<=0;
`ifndef SYNTHESIS
   same_lane_conflict<=0;peak_writes<=0;
`endif
  end else begin
   state<=next_state;first_read<=launch_read;
   if(state==READ)read_release_age<=0;
   else if(read_release_age<RD_TO_WR)read_release_age<=read_release_age+1'b1;
   a_postack<=a_wpush;b_postack<=b_wpush;
   pa_to_ah<=a_wpush&&a_addr==ahaddr;pb_to_ah<=b_wpush&&b_addr==ahaddr;
   pa_to_bh<=a_wpush&&a_addr==bhaddr;pb_to_bh<=b_wpush&&b_addr==bhaddr;
   pad<=a_data;pbd<=b_data;pam<=a_mask;pbm<=b_mask;
   if(a_wpush!=b_wpush)prefer_bw<=a_wpush;
   if(a_wpush||b_wpush)tail<=tail+QAW'({push_both,push_odd});
   if(retire_write)head<=head+1'b1;
   count<=next_count;
`ifndef SYNTHESIS
   if(next_count>peak_writes)
    peak_writes<=next_count;
   if(a_wpush&&b_wpush&&a_addr==b_addr&&|(a_mask&b_mask))same_lane_conflict<=1;
`endif
   if(a_read_ok)begin ap<=1;araddr<=a_addr;end
   if(b_read_ok)begin bp<=1;braddr<=b_addr;end
   if(bus_reset)begin ap<=0;bp<=0;av<=0;bv<=0;end
   else begin
    if(!a_read_active)av<=0;
    if(!b_read_active)bv<=0;
    if(av&&a_read_active)begin
     ah<=overlay(overlay(ah,pad,pa_to_ah?pam:2'd0),pbd,pb_to_ah?pbm:2'd0);
    end
    if(bv&&b_read_active)begin
     bh<=overlay(overlay(bh,pad,pa_to_bh?pam:2'd0),pbd,pb_to_bh?pbm:2'd0);
    end
    if(capture)begin
     if(!owner_b&&a_read_active)begin av<=1;ah<=capture_hold;ahaddr<=active_addr;pa_to_ah<=a_to_active;pb_to_ah<=b_to_active;end
     if(owner_b&&b_read_active)begin bv<=1;bh<=capture_hold;bhaddr<=active_addr;pa_to_bh<=a_to_active;pb_to_bh<=b_to_active;end
    end
   end
   if(state==READ&&!capture)begin
    delayed_overlay<=forward_base;delayed_mask<=forward_base_mask;
    active_overlay<=forward_overlay;
    active_mask<=forward_mask;
   end
   if(launch_read)begin
    if(new_owner_b)bp<=0;else ap<=0;
    owner_b<=new_owner_b;prefer_b<=!new_owner_b;
    pin_a<={1'b0,next_raddr};addr_q<={1'b0,next_raddr};
    countdown<=CNW'(READ_CYCLES);
   end else if(launch_write)begin
    pin_a<={1'b0,shared_waddr};addr_q<={1'b0,shared_waddr};
    if(capture||read_release_age<RD_TO_WR)begin countdown<=CNW'(RD_TO_WR);end
    else begin countdown<=CNW'(W_SETUP);end
   end else begin
    // Address-only speculation while old byte enables are inactive.
    if(prep_write_address)begin
     if(count>(QAW+1)'(retire_write))begin pin_a<={1'b0,shared_waddr};addr_q<={1'b0,shared_waddr};end
     else if(a_wpush)begin pin_a<={1'b0,a_addr};addr_q<={1'b0,a_addr};end
     else if(b_wpush)begin pin_a<={1'b0,b_addr};addr_q<={1'b0,b_addr};end
    end
    case(state)
     READ:if(capture)begin countdown<=0;end else countdown<=countdown-1'b1;
     R2W:if(countdown==1)begin countdown<=CNW'(W_SETUP);end else countdown<=countdown-1'b1;
     WSET:if(countdown==1)begin countdown<=CNW'(W_LOW);end else countdown<=countdown-1'b1;
     WLOW:if(countdown==1)begin countdown<=CNW'(W_HOLD);end else countdown<=countdown-1'b1;
     WHOLD:if(countdown==1)begin countdown<=CNW'(WR_TO_RD);end else countdown<=countdown-1'b1;
     W2R:if(countdown==1)begin countdown<=0;end else countdown<=countdown-1'b1;
     default:;
    endcase
   end
  end
 end
endmodule
`default_nettype wire
