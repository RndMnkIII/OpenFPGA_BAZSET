// Exact fixed-point Galaxian background circuit, serialized 3 astable
// updates + low-pass/DC filter onto one signed 25x13 multiplier.
// Contract: sample_ce at least 6 clocks apart. Endpoint reads pcm_voltage
// at sample_ce, never during the five internal update cycles.
module bazset_lean_galaxian_bg_discrete (
 input wire clk,reset,sample_ce,
 input wire [3:0] lfo,input wire [2:0] fs_enable,
 output reg signed [15:0] pcm,
 output wire signed [15:0] pcm_voltage
);
 reg [31:0] lfo_phase;
 reg [31:0] lfo_step;
 always @* begin
   case(lfo)
       0: lfo_step=32'd506073;
       1: lfo_step=32'd481494;
       2: lfo_step=32'd453777;
       3: lfo_step=32'd429198;
       4: lfo_step=32'd394349;
       5: lfo_step=32'd369770;
       6: lfo_step=32'd342053;
       7: lfo_step=32'd317474;
       8: lfo_step=32'd260281;
       9: lfo_step=32'd235702;
      10: lfo_step=32'd207985;
      11: lfo_step=32'd183406;
      12: lfo_step=32'd148558;
      13: lfo_step=32'd123979;
      14: lfo_step=32'd96262;
      default: lfo_step=32'd71682;
   endcase
 end
 wire [20:0] ramp={1'b0,lfo_phase[31:12]};
 wire [20:0] cv_delta=(ramp >> 1)-(ramp >> 6)-(ramp >> 7)
                       -(ramp >> 10)-(ramp >> 12)-(ramp >> 13);
 wire [20:0] cv=21'd275158+cv_delta;
 reg [20:0] capacitor[0:2];
 reg [2:0] high;
 wire [14:0] raw_mix=((fs_enable[0]&&high[0])?15'd6144:15'd0)
                    +((fs_enable[1]&&high[1])?15'd6144:15'd0)
                    +((fs_enable[2]&&high[2])?15'd6144:15'd0);
 reg signed [23:0] lp_q8,dc_q8;
 wire signed [23:0] raw_q8=$signed({1'b0,raw_mix,8'b0});
 wire signed [24:0] centered_q8=lp_q8-dc_q8;
 assign pcm_voltage=lp_q8>>>8;
 reg [2:0] stage;
 reg [2:0] pending;
 reg [20:0] cv_hold;
 reg signed [24:0] lp_err_hold,dc_err_hold;
 reg [20:0] cap_selected;
 reg high_selected;
 reg [12:0] charge_k,discharge_k;
 always @* begin
   case(stage)
      1:begin cap_selected=capacitor[0];high_selected=high[0];charge_k=13'd239;discharge_k=13'd290;end
      2:begin cap_selected=capacitor[1];high_selected=high[1];charge_k=13'd317;discharge_k=13'd412;end
      3:begin cap_selected=capacitor[2];high_selected=high[2];charge_k=13'd425;discharge_k=13'd618;end
      default:begin cap_selected=0;high_selected=0;charge_k=0;discharge_k=0;end
   endcase
 end
 wire [20:0] lower=cv_hold>>1;
 wire go_up=high_selected?(cap_selected<cv_hold):(cap_selected<=lower);
 wire [20:0] gap_selected=go_up?(21'd1048576-cap_selected):cap_selected;
 reg signed [24:0] mul_a;
 reg signed [12:0] mul_b;
 always @* begin
   case(stage)
      1,2,3:begin mul_a=$signed({4'b0,gap_selected});mul_b=$signed(go_up?charge_k:discharge_k);end
      4:begin mul_a=lp_err_hold;mul_b=13'sd3971;end
      5:begin mul_a=dc_err_hold;mul_b=13'sd171;end
      default:begin mul_a=0;mul_b=0;end
   endcase
 end
 wire signed [37:0] product=mul_a*mul_b;
 wire signed [23:0] delta=(product+38'sd32768)>>>16;
 wire [20:0] cap_up=cap_selected+delta[20:0];
 wire [20:0] cap_down=cap_selected-delta[20:0];
 reg [20:0] cap_next;
 reg high_next;
 always @* begin
   cap_next=cap_selected;high_next=high_selected;
   if(high_selected)begin
      if(cap_selected>=cv_hold)begin cap_next=cap_down;high_next=0;end
      else if(cap_up>=cv_hold)begin cap_next=cv_hold;high_next=0;end
      else cap_next=cap_up;
   end else begin
      if(cap_selected<=lower)begin cap_next=cap_up;high_next=1;end
      else if(cap_down<=lower)begin cap_next=lower;high_next=1;end
      else cap_next=cap_down;
   end
 end
 integer i;
 always @(posedge clk)begin
   if(reset)begin
      lfo_phase<=0;lp_q8<=0;dc_q8<=0;pcm<=0;stage<=0;pending<=0;
      cv_hold<=0;lp_err_hold<=0;dc_err_hold<=0;
      high<=0;for(i=0;i<3;i=i+1)capacitor[i]<=0;
   end else begin
      for(i=0;i<3;i=i+1)begin
        // A disable at ANY clock clears the oscillator and cancels the
        // pending sample update, even if reenabled before its MAC slot.
        if(!fs_enable[i])begin capacitor[i]<=0;high[i]<=0;pending[i]<=0;end
      end
      if(sample_ce)begin
        lfo_phase<=lfo_phase+lfo_step;
        cv_hold<=cv;lp_err_hold<=raw_q8-lp_q8;dc_err_hold<=lp_q8-dc_q8;
        pcm<=((centered_q8>>>2)-(centered_q8>>>5)+(centered_q8>>>8))>>>8;
        stage<=1;pending<=fs_enable;
      end else if(stage!=0)begin
        case(stage)
          1:if(pending[0]&&fs_enable[0])begin capacitor[0]<=cap_next;high[0]<=high_next;end
          2:if(pending[1]&&fs_enable[1])begin capacitor[1]<=cap_next;high[1]<=high_next;end
          3:if(pending[2]&&fs_enable[2])begin capacitor[2]<=cap_next;high[2]<=high_next;end
          4:lp_q8<=lp_q8+delta;
          5:dc_q8<=dc_q8+delta;
          default:begin end
        endcase
        stage<=(stage==5)?0:stage+1'b1;
      end
   end
 end
endmodule
