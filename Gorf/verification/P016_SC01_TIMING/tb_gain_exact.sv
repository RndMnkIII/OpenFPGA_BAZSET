`timescale 1ns/1ps
module tb_gain_exact;
reg clk=0;always #5 clk=~clk;
reg reset=1,start=0;
reg signed [27:0] x=0;
reg [3:0] gain=0;
wire signed [31:0] q15,q7,q10;
wire v15,v7,v10;
speech_gain_exact #(.DIVISOR(15)) d15(clk,reset,start,x,gain,q15,v15);
speech_gain_exact #(.DIVISOR(7)) d7(clk,reset,start,x,gain,q7,v7);
speech_gain_exact #(.DIVISOR(10)) d10(clk,reset,start,x,gain,q10,v10);
integer i,j,k; reg signed [31:0] product;
task test(input signed [27:0] xx,input [3:0] gg);
begin
 @(negedge clk);x=xx;gain=gg;start=1;product=xx*$signed({1'b0,gg});
 @(negedge clk);start=0;x=0;gain=0;
 k=0;while(!v15&&k<40)begin @(posedge clk);#1;k=k+1;end
 if(!v15||!v7||!v10||q15!==product/32'sd15||q7!==product/32'sd7||q10!==product/32'sd10)
  $fatal(1,"gain mismatch input %d gain %d products %d %d %d",xx,gg,q15,q7,q10);
end
endtask
initial begin
 repeat(2)@(negedge clk);reset=0;
 for(j=0;j<16;j=j+1)begin
  test(28'sh8000000,j);test(28'sh7ffffff,j);test(0,j);test(1,j);test(-1,j);
  for(i=-32;i<=32;i=i+1)test(i,j);
 end
 for(i=0;i<1024;i=i+1)test($urandom,$urandom);
 $display("PASS: 2144 signed gain cases, all exact divisors 15, 7, 10");$finish;
end
endmodule
