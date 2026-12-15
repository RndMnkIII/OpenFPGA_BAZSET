`timescale 1ns/1ps
// Private event replay against the real P016 RTL; no game assets in source.
module tb_cpu_replay;
reg clk=0; always #5 clk=~clk;
reg reset=1,enabled=0,strobe=0,load_en=0;
reg [7:0] command_data=0;
reg [5:0] load_addr=0;
reg [47:0] load_data=0;
wire loaded,ready,valid,busy,overrun;
wire signed [15:0] pcm;
sc01_prototype dut(.*);
reg [47:0] private_table[0:63];
integer fd,rc,event_cycle,cmd,expected_event,cycle,i;
integer pulses=0,edges=0,samples=0,nonzero=0,peak=0,mag;
reg expected_ready=1,previous_ready=1;
initial begin
 $readmemh("verification_private/private_sc01_params.hex",private_table);
 fd=$fopen("verification_private/private_cpu_replay.txt","r");
 if(!fd)$fatal(1,"missing private replay");
 @(negedge clk);reset=0;
 for(i=0;i<64;i=i+1)begin
  load_en=1;load_addr=i;load_data=private_table[i];@(negedge clk);
 end
 load_en=0;if(!loaded)$fatal(1,"parameter load");
 rc=$fscanf(fd,"%d %d %d",event_cycle,cmd,expected_event);
 enabled=1;
 for(cycle=1;cycle<=7142857;cycle=cycle+1)begin
  strobe=0;
  if(rc==3&&event_cycle==cycle)begin
   if(cmd>=0)begin strobe=1;command_data=cmd[7:0];pulses=pulses+1;end
   if(expected_event>=0)expected_ready=expected_event[0];
   rc=$fscanf(fd,"%d %d %d",event_cycle,cmd,expected_event);
  end
  @(posedge clk);#1;
  if(ready!==expected_ready)$fatal(1,"AR mismatch at cycle %0d",cycle);
  if(ready!=previous_ready)edges=edges+1;
  previous_ready=ready;
  if(overrun)$fatal(1,"speech sample overrun");
  if(valid)begin
   if(^pcm===1'bx)$fatal(1,"unknown PCM");
   samples=samples+1;
   if(pcm!=0)nonzero=nonzero+1;
   mag=$signed(pcm)<0 ? -$signed(pcm) : $signed(pcm);
   if(mag>peak)peak=mag;
  end
  @(negedge clk);
 end
 if(pulses==0||edges<2||nonzero==0||samples<10000||rc==3)$fatal(1,"insufficient replay evidence");
 $display("PASS: %0d real CPU pulses, %0d AR edges, %0d PCM samples, %0d nonzero, peak %0d, no overruns",pulses,edges,samples,nonzero,peak);
 $fclose(fd);$finish;
end
endmodule
