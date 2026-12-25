// Clocked scanout scheduler. Render next line during current line;
// swap only a completed, correctly tagged line. If missed, suppress pixels
// and discard stale work after it drains. A later line can recover.
// Sprite and palette inputs are synchronous, one-cycle read ports.
module deco32_video_scan_short_drain #(parameter bit LOCAL_BLANK_BYPASS=0,parameter bit PREDECODE_LINE_END=0)(
 input wire clk,reset,ce_pixel,quiesce,hide_shot_flash,solid_shot_flash,output wire scan_idle,
 input wire [8:0] h,v,
 input wire [9:0] render_target,input wire render_visible,render_window,render_line_end,
 input wire [63:0] scroll_x,scroll_y,input wire [31:0] ctrl0,ctrl1,bank,
 output wire [43:0] row_addr,tile_addr,input wire [63:0] row_data,tile_data,
 output wire mem_req,output wire [1:0] mem_region,output wire [21:0] mem_addr,
 input wire mem_done,input wire [63:0] mem_data,
 output wire [8:0] sprite_x,sprite_y,input wire sprite_valid,input wire [8:0] sprite_pen,
 output wire [10:0] palette_addr,input wire [23:0] palette_rgb,
 output reg [23:0] rgb,output reg pixel_strobe,output reg visible,output reg valid,
 output reg [8:0] pixel_x,pixel_y,
 output wire missed,output reg [15:0] missed_lines,output wire diag_miss_event
);
 wire window=render_window;
 wire [9:0] target=render_target;
 wire ready,prepared,front_valid,pixel_valid;
 wire [9:0] front_y,prepared_y;
 reg launched;
 wire boundary=ce_pixel&&(PREDECODE_LINE_END?render_line_end:(h==441));
 wire start=window&&!launched&&ready&&!quiesce&&!boundary;
 wire discard=prepared&&(quiesce||!window||prepared_y!=target);
 wire commit=window&&boundary&&!quiesce;
 assign scan_idle=quiesce&&ready&&!mem_req;
 wire good=prepared&&prepared_y==target;
 assign diag_miss_event=!reset&&commit&&!good;
 assign sprite_x=h<320?h:9'd0;
 assign sprite_y=render_visible?v-9'd8:9'd0;
 deco32_tile_quad_short #(.LOCAL_BLANK_BYPASS(LOCAL_BLANK_BYPASS),.NATIVE_BOUNDS(1),.CANCEL_UNADMITTED(1)) quad(.hide_shot_flash(hide_shot_flash),.clk(clk),.reset(reset),.start(start),.commit(commit),.discard(discard),.line_y(target),
 .scroll_x(scroll_x),.scroll_y(scroll_y),.ctrl0(ctrl0),.ctrl1(ctrl1),.bank(bank),.ready(ready),.prepared(prepared),
 .front_valid(front_valid),.missed(missed),.front_y(front_y),.prepared_y(prepared_y),
 .row_addr(row_addr),.tile_addr(tile_addr),.row_data(row_data),.tile_data(tile_data),
 .mem_req(mem_req),.mem_region(mem_region),.mem_addr(mem_addr),.mem_done(mem_done),.mem_data(mem_data),
 .read_x(sprite_x),.sprite_valid(sprite_valid),.sprite_pen(sprite_pen),.palette_index(palette_addr),.pixel_valid(pixel_valid));
 wire onscreen=h<320&&render_visible;
 // Full-raster flash independent of original tile opacity and line validity.
 wire flash_visible=solid_shot_flash&&!quiesce&&onscreen;
 always @(posedge clk)begin
  pixel_strobe<=0;
  if(reset)begin launched<=0;missed_lines<=0;rgb<=0;visible<=0;valid<=0;pixel_x<=0;pixel_y<=0;end
  else begin
   if(boundary)launched<=0;else if(start)launched<=1;
   if(commit&&!good)missed_lines<=missed_lines+1'b1;
   if(ce_pixel)begin
    pixel_strobe<=1;pixel_x<=h;pixel_y<=v;visible<=onscreen;
    valid<=flash_visible||(!quiesce&&onscreen&&pixel_valid&&front_y=={1'b0,v});
    rgb<=flash_visible?24'hffffff:(!quiesce&&onscreen&&pixel_valid&&front_y=={1'b0,v}?palette_rgb:24'b0);
   end
  end
 end
endmodule

// LNL MiSTer B01 optical presentation states transferred to the related
// graphics domain. Both stages remain timing-checked; no new exceptions.
module lnl_shot_flash_flags(input wire gfx_clk,gfx_reset,flash_disabled,
 input wire capture_active,flash_pen_white,output wire solid_shot_flash,hide_shot_flash);
 (* ASYNC_REG="TRUE" *) reg [1:0] shot_hide_sync;
 (* ASYNC_REG="TRUE" *) reg [1:0] shot_white_sync;
 always @(posedge gfx_clk)begin
  if(gfx_reset)begin shot_hide_sync<=0;shot_white_sync<=0;end
  else begin
   shot_hide_sync<={shot_hide_sync[0],flash_disabled&&capture_active};
   shot_white_sync<={shot_white_sync[0],!flash_disabled&&capture_active&&flash_pen_white};
  end
 end
 assign hide_shot_flash=shot_hide_sync[1];
 assign solid_shot_flash=shot_white_sync[1];
endmodule
