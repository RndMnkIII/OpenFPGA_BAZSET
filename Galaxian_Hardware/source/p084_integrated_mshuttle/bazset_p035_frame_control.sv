// Original BAZSET hardware timing/control primitive.
// Hardware operating constants and interrupt behavior from the BSD-3-Clause
// MAME galaxian.cpp/galaxian.h pinned afb4e147df7f6bed9d872664387fe07bf7dbbf4d.
// No legacy FPGA HDL or game assets. H/V sync pulse widths not asserted here.
module bazset_p035_frame_control(
 input wire clk,reset,pixel_ce,irq_enable,watchdog_access,
 output reg [8:0] hpos,vpos,
 output wire hblank,vblank,active,
 output reg frame_start,vblank_start,nmi_asserted,watchdog_expired,
 input wire pause_active,input wire long_watchdog
);
 reg [4:0] watchdog_frames;
 wire line_end=pixel_ce && hpos==383;
 wire entering_blank=line_end && vpos==239;
 assign hblank=hpos>=256;
 assign vblank=(vpos<16)||(vpos>=240);
 assign active=!hblank && !vblank;
 always @(posedge clk) begin
   if(reset) begin
     hpos<=0;vpos<=long_watchdog?9'd0:9'd240;frame_start<=0;vblank_start<=0;
     nmi_asserted<=0;watchdog_frames<=0;watchdog_expired<=0;
   end else begin
     frame_start<=0;vblank_start<=0;watchdog_expired<=0;
     if(pixel_ce) begin
       if(hpos==383) begin
         hpos<=0;
         if(vpos==263) begin vpos<=0;if(long_watchdog)frame_start<=1; end
         else vpos<=vpos+1'b1;
       end else hpos<=hpos+1'b1;
     end
     if(entering_blank)begin vblank_start<=1;if(!long_watchdog)frame_start<=1;end
     if(!irq_enable) nmi_asserted<=0;
     else if((long_watchdog?entering_blank:(pixel_ce&&hpos==381&&vpos==239))&&!pause_active)nmi_asserted<=1;
     if(watchdog_access) watchdog_frames<=0;
     else if(entering_blank&&!pause_active) begin
       if(watchdog_frames==(long_watchdog?5'd19:5'd7)) begin watchdog_frames<=0;watchdog_expired<=1;end
       else watchdog_frames<=watchdog_frames+1'b1;
     end
   end
 end
endmodule
