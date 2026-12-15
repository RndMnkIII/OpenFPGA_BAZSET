`timescale 1ns/1ps
module tb;
 reg sc=0,hc=0; always #10 sc=~sc; always #7 hc=~hc;
 reg run=1,ack=0,fault=0,wr=0;
 reg [63:0] bus=0;
 reg [31:0] addr=0,wd=0;
 wire [31:0] rd,rd2,stat,stat2,td;
 wire valid,valid2,tw;
 wire [9:0] ta;
 bw_crash_recorder dut(sc,hc,run,ack,fault,bus,wr,addr,wd,rd,valid,stat,16'd42);
 bw_crash_recorder manual(sc,hc,run,ack,1'b0,bus,wr,addr,wd,rd2,valid2,stat2,16'd999);
 bw_report_slot slot(hc,wr,valid,addr,wd,ta,tw,td);
 integer pubs=0;
 always @(negedge hc) begin
  if(valid&&!dut.stack_export_done)$fatal(1,"published before freeze-copy completion");
  if(valid2&&!manual.stack_export_done)$fatal(1,"manual report published before freeze-copy completion");
 end
 always @(posedge hc) if(tw) begin
  if(ta!=11) $fatal(1,"wrong slot length word");
  if(valid&&td!=2112) $fatal(1,"sealed length");
  if(!valid&&td!=0) $fatal(1,"unsealed length");
  pubs++;
 end
 task hostwrite(input [31:0] a,d); begin @(negedge hc);addr=a;wd=d;wr=1;@(negedge hc);wr=0;end endtask
 task eventword(input integer n,input bit e);begin
  @(negedge sc);bus={32'(n),32'(n+1000)};ack=1;fault=e;
  @(negedge sc);ack=0;fault=0;
 end endtask
 task raw_event(input [63:0] v);begin @(negedge sc);bus=v;ack=1;@(negedge sc);ack=0;end endtask
 task checkword(input integer n,input [31:0] expected);begin
  @(negedge hc);addr=32'h20010400+4*n;repeat(4)@(negedge hc);
  if(rd!==expected)$fatal(1,"word %d got %h expected %h",n,rd,expected);
 end endtask
 initial begin
  hostwrite(32'hf8002028,103);hostwrite(32'hf800202c,2112);
  repeat(7)@(negedge hc);
  if(pubs<1||valid)$fatal(1,"initial publish");
  raw_event(64'h028F0CD148E72000);
  raw_event(64'h20DF98A27D1FBD42);
  raw_event(64'h028F10D133C02000);
  raw_event(64'h20DF98A20003BD42);
  for(integer n=0;n<80;n++)eventword(n,0);
  eventword(80,1);
  for(integer n=81;n<=112;n++)eventword(n,0);
  repeat(10)@(negedge hc); if(valid)$fatal(1,"premature report");
  repeat(54)@(negedge hc);
  if(!valid||stat!=10||pubs<2)$fatal(1,"auto seal/publish");
  checkword(0,32'h42415a53);checkword(5,32'h30303030);checkword(6,32'h30303530);
  checkword(9,32'h30313135);checkword(10,32'h34303335);
  checkword(16,32'h30303030);checkword(17,32'h30303331);
  // Word 20DF98 newest record index 4; two hex words per row.
  checkword(16+16*8+5,32'h32304446);checkword(16+16*8+6,32'h39384132);
  checkword(16+17*8+5,32'h30303033);checkword(16+17*8+6,32'h42443432);
  checkword(16+18*8+5,32'h30323846);checkword(16+18*8+6,32'h31304431);
  checkword(16+21*8+5,32'h37443146);
  raw_event(64'h20DF98A2FFFFBD42);
  checkword(16+17*8+5,32'h30303033);
  checkword(16+63*8+1,32'h30303730);checkword(16+63*8+4,32'h30343538);
  hostwrite(32'hf7000004,1);repeat(64)@(negedge hc);
  if(!valid2||stat2!=10)$fatal(1,"manual seal");
  for(integer n=113;n<120;n++)eventword(n,0);
  checkword(17,32'h30303331);
  $display("PASS auto and manual seal, 64 chronological rows, native slot size, stable snapshot");
  $finish;
 end
endmodule

