`timescale 1ns/1ps
module tb_rom_read_router;
 localparam N=5, AW=12;
 reg clk=0,rst=1,en=0;
 always #5 clk=~clk;
 reg [N-1:0] cs=0;
 reg [N*AW-1:0] addr=0;
 wire [N-1:0] ok;
 wire [N*32-1:0] dat;
 wire req,idle;
 wire [AW-3:0] wa;
 reg ack=0,rv=0;
 reg [31:0] rd;
 rom_read_router #(.CLIENTS(N),.AW(AW)) dut(clk,rst,en,cs,addr,ok,dat,req,wa,ack,rv,rd,idle);
 function [31:0] value(input [AW-3:0] a);value={8'hab,14'h1545,a};endfunction
 integer i,reads=0,delay=0;
 reg [AW-3:0] pending;
 always @(negedge clk) begin
  ack=0; rv=0;
  if(rst)delay=0;
  else if(delay!=0) begin
   delay=delay-1;
   if(delay==0) begin rv=1;rd=value(pending);end
  end else if(req)begin pending=wa;ack=1;delay=3;reads=reads+1;end
 end
 task check_all;
  integer j;
  begin
   wait(&ok); @(negedge clk);
   for(j=0;j<N;j=j+1)if(dat[j*32+:32]!==value(addr[j*AW+2+:AW-2]))$fatal(1,"client %d data mismatch",j);
  end
 endtask
 initial begin
  repeat(4)@(negedge clk);#1;rst=0;en=1;
  for(i=0;i<N;i=i+1)addr[i*AW+:AW]=i*16;
  cs=5'b11111;check_all;
  if(reads!=5)$fatal(1,"initial read count %0d",reads);
  #1;addr[0+:AW]=3;repeat(6)@(negedge clk);
  if(!ok[0]||reads!=5)$fatal(1,"line hit failed");
  #1;addr[AW+:AW]=12'h200;#1;if(ok[1])$fatal(1,"stale ok");
  wait(req);@(negedge clk);#1;addr[AW+:AW]=12'h240;
  check_all;if(reads!=7)$fatal(1,"outstanding addr change count %0d",reads);
  #1;en=0;repeat(4)@(negedge clk);if(ok!=0)$fatal(1,"disable failed");
  #1;en=1;check_all;if(reads!=12)$fatal(1,"cache invalidation failed");
  $display("PASS 5 clients, round-robin concurrent reads, aligned cache hit, in-flight address change, invalidation; %0d physical reads",reads);$finish;
 end
 initial begin #100000;$fatal(1,"timeout");end
endmodule
