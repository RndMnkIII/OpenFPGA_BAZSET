`timescale 1ns/1ps
module tb;
 reg hc=0,sc=0;always #7 hc=~hc;always #10 sc=~sc;
 reg wr=0,br=0,ack=0,fault=0;reg [31:0] a=0,d=0;reg [63:0] bus=0;
 wire [31:0] rd,report,stat,td;wire valid,tw,rr,rw;wire [15:0] ri,wi;wire [31:0] ws;wire [9:0] ta;
 bw_crash_recorder rec(sc,hc,1'b1,ack,fault,bus,wr,a,d,report,valid,stat,16'd42);
 bw_report_slot slot(hc,wr,valid,a,d,ta,tw,td);
 core_bridge_cmd bridge(.clk(hc),.bridge_endian_little(1'b0),.bridge_addr(a),.bridge_wr(wr),.bridge_wr_data(d),.bridge_rd(br),.bridge_rd_data(rd),
 .diagnostic_normal(32'b0),.diagnostic_alternate(32'b0),.status_boot_done(1'b1),.status_setup_done(1'b1),.status_running(1'b1),
 .dataslot_requestread(rr),.dataslot_requestread_id(ri),.dataslot_requestread_ack(rr),.dataslot_requestread_ok(valid&&ri==103),
 .dataslot_requestwrite(rw),.dataslot_requestwrite_id(wi),.dataslot_requestwrite_size(ws),.dataslot_requestwrite_ack(rw),.dataslot_requestwrite_ok(wi==103&&ws<=2112),
 .savestate_supported(1'b0),.savestate_addr(32'b0),.savestate_size(32'b0),.savestate_maxloadsize(32'b0),
 .savestate_start_ack(1'b0),.savestate_start_busy(1'b0),.savestate_start_ok(1'b0),.savestate_start_err(1'b1),
 .savestate_load_ack(1'b0),.savestate_load_busy(1'b0),.savestate_load_ok(1'b0),.savestate_load_err(1'b1),
 .target_dataslot_read(1'b0),.target_dataslot_write(1'b0),.target_dataslot_getfile(1'b0),.target_dataslot_openfile(1'b0),
 .target_dataslot_id(16'b0),.target_dataslot_slotoffset(32'b0),.target_dataslot_bridgeaddr(32'b0),.target_dataslot_length(32'b0),.target_buffer_param_struct(32'b0),.target_buffer_resp_struct(32'b0),
 .datatable_addr(ta),.datatable_wren(tw),.datatable_data(td));
 always @(posedge hc) if(tw||wr)$display("TAB t=%t write=%b addr=%h data=%h known=%b valid=%b tw=%b ta=%d td=%d b=%d wb=%b qa=%h qb=%h",$time,wr,a,d,slot.known,valid,tw,ta,td,bridge.b_datatable_addr,bridge.b_datatable_wren,bridge.datatable_q,bridge.b_datatable_q);
 task writebus(input [31:0] x,y);begin @(negedge hc);a=x;d=y;wr=1;@(negedge hc);wr=0;repeat(2)@(negedge hc);end endtask
 task cmd(input [15:0] op,input [31:0] expected);begin
  writebus(32'hf8000000,{16'h434d,op});a=32'hf8000000;
  for(integer i=0;i<1000&&rd[31:16]!=16'h4f4b;i++)@(negedge hc);
  if(rd!==expected)$fatal(1,"command %h returned %h expecteded %h",op,rd,expected);
 end endtask
 task readtable(input [31:0] expected);begin @(negedge hc);a=32'hf800202c;br=1;repeat(8)@(negedge hc);br=0;if(rd!==expected)$fatal(1,"table length %d expecteded %d",rd,expected);end endtask
 task raw_evt(input [63:0] v);begin @(negedge sc);bus=v;ack=1;@(negedge sc);ack=0;end endtask
 task evt(input integer n,input bit f);begin @(negedge sc);bus={32'(n),32'(n+1000)};ack=1;fault=f;@(negedge sc);ack=0;fault=0;end endtask
 integer out;
 initial begin
  repeat(20)@(negedge hc);
  writebus(32'hf8002028,103);writebus(32'hf800202c,2112);repeat(10)@(negedge hc);readtable(0);
  writebus(32'hf8000020,103);writebus(32'hf8000024,2112);cmd(16'h0082,32'h4f4b0000);
  raw_evt(64'h028F0CD148E72000);raw_evt(64'h20DF98A27D1FBD42);raw_evt(64'h028F10D133C02000);raw_evt(64'h20DF98A20003BD42);
  for(integer i=0;i<80;i++)evt(i,0);evt(80,1);for(integer i=81;i<=112;i++)evt(i,0);
  repeat(64)@(negedge hc);if(!valid)$fatal(1,"not sealed");
  readtable(2112);
  writebus(32'hf8000020,103);cmd(16'h0080,32'h4f4b0000);
  out=$fopen("verification/P013_SIM_CRASH.txt","wb");
  for(integer k=0;k<528;k++)begin @(negedge hc);a=32'h20010400+k*4;repeat(4)@(negedge hc);$fwrite(out,"%c%c%c%c",report[31:24],report[23:16],report[15:8],report[7:0]);end
  $fclose(out);
  $display("PASS actual Pocket bridge native slot write admission/read command, table size and 528 exported words");
  $finish;
 end
endmodule


