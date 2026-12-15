`timescale 1ns/1ps
// Generic synthetic RAM contract. No game data or address map.
module tb_pocket_byte_ram;
 parameter integer WORDS=13, BYTES=4, AH=3, BH=11;
 localparam AW=(WORDS<=1 ? 1 : $clog2(WORDS));
 localparam DW=8*BYTES;
 reg ca=0,cb=0;
 always #AH ca=~ca;
 always #BH cb=~cb;
 reg ra=0,rb=0,rd_a=0,rd_b=0;
 reg [AW-1:0] aa=0,ab=0;
 reg [DW-1:0] wd=0;
 reg [BYTES-1:0] mask=0;
 wire [DW-1:0] qa,qb;
 wire va,vb;
 reg [DW-1:0] expected[0:WORDS-1];
 pocket_byte_ram #(.WORDS(WORDS),.BYTES(BYTES)) dut(
 ca,ra,rd_a,aa,wd,mask,qa,va,cb,rb,rd_b,ab,qb,vb);
 task write_a(input integer addr,input [DW-1:0] val,input [BYTES-1:0] sel);
  begin
   @(negedge ca);aa=addr;wd=val;mask=sel;
   @(negedge ca);mask=0;
  end
 endtask
 task read_a(input integer addr,input [DW-1:0] val);
 begin
  @(negedge ca);aa=addr;rd_a=1;
  @(posedge ca);#1;if(va!==1 || qa!==val) $fatal(1,"A data/valid mismatch at %0d",addr);
  @(negedge ca);rd_a=0;
 end endtask
 task read_b(input integer addr,input [DW-1:0] val);
 begin
  @(negedge cb);ab=addr;rd_b=1;
  @(posedge cb);#1;if(vb!==1 || qb!==val) $fatal(1,"B data/valid mismatch at %0d",addr);
  @(negedge cb);rd_b=0;
 end endtask
 integer i,j;
 reg [DW-1:0] oldval,newval;
 initial begin
  repeat(4) @(negedge ca);ra=1;
  repeat(4) @(negedge cb);rb=1;
  // Deterministic initialization of every location from synthetic values.
  for(i=0;i<WORDS;i=i+1) begin
   for(j=0;j<BYTES;j=j+1) expected[i][j*8+:8]=i*19+j*37+8'h51;
   write_a(i,expected[i],{BYTES{1'b1}});
  end
  // Independent-clock reads from preloaded stable locations.
  fork
   begin for(integer k=0;k<WORDS;k=k+1) read_a(k,expected[k]); end
   begin for(integer k=WORDS-1;k>=0;k=k-1) read_b(k,expected[k]); end
  join
  // Byte-mask behavior, read-first on A, and preservation of other lanes.
  for(j=0;j<BYTES;j=j+1) begin
   oldval=expected[WORDS-1];newval=oldval;
   newval[j*8+:8]=8'hd0+j;
   @(negedge ca);aa=WORDS-1;rd_a=1;wd=newval;mask=1<<j;
   @(posedge ca);#1;if(va!==1 || qa!==oldval) $fatal(1,"A read-first mismatch lane %0d",j);
   @(negedge ca);rd_a=0;mask=0;
   expected[WORDS-1]=newval;
   read_a(WORDS-1,newval);read_b(WORDS-1,newval);
  end
  // Concurrent access to distinct addresses only; never same-address collision.
  if(WORDS>1) begin
   oldval=expected[0];expected[WORDS-1]=~expected[WORDS-1];
   fork
    write_a(WORDS-1,expected[WORDS-1],{BYTES{1'b1}});
    read_b(0,oldval);
   join
   read_b(WORDS-1,expected[WORDS-1]);
  end
  // Bounds and validity; address upper bits must never alias valid memory.
  if(WORDS < (1<<AW)) begin
   @(negedge ca);aa=WORDS;rd_a=1;mask={BYTES{1'b1}};wd=0;
   @(posedge ca);#1;if(va!==0) $fatal(1,"A out-of-range read accepted");
   @(negedge ca);rd_a=0;mask=0;
   @(negedge cb);ab=WORDS;rd_b=1;
   @(posedge cb);#1;if(vb!==0) $fatal(1,"B out-of-range read accepted");
   @(negedge cb);rd_b=0;
  end
  // Port resets block reads and writes but do not erase storage.
  @(negedge ca);ra=0;aa=0;rd_a=1;mask={BYTES{1'b1}};wd=~expected[0];
  @(posedge ca);#1;if(va!==0) $fatal(1,"A accepted read in reset");
  @(negedge ca);ra=1;rd_a=0;mask=0;
  @(negedge cb);rb=0;rd_b=1;ab=0;
  @(posedge cb);#1;if(vb!==0) $fatal(1,"B accepted read in reset");
  @(negedge cb);rb=1;rd_b=0;
  for(i=0;i<WORDS;i=i+1) begin read_a(i,expected[i]);read_b(i,expected[i]);end
  repeat(2) @(posedge ca);#1;if(va!==0) $fatal(1,"A idle valid");
  repeat(2) @(posedge cb);#1;if(vb!==0) $fatal(1,"B idle valid");
  $display("PASS: generic byte RAM W=%0d bytes=%0d clocks=%0d/%0d",WORDS,BYTES,AH,BH);
  $finish;
 end
 initial begin #1000000;$fatal(1,"RAM fixture watchdog");end
endmodule
