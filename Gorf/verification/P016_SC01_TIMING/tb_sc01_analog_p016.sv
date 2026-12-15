`timescale 1ns/1ps
// SPDX-License-Identifier: BSD-3-Clause
// Synthetic signal-chain fixture, not a voice or game asset.
module tb_sc01_analog_pipeline;
reg clk=0;always #5 clk=~clk;
reg reset=1,sample_ce=0;
reg [7:0] pitch=0;
reg [3:0] va=0,fa=0,fc=0;
reg [2:0] closure=0;
reg noise_bit=0;
localparam [167:0] ID={144'd0,24'd1048576};
localparam [167:0] ATTEN={144'd0,24'd1024};
reg [167:0] coeff_f1=ID,coeff_f2v=ID,coeff_fn=ID,coeff_f2n=ID,
            coeff_f3=ID,coeff_f4=ID,coeff_fx=ID;
wire signed [15:0] pcm;
wire valid,busy,overrun;
sc01_analog_pipeline dut(.*);
task accept_sample;
begin @(negedge clk);sample_ce=1; @(posedge clk);#1;
if(!busy || valid || overrun) $fatal(1,"accept handshake");
@(negedge clk);sample_ce=0;
end
endtask
task complete_sample;
integer n;
begin
n=0;
while(!valid && n<340) begin @(posedge clk);#1;n=n+1;end
if(!valid || busy || n<100 || n>339) $fatal(1,"completion after %d",n);
end
endtask
task test_pcm(input integer expected);
begin accept_sample();complete_sample();
if($signed(pcm)!==expected) $fatal(1,"pcm=%d expected=%d",$signed(pcm),expected);
end
endtask
integer pos_pcm,neg_pcm,n;
initial begin
repeat(3) @(negedge clk);reset=0;
test_pcm(0);
pitch=16;va=15;test_pcm(11468);
pitch=8;test_pcm(-6553);
pitch=90;test_pcm(0);
pitch=16;closure=7;test_pcm(0);
closure=0;va=0;fa=15;fc=0;pitch=64;noise_bit=1;test_pcm(32767);
noise_bit=0;test_pcm(-32768);
coeff_fn=ATTEN;fa=1;noise_bit=1;fc=0;test_pcm(3733);pos_pcm=$signed(pcm);
fc=15;test_pcm(pos_pcm);
noise_bit=0;fc=0;test_pcm(-3733);neg_pcm=$signed(pcm);
fc=15;test_pcm(neg_pcm);
closure=7;test_pcm(0);
closure=0;fa=0;va=15;pitch=16;
// Mid-flight parameter/coeff changes must apply to the *next* sample.
accept_sample(); coeff_f3=0; closure=7;
complete_sample();if($signed(pcm)!==11468) $fatal(1,"coefficient snapshot torn");
test_pcm(0);
coeff_f3=ID;closure=0;
// Deliberate overlap while busy raises overrun and must not queue a sample.
accept_sample();
@(negedge clk);sample_ce=1;@(posedge clk);#1;
if(!overrun || !busy) $fatal(1,"overlap not rejected");
@(negedge clk);sample_ce=0;
complete_sample();if($signed(pcm)!==11468) $fatal(1,"overlap corrupted PCM");
for(n=0;n<100;n=n+1) begin @(posedge clk);#1;
if(valid||busy||overrun) $fatal(1,"overlap produced a hidden sample");
end
$display("PASS sc01_analog_pipeline: silence, voiced pulse, noise polarity and split, closure, PCM saturation, snapshots and overlap rejection.");
$finish;
end
endmodule



