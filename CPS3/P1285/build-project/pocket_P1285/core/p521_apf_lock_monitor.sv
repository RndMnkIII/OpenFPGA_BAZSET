// Candidate guard only; direct host clock and qualified external lock/reset.
// No memory-controller reset is generated from lock. Asynchronous preset
// captures loss during a stopped system clock, conditional on device min pulse.
module p008_apf_lock_monitor #(
 parameter integer QUAL=4
)(
 input logic host_clk,sys_clk,host_rst,sys_rst,raw_lock,
 output wire host_ready, output logic host_fault,
 output wire sys_ready, output wire sys_fault
);
 (* async_reg="true", preserve *) logic lm,ls;
 logic [$clog2(QUAL+1)-1:0] count;
 logic armed;
 // Host reset is asserted during cold configuration only. Never from loss.
 always_ff @(posedge host_clk or posedge host_rst) begin
  if(host_rst)begin lm<=0;ls<=0;count<=0;armed<=0;end
  else begin
   lm<=raw_lock;ls<=lm;
   if(!armed)begin
    if(!ls)count<=0;
    else if(count==$clog2(QUAL+1)'(QUAL-1))armed<=1;
    else count<=count+1'b1;
   end
  end
 end
 // Async-set FF with synchronous reconfiguration clear. Do not use this
 // as a clock or controller reset. Vendor pulse/STA qualification required.
 wire capture_loss=armed&&!raw_lock&&!host_rst;
 always_ff @(posedge host_clk or posedge capture_loss)
  if(capture_loss)host_fault<=1;else if(host_rst)host_fault<=0;
 assign host_ready=armed&&ls&&!host_fault;
 (* async_reg="true", preserve *) logic rm,rs,fm,sys_fault_sync;
 always_ff @(posedge sys_clk or posedge sys_rst)begin
  if(sys_rst)begin rm<=0;rs<=0;fm<=0;sys_fault_sync<=0;end
  else begin rm<=host_ready;rs<=rm;fm<=host_fault;sys_fault_sync<=fm;end
 end
 // Local fail-fast ready: asynchronous loss assertion, synchronous two-edge
 // release. The provider is permanently FAULT after any post-release loss.
 (* async_reg="true", preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED" *)
 logic [1:0] local_lock=2'b00;
 always_ff @(posedge sys_clk or negedge raw_lock)
  if(!raw_lock)local_lock<=2'b00;
  else local_lock<={local_lock[0],1'b1};
 // Arm before exposing ready; no transient readiness if raw lock falls while
 // the older host-ready crossing is in flight. Never arm from raw alone.
 (* preserve *) logic sys_armed=1'b0;
 always_ff @(posedge sys_clk or posedge sys_rst)
  if(sys_rst)sys_armed<=1'b0;
  else if(rs&&local_lock[1]&&!sys_fault_sync)sys_armed<=1'b1;
 // Receiver-domain sticky loss assertion reaches readiness and the setup
 // supervisor's healthy gate without two extra sys-clock cycles. Never reset
 // or restart physical memory on loss. Cold reset is reconfiguration only.
 (* preserve *) logic local_loss=1'b0;
 // P592: the existing async-assert local_lock chain holds a loss
 // until at least two receiver edges even if raw lock returns. Deliver the
 // fail-fast loss immediately from stage 1, and latch it on the first active
 // sys edge. The sticky register no longer has an asynchronous preset.
 wire capture_sys_loss=sys_armed&&!local_lock[1]&&!sys_rst;
 always_ff @(posedge sys_clk)
  if(sys_rst)local_loss<=1'b0;
  else if(capture_sys_loss)local_loss<=1'b1;
 assign sys_fault=sys_fault_sync||local_loss||capture_sys_loss;
 assign sys_ready=rs&&sys_armed&&local_lock[1]&&!sys_fault;
endmodule
