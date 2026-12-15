`timescale 1ns/1ps
module tb_configured_top;
 localparam integer BYTES=47428;
 reg h=0,hb=0;always #6.734 h=~h;always #6.734 hb=~hb;
 reg [31:0] addr=0,wd=0;reg wr=0;
 reg [31:0] key1=32'h10000000,key2=32'h30000000; wire [31:0] rd,diag;wire endian;
 core_top dut(.clk_74a(h),.clk_74b(hb),.bridge_addr(addr),.bridge_wr_data(wd),.bridge_wr(wr),
 .bridge_rd(1'b0),.bridge_rd_data(rd),.bridge_endian_little(endian),
 .cont1_key(key1),.cont2_key(key2),.cont3_key(32'b0),.cont4_key(32'b0),
 .cont1_joy(32'b0),.cont2_joy(32'b0),.cont3_joy(32'b0),.cont4_joy(32'b0),
 .cont1_trig(16'b0),.cont2_trig(16'b0),.cont3_trig(16'b0),.cont4_trig(16'b0));
 wire s=dut.native_shell.platform_sys_clk;
 wire cfg=dut.native_shell.platform_config_reset,lock=dut.native_shell.platform_clock_ok;
 wire hold=dut.native_shell.board_reset,setup=dut.native_shell.board_setup_done;
 integer count=0,i;
 reg [31:0] sample;
 function [7:0] pattern(input integer n);pattern=8'((n*73)^(n>>8));endfunction
 always @(posedge s)if(dut.native_shell.attachment.native.byte_write)begin
  if(!hold||dut.native_shell.attachment.native.byte_addr!==25'(count)||
    dut.native_shell.attachment.native.byte_data!==pattern(count)||
    dut.native_shell.attachment.native.byte_index!==0)$fatal(1,"native sink mismatch %d",count);
  count=count+1;
 end
 task put(input [31:0] a,d);
 begin @(negedge h);addr=a;wd=d;wr=1;@(negedge h);wr=0;end endtask
 task read_now(input [31:0] a);begin @(negedge h);addr=a;#1;sample=rd;end endtask
 task command(input [15:0] c,expected);integer k;
 begin put(32'hF8000000,{16'h434D,c});k=0;sample=0;
 while(sample[31:16]!==16'h4F4B&&k<40)begin read_now(32'hF8000000);k=k+1;end
 if(sample!=={16'h4F4B,expected})$fatal(1,"command %h result %h",c,sample);
 end endtask
 reg [31:0] param_addr;
 initial begin
 wait(!cfg&&lock);repeat(12)@(negedge h);
 if(endian!==0)$fatal(1,"endian");
 command(16'h0000,2);
 read_now(32'hF8000004);if(sample!==32'h20)$fatal(1,"parameter offset");param_addr=32'hF8000000+sample;
 read_now(32'hF8000008);if(sample!==32'h40)$fatal(1,"response offset");
 put(param_addr,0);put(param_addr+4,BYTES);command(16'h0082,1);
 put(param_addr,16);put(param_addr+4,BYTES-4);command(16'h0082,1);
 put(param_addr+4,BYTES+4);command(16'h0082,1);
 put(param_addr+4,BYTES);command(16'h0082,0);
 for(i=0;i<BYTES;i=i+4)begin
  @(negedge h);addr=i;wd={pattern(i),pattern(i+1),pattern(i+2),pattern(i+3)};wr=1;
  @(negedge h);wr=0;repeat(86)@(negedge h);
 end
 command(16'h008F,0);repeat(80)@(negedge s);
 if(count!=BYTES||!hold||!setup)$fatal(1,"retirement count=%d",count);
 read_now(32'hF8001000);if(sample!==32'h636D0140)$fatal(1,"ready");
 put(32'hF8001000,32'h6F6B0140);command(16'h0011,0);repeat(16)@(negedge s);
 if(hold||dut.native_shell.attachment.native.reset)$fatal(1,"native release");
 // Test controller mailbox delivery, active-low native wiring and pause toggle.
 key1=32'h100041ff; key2=32'h30008000; repeat(35)@(negedge s);
 if(dut.native_shell.attachment.native.p1_pressed!==4'hf ||
    dut.native_shell.attachment.native.p1_actions!==2'b11 ||
    dut.native_shell.attachment.native.coin_pressed!==2'b01)$fatal(1,"controller mapping");
 key1=32'h10000200;key2=32'h30000000;repeat(35)@(negedge s);
 if(dut.native_shell.attachment.native.pause!==1)$fatal(1,"pause not latched");
 repeat(35)@(negedge s);
 if(dut.native_shell.attachment.native.pause!==1)$fatal(1,"held pause retriggered");
 key1=32'h10000000;repeat(35)@(negedge s);
 if(dut.native_shell.attachment.native.pause!==1)$fatal(1,"pause released unexpectedly");
 key1=32'h10000200;repeat(35)@(negedge s);
 if(dut.native_shell.attachment.native.pause!==0)$fatal(1,"pause not toggled off");
 key1=32'h10008100;repeat(35)@(negedge s);
 if(dut.native_shell.attachment.native.start_pressed!==2'b11)$fatal(1,"Start P1 and L Start P2");
 key1=32'hF000FFFF;repeat(35)@(negedge s);
 if(dut.native_shell.attachment.native.p1_pressed!==4'h0)$fatal(1,"invalid controller not neutral");
 key1=32'h10000200;repeat(35)@(negedge s);
 if(dut.native_shell.attachment.native.pause!==1)$fatal(1,"pause before reset");
 command(16'h0000,4);command(16'h0010,0);repeat(16)@(negedge s);
 if(!hold||!dut.native_shell.attachment.native.reset||count!=BYTES||dut.native_shell.attachment.native.pause!==0)$fatal(1,"native reset");
 $display("PASS configured SDK core_top: %0d exact synthetic native bytes, wrong sizes denied, controls/service/pause and reset lifecycle",count);$finish;
 end
 initial begin #70000000;$fatal(1,"timeout");end
endmodule
