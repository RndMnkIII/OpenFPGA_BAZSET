`timescale 1ns/1ps
module tb;
 reg clk=0,init=1,refclk=0,rd=0,req=0;always #9.312 clk=~clk;
 reg [3:0] phase=0;
 always @(negedge clk)begin if(phase==9)phase<=0;else phase<=phase+1;refclk<=phase==9;end
 reg [24:0] wa=0,ra=0;reg [7:0] din;wire ack,ready;wire [7:0] dout;
 wire [12:0] a;wire [1:0] ba;wire cs,we,ras,cas,ml,mh,cke;tri [15:0] dq;
 sdram dut(.SDRAM_DQ(dq),.SDRAM_A(a),.SDRAM_DQML(ml),.SDRAM_DQMH(mh),.SDRAM_BA(ba),
 .SDRAM_nCS(cs),.SDRAM_nWE(we),.SDRAM_nRAS(ras),.SDRAM_nCAS(cas),.SDRAM_CKE(cke),
 .init(init),.clk(clk),.clkref(refclk),.raddr(ra),.rd(rd),.rd_rdy(ready),.dout(dout),
 .waddr(wa),.din(din),.we(req),.we_ack(ack));
 // Behavioral SDRAM command model, not a JEDEC timing qualification.
 reg [15:0] mem[0:147455];reg [12:0] row[0:3];reg [15:0] out_data=0;
 reg drive=0;integer latency=0,index=0,read_index=0,writes=0,reads=0,mode_seen=0;
 assign dq=drive?out_data:16'hzzzz;
 always @(negedge clk)begin
  drive<=0;
  if(latency>0)begin latency<=latency-1;if(latency==1)begin drive<=1;out_data<=mem[read_index];end end
  case({cs,ras,cas,we})
   4'b0000:mode_seen<=1;
   4'b0011: row[ba]<=a;
   4'b0100:begin
    index={ba,a[8],row[ba],a[7:0]};
    if(index>=147456)$fatal(1,"wrong write address %h",index);
    if(!ml)mem[index][7:0]<=dq[7:0];if(!mh)mem[index][15:8]<=dq[15:8];writes<=writes+1;
   end
   4'b0101:begin read_index={ba,a[8],row[ba],a[7:0]};latency<=2;reads<=reads+1;end
   default:;
  endcase
 end
 task put(input [24:0] addr,input [7:0] value);
 begin @(negedge clk);wa=addr;din=value;req=~req;wait(ack==req);repeat(12)@(negedge clk);end endtask
 task get(input [24:0] addr,input [7:0] value);
 begin @(negedge clk);ra=addr;rd=1;wait(!ready);wait(ready);@(negedge clk);
 if(dout!==value)$fatal(1,"readback %h expected %h got %h",addr,value,dout);
 rd=0;repeat(15)@(negedge clk);end endtask
 initial begin
  repeat(30)@(negedge clk);init=0;repeat(600)@(negedge clk);
  if(!mode_seen)$fatal(1,"no SDRAM mode setup");
  put(25'h0,8'h12);put(25'h1,8'h34);put(25'h1ff,8'h56);put(25'h200,8'h78);
  put(25'h3ffff,8'h9a);put(25'h40000,8'hbc);put(25'h47ffe,8'hde);put(25'h47fff,8'hf0);
  get(25'h0,8'h12);get(25'h1,8'h34);get(25'h1ff,8'h56);get(25'h200,8'h78);
  get(25'h3ffff,8'h9a);get(25'h40000,8'hbc);get(25'h47ffe,8'hde);get(25'h47fff,8'hf0);
  if(writes!=8||reads!=8)$fatal(1,"wrong request counts");
  $display("PASS SDRAM command-model readback, byte lanes, banked/fixed address boundaries and initialization");$finish;
 end
 initial begin #1000000;$fatal(1,"timeout");end
endmodule
