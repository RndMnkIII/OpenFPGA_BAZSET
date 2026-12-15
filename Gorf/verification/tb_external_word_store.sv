`timescale 1ns/1ps
module tb_external_word_store;
 reg bc=0,cc=0,rst=0;
 always #5 bc=~bc;
 always #7 cc=~cc;
 reg b=0,p=0,c=0,s=0,t=0,rd=0;
 reg [31:0] idx=0,data=0;
 reg [2:0] ri=0;
 wire rej,loaded,busy,active,valid;
 wire [31:0] q;
 external_word_store dut(bc,cc,rst,b,p,c,s,t,idx,data,
   rej,loaded,busy,active,rd,ri,q,valid);
 task cmd(input integer op,input integer i,input reg[31:0] w,
          input bit expected_reject);
 begin
   @(negedge bc); b=(op==1);p=(op==2);c=(op==3);s=(op==4);t=(op==5);
   idx=i;data=w;
   @(posedge bc); #1;
   if(rej!==expected_reject) $fatal(1,"reject op=%0d state=%0d expected=%0d actual=%0d",
      op,dut.state,expected_reject,rej);
   @(negedge bc);b=0;p=0;c=0;s=0;t=0;
 end
 endtask
 task await_active(input bit v);
 integer n;
 begin
   n=0;
   while(active!==v && n<40) begin @(posedge cc);#1;n=n+1;end
   if(active!==v) $fatal(1,"active timeout expected %0d",v);
 end
 endtask
 task wait_idle;
 integer n;
 begin
   n=0;
   while(busy && n<100) begin @(posedge bc);#1;n=n+1;end
   if(busy) $fatal(1,"busy stuck");
 end
 endtask
 task fill(input reg[31:0] pattern);
 begin
   cmd(1,0,0,0);
   for(integer i=0;i<8;i=i+1) cmd(2,i,pattern^(32'h11223344*i),0);
   cmd(3,0,0,0);
   if(!loaded) $fatal(1,"missing load");
 end
 endtask
 task read_all(input reg[31:0] pattern);
 begin
   for(integer i=0;i<8;i=i+1) begin
     @(negedge cc); rd=1;ri=i;
     @(posedge cc);#1;
     if(!valid || q!==(pattern^(32'h11223344*i))) $fatal(1,"read mismatch at %0d",i);
   end
   @(negedge cc);rd=0;
 end
 endtask
 initial begin
   #2;rst=0;#25;rst=1;
   cmd(4,0,0,1); if(active) $fatal(1,"early start");
   cmd(1,0,0,0);cmd(2,1,32'hcafef00d,1);
   if(loaded || active) $fatal(1,"bad order released");
   cmd(1,0,0,0);cmd(2,0,32'h12345678,0);cmd(3,0,0,1);
   if(loaded || active) $fatal(1,"partial released");
   fill(32'hc0ffee42);cmd(4,0,0,0);await_active(1);wait_idle;
   read_all(32'hc0ffee42);
   cmd(1,0,0,1);cmd(2,0,32'hdeadbeef,1);
   read_all(32'hc0ffee42); // late writes did not alter the memory
   cmd(5,0,0,0);await_active(0);wait_idle;
   if(!loaded) $fatal(1,"stop lost asset");
   cmd(4,0,0,0);await_active(1);wait_idle;read_all(32'hc0ffee42);
   cmd(5,0,0,0);await_active(0);wait_idle;
   fill(32'h01020304);cmd(4,0,0,0);cmd(5,0,0,0);
   wait_idle;await_active(0);if(!loaded) $fatal(1,"early stop lost load");
   cmd(4,0,0,0);await_active(1);wait_idle;read_all(32'h01020304);
   #1;rst=0;#20;
   if(active || loaded || valid) $fatal(1,"reset failed");
   $display("PASS: complete loaded-data CDC, reload, early-stop and late-write qualification");
   $finish;
 end
 initial begin #100000; $fatal(1,"test watchdog");end
endmodule
