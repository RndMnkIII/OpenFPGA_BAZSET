// Full stock APF peripheral pin transport, configured core_top, synthetic native sink.
`timescale 1ps/1ps
module tb_spi_boot;
localparam integer BYTES=47428;
reg h=0;always #6734 h=~h;
reg hb=0;always #6734 hb=~hb;
reg ss=0,host_drive=0,ck=0;reg [1:0] hd=0;
tri sclk,mosi,miso;
assign sclk=host_drive?ck:1'bz;assign mosi=host_drive?hd[1]:1'bz;assign miso=host_drive?hd[0]:1'bz;
wire [31:0] addr,wd,rd;wire wr,re,valid,endian;
io_bridge_peripheral spi(.clk(h),.reset_n(1'b1),.endian_little(endian),.pmp_addr(addr),.pmp_addr_valid(valid),.pmp_rd(re),.pmp_rd_data(rd),.pmp_wr(wr),.pmp_wr_data(wd),.phy_spimosi(mosi),.phy_spimiso(miso),.phy_spiclk(sclk),.phy_spiss(ss));
core_top dut(.clk_74a(h),.clk_74b(hb),.bridge_addr(addr),.bridge_wr_data(wd),.bridge_wr(wr),.bridge_rd(re),.bridge_rd_data(rd),.bridge_endian_little(endian),.cont1_key(32'h10000000),.cont2_key(32'h30000000),.cont3_key(32'b0),.cont4_key(32'b0),.cont1_joy(32'b0),.cont2_joy(32'b0),.cont3_joy(32'b0),.cont4_joy(32'b0),.cont1_trig(16'b0),.cont2_trig(16'b0),.cont3_trig(16'b0),.cont4_trig(16'b0));
wire sys=dut.native_shell.platform_sys_clk;
wire cfg=dut.native_shell.platform_config_reset,lock=dut.native_shell.platform_clock_ok,hold=dut.native_shell.board_reset,setup=dut.native_shell.board_setup_done;
integer count=0,i;
function [7:0] pattern(input integer n);pattern=8'((n*73)^(n>>8));endfunction
always @(posedge sys) if(dut.native_shell.attachment.native.byte_write)begin
 if(!hold||dut.native_shell.attachment.native.byte_addr!==25'(count)||dut.native_shell.attachment.native.byte_data!==pattern(count))$fatal(1,"retirement mismatch %d",count);
 count=count+1;
end
task begin_tx; begin @(negedge h);host_drive=1;ck=0;hd=0;ss=0;repeat(8)@(negedge h);end endtask
task end_tx;begin @(negedge h);ss=1;host_drive=0;ck=0;repeat(10)@(negedge h);end endtask
task send_word(input [31:0] data);integer k;begin
 for(k=15;k>=0;k=k-1)begin
  ck=0;hd=data[k*2+:2];repeat(3)@(negedge h);
  ck=1;repeat(3)@(negedge h);
 end
 ck=0;
end endtask
task host_put(input [31:0] a,d);begin begin_tx();send_word(a|1);send_word(d);repeat(10)@(negedge h);end_tx();end endtask
task host_get(input [31:0] a, output [31:0] d);integer k;begin
 begin_tx();send_word(a);host_drive=0;d=0;
 // Device first drives clock high, then issues 16 falling/rising pairs.
 wait(sclk===1'b1);
 for(k=15;k>=0;k=k-1)begin wait(sclk===1'b0);wait(sclk===1'b1);#10;d[k*2+:2]={mosi,miso};end
 end_tx();
end endtask
reg [31:0] q,par,resp;integer j;
task command(input [15:0] c,expected);begin
 host_put(32'hf8000000,{16'h434d,c});q=0;j=0;
 while(q[31:16]!==16'h4f4b&&j<50)begin host_get(32'hf8000000,q);j=j+1;end
 if(q!=={16'h4f4b,expected})$fatal(1,"command %h -> %h expected %h",c,q,expected);
end endtask
initial begin
 ss=0;#1000;ss=1;wait(!cfg&&lock);repeat(30)@(negedge h);
 command(16'h0000,2);
 host_get(32'hf8000004,q);if(q!==32'h20)$fatal(1,"parameter pointer %h",q);par=32'hf8000000+q;
 host_get(32'hf8000008,q);if(q!==32'h40)$fatal(1,"response pointer %h",q);resp=32'hf8000000+q;
 // Absolute pointers incorrectly delivered to framework cause wraparound writes.
 host_put(32'hf0000020,16);host_put(32'hf0000024,BYTES);command(16'h0082,1);
 host_put(32'h18000020,16);host_put(32'h18000024,BYTES);command(16'h0082,1);
 host_put(par,0);host_put(par+4,BYTES);command(16'h0082,1);
 host_put(par,16);host_put(par+4,BYTES-4);command(16'h0082,1);
 host_put(par+4,BYTES+4);command(16'h0082,1);
 host_put(par+4,BYTES);command(16'h0082,0);
 for(i=0;i<BYTES;i=i+4)host_put(i,{pattern(i),pattern(i+1),pattern(i+2),pattern(i+3)});
 command(16'h008f,0);repeat(80)@(negedge sys);
 if(count!=BYTES||!hold||!setup)$fatal(1,"loaded count %d",count);
 host_get(32'hf8001000,q);if(q!==32'h636d0140)$fatal(1,"ready %h",q);
 host_put(32'hf8001000,32'h6f6b0140);command(16'h0011,0);repeat(16)@(negedge sys);
 if(hold)$fatal(1,"reset not released");
 $display("PASS actual APF dual-bit SPI, relative pointers, both wraparound negative controls, wrong slot/size, %d exact bytes, reset exit",count);$finish;
end
initial begin #100000000000;$fatal(1,"timeout count=%d",count);end
endmodule

