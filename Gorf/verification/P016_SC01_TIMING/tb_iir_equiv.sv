`timescale 1ns/1ps
module tb_iir_equiv;
reg clk=0;always #5 clk=~clk;
reg reset=1,start=0;
reg signed [27:0] sample=0;
reg signed [23:0] b0=0,b1=0,b2=0,b3=0,a1=0,a2=0,a3=0;
wire signed [27:0] result,ref_result;
wire busy,valid,ref_busy,ref_valid;
speech_iir3 dut(.*);
speech_iir3_ref refdut(.clk(clk),.reset(reset),.start(start),
 .sample(sample),.b0(b0),.b1(b1),.b2(b2),.b3(b3),.a1(a1),.a2(a2),.a3(a3),
 .result(ref_result),.busy(ref_busy),.valid(ref_valid));
integer i,j,n=0,max_latency=0;
reg signed [27:0] expected;
task compare;
 integer k,rc,cc;
 begin
 @(negedge clk);start=1; @(negedge clk);start=0;
 sample=0;b0=0;b1=0;b2=0;b3=0;a1=0;a2=0;a3=0;
 rc=0;cc=0; k=0;
 while(k<40&&cc==0)begin
  @(posedge clk);#1;k=k+1;
  if(ref_valid)begin expected=ref_result;rc=rc+1;end
  if(valid)begin
   if(rc!=1||result!==expected)$fatal(1,"IIR mismatch %d expected %d",result,expected);
   cc=cc+1;if(k>max_latency)max_latency=k;
  end
 end
 if(cc!=1||busy||ref_busy)$fatal(1,"IIR deadline");
 n=n+1;
 end
endtask
initial begin
 repeat(2)@(negedge clk);reset=0;
 for(i=0;i<2048;i=i+1)begin
  @(negedge clk);
  case(i%8)
   0:sample=28'sh8000000;
   1:sample=28'sh7ffffff;
   2:sample=1;
   3:sample=-1;
   default:sample=$urandom;
  endcase
  b0=$urandom;b1=$urandom;b2=$urandom;b3=$urandom;a1=$urandom;a2=$urandom;a3=$urandom;
  compare();
 end
 // Cancel at each possible busy age, then ensure no ghost completion
 // and compare a fresh impulse after reset.
 for(i=0;i<22;i=i+1)begin
  @(negedge clk);sample=12345;b0=24'd1048576;start=1;
  @(negedge clk);start=0;
  repeat(i)@(negedge clk);
  reset=1;@(negedge clk);reset=0;
  for(j=0;j<30;j=j+1)begin @(posedge clk);#1;
    if(valid||ref_valid||busy||ref_busy)$fatal(1,"ghost after reset");
  end
  @(negedge clk);sample=-12345;b0=24'd1048576;compare();
 end
 $display("PASS: %0d exact IIR outputs, seven taps, signed extremes, 22 reset ages, latency %0d",n,max_latency);
 $finish;
end
endmodule
