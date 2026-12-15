`timescale 1ns/1ps
module tb_m77_pin_tile_upload;
 parameter N=245760;
 parameter GAP=24;
 reg hc=0,mc=0,bc=0,lock=0,rn=0;
 always #6.734 hc=~hc;always #5.208 mc=~mc;always #10.416 bc=~bc;
 reg run=0,sreq=0,bwr=0,complete=0,rr=0;
 reg [31:0] ba_addr=0,bd=0;
 reg [17:0] ra=0;
 wire ack,ok,setup,running,err,wv,wr,idle,accept,rv,ready,fault;
 wire [31:0] wi,wd,rd;
 wire [12:0] a;wire [1:0] ba,dqm;tri [15:0] dq;wire dc,cke,ras,cas,we;
 apf_word_loader #(.WORDS(N),.AB(12)) loader(hc,mc,rn,run,sreq,16'd16,N*4,ack,ok,bwr,ba_addr,bd,complete,wv,wd,wi,wr,idle,fault,setup,running,err);
 m77_sdram_pins dut(mc,bc,lock,rn,wv,wi,wd,wr,idle,rr,ra,accept,rv,rd,ready,fault,a,ba,dq,dqm,dc,cke,ras,cas,we);
 reg [15:0] tile_address=0;wire tile_ok;wire [31:0] tile_data;
 m77_local_tile_rom tile_cache(mc,wv&&wr,wi,wd,bc,running,1'b1,tile_address,tile_ok,tile_data);
 function [31:0] pat(input integer i);pat=32'h93e4701b^(i*32'h0103070b);endfunction
 function [31:0] sw(input [31:0] x);sw={x[7:0],x[15:8],x[23:16],x[31:24]};endfunction
 reg [15:0] data[0:2*N-1];
 integer row[0:3],pending=0,readaddr=0,cycle=0,lastref=0,maxgap=0,refs=0,writes=0,reads=0,adr;
 reg doe=0;reg [15:0] drive=0;assign dq=doe?drive:16'hzzzz;
 function [15:0] halfpattern(input integer i);halfpattern=pat(i/2)>>(16*(i%2));endfunction
 always @(negedge mc)begin
  doe=0;
  if(pending>0)begin pending=pending-1;if(pending==2)begin doe=1;drive=data[readaddr];end
   if(pending==1)begin doe=1;drive=data[readaddr+1];end end
  if(ready)begin
   cycle=cycle+1;if(cycle-lastref>570)$fatal(1,"refresh starvation");
   case({ras,cas,we})
    3'b011:row[ba]=a;
    3'b100:begin adr=row[ba]*512+a[8:0];
     if(ba!=2||adr!=writes||adr>=N*2||dqm!=0||dq!==halfpattern(adr))$fatal(1,"write %d addr=%d got=%h wanted=%h",writes,adr,dq,halfpattern(adr));
     data[adr]=dq;writes=writes+1;
    end
    3'b101:begin if(pending>1||ba!=2||!running)$fatal(1,"bad read burst");
     readaddr=row[ba]*512+a[8:0];if(readaddr>=N*2||readaddr[0])$fatal(1,"read range");pending=4;reads=reads+1;end
    3'b001:begin if(cycle-lastref>maxgap)maxgap=cycle-lastref;lastref=cycle;refs=refs+1;end
   endcase
  end
 end
 task readword(input integer i);
 begin @(negedge bc);ra=i;rr=1;while(!accept)@(negedge bc);@(negedge bc);rr=0;
  wait(rv);#1;if(rd!==pat(i))$fatal(1,"read %d got=%h expected=%h",i,rd,pat(i));end
 endtask
 integer i;
 initial begin
  repeat(6)@(negedge mc);lock=1;wait(ready);repeat(6)@(negedge mc);rn=1;
  repeat(6)@(negedge hc);sreq=1;@(negedge hc);if(!ack||!ok)$fatal(1,"slot");sreq=0;
  for(i=0;i<N;i=i+1)begin
   @(negedge hc);bwr=1;ba_addr=32'h10000000+4*i;bd=sw(pat(i));complete=i==N-1;
   @(negedge hc);bwr=0;complete=0;
   repeat(GAP-2)@(negedge hc);
   if(err)$fatal(1,"ingress fault at %d",i);
  end
  wait(setup);if(writes!=N*2||err||!idle||running)$fatal(1,"setup before drain");
  run=1;wait(running);
  for(i=0;i<32768;i=i+1)begin @(negedge bc);tile_address=i;@(posedge bc);#1;if(!tile_ok||tile_data!==pat(18'h14000+i))$fatal(1,"local tile upload mismatch %0d",i);end
  $display("PASS APF accepted-word mirror: 32768 local tile words exactly match image");
  for(i=0;i<256;i=i+1)readword((i*971)%N);
  readword(N-1);if(err||reads!=257)$fatal(1,"read completion");
  $display("PASS APF to x16 pins: %0d bytes, word cadence %0d host cycles, %d half writes, %d readbacks, max refresh gap %d cycles",N*4,GAP,writes,reads,maxgap);
  $finish;
 end
 initial begin #(N*GAP*20+5000000);$fatal(1,"timeout");end
endmodule

