// Start with a single coherent (0,0) native phase, or a bounded independent
// fallback. No pixel is emitted before acquisition, so late native CE cannot
// shorten the initial period, repeat a coordinate, or cut an output line.
module deco32_video_raster_guard(
 input wire clk,cold_reset,native_ce,refresh_active,input wire [8:0] native_h,native_v,
 output wire ce,output wire [8:0] h,v,
 output reg native_aligned,output reg native_fault
);
 reg [2:0] phase;
 reg [8:0] x,y;
 reg [5:0] startup;
 reg started,acquired,frame_60;
 wire acquire=!cold_reset&&!started&&native_ce&&native_h==0&&native_v==0;
 wire timeout=!cold_reset&&!started&&startup==63;
 assign ce=!cold_reset&&(started?(phase==7):(acquire||timeout));
 assign h=x;assign v=y;
 always @(posedge clk)begin
 if(cold_reset)begin phase<=0;x<=0;y<=0;startup<=0;started<=0;acquired<=0;frame_60<=0;native_aligned<=0;native_fault<=0;end
 else begin
 if(!started)begin
 if(acquire||timeout)begin started<=1;acquired<=acquire;native_aligned<=acquire;native_fault<=!acquire;end
 else startup<=startup+1'b1;
 end
 if(ce)begin phase<=0;if(x==0&&y==0)frame_60<=refresh_active; if(x==441)begin x<=0;y<=y==(frame_60?9'd263:9'd273)?9'd0:y+1'b1;end else x<=x+1'b1;end
 else if(started)phase<=phase+1'b1;
 if(acquired&&((native_ce!=ce)||(ce&&(native_h!=x||native_v!=y))))begin native_aligned<=0;native_fault<=1;end
 end
 end
endmodule
