// Hardware subsystem with external original-ROM download, sound and display.
// Raster geometry and output sync are provisional until measured PCB timing.
// No program, sound sample or image ROM contents included.
module arcade_board_logic(
 input wire sys_clk,sys_reset,game_reset_request,fixed_60,
 output wire game_reset_active,
 input wire host_start,host_finish,host_valid,input wire[21:0]host_addr,input wire[15:0]host_data,input wire startup_hold,
 output wire host_ready,boot_active,boot_loaded,boot_error,ram_initialized,run_enabled,reload_rejected,
 input wire[15:0]controls,dips,coins,input wire pause_request,input wire [3:0] hpos,vpos,
 output wire ce_pixel,hsync,vsync,de,hblank,vblank_out,output wire [8:0] video_x,output wire [7:0] video_y,output wire[7:0]red,green,blue,
 output wire signed[15:0]audio_sample,output wire audio_valid,
 output wire line_underflow,audio_overrun,trace_line_underflow_pulse,trace_audio_cmd_valid,
 output wire [7:0] trace_audio_cmd,
 output wire mburst,
 output wire mv,mw,output wire[20:0]ma,output wire[15:0]md,output wire[1:0]mb,
 input wire mready,mp,input wire[63:0]mrd
);
 wire vv,vr,vp,av,ar,ap;wire[20:0]va;wire[21:0]aa;wire[63:0]vd;wire[7:0]ad;
 wire sw;wire[20:0]sa;wire[15:0]sd;wire[1:0]sb;
 wire[1:0]bank;wire cmd_valid;wire[7:0]cmd,status;
 assign trace_audio_cmd_valid=cmd_valid;assign trace_audio_cmd=cmd;
 wire[8:0]x;wire[7:0]y;wire active,vblank,pixel_ce,frame_start,adpcm_ce;
 wire scan_valid,scan_ready,scan_reply,desc_init,desc_write_ready;wire[9:0]scan_desc;
 wire[15:0]sx,sattr,stile,sy;
 wire pixel_valid;wire[9:0]palette_index;wire[7:0]pr,pg,pb;
 reg odd,pixel_valid_d;reg[8:0]out_x,out_y;reg[7:0]raw_red,raw_green,raw_blue;wire display_line_valid;
 reg native_ce;
 // Coordinates already register the identical decisions on each native pixel.
 // Reset (0,0) also corresponds to inactive DE and high syncs.
 reg signed [8:0] hshift;
 reg signed [8:0] vshift;
 reg paused;
 wire signed [9:0] hx=$signed({1'b0,out_x})+hshift;
 wire signed [9:0] vy=$signed({1'b0,out_y})+vshift;
 wire native_hsync=!(hx>=10'sd384&&hx<10'sd416);
 wire native_vsync=!(vy>=10'sd4&&vy<10'sd8);
 // Keep geometry and pause changes at native frame boundary.
 always @(posedge sys_clk) begin
  if(sys_reset)begin hshift<=0;vshift<=0;paused<=0;end
  else if(frame_start)begin
   hshift<=hpos<=4 ? $signed({5'b0,hpos})*9'sd8 : hpos<=8 ? ($signed({5'b0,hpos})-9'sd9)*9'sd8 : 9'sd0;
   vshift<=vpos<=4 ? $signed({5'b0,vpos}) : vpos<=8 ? $signed({5'b0,vpos})-9'sd9 : 9'sd0;
   paused<=pause_request&&run_enabled&&!game_reset_active;
  end else if(game_reset_active)paused<=0;
 end
 wire native_de=out_x>=9'd4&&out_x<=9'd321&&out_y>=9'd16;
 reg hb1,hb2,vb1,vb2;reg[8:0] x1,x2;reg[7:0] y1,y2;
 assign video_x=x2;assign video_y=y2;
 always @(posedge sys_clk)begin
  if(sys_reset)begin hb1<=1;hb2<=1;vb1<=1;vb2<=1;x1<=0;x2<=0;y1<=0;y2<=0;end
  else begin x1<=out_x;x2<=x1;y1<=out_y[7:0];y2<=y1;hb1<=out_x<4||out_x>321;hb2<=hb1;vb1<=out_y<16;vb2<=vb1;end
 end
 assign hblank=hb2;assign vblank_out=vb2;
 wire history_initialized;
 video_output_delay2 raster_delay(.clk(sys_clk),.reset(sys_reset),
  .ce_in(native_ce),.hs_in(native_hsync),.vs_in(native_vsync),.de_in(native_de),
  .ce_out(ce_pixel),.hs_out(hsync),.vs_out(vsync),.de_out(de));
 wire run_reset=sys_reset||!run_enabled||game_reset_active;
 wire sprite_write=sw&&sa>=21'h13c000&&sa<21'h13e000;
 arcade_boot_fabric_aux_c82 fabric(.paused(paused),.fixed_60(fixed_60),.clk(sys_clk),.reset(sys_reset),.game_reset_request(game_reset_request),.game_reset_active(game_reset_active),.startup_hold(startup_hold||!desc_init||!history_initialized),.host_start(host_start),.host_finish(host_finish),.host_valid(host_valid),.host_addr(host_addr),.host_data(host_data),
 .host_ready(host_ready),.boot_active(boot_active),.boot_loaded(boot_loaded),.boot_error(boot_error),.ram_initialized(ram_initialized),.run_enabled(run_enabled),.reload_rejected(reload_rejected),
 .controls(controls),.dips(dips),.coins(coins),.sample_bank(bank),.sample_cmd_valid(cmd_valid),.sample_cmd(cmd),.sample_status(status),
 .video_valid(vv),.video_addr(va),.video_ready(vr),.video_reply(vp),.video_rdata(vd),.audio_valid(av),.audio_addr(aa),.audio_ready(ar),.audio_reply(ap),.audio_rdata(ad),
 .raster_x(x),.raster_y(y),.raster_active(active),.raster_vblank(vblank),.raster_pixel_ce(pixel_ce),.raster_frame_start(frame_start),.adpcm_ce(adpcm_ce),
 .snoop_write(sw),.snoop_addr(sa),.snoop_data(sd),.snoop_be(sb),.mem_burst4(mburst),.mem_valid(mv),.mem_addr(ma),.mem_write(mw),.mem_data(md),.mem_be(mb),.mem_ready(mready),.mem_reply(mp),.mem_rdata(mrd));
 oki_audio #(.OUTPUT_HALF_GAIN(1)) audio(.clk(sys_clk),.reset(run_reset),.ce_chip(adpcm_ce),.bank(bank),.command_write(cmd_valid),.command(cmd),.status(status),.pcm_sample(audio_sample),.pcm_valid(audio_valid),
 .mem_valid(av),.mem_addr(aa),.mem_ready(ar),.mem_reply(ap),.mem_rdata(ad),.overrun(audio_overrun));
 sprite_descriptor_shadow desc(.clk(sys_clk),.reset(sys_reset),.init_done(desc_init),.write_valid(sprite_write),.write_ready(desc_write_ready),.write_word_addr(sa[12:0]),
 .write_data(sd),.write_be(sb),.scan_valid(scan_valid),.scan_ready(scan_ready),.scan_desc(scan_desc),.scan_reply(scan_reply),.scan_x(sx),.scan_attr(sattr),.scan_tile(stile),.scan_y(sy));
 sprite_line_renderer renderer(.clk(sys_clk),.reset(run_reset),.line_start(pixel_ce&&x==0),.display_x(x),.display_y({1'b0,y}),.frame_odd(odd),.pixel_valid(pixel_valid),.pixel_palette_addr(palette_index),
 .underflow(line_underflow),.underflow_pulse(trace_line_underflow_pulse),.render_busy(),.display_line_valid(display_line_valid),.scan_valid(scan_valid),.scan_ready(scan_ready),.scan_desc(scan_desc),.scan_reply(scan_reply),.scan_x(sx),.scan_attr(sattr),.scan_tile(stile),.scan_y(sy),
 .mem_valid(vv),.mem_word_addr(va),.mem_ready(vr),.mem_reply(vp),.mem_rdata(vd),.history_reset(sys_reset),.history_initialized(history_initialized),.diag_visible_sprite());
 palette_shadow palette(.clk(sys_clk),.write_valid(sw),.write_addr(sa),.write_data(sd),.write_be(sb),.pixel_index(palette_index),.red(pr),.green(pg),.blue(pb));
 // Equal two-cycle RGB pipeline matching the existing CE/sync transport.
 reg [23:0] rgb_stage,rgb_out;
 always @(posedge sys_clk)begin
  if(sys_reset)begin rgb_stage<=0;rgb_out<=0;end
  else begin rgb_stage<={raw_red,raw_green,raw_blue};rgb_out<=rgb_stage;end
 end
 assign {red,green,blue}=rgb_out;
 // Output pixels after synchronous renderer + palette reads settle within 8 sys clocks.
 // Registered coordinate, RGB, DE and sync correspond to the delayed CE.
 always @(posedge sys_clk)begin
  if(sys_reset)begin odd<=0;native_ce<=0;raw_red<=0;raw_green<=0;raw_blue<=0;pixel_valid_d<=0;out_x<=0;out_y<=0;end
  else begin
   if(frame_start&&!paused)odd<=~odd;
   pixel_valid_d<=pixel_valid&&!game_reset_active;native_ce<=pixel_ce;
   if(pixel_ce)begin
    out_x<=x;out_y<={1'b0,y};
    
    if(active&&run_enabled&&!game_reset_active&&pixel_valid_d)begin raw_red<=pr;raw_green<=pg;raw_blue<=pb;end
    else begin raw_red<=0;raw_green<=0;raw_blue<=0;end
   end
  end
 end
endmodule
