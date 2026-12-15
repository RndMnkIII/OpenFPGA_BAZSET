// 16 MHz fx68k phase enables from 48 MHz. Pause freezes phase without skipping half-cycles.
`timescale 1ns/1ps
module kaneko_cpu16_ce(input wire clk,input wire rst,input wire pause,output wire enPhi1,output wire enPhi2,
 input wire bus_idle,output reg paused);
 logic[1:0]phase;
 always_ff @(posedge clk)begin
  if(rst)begin phase<=0;paused<=0;end
  else begin
   if(!pause)paused<=0;
   else if(bus_idle&&phase==2)paused<=1;
   if(!paused)begin if(phase==2)phase<=0;else phase<=phase+1'b1;end
  end
 end
 assign enPhi1=!paused&&(phase==0);assign enPhi2=!paused&&(phase==1);
endmodule
