// CPU phase enables: nominal 16MHz at 48MHz. Compensate only internal stalls.
`timescale 1ns/1ps
module kaneko_cpu16_ce(input wire clk,input wire rst,input wire pause,
 input wire internal_wait,input wire bus_idle,
 output wire enPhi1,output wire enPhi2,output reg paused);
 logic[1:0]phase;
 logic[5:0] debt;
 logic[1:0]lost_div;
 wire hold_request=pause|internal_wait;
 wire catchup=(debt!=0) && !pause && !internal_wait;
 always_ff @(posedge clk) begin
  if(rst)begin phase<=0;paused<=0;debt<=0;lost_div<=0;end
  else begin
   if(!hold_request) paused<=0;
   else if(bus_idle && phase==2) paused<=1;
   if(pause)begin debt<=0;lost_div<=0;end
   else if(paused && internal_wait)begin
    if(lost_div==2)begin lost_div<=0; if(debt!=6'd63)debt<=debt+1'b1;end
    else lost_div<=lost_div+1'b1;
   end else lost_div<=0;
   if(!paused)begin
    if(phase==2 || (catchup && phase==1))begin
     phase<=0;
     if(catchup && phase==1)debt<=debt-1'b1;
    end else phase<=phase+1'b1;
   end
  end
 end
 assign enPhi1=!paused && (phase==0);
 assign enPhi2=!paused && (phase==1);
endmodule
