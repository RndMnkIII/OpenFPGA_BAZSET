`timescale 1ns/1ps
module tb_apf_word_loader;
 localparam N=24;
 reg hc=0,bc=0,rn=1,run=0,req=0,w=0,complete=0,ready=1,idle=1,se=0;
 always #25 hc=~hc; always #7 bc=~bc;
 reg [15:0] sid=16;
 reg [31:0] size=N*4, addr=0, data=0;
 wire ack,ok,v,done,running,err;
 wire [31:0] wd,wi;
 apf_word_loader #(.WORDS(N),.AB(3)) dut(hc,bc,rn,run,req,sid,size,ack,ok,w,addr,data,complete,v,wd,wi,ready,idle,se,done,running,err);
 integer received=0,i,tests=0;
 function [31:0] payload(input integer n);
   payload=32'h01020304+(n*32'h01020408);
 endfunction
 function [31:0] swapped(input [31:0] x);
   swapped={x[7:0],x[15:8],x[23:16],x[31:24]};
 endfunction
 always @(posedge bc) if(rn&&v&&ready) begin
  if(wi!==received || wd!==swapped(payload(received))) $fatal(1,"word mismatch index %d received %d data %h",wi,received,wd);
  received=received+1;
 end
 task reset;
  begin
   @(negedge hc); rn=0; run=0; req=0; w=0; complete=0; ready=1; idle=1; se=0; sid=16; size=N*4;
   repeat(5) @(negedge hc); received=0; rn=1; repeat(5) @(negedge hc);
  end
 endtask
 task slot(input bit success);
  begin
   req=1; @(negedge hc);
   if(!ack||ok!==success) $fatal(1,"slot result incorrect");
   req=0; @(negedge hc);
  end
 endtask
 task send(input integer index,input bit last);
  begin
   addr=32'h10000000+4*index; data=payload(index); w=1; complete=last;
   @(negedge hc); w=0; complete=0;
  end
 endtask
 task settle;
  begin repeat(40) @(negedge hc); end
 endtask
 task failed;
  begin settle; if(!err||done||running) $fatal(1,"failure did not fail closed"); tests=tests+1; end
 endtask
 initial begin
  reset; sid=17; slot(0); sid=16; size=4; slot(0); size=N*4; slot(1);
  idle=0;
  for(i=0;i<N;i=i+1) begin
   send(i,i==N-1); if(i%5==0) repeat(2) @(negedge hc);
  end
  run=1; settle; if(done||running||err||received!=N) $fatal(1,"early ready or missing data");
  idle=1; settle; if(!done||!running||err) $fatal(1,"valid load failed");
  run=0; settle; if(running||!done) $fatal(1,"soft reset invalidated payload");
  run=1; settle; if(!running) $fatal(1,"soft restart failed");
  tests=tests+1; $display("PASS exact byte order, final write+complete, drained sink, soft restart, slot denial");
  reset; slot(1); send(0,0); send(2,0); failed; $display("PASS address mismatch");
  reset; slot(1); send(0,1); failed; $display("PASS short image");
  reset; slot(1); ready=0; for(i=0;i<N;i=i+1) send(i,i==N-1); failed; $display("PASS FIFO overflow");
  reset; slot(1); se=1; failed; $display("PASS sink error");
  $display("PASS %0d test scenarios",tests); $finish;
 end
 initial begin #2000000; $fatal(1,"timeout"); end
endmodule
