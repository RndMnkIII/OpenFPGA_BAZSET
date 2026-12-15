module tb;
 reg hc=0,gc=0;always #7 hc=~hc;always #10 gc=~gc;
 reg rst=0,release_cpu=0,request=0,wr=0,done=0;reg [15:0] slot=16'h10;
 reg [31:0] size=32'h48408,addr=0,data=0;
 wire ack,ok,ready,fault,start,finish,valid;wire [7:0] byte_data;
 wire gr,gf,loading,dl,iw;wire [7:0] id,d1,d2,idx,dout;wire [24:0] ia;
 family_word_bridge transport(hc,gc,rst,rst,release_cpu,request,slot,size,wr,addr,data,done,gr,gf,ack,ok,ready,fault,start,finish,valid,byte_data);
 family_ingress ingress(gc,!rst,start,finish,valid,byte_data,gr,gf,loading,id,d1,d2,dl,iw,idx,dout,ia);
 localparam N=32'h48408;
 reg [7:0] fixture[0:N-1];
 integer i,writes=0,profiles=0;
 always @(posedge gc)if(iw)begin
  if(idx==0)begin if(ia!==writes||dout!==fixture[writes+4])$fatal(1,"bridge payload %d",writes);writes=writes+1;end
  else begin if(dout!==fixture[0]||ia!==0)$fatal(1,"ID");profiles=profiles+1;end
 end
 task init;begin rst=0;release_cpu=0;request=0;wr=0;done=0;repeat(10)@(negedge hc);rst=1;repeat(10)@(negedge hc);end endtask
 task ask;begin request=1;repeat(3)@(negedge hc);if(!ack||!ok)$fatal(1,"slot denied");request=0;repeat(24)@(negedge hc);end endtask
 task word_in(input integer at);begin addr=32'h10000000+at;data={fixture[at],fixture[at+1],fixture[at+2],fixture[at+3]};wr=1;@(negedge hc);wr=0;repeat(16)@(negedge hc);end endtask
 task transfer(input string filename);
 begin
  release_cpu=0;done=0;repeat(12)@(negedge hc);
  $readmemh(filename,fixture);writes=0;profiles=0;
  ask;for(i=0;i<N;i=i+4)word_in(i);
  done=1;repeat(40)@(negedge hc);
  if(!ready||fault||writes!=32'h48400||profiles!=1||id!==fixture[0])$fatal(1,"complete transfer");
  release_cpu=1;repeat(20)@(negedge hc);
  if(fault||!ready)$fatal(1,"release");
  $display("PASS id=%d %0d bytes across asynchronous clocks, %0d profile commit",id,writes,profiles);
 end
 endtask
 initial begin
  init;transfer("P005_castle.hex");transfer("P005_unicorn.hex");transfer("P005_castle.hex");
  init;transfer("P005_unicorn.hex");
  $finish;
 end
endmodule
