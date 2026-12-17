// SPDX-License-Identifier: GPL-3.0-or-later
// Reference timing from pinned MAME dragngun.cpp: 7 MHz pixel CE,
// 442 clocks/line, 274 lines/frame, visible x=0..319 y=8..247.
module deco32_timing(
 input wire clk,reset,ce_pixel,refresh_req,
 output reg refresh_active,
 output reg [8:0] h,v,
 output reg [9:0] render_target,
 output reg render_visible,render_window,
 output wire hblank,vblank,line_start,
 output reg sprite_frame_marker,render_line_end,
 output reg sprite_blank_predecode,sprite_kick_marker
);
 assign hblank=h>=320;
 assign vblank=v<8 || v>=248;
 assign line_start=ce_pixel && h==0;
 always @(posedge clk) begin
   if(reset) begin h<=0; v<=0; refresh_active<=0; render_target<=10'd1; render_visible<=0; render_window<=0; sprite_frame_marker<=0; render_line_end<=0; sprite_blank_predecode<=1; sprite_kick_marker<=0; end
   else if(ce_pixel) begin
     // Predecode next registered raster coordinate, exact h==0/v==248.
     sprite_frame_marker<=(h==441&&v==247);
     sprite_kick_marker<=(h==441&&v==253);
     render_line_end<=(h==440);
     if(h==441) begin
       h<=0;
       if(v==(refresh_active?9'd263:9'd273)) begin
         v<=0; refresh_active<=refresh_req; sprite_blank_predecode<=1;
         render_target<=10'd1; render_visible<=0; render_window<=0;
       end else begin
         v<=v+1'b1;
         // Predecode (new v>=248 || new v<7) in the raster domain.
         sprite_blank_predecode<=v>=9'd247||v<9'd6;
         // Keep the predicates and v+1 exactly aligned with newly registered v.
         // All valid line counts are <=273, so v+2 never overflows.
         render_target<={1'b0,v}+10'd2;
         render_visible<=v>=9'd7&&v<9'd247;
         render_window<=v>=9'd6&&v<9'd246;
       end
     end
     else h<=h+1'b1;
   end
 end
endmodule

// Common raster and VBL interrupt controller; gun IRQ intentionally separate.
module deco32_irq(
 input wire clk,reset,line_start,
 input wire [8:0] v,
 input wire hblank,vblank,gun_pending,gun_native,input wire [7:0] gun_y,
 input wire rd,wr,
 input wire [1:0] reg_addr,
 input wire [7:0] wdata,
 output reg [7:0] rdata,
 output wire irq,
 output reg raster_pending,vblank_pending
);
 reg [7:0] raster_line;
 reg masked,target;
 assign irq=(raster_pending && target)||vblank_pending||gun_pending;
 always @* begin
   case(reg_addr)
     1:rdata=raster_line;
     2:rdata=(gun_native&&gun_pending)?gun_y:8'hff;
     3:rdata={1'b1,gun_pending,raster_pending,vblank_pending,2'b00,vblank,hblank};
     default:rdata=8'hff;
   endcase
 end
 always @(posedge clk) begin
   if(reset) begin
     raster_line<=0; masked<=1; target<=0;
     raster_pending<=0; vblank_pending<=0;
   end else begin
     if(line_start && v>=8 && v<248 && v=={1'b0,raster_line} && !masked) raster_pending<=1;
     if(line_start && v==248) vblank_pending<=1;
     if(wr && reg_addr==0) begin
       target<=wdata[4]; masked<=wdata[1];
       if(wdata[1]) raster_pending<=0;
     end
     if(wr && reg_addr==1) raster_line<=wdata;
     // Gun handler reads this same register to capture Y. Do not drop a
     // concurrent raster IRQ until its own handler acknowledges it.
     if(rd && reg_addr==2 && !(gun_native&&gun_pending)) raster_pending<=0;
     if(wr && reg_addr==2) vblank_pending<=0;
   end
 end
endmodule
