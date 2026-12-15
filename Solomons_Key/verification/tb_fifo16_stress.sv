module tb_fifo16;
 reg h=0,s=0,reset=1,wr=0,done=0,stall=1;
 reg [31:0] addr=0,data=0;
 wire dl,bw,err,drain;
 wire [26:0] ba;
 wire [7:0] bd;
 integer seen=0,i;
 always #7 h=~h;
 always #10 s=~s;
 arcade_pocket_loader #(.BYTES(512),.AW(4),.BYTE_INTERVAL(1)) dut(h,s,reset,addr,data,wr,done,stall,dl,bw,ba,bd,err,drain);
 always @(posedge s) if(bw) begin
  if(ba!==seen||bd!==8'(seen))$fatal(1,"byte order at %d",seen);
  seen=seen+1;
 end
 task send(input integer n,input integer gap);
  begin
   @(negedge h);addr=n;data={8'(n),8'(n+1),8'(n+2),8'(n+3)};wr=1;
   @(negedge h);wr=0;repeat(gap)@(negedge h);
  end
 endtask
 initial begin
  #100;reset=0;#100;
  for(i=0;i<96;i=i+4)send(i,0);
  #300;if(!err||drain||seen!=0)$fatal(1,"overflow not rejected safely");
  stall=0;#300;if(!err||drain||seen!=0)$fatal(1,"overflow not sticky");
  $display("PASS deliberate backpressure overflow, sticky rejection");
  reset=1;#100;seen=0;reset=0;#100;
  for(i=0;i<512;i=i+4)begin
   if(i%64==0)begin stall=1;#100;stall=0;end
   send(i,9);
  end
  @(negedge h);done=1;@(negedge h);done=0;
  wait(drain||err);if(err||seen!=512)$fatal(1,"recovery failed %d",seen);
  $display("PASS reset recovery with periodic stalls, bytes=%0d",seen);
  $finish;
 end
 initial begin #1000000;$fatal(1,"timeout");end
endmodule
