`timescale 1ns/1ps
module tb_m77_clock_en;
 reg clk=0,rst=1;
 always #5 clk=~clk;
 wire p,p2,c,f;
 m77_clock_en dut(clk,rst,p,p2,c,f);
 integer n,np=0,np2=0,nc=0,nf=0,lastf=0,lastp=0,lastp2=0,lastc=0;
 initial begin
  repeat(5) @(negedge clk); rst=0;
  for(n=1;n<=480000;n=n+1) begin
   @(negedge clk);
   if(p) begin if(!p2||(lastp&&n-lastp!=6)) $fatal(1,"pixel CE spacing"); np=np+1;lastp=n;end
   if(p2) begin if(lastp2&&n-lastp2!=3) $fatal(1,"double pixel CE spacing"); np2=np2+1;lastp2=n;end
   if(f) begin if(!c||(lastf&&(n-lastf<26||n-lastf>27))) $fatal(1,"FM half-rate spacing"); nf=nf+1;lastf=n;end
   if(c) begin if(lastc&&(n-lastc<13||n-lastc>14)) $fatal(1,"CPU CE spacing"); nc=nc+1;lastc=n;end
  end
  if(np!=80000||np2!=160000||nc!=35795||nf!=17897) $fatal(1,"counts %0d %0d %0d",np,np2,nc);
  $display("PASS 480000 master cycles: pixel=%d px2=%d CPU=%d FM half-enable=%d",np,np2,nc,nf); $finish;
 end
endmodule

