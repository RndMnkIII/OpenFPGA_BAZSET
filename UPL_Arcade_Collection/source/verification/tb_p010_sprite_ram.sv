`timescale 1ns/1ps
module tb_p010_sprite_ram;
localparam N=24576;
reg clk=0;
always #5 clk=~clk;
reg [15:0] display_index=0,access_index=0,access_data=0;
reg [1:0] access_write=0;
wire [15:0] display_q,access_q,ref_d,ref_a;
licensed_upl_sprite_ram #(.DEPTH(N)) dut(clk,display_index,access_index,access_write,access_data,display_q,access_q);
p009_sprite_ram_ref #(.DEPTH(N)) ref_ram(clk,display_index,access_index,access_write,access_data,ref_d,ref_a);
integer checks=0; reg [31:0] rng=32'h1af601ef;
task check_cycle(input [15:0] d,a,val,input [1:0] wr);
begin
 @(negedge clk);display_index=d;access_index=a;access_data=val;access_write=wr;
 @(posedge clk);#1;
 if(display_q!==ref_d||access_q!==ref_a)$fatal(1,"diff d=%h a=%h wr=%b data=%h d=%h/%h a=%h/%h",d,a,wr,val,display_q,ref_d,access_q,ref_a);
 checks++;
end endtask
initial begin
 for(integer i=0;i<N;i++)check_cycle(i,i,i^16'hace2,3);
 for(integer i=0;i<N;i++)check_cycle(i,N-1-i,i^16'h239b,i%4);
 for(integer i=0;i<100000;i++)begin
 rng={rng[30:0],rng[31]^rng[21]^rng[1]^rng[0]};
 check_cycle(rng[15:0]%N,rng[31:16]%N,rng[23:8],rng[1:0]);end
 for(integer i=0;i<N;i++)check_cycle(i,i,0,0);
 $display("PASS %0d cycles exact paired RAM lanes, complete address coverage, partial writes, collision old-data behavior",checks);$finish;
end
endmodule

