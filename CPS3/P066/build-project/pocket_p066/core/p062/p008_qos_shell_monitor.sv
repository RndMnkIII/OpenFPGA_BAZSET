// Candidate only: P007 measured model bounds, not a board guarantee.
// Rate qualified for 19/48918 CPS3 native sample CE: 2574 or 2575 clocks.
module p008_qos_shell_monitor(
 input logic clk,rst,sample_cen,mixer_busy,
 input logic [3:0] mixer_voice,
 input logic owner_active,owner_rdy,
 input logic [2:0] owner,
 output logic pcm_guard,pcm_budget_valid,
 output logic [4:0] pcm_remaining,
 output logic [11:0] pcm_slack,
 output logic bound_fault,phase_fault,
 input logic [1:0] diag_bank, output logic [11:0] diag_bound_first
);
 localparam [11:0] SHORT_BOUND=73,LONG_BOUND=225,GUARD_START=2340;
 logic seen;
 logic [11:0] age,owner_age;
 logic [12:0] reserve,available,owner_bound;
 always_comb begin
   owner_bound=(owner==0)?13'd104:(owner==3 || owner==4)?{1'b0,LONG_BOUND}:{1'b0,SHORT_BOUND};
   // Unknown phase: strict until first native CE; phase fault abandons prediction,
   // continues PCM priority while actually busy, and reports qualification lost.
   pcm_guard=(!seen&&!phase_fault)||sample_cen||mixer_busy||(!phase_fault&&age>=GUARD_START);
   pcm_budget_valid=seen&&!bound_fault&&!phase_fault;
   pcm_remaining=mixer_busy&&!sample_cen ? 5'd16-{1'b0,mixer_voice} : 5'd16;
   available=mixer_busy&&!sample_cen ? (age<2200?13'd2200-{1'b0,age}:13'd0) : 13'd2200;
   // 121 = 73 measured short owner bound + 48 measured per-voice overhead.
   // Explicit shifts keep the small arithmetic implementation visible.
   reserve=({8'd0,pcm_remaining}<<7)-({8'd0,pcm_remaining}<<3)+{8'd0,pcm_remaining}+13'd16;
   pcm_slack=available>reserve?12'(available-reserve):12'd0;
 end
 always_ff @(posedge clk) begin
   if(rst)begin seen<=0;age<=0;owner_age<=0;phase_fault<=0;bound_fault<=0;diag_bound_first<=0;end
   else begin
     if(sample_cen)begin
       if(seen&&age!=12'd2573&&age!=12'd2574)phase_fault<=1;
       age<=0;seen<=1;
     end else begin
       if(age!=12'hfff)age<=age+1'b1;
       if(seen&&age>=12'd2575)phase_fault<=1;
     end
     if(mixer_busy&&(age>=12'd2200||sample_cen))begin
       bound_fault<=1;
       if(!bound_fault)diag_bound_first<={1'b1,owner,diag_bank,6'd0};
     end
     if(!owner_active)owner_age<=0;
     else begin
       if(owner_age!=12'hfff)owner_age<=owner_age+1'b1;
       // First active cycle age=0. Include two clocks of regrant allowance.
       // Flag an unfinished owner when its total bound is already exhausted.
       if(({1'b0,owner_age}+13'd3)>owner_bound ||
         (!owner_rdy&&({1'b0,owner_age}+13'd3)==owner_bound))begin
         bound_fault<=1;
         if(!bound_fault&&!(mixer_busy&&(age>=12'd2200||sample_cen)))
           diag_bound_first<={1'b0,owner,diag_bank,(|owner_age[11:9])?6'h3f:owner_age[8:3]};
       end
     end
   end
 end
endmodule
