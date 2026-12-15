// SPDX-License-Identifier: BSD-3-Clause
// Continuous RGB video for the independent framebuffer board.
// Tile and sprite ROM channels are independent; an external SDRAM arbiter
// must later guarantee their response budgets.
module licensed_upl_robokid_video #(parameter [1:0] BOARD_PROFILE=2, parameter DYNAMIC_PROFILE=0)(
 input wire [1:0] board_profile,
 input wire clk,reset,
 input wire [47:0] scroll_x,scroll_y,
 input wire [2:0] layer_enable,
 input wire flip_screen,overdraw,
 output wire [2:0] vram_select,
 output wire [12:0] vram_address,
 input wire [15:0] vram_data,
 output wire [10:0] sprite_mem_address,palette_address,
 input wire [15:0] sprite_mem_data,palette_data,
 output wire tile_rom_req,
 input wire tile_rom_ready,
 output wire [1:0] tile_rom_region,
 output wire [18:0] tile_rom_address,
 input wire tile_rom_valid,
 input wire [31:0] tile_rom_data,
 output wire sprite_rom_req,
 input wire sprite_rom_ready,
 output wire [18:0] sprite_rom_address,
 input wire sprite_rom_valid,
 input wire [31:0] sprite_rom_data,
 output wire cpu_vblank,
 output reg pixel_ce,hblank,vblank,hsync,vsync,visible,
 output reg [7:0] red,green,blue,
 output reg [15:0] late_lines,late_frames
);
 wire [1:0] active_profile=DYNAMIC_PROFILE?board_profile:BOARD_PROFILE;
 wire ce,raw_hblank,raw_vblank,raw_hsync,raw_vsync,raw_visible,line_end,frame_end;
 wire [8:0] x,y,next_y;
 licensed_upl_raster_timing timing(clk,reset,ce,x,y,raw_hblank,raw_vblank,raw_hsync,raw_vsync,raw_visible,line_end,frame_end,next_y);
 assign cpu_vblank=raw_vblank;
 reg line_begin,first_line_ok;
 reg [8:0] render_tag;
 wire line_busy,line_ready,line_done,line_valid,vram_req;
 reg vram_valid;
 wire start_line=line_begin&&!line_busy&&!line_ready&&next_y>=32&&next_y<224;
 wire publish_line=line_end&&line_ready;
 wire [7:0] bg0,bg1,bg2,fg;
 licensed_upl_scanline lines(.clk(clk),.reset(reset),.start(start_line),.publish(publish_line),.profile(active_profile),
 .render_y(flip_screen?9'd255-next_y:next_y),.scroll_x(scroll_x),.scroll_y(scroll_y),
 .busy(line_busy),.line_ready(line_ready),.done(line_done),.vram_select(vram_select),.vram_req(vram_req),
 .vram_ready(1'b1),.vram_address(vram_address),.vram_valid(vram_valid),.vram_data(vram_data),
 .rom_region(tile_rom_region),.rom_req(tile_rom_req),.rom_ready(tile_rom_ready),.rom_address(tile_rom_address),
 .rom_valid(tile_rom_valid),.rom_data(tile_rom_data),.display_x(flip_screen?~x[7:0]:x[7:0]),
 .bg0(bg0),.bg1(bg1),.bg2(bg2),.foreground(fg),.display_valid(line_valid));
 wire sprite_busy,sprite_done,sprite_pending,descriptor_ready,descriptor_valid;
 wire [10:0] descriptor_address;
 wire [7:0] sy,sx,attr,code_lo,color,sprite_color;
 wire [6:0] slots;
 wire sprite_publish=line_end&&y==31&&sprite_pending;
 wire sprite_start=line_begin&&y==224&&!sprite_busy&&!sprite_pending;
 licensed_upl_sprite_descriptor descriptors(.clk(clk),.reset(reset),.descriptor_ready(descriptor_ready),.descriptor_address(descriptor_address),
 .descriptor_valid(descriptor_valid),.sy(sy),.sx(sx),.attr(attr),.code_lo(code_lo),.color(color),
 .memory_address(sprite_mem_address),.memory_data(sprite_mem_data));
 licensed_upl_sprite_engine_swap #(.VISIBLE_ONLY(1)) sprites(.clk(clk),.reset(reset),.start(sprite_start),.overdraw(overdraw),.flip_screen(flip_screen),
 .publish(sprite_publish),.profile(active_profile),.busy(sprite_busy),.done(sprite_done),.pending(sprite_pending),
 .descriptor_address(descriptor_address),.descriptor_ready(descriptor_ready),.descriptor_valid(descriptor_valid),
 .sy(sy),.sx(sx),.attr(attr),.code_lo(code_lo),.color(color),.rom_req(sprite_rom_req),.rom_ready(sprite_rom_ready),
 .rom_address(sprite_rom_address),.rom_valid(sprite_rom_valid),.rom_data(sprite_rom_data),
 .display_address({y[7:0],x[7:0]}),.display_color(sprite_color),.slots_used(slots));
 wire rgb_valid;
 wire [7:0] r,g,b;
 licensed_upl_video_composite rgb(.clk(clk),.reset(reset),.valid(line_valid),.profile(active_profile),.layer_enable(layer_enable),
 .bg0(bg0),.bg1(bg1),.bg2(bg2),.sprite(sprite_color),.foreground(fg),.palette_address(palette_address),
 .palette_ram_word(palette_data),.rgb_valid(rgb_valid),.red(r),.green(g),.blue(b));
 // Both line and sprite reads are registered; palette lookup adds another
 // cycle. Delay timing by two cycles to align with the RGB data.
 reg ce1,ce2,hb1,hb2,vb1,vb2,hs1,hs2,vs1,vs2,v1,v2,ok1,ok2;
 always @(posedge clk)begin
  if(reset)begin
   line_begin<=0;first_line_ok<=0;render_tag<=0;vram_valid<=0;late_lines<=0;late_frames<=0;
   ce1<=0;ce2<=0;hb1<=1;hb2<=1;vb1<=1;vb2<=1;hs1<=0;hs2<=0;vs1<=0;vs2<=0;v1<=0;v2<=0;ok1<=0;ok2<=0;
   pixel_ce<=0;hblank<=1;vblank<=1;hsync<=0;vsync<=0;visible<=0;red<=0;green<=0;blue<=0;
  end else begin
   line_begin<=line_end;vram_valid<=vram_req;
   if(start_line)render_tag<=next_y;
   if(line_end)begin
    first_line_ok<=line_ready&&render_tag==next_y;
    if(next_y>=32&&next_y<224&&!(line_ready&&render_tag==next_y))late_lines<=late_lines+1;
    if(y==31&&!sprite_pending&&sprite_busy)late_frames<=late_frames+1;
   end
   ce1<=ce;ce2<=ce1;hb1<=raw_hblank;hb2<=hb1;vb1<=raw_vblank;vb2<=vb1;
   hs1<=raw_hsync;hs2<=hs1;vs1<=raw_vsync;vs2<=vs1;v1<=raw_visible;v2<=v1;
   ok1<=first_line_ok;ok2<=ok1;
   pixel_ce<=ce2;hblank<=hb2;vblank<=vb2;hsync<=hs2;vsync<=vs2;visible<=v2;
   if(v2&&ok2&&rgb_valid)begin red<=r;green<=g;blue<=b;end
   else begin red<=0;green<=0;blue<=0;end
  end
 end
endmodule




