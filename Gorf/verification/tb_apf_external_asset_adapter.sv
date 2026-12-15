`timescale 1ns/1ps
module tb_apf_external_asset_adapter;
 reg bc=0,cc=0,rst=0;
 parameter integer B_HALF=5,C_HALF=7;
 always #(B_HALF) bc=~bc;
 always #(C_HALF) cc=~cc;
 reg req=0, wr=0, little=1,complete=0,hrst=0,rd=0;
 reg [15:0] id=0;reg [31:0] size=0,addr=0,data=0;
 reg [2:0] ri=0;
 wire ack,ok,setup,active,valid;
 wire [31:0] q;
 apf_external_asset_adapter dut(bc,cc,rst,req,id,size,ack,ok,wr,addr,data,
   little,complete,hrst,setup,active,rd,ri,q,valid);
 task request_slot(input [15:0] sid,input [31:0] bytes,input bit expected);
 begin
   @(negedge bc);req=1;id=sid;size=bytes;complete=0;
   repeat(2) @(posedge bc);#1;
   if(!ack || ok!==expected) $fatal(1,"slot ack wrong");
   @(negedge bc);req=0;
   @(posedge bc);#1;if(ack) $fatal(1,"ack stuck");
 end endtask
 task write_at(input [31:0] a,input [31:0] w,input bit le);
 begin @(negedge bc);wr=1;addr=a;data=w;little=le;
   @(negedge bc);wr=0;
 end endtask
 task commit;
 begin @(negedge bc);complete=1;repeat(4) @(posedge bc);#1;end
 endtask
 task set_host(input bit v);
 begin @(negedge bc);hrst=v;repeat(15) @(posedge bc);#1;end
 endtask
 task verify_words;
 begin
   for(integer i=0;i<8;i=i+1) begin
     @(negedge cc);ri=i;rd=1;
     @(posedge cc);#1;
     if(!valid || q!==(32'h11223344+i)) $fatal(1,"bad word %0d",i);
   end
   @(negedge cc);rd=0;
 end endtask
 initial begin
   #1;rst=0;#25;rst=1;
   request_slot(16,31,0);request_slot(17,32,0);
   request_slot(16,32,1);write_at(32'h10000000,32'h11223344,1);commit;
   if(setup || active) $fatal(1,"partial load");
   set_host(1);if(active) $fatal(1,"early release");
   set_host(0);
   request_slot(16,32,1);
   write_at(32'h10000001,32'h55555555,1);commit;
   if(setup) $fatal(1,"misaligned load");
   request_slot(16,32,1);
   for(integer i=0;i<8;i=i+1) begin
      if(i==0) write_at(32'h10000000,32'h44332211,0);
      else write_at(32'h10000000+4*i,32'h11223344+i,1);
   end
   commit;if(!setup || active) $fatal(1,"setup incorrect");
   set_host(1);if(!active) $fatal(1,"run missing");
   verify_words;
   request_slot(16,32,0);
   write_at(32'h10000000,32'hdeadbeef,1);verify_words;
   set_host(0);if(active) $fatal(1,"stop missing");
   $display("PASS: slot admission, byte order, partial/unaligned reject, run/reload guard");
   $finish;
 end
 initial begin #100000;$fatal(1,"watchdog");end
endmodule
