// Isolated D009 main-CPU-only experiment; never active without A/B verification.
// Nominal phase pulses are never suppressed. Credit only actual S4 repeats.
module d009_wait_ce_scheduler #(
 parameter integer MAX_DEBT=16,
 parameter integer W=$clog2(MAX_DEBT+1)
)(
 input wire clk,clock_reset,enable,nominal_ce,wait_repeat,external_cycle,bus_pending,
 output wire phi1,phi2,extra,lost_cycle,
 output reg [W-1:0] debt
);
 reg phase,repay_token;
 wire [W:0] debt_plus={1'b0,debt}+2;
 assign lost_cycle=!clock_reset&&enable&&nominal_ce&&!phase&&wait_repeat&&external_cycle;
 assign extra=!clock_reset&&enable&&repay_token&&(debt!=0)&&!nominal_ce&&!wait_repeat&&!bus_pending;
 wire ce=!clock_reset&&(nominal_ce||extra);
 assign phi1=ce&&!phase;
 assign phi2=ce&&phase;
 always @(posedge clk)begin
  if(clock_reset)begin phase<=0;repay_token<=0;debt<=0;end
  else begin
   if(ce)phase<=~phase;
   if(!enable)begin debt<=0;repay_token<=0;end
   else begin
    if(nominal_ce)repay_token<=1;else if(extra)repay_token<=0;
    if(lost_cycle)debt<=debt_plus>(W+1)'(MAX_DEBT)?W'(MAX_DEBT):debt_plus[W-1:0];
    else if(extra)debt<=debt-1'b1;
   end
  end
 end
endmodule
