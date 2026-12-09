// Source-only startup qualifier; NOT a PLL, pad-safe-stop or device proof.
// Starts once per FPGA configuration, no runtime reset/re-arm.
// Each raw lock input must originate from an independently qualified real
// clock/phase source; asserting raw_all_lock is a platform contract.
module p009_clock_startup #(
 parameter integer HOST_SETTLE_CYCLES=32768,
 parameter integer LOCK_STABLE_CYCLES=16
)(
 input logic host_clk,raw_all_lock,
 output logic cold_reset=1'b1,
 output wire qualified_lock,
 output logic startup_fault=1'b0
);
 localparam H=$clog2(HOST_SETTLE_CYCLES+1), L=$clog2(LOCK_STABLE_CYCLES+1);
 logic [H-1:0] host_count='0;
 logic [L-1:0] lock_count='0;
 (* async_reg="true", preserve *) logic [1:0] lock_release=0;
 always_ff @(posedge host_clk or negedge raw_all_lock)
  if(!raw_all_lock)lock_release<=0;else lock_release<={lock_release[0],1'b1};
 // APF's separate configuration reset watermark must still be validated
 // against this independent timer in the final integration.
 always_ff @(posedge host_clk) begin
  if(host_count<H'(HOST_SETTLE_CYCLES))host_count<=host_count+1'b1;
  if(!lock_release[1])lock_count<=0;
  else if(lock_count<L'(LOCK_STABLE_CYCLES))lock_count<=lock_count+1'b1;
  if(cold_reset && host_count==H'(HOST_SETTLE_CYCLES)
       && lock_count==L'(LOCK_STABLE_CYCLES) && lock_release[1])
   cold_reset<=0;
 end
 // A fault during the downstream four-sample lock monitor arm window
 // must not be disguised by re-lock. Keep cold_reset deasserted forever.
 wire capture_loss=!cold_reset&&!raw_all_lock;
 always_ff @(posedge host_clk or posedge capture_loss)
  if(capture_loss)startup_fault<=1;
 assign qualified_lock=!cold_reset&&raw_all_lock&&!startup_fault;
endmodule
