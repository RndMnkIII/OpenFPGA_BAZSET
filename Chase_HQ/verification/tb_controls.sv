`timescale 1ns/1ps
// Presses every pad bit alone and records which cabinet inputs move.
module tb_controls;
 reg clk=0,rst=1;always #5 clk=~clk;reg [15:0]k=0;reg menu=0;reg [7:0]dip=8'hff;
 wire [7:0]p1,p2,coin,st;wire pause;integer errs=0;
 chase_pocket_controls_b02 #(.STEER_DIV(8)) d(.clk_sys(clk),.reset(rst),.pad_key(k),.pad_lstick_x(8'h80),.analog_enable(1'b0),.dip_dsa(dip),
  .pad_gas(8'd0),.analog_gas_enable(1'b0),.in_menu(menu),.ioc_in_1p(p1),.ioc_in_2p(p2),.ioc_coin_in(coin),.ioc_steer(st),.pause(pause));
 // brake 1P[7:5]: 001 idle 000 on | service 1P[4]n | coin2 [3] coin1 [2] | gas 2P[7:5] | gear [4]n | start [3]n | turbo [0]n
 task chk(input [8*12:1] n,input [7:0]a,b,s);begin repeat(4)@(negedge clk);
  if(p1!==a||p2!==b||st!==s)begin errs=errs+1;$display("BAD %0s %b %b %h want %b %b %h",n,p1,p2,st,a,b,s);end else $display("ok %0s",n);end endtask
 localparam [7:0] A=8'b001_1_0_0_11,B=8'b001_1_1_11_1;
 initial begin repeat(4)@(negedge clk);rst=0;repeat(4)@(negedge clk);
  chk("idle",A,B,8'h80);
  k=1<<7;chk("Y brake",8'b000_1_0_0_11,B,8'h80);k=0;
  k=1<<5;chk("B accel",A,8'b000_1_1_11_1,8'h80);k=0;
  k=1<<4;chk("A turbo",A,8'b001_1_1_11_0,8'h80);k=0;
  k=1<<6;chk("X none",A,B,8'h80);k=0;
  k=1<<9;chk("R gear hi",A,8'b001_0_1_11_1,8'h80);k=0;chk("gear held",A,8'b001_0_1_11_1,8'h80);
  k=1<<9;chk("R gear lo",A,B,8'h80);k=0;chk("gear lo",A,B,8'h80);
  k=1<<8;chk("L service",8'b001_0_0_0_11,B,8'h80);k=0;
  k=1<<14;chk("Sel coin",8'b001_1_0_1_11,B,8'h80);k=0;
  k=1<<15;chk("Start",A,8'b001_1_0_11_1,8'h80);k=0;
  k=(1<<5)|(1<<7)|(1<<4);chk("B+Y+A",8'b000_1_0_0_11,8'b000_1_1_11_0,8'h80);k=0;
  k=1<<2;chk("left",A,B,8'h20);k=1<<3;chk("right",A,B,8'he0);k=0;
  menu=1;k=(1<<5)|(1<<9);repeat(4)@(negedge clk);
  if(p1!==A||p2!==B||!pause)begin errs=errs+1;$display("BAD menu %b %b %b",p1,p2,pause);end else $display("ok menu blocks input and pauses");
  if(errs)$fatal(1,"FAIL %0d",errs);$display("PASS_CONTROLS_1_0_0");$finish;end
endmodule
