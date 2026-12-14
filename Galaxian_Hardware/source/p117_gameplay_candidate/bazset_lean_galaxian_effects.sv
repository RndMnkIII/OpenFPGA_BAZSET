// Galaxian fixed-point effects: exact arithmetic from P114, serialized onto
// one 24x26 signed multiplier. Contract: timer_ce at least 4 sys clocks
// apart; sample_ce coincides with every 32nd timer_ce. No sample consumer
// observes new hit/fire PCM before the next sample_ce (true of endpoint).
module bazset_lean_galaxian_effects (
 input wire clk,reset,timer_ce,sample_ce,noise_latched,hit,fire,
 output reg signed [15:0] hit_pcm,fire_pcm
);
 localparam signed [23:0] V5=24'sd5242880, V4=24'sd4194304,
  V33=24'sd3460301,V2=24'sd2097152,V15=24'sd1572864,V025=24'sd262144;
 localparam signed [25:0] RC_HIT=26'sd924,RC_FIRE=26'sd3495,
  RC_SWEEP=26'sd3380,RC_555_UP=26'sd34099,RC_555_DN=26'sd49575,
  CV_SWEEP=26'sd13751816,HIT_DIV=26'sd2145923,HIT_A1=26'sd33398327,
  HIT_A2=-26'sd16629150,HIT_B0=-26'sd906792;
 reg signed [23:0] hit_cap,fire_cap,fire_sweep,vco_cap;
 reg vco_high;
 reg signed [23:0] hit_x1,hit_x2,hit_y1,hit_y2;
 reg signed [23:0] cv_hold,hit_x_hold;
 reg vco_pending;
 reg hit_hold,fire_hold,noise_hold,vco_high_hold;
 reg [2:0] sample_stage;
 reg signed [51:0] acc;
 wire signed [23:0] vco_low=cv_hold >>> 1;
 wire vco_charging=(vco_cap>=cv_hold)?1'b0:(vco_cap<=vco_low)?1'b1:vco_high;
 reg signed [23:0] mul_a;
 reg signed [25:0] mul_b;
 always @* begin
   mul_a=0;mul_b=0;
   if(timer_ce) begin mul_a=fire_sweep;mul_b=CV_SWEEP;end
   else if(vco_pending) begin
     mul_a=vco_charging?(V5-vco_cap):vco_cap;
     mul_b=vco_charging?RC_555_UP:RC_555_DN;
   end else case(sample_stage)
     1:begin mul_a=(fire_hold?24'sd0:V4)-fire_sweep;mul_b=RC_SWEEP;end
     2:begin mul_a=hit_cap;mul_b=RC_HIT;end
     3:begin mul_a=fire_cap;mul_b=RC_FIRE;end
     4:begin mul_a=noise_hold?hit_cap:24'sd0;mul_b=HIT_DIV;end
     5:begin mul_a=hit_y1;mul_b=HIT_A1;end
     6:begin mul_a=hit_y2;mul_b=HIT_A2;end
     7:begin mul_a=hit_x_hold-hit_x2;mul_b=HIT_B0;end
     default:begin end
   endcase
 end
 wire signed [49:0] product=mul_a*mul_b;
 wire signed [23:0] rounded=24'((product+50'sd8388608) >>> 24);
 wire signed [23:0] fire_cv=(noise_latched?24'sd756350:24'sd0)+rounded;
 wire signed [23:0] vco_trial=vco_charging?vco_cap+rounded:vco_cap-rounded;
 wire signed [23:0] fire_cap_next=fire_hold?V33:vco_high_hold?
     fire_cap-rounded:fire_cap;
 wire signed [51:0] product_ext={{2{product[49]}},product};
 wire signed [51:0] sum=acc+product_ext;
 wire signed [51:0] hit_trial=(sum+52'sd8388608)>>>24;
 wire signed [23:0] hit_limited=hit_trial>52'sd1572864 ?V15:
     hit_trial < -52'sd2097152 ? -V2:hit_trial[23:0];
 always @(posedge clk) begin
   if(reset) begin
     hit_cap<=0;fire_cap<=0;fire_sweep<=0;vco_cap<=0;vco_high<=1;
     hit_x1<=0;hit_x2<=0;hit_y1<=0;hit_y2<=0;
     hit_pcm<=0;fire_pcm<=0;
     cv_hold<=0;hit_x_hold<=0;vco_pending<=0;
     hit_hold<=0;fire_hold<=0;noise_hold<=0;vco_high_hold<=0;
     sample_stage<=0;acc<=0;
   end else if(timer_ce) begin
     cv_hold<=fire_cv;
     vco_pending<=fire_cv>=V025;
     if(sample_ce)begin
       hit_hold<=hit;fire_hold<=fire;noise_hold<=noise_latched;
       vco_high_hold<=vco_high;sample_stage<=1;
     end
   end else if(vco_pending)begin
     vco_pending<=0;
     if(vco_charging) begin
       if(vco_trial>=cv_hold)begin vco_cap<=cv_hold;vco_high<=0;end
       else begin vco_cap<=vco_trial;vco_high<=1;end
     end else begin
       if(vco_trial<=vco_low)begin vco_cap<=vco_low;vco_high<=1;end
       else begin vco_cap<=vco_trial;vco_high<=0;end
     end
   end else if(sample_stage!=0)begin
     sample_stage<=sample_stage+1'b1;
     case(sample_stage)
       1:fire_sweep<=fire_sweep+rounded;
       2:hit_cap<=hit_hold?V33:noise_hold?hit_cap-rounded:hit_cap;
       3:begin fire_cap<=fire_cap_next;fire_pcm<=vco_high_hold?fire_cap_next[23:8]:16'sd0;end
       4:hit_x_hold<=rounded-V2;
       5:acc<=product_ext;
       6:acc<=sum;
       7:begin
         hit_x2<=hit_x1;hit_x1<=hit_x_hold;
         hit_y2<=hit_y1;hit_y1<=hit_limited;
         hit_pcm<=hit_limited[23:8];
       end
       default:begin end
     endcase
   end
 end
endmodule

