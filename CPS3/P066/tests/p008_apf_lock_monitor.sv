// Candidate guard only; direct host clock and qualified external lock/reset.
// No memory-controller reset is generated from lock. Asynchronous preset
// captures loss during a stopped system clock, conditional on device min pulse.
module p008_apf_lock_monitor #(
 parameter integer QUAL=4
)(
 input logic host_clk,sys_clk,host_rst,sys_rst,raw_lock,
 output wire host_ready, output logic host_fault,
 output wire sys_ready, output logic sys_fault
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
 (* async_reg="true", preserve *) logic rm,rs,fm;
 always_ff @(posedge sys_clk or posedge sys_rst)begin
  if(sys_rst)begin rm<=0;rs<=0;fm<=0;sys_fault<=0;end
  else begin rm<=host_ready;rs<=rm;fm<=host_fault;sys_fault<=fm;end
 end
 assign sys_ready=rs&&!sys_fault;
endmodule
