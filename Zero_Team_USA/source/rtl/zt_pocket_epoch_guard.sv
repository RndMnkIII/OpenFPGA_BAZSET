// Pocket cold-admission interlock. This is a platform protocol block, not game logic.
// Inputs sync to clk_sys; independent host-domain fault latch and common cold
// reset must be provided by physical shell. No hot reload until quiesce proof.
module zt_pocket_epoch_guard(
 input wire clk_sys,cold_reset_sys,pll_locked,phy_ready,clock_fault_sticky,
 input wire host_reset,game_reset,begin_load,
 output wire permit_begin,storage_ready,transport_epoch_reset,
 output reg epoch_fault=0
);
 reg began=0;
 assign transport_epoch_reset=cold_reset_sys||!pll_locked||clock_fault_sticky||epoch_fault;
 assign storage_ready=!transport_epoch_reset&&phy_ready;
 assign permit_begin=begin_load&&!began&&host_reset&&game_reset&&storage_ready;
 always @(posedge clk_sys) begin
  if(cold_reset_sys) begin began<=0;epoch_fault<=0;end
  else begin
   if(permit_begin) began<=1;
   if((begin_load&&!permit_begin)||(began&&(!pll_locked||!phy_ready||clock_fault_sticky)))
    epoch_fault<=1;
  end
 end
endmodule
