`timescale 1ns/1ps
module tb_apf_two_asset_barrier;
 reg bc=0,cc=0,rst=0,req=0,wr=0,complete=0,hrst=0,rd=0;
 parameter integer BH=5, CH=7;
 always #(BH) bc=~bc;
 always #(CH) cc=~cc;
 reg [15:0] sid=0;reg [31:0] size=0,addr=0,data=0;
 reg [2:0] ix=0;
 wire ack,ok,setup,active,v0,v1;wire [31:0] q0,q1;
 // Deliberately unequal sizes, including non-power-of-two second store.
 apf_two_asset_barrier #(.WORDS0(8),.WORDS1(5)) dut(
  bc,cc,rst,req,sid,size,ack,ok,wr,addr,data,1'b1,complete,hrst,
  setup,active,rd,rd,ix,ix,q0,q1,v0,v1);
 task slot(input [15:0] id,input [31:0] bytes,input bit expected);
 begin @(negedge bc);req=1;sid=id;size=bytes;complete=0;
   repeat(3)@(posedge bc);#1;
   if(!ack || ok!==expected) $fatal(1,"slot %h ack/ok %b %b",id,ack,ok);
   @(negedge bc);req=0;repeat(2)@(negedge bc);
 end endtask
 task fill(input [31:0] base,input integer n,input [31:0] pattern);
 begin for(integer i=0;i<n;i=i+1)begin
   @(negedge bc);addr=base+4*i;data=pattern+i;wr=1;
   @(negedge bc);wr=0;
 end end endtask
 task finish_load;
 begin @(negedge bc);complete=1;repeat(10)@(negedge bc);end endtask
 task run(input bit v);
 begin @(negedge bc);hrst=v;repeat(30)@(negedge bc);end endtask
 task verify(input [31:0] p0,p1);
 begin for(integer i=0;i<8;i=i+1)begin
   @(negedge cc);ix=i;rd=1;
   @(posedge cc);#1;
   if(!v0 || q0!==p0+i) $fatal(1,"slot 0 read %d",i);
   if(i<5 && (!v1 || q1!==p1+i)) $fatal(1,"slot 1 read %d",i);
   if(i>=5 && v1) $fatal(1,"out-of-range second read %d",i);
 end
 @(negedge cc);rd=0;
 end endtask
 initial begin
  #1;rst=0;#30;rst=1;
  slot(16,32,1);fill(32'h10000000,8,32'h13572468);finish_load;
  if(setup) $fatal(1,"one slot released setup");
  run(1);if(active) $fatal(1,"one slot released core");
  slot(17,20,0);run(0);
  slot(17,20,1);fill(32'h20000000,4,32'habcdef00);finish_load;
  if(setup) $fatal(1,"partial second slot accepted");
  slot(17,20,1);fill(32'h20000000,5,32'habcdef00);finish_load;
  if(!setup || active) $fatal(1,"two-slot setup invalid");
  run(1);if(!active) $fatal(1,"run failed");
  verify(32'h13572468,32'habcdef00);
  slot(17,20,0);fill(32'h20000000,1,32'h0);verify(32'h13572468,32'habcdef00);
  run(0);if(active) $fatal(1,"stop failed");
  slot(16,32,1);fill(32'h10000000,8,32'h55550000);
  slot(17,20,1);fill(32'h20000000,5,32'h22220000);
  finish_load;if(!setup || active) $fatal(1,"global completion of two requests failed");
  run(1);verify(32'h55550000,32'h22220000);
  $display("PASS: two independently loaded assets and all-ready barrier");
  $finish;
 end
 initial begin #200000;$fatal(1,"watchdog");end
endmodule
