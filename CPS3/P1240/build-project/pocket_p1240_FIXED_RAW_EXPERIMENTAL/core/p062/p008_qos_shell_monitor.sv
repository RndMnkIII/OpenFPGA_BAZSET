// Candidate only: P007 measured model bounds, not a board guarantee.
// Rate qualified for 19/48918 CPS3 native sample CE: 2574 or 2575 clocks.
module p008_qos_shell_monitor(
 input logic clk,rst,sample_cen,mixer_busy,
 input logic [1:0] profile,input logic p2_si,
 input logic [3:0] mixer_voice,
 input logic owner_active,owner_rdy,
 input logic [2:0] owner,
 output logic pcm_guard,pcm_budget_valid,
 output logic [4:0] pcm_remaining,
 output logic [11:0] pcm_slack,
 output logic bound_fault,phase_fault,
 input logic phys_req,
 input logic [1:0] diag_bank, output logic [11:0] diag_bound_first,
 output wire [4:0] pcm_accept_fixed
);
 localparam [11:0] SHORT_BOUND=73,LONG_BOUND=225,GUARD_START=2340;
 wire re_slow=(profile==0&&p2_si);
 wire wide_pcm=(profile==1)||((profile==0||profile==2)&&p2_si);
 // 80-cycle external PCM + 48-cycle internal reserve per voice.
 // 2200 - (16*128 + 16) = 136; never use the former 248-cycle allowance.
 wire [11:0] wide_headroom=12'd136+{1'b0,mixer_voice,7'b0};
 logic seen;
 logic [11:0] age,owner_age;
 logic [12:0] owner_bound;
 logic busy_budget,predictive_budget;
 logic [11:0] busy_headroom;
 logic [12:0] busy_delta;
 logic [11:0] predictive_slack;
 // Headroom = 2200 - (121*(16-voice)+16). Constant decode;
 // compute both outcomes independently and select only at the output.
 always_comb begin
   case(mixer_voice)
     4'd0: busy_headroom=12'd248;
     4'd1: busy_headroom=12'd369;
     4'd2: busy_headroom=12'd490;
     4'd3: busy_headroom=12'd611;
     4'd4: busy_headroom=12'd732;
     4'd5: busy_headroom=12'd853;
     4'd6: busy_headroom=12'd974;
     4'd7: busy_headroom=12'd1095;
     4'd8: busy_headroom=12'd1216;
     4'd9: busy_headroom=12'd1337;
     4'd10: busy_headroom=12'd1458;
     4'd11: busy_headroom=12'd1579;
     4'd12: busy_headroom=12'd1700;
     4'd13: busy_headroom=12'd1821;
     4'd14: busy_headroom=12'd1942;
     4'd15: busy_headroom=12'd2063;
     default: busy_headroom=12'd248;
   endcase
 end
 assign busy_delta={1'b0,(wide_pcm?wide_headroom:busy_headroom)}-{1'b0,age};
 assign predictive_slack=(wide_pcm?12'd2709:12'd2821)-age;
 always_comb begin
   owner_bound=(wide_pcm&&owner==1)?13'd80:(profile==1&&owner==2)?13'd104:re_slow ? (owner==0?13'd600:owner==1?13'd73:13'd320) : profile==3 ? (owner==0?13'd600:owner==1?13'd73:13'd320) : (owner==0)?(profile==2?13'd600:13'd104):(owner==3&&profile!=0)||(owner==2&&profile==2)?13'd320:(owner==3 || owner==4)?{1'b0,LONG_BOUND}:{1'b0,SHORT_BOUND};
   // Unknown phase: strict until first native CE; phase fault abandons prediction,
   // continues PCM priority while actually busy, and reports qualification lost.
   pcm_guard=(!seen&&!phase_fault)||sample_cen||mixer_busy||(!phase_fault&&age>=(profile==0&&!re_slow?GUARD_START:profile==1?12'd2240:12'd1950));
   pcm_budget_valid=seen&&!bound_fault&&!phase_fault;
   pcm_remaining=mixer_busy&&!sample_cen ? 5'd16-{1'b0,mixer_voice} : 5'd16;
   busy_budget=mixer_busy&&!sample_cen;
   predictive_budget=(profile!=0||re_slow) && seen && !sample_cen && !phase_fault && age<12'd2574;
   // For a busy sample, clamp (248+121*voice)-age at zero.
   // Otherwise the predictive branch has age<2574, so 2821-age
   // cannot underflow. Idle/new-sample headroom is exactly 248.
   pcm_slack=busy_budget ? (busy_delta[12]?12'd0:busy_delta[11:0]) :
             predictive_budget ? predictive_slack : (wide_pcm?12'd136:12'd248);
 end
 // A24: fixed production thresholds {73,104,225,320,600} directly
 // compare age with predecoded constant cutoff, not numeric slack.
 // Numeric slack, faults and ownership remain unchanged.
  // One narrow-stride modulo age and first-wrap flag shared by all
  // threshold counters. Wide stride uses existing age[6:0].
  // At age saturation every threshold already reached 16.
  reg [6:0] narrow_phase;
  reg narrow_wrapped;
  always_ff @(posedge clk) begin
      if(rst || sample_cen) begin narrow_phase<=0; narrow_wrapped<=0; end
      else if(narrow_phase==7'd120) begin narrow_phase<=0; narrow_wrapped<=1; end
      else narrow_phase<=narrow_phase+1'b1;
  end
 genvar a24_i;
 generate for(a24_i=0;a24_i<5;a24_i=a24_i+1) begin: a24_fixed
   localparam [12:0] COST=a24_i==0?13'd73:a24_i==1?13'd104:a24_i==2?13'd225:a24_i==3?13'd320:13'd600;

    // P1049: keep the five minimum admissible voices for each PCM
    // stride in lockstep with age. This is an exact inverse of the
    // old (base + stride*voice - age >= COST) table comparison.
    //
    // At age zero, the smallest legal voice has nonnegative cutoff.
    // The first inadmissible age increments that voice threshold.
    // Threshold 16 is saturated (!any legal four-bit voice).
    // All counters reset on exactly the same edges as age.
    localparam integer N_V0=(13'd248>=COST)?0:((32'(COST)-248+120)/121);
    localparam integer W_V0=(13'd136>=COST)?0:((32'(COST)-136+127)/128);
    localparam [7:0] N_C0=8'(248+121*N_V0-32'(COST));
    localparam [7:0] W_C0=8'(136+128*W_V0-32'(COST));
    localparam [6:0] N_PHASE=7'(N_C0%8'd121);
    localparam N_NEEDS_WRAP=N_C0>=8'd121;
    localparam [6:0] W_PHASE=W_C0[6:0];
    reg [4:0] narrow_min,wide_min;
    always_ff @(posedge clk) begin
        if(rst || sample_cen) begin
            narrow_min <= 5'(N_V0);
            wide_min <= 5'(W_V0);
        end else begin
            if(narrow_min!=5'd16 && narrow_phase==N_PHASE &&
               (!N_NEEDS_WRAP || narrow_wrapped))
                narrow_min <= narrow_min + 1'b1;
            if(wide_min!=5'd16 && age[6:0]==W_PHASE)
                wide_min <= wide_min + 1'b1;
        end
    end
    assign pcm_accept_fixed[a24_i] = wide_pcm ?
         (busy_budget ? ({1'b0,mixer_voice}>=wide_min) :
          predictive_budget ? (age <= (12'd2709-COST[11:0])) : (13'd136>=COST)) :
         (busy_budget ? ({1'b0,mixer_voice}>=narrow_min) :
          predictive_budget ? (age <= (12'd2821-COST[11:0])) : (13'd248>=COST));
 end endgenerate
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
     // Profile3 PCM proof covers only SDR-mapped sample ranges. A real PSRAM
     // PCM request invalidates prediction immediately; do not deny the read.
     if(profile==3&&owner_active&&owner==1&&phys_req&&diag_bank!=0)begin
       bound_fault<=1;
       if(!bound_fault&&!(mixer_busy&&(age>=12'd2200||sample_cen)))
         diag_bound_first<={1'b0,owner,diag_bank,6'd0};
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
