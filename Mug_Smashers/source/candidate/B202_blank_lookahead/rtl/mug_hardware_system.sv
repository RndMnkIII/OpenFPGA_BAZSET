// Board-level integration candidate. Physical MiSTer SDRAM and HPS are external.
// No game assets. Native timing remains provisional. Loader may run with game_reset asserted.
module mug_hardware_system #(
 parameter bit PAIRED_BG=1'b1,
 parameter bit RESPONSE_LATCH=1'b0,
 parameter integer SAMPLE_BYTES=0,
 parameter bit PROFILE=1'b0,
 parameter integer SYS_HZ=60000000,PIXEL_HZ=6288000,
 parameter bit CONTINUOUS_RASTER=0
)(
 input logic clk,rst,game_reset,mute,
 input logic [7:0] p1,p2,sw1_n,sw2_n,
 input logic [1:0] coin,
 input logic load_req,
 input logic [2:0] load_region,
 input logic [26:0] load_offset,
 input logic [7:0] load_data,
 output logic load_ack,
 output logic mem_req,mem_write,
 output logic [23:0] mem_addr,
 output logic [1:0] mem_we,
 output logic [15:0] mem_wdata,
 input logic mem_ack,
 input logic [15:0] mem_rdata,
 output logic video_valid,video_active,video_hsync,video_vsync,video_hblank,video_vblank,
 output logic [23:0] video_rgb,
 output logic signed [15:0] audio_l,audio_r,
 output logic audio_sample_ce,
 output logic [31:0] underflow_count,
 output logic sample_late,video_protocol_error,invalid_index,
 output logic [5:0] memory_invalid,
 output wire [11:0] diag_events, output wire [23:0] diag_cpu_addr,
 output wire diag_cpu_write,diag_cpu_rom,output wire [15:0] diag_cpu_rdata,diag_cpu_wdata,
 output wire diag_ext_commit,output wire [15:0] diag_ext_consumer,
 output wire [815:0] diag_native_page
);
 wire core_reset=rst||game_reset;
 logic ce_pixel,hs,vs,active,hblank,vblank,vblank_start,prepare_frame,line_begin;
 logic [8:0] x,y;
 mug_clock_video #(.SYS_HZ(SYS_HZ),.PIXEL_HZ(PIXEL_HZ)) raster(.clk,.reset(CONTINUOUS_RASTER?rst:core_reset),.ce_cpu(),.ce_z80(),.ce_ym(),.ce_oki(),.ce_pixel,.x,.y,.hs,.vs,.active,.hblank,.vblank,.vblank_start);
 mug_raster_events events(.clk,.rst(core_reset),.x,.y,.prepare_frame,.line_begin);
 logic main_req,main_write,main_rom,main_ack,cmd_commit;
 logic [23:0] main_addr;
 logic [1:0] main_we;
 logic [15:0] main_wdata,main_rdata;
 logic [7:0] cmd_data;
 logic scan0_en,scan1_en,pal_en,desc_req;
 logic [10:0] scan0_addr,scan1_addr;
 logic [9:0] pal_addr,desc_record;
 logic [15:0] scan0_data,scan1_data,pal_data;
 logic [127:0] desc_rdata;
 logic [8:0] layer0_x,layer0_y,layer1_x,layer1_y;
 mug_cpu_board #(.BANKED_SPRITES(1),.SYS_HZ(SYS_HZ)) mainboard(
  .clk,.rst(core_reset),.vblank(vblank_start),.p1,.p2,.sw1_n,.sw2_n,.coin,
  .ext_req(main_req),.ext_write(main_write),.ext_is_rom(main_rom),.ext_addr(main_addr),
  .ext_we(main_we),.ext_wdata(main_wdata),.ext_ready(main_ack),.ext_rdata(main_rdata),
  .cmd_commit,.cmd_data,.scan0_en,.scan1_en,.sprite_en(1'b0),.pal_en,
  .scan0_addr,.scan1_addr,.sprite_addr(13'd0),.pal_addr,.scan0_data,.scan1_data,.sprite_data(),.pal_data,
  .layer0_x,.layer0_y,.layer1_x,.layer1_y,.sprite_record_en(desc_req),.sprite_record_addr(desc_record),.sprite_record_data(desc_rdata),.diag_ext_commit,.diag_ext_consumer,.diag_native_page
 );
 logic bg_req,bg_ack,sprite_req,sprite_ack,z80_req,z80_ack,sample_req,sample_ack;
 logic [20:0] bg_addr;
 logic [21:0] sprite_addr;
 logic [14:0] z80_addr;
 logic [17:0] sample_addr;
 logic [15:0] bg_rdata,sprite_rdata;
 logic [7:0] z80_rdata,sample_rdata;
 logic display_valid,display_active,display_hs,display_vs;
 mug_full_video #(.PAIRED_ROWS(PAIRED_BG),.PROFILE(PROFILE)) display(
  .clk,.rst(core_reset),.prepare_frame,.line_begin,.raster_y(y),.pixel_ce(ce_pixel),.pixel_active(active),.pixel_hsync(hs),.pixel_vsync(vs),.pixel_x(x),
  .layer0_x,.layer0_y,.layer1_x,.layer1_y,.scan0_en,.scan1_en,.scan0_addr,.scan1_addr,.scan0_rdata(scan0_data),.scan1_rdata(scan1_data),
  .bg_rom_req(bg_req),.bg_rom_addr(bg_addr),.bg_rom_ack(bg_ack),.bg_rom_data(bg_rdata),
  .pal_scan_en(pal_en),.pal_scan_addr(pal_addr),.pal_scan_rdata(pal_data),
  .desc_req,.desc_record,.desc_rdata,.sprite_rom_req(sprite_req),.sprite_rom_addr(sprite_addr),.sprite_rom_ack(sprite_ack),.sprite_rom_data(sprite_rdata),
  .sprite_cycles(),.sprite_records(),.sprite_candidates(),.sprite_rom_words(),.sprite_writes(),
  .compose_valid(),.compose_active(),.compose_bg_valid(),.compose_x(),.compose_y(),.compose_bg_palette(),
  .video_valid(display_valid),.video_active(display_active),.video_hsync(display_hs),.video_vsync(display_vs),.video_rgb,.display_valid(),.underflow(),.underflow_count,.protocol_error(video_protocol_error),.invalid_index
 );
 // Timing pipeline exactly matches the two-edge registered palette path.
 generate
 if(CONTINUOUS_RASTER)begin:continuous
  baz_raster_delay timing(.clk,.rst,.ce(ce_pixel),.active,.hs,.vs,.hblank,.vblank,
   .out_ce(video_valid),.out_active(video_active),.out_hs(video_hsync),.out_vs(video_vsync),.out_hblank(video_hblank),.out_vblank(video_vblank));
 end else begin:legacy
  assign video_valid=display_valid;assign video_active=display_active;
  assign video_hsync=display_hs;assign video_vsync=display_vs;
  // Unsupported in legacy mode; true separate blanking is continuous-only.
  assign video_hblank=1'b1;assign video_vblank=1'b1;
 end
 endgenerate
 // Main CPU pause is not wired here. Do not advertise pause until all CPU/device transactions can safely drain.
 mug_sound_chips #(.SYS_HZ(SYS_HZ)) audio(
  .clk,.rst(core_reset),.pause(1'b0),.mute,.main_cmd_commit(cmd_commit),.main_cmd_data(cmd_data),
  .zrom_addr(z80_addr),.zrom_cs(z80_req),.zrom_data(z80_rdata),.zrom_ok(z80_ack),
  .sample_rom_req(sample_req),.sample_rom_addr(sample_addr),.sample_rom_adpcm(),.sample_rom_ready(sample_ack),.sample_rom_data(sample_rdata),
  .audio_l,.audio_r,.audio_sample_ce,.halted(),.z80_waiting(),.latch_pending(),.latch_read(),.latch_collision(),.latch_overwrite(),
  .ym_write(),.oki_write(),.ym_irq_n(),.ym_sample(),.oki_sample(),.adpcm_capture(),.sample_late,
  .chip_rom_addr(),.chip_rom_voice(),.chip_rom_adpcm(),.oki_busy(),.fm_l(),.fm_r(),.adpcm()
 );
 mug_memory_hub #(.PAIRED_BG(PAIRED_BG),.RESPONSE_LATCH(RESPONSE_LATCH),.SAMPLE_BYTES(SAMPLE_BYTES)) memory(
  .clk,.rst,.main_req,.main_rom,.main_write,.main_addr,.main_we,.main_wdata,.main_ack,.main_rdata,
  .z80_req,.z80_addr,.z80_ack,.z80_rdata,.bg_req,.bg_addr,.bg_ack,.bg_rdata,
  .sprite_req,.sprite_addr,.sprite_ack,.sprite_rdata,.sample_req,.sample_addr,.sample_ack,.sample_rdata,
  .load_req,.load_region,.load_offset,.load_data,.load_ack,.invalid(memory_invalid),
  .mem_req,.mem_write,.mem_addr,.mem_we,.mem_wdata,.mem_ack,.mem_rdata
 );
 assign diag_events={desc_req,scan0_en,scan1_en,pal_en,cmd_commit,sample_ack,z80_ack,sprite_ack,bg_ack,main_ack,main_req,core_reset};
 assign diag_cpu_addr=main_addr;
 assign diag_cpu_write=main_write;assign diag_cpu_rom=main_rom;
 assign diag_cpu_rdata=main_rdata;assign diag_cpu_wdata=main_wdata;
endmodule
