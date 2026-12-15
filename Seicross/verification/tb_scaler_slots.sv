`timescale 1ns/1ps
module tb_scaler_slots;
reg clk=0;always #5 clk=~clk;
reg reset=1,ce=0,hs=0,vs=0,de=0;reg [23:0] rgb=0;
wire vh,vv,vd,vskip,fault;wire [23:0] v;
arcade_video_native d(clk,reset,ce,hs,vs,de,rgb,vh,vv,vd,vskip,v,fault);
task px(input h,s,e,input [23:0] c);begin @(negedge clk);ce=1;hs=h;vs=s;de=e;rgb=c;@(negedge clk);ce=0;end endtask
initial begin
repeat(4)@(negedge clk);reset=0;
px(0,0,0,0);px(0,1,0,0);repeat(4)@(negedge clk);
px(1,0,0,0);repeat(4)@(negedge clk);px(0,0,1,24'h123456);
if(!vd||v!==24'h123456||fault)$fatal(1,"active data");
px(0,0,0,24'h002000);if(vd||v!==24'h002000)$fatal(1,"vertical slot marker");
repeat(2)@(negedge clk);if(v!==0)$fatal(1,"marker persisted");
px(1,0,0,0);repeat(4)@(negedge clk);px(0,0,1,24'habcdef);
px(0,0,0,24'h0);if(vd||v!==0||fault)$fatal(1,"horizontal slot marker");
$display("PASS active colors unchanged, scaler slot 1 exactly at end-of-line, slot 0 default, zero otherwise");$finish;
end
endmodule
