`timescale 1ns/1ps
module tb_analog_equiv;
reg clk=0; always #5 clk=~clk;
reg reset=1,sample_ce=0,noise_bit=0;
reg [7:0] pitch=0;
reg [3:0] va=0,fa=0,fc=0;
reg [2:0] closure=0;
reg [167:0] coeff_f1=0,coeff_f2v=0,coeff_fn=0,coeff_f2n=0,coeff_f3=0,coeff_f4=0,coeff_fx=0;
wire signed [15:0] pcm,ref_pcm;
wire valid,busy,overrun,ref_valid,ref_busy,ref_overrun;
sc01_analog_pipeline dut(.*);
sc01_analog_pipeline_ref refdut(.clk(clk),.reset(reset),.sample_ce(sample_ce),
 .pitch(pitch),.va(va),.fa(fa),.fc(fc),.closure(closure),.noise_bit(noise_bit),
 .coeff_f1(coeff_f1),.coeff_f2v(coeff_f2v),.coeff_fn(coeff_fn),.coeff_f2n(coeff_f2n),
 .coeff_f3(coeff_f3),.coeff_f4(coeff_f4),.coeff_fx(coeff_fx),
 .pcm(ref_pcm),.valid(ref_valid),.busy(ref_busy),.overrun(ref_overrun));
function automatic [167:0] coeff;
  reg signed [23:0] b0,b1,a1;
  begin
    b0=$urandom_range(1,1048576); b1=$signed($urandom_range(0,131072))-65536;
    a1=$signed($urandom_range(0,524288))-262144;
    coeff={48'd0,a1,48'd0,b1,b0};
  end
endfunction
integer i,j,max_latency=0,accepted=0,ref_count=0,cand_count=0; reg signed [15:0] expected;
initial begin
 repeat(3) @(negedge clk); reset=0;
 for(i=0;i<1024;i=i+1) begin
  pitch=$urandom;va=i%16;fa=(i/16)%16;fc=(i/64)%16;closure=(i/128)%8;noise_bit=$urandom;
  coeff_f1=coeff();coeff_f2v=coeff();coeff_fn=coeff();coeff_f2n=coeff();coeff_f3=coeff();coeff_f4=coeff();coeff_fx=coeff();
  sample_ce=1; @(posedge clk);#1;
  if(!busy||!ref_busy||overrun||ref_overrun)$fatal(1,"accept");
  accepted=accepted+1; @(negedge clk); sample_ce=0;
  // Inputs changed after capture are not part of this transaction.
  pitch=$urandom;va=0;fa=0;fc=0;closure=7;noise_bit=0;
  coeff_f1=0;coeff_f2v=0;coeff_fn=0;coeff_f2n=0;coeff_f3=0;coeff_f4=0;coeff_fx=0;
  for(j=1;j<340;j=j+1) begin
   @(posedge clk);#1;
   if(overrun||ref_overrun)$fatal(1,"overrun");
   if(ref_valid)begin expected=ref_pcm;ref_count=ref_count+1;end
   if(valid)begin
    cand_count=cand_count+1;
    if(cand_count!=ref_count||pcm!==expected)$fatal(1,"sample %0d actual %0d expected %0d",i,pcm,expected);
    if(j>max_latency)max_latency=j;
   end
  end
  if(busy||ref_busy||cand_count!=accepted||ref_count!=accepted)$fatal(1,"cadence");
  @(negedge clk);
 end
 $display("PASS: %0d bit-exact analog outputs, max latency %0d cycles, zero overruns",cand_count,max_latency);
 $finish;
end
endmodule
