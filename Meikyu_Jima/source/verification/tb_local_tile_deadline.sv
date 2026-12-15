// Synthetic traffic only: no game data or assets.
module tb_local_tile_deadline;
 reg clk=0,wclk=0; always #10 clk=~clk;always #5 wclk=~wclk;
 reg reset=1,enable=0,read_enable=0,wvalid=0;
 reg [31:0] wi=0,wd=0;
 reg [17:0] ma=0; reg [15:0] sa=0,pa=0,ta=0; reg [16:0] oa=0;
 wire mok,sok,pok,tok,ook; wire [7:0] md,sd,pd; wire [31:0] td,od;
 wire req,accept,valid; wire [17:0] addr; wire [31:0] rdata;wire idle,err;
 integer cycles=0,phase=0,checks=0,miss=0,wrong=0,tiles=0,i;
 wire oc=cycles%3072<768;
 m77_rom_ports ports(clk,reset,enable,1'b1,ma,mok,md,1'b1,sa,sok,sd,1'b1,pa,pok,pd,
  1'b0,ta,,,oc,oa,ook,od,req,addr,accept,valid,rdata,idle,err);
 m77_local_tile_rom localrom(wclk,wvalid,wi,wd,clk,read_enable,1'b1,ta,tok,td);
 function [31:0] pat(input [17:0] a);pat=32'h10325476^(a*32'h0103070b);endfunction
 reg [5:0] pending=0; reg [17:0] hold_addr=0;reg [31:0] transactions=0;
 assign accept=pending==0; assign valid=pending==1; assign rdata=pat(hold_addr);
 always @(posedge clk)begin
  if(reset) begin pending<=0;hold_addr<=0;transactions<=0;end
  else if(pending!=0)pending<=pending-1'b1;
  else if(req&&accept)begin
   if(addr>=18'h14000&&addr<18'h1c000)$fatal(1,"unexpected tile SDRAM transaction");
   pending<=13+(transactions%8);hold_addr<=addr;transactions<=transactions+1;
  end
 end
 always @(posedge clk)if(enable)begin
  cycles<=cycles+1;
  if(phase==47)begin phase<=0;ta<=ta+1;end else phase<=phase+1;
  if(mok&&cycles%72==0)ma<=ma+4;
  if(sok&&cycles%128==0)sa<=sa+4;
  if(pok&&cycles%256==0)pa<=pa+4;
  if(oc&&ook)oa<=oa+1;
  if(phase==35&&cycles>=48)begin
   checks<=checks+1;
   if(!tok)miss<=miss+1;
   if(td!==pat(18'h14000+ta))wrong<=wrong+1;
  end
  if(cycles==240000)begin
   $display("P004 tile deadline: checks=%0d missed=%0d incorrect_data=%0d non-tile SDRAM reads=%0d",checks,miss,wrong,transactions);
   if(miss!=0||wrong!=0)$fatal(1,"dedicated tile deadline failed");
   $finish;
  end
 end
 initial begin
  repeat(4)@(negedge wclk);
  // Include one adjacent word on each side of tile region.
  for(i=81919;i<=114688;i=i+1)begin
   @(negedge wclk);wi=i;wd=pat(i);wvalid=1;
  end
  @(negedge wclk);wvalid=0;
  @(negedge clk);read_enable=1;
  for(i=0;i<32768;i=i+1)begin
   @(negedge clk);ta=i;
   @(posedge clk);#1;if(!tok||td!==pat(18'h14000+i))$fatal(1,"mapping/latency mismatch at %d data=%h",i,td);
  end
  @(negedge clk);ta=16'h8000;
  @(posedge clk);#1;if(tok)$fatal(1,"out of region accepted");
  $display("PASS all 32768 tile words / 131072 bytes; one-cycle reads; adjacent regions isolated");
  @(negedge clk);ta=0;reset=0;enable=1;
 end
 initial begin #8000000; $fatal(1,"timeout");end
endmodule
