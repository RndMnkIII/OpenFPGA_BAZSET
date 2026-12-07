// SPDX-License-Identifier: GPL-3.0-or-later
// Synthesizable Chack'n Pop M28 SOURCE-INTEGRATION motherboard.
// Genuine original-ROM MRA0 HPS stream, Z80, MC68705P5, 2x JT49,
// 2KB work RAM, text/attribute/sprite RAM, banked 32KiB bitmap RAM.
// Does NOT yet render arcade RGB pixels. Output-only video remains black
// until real scheduled sprite/character scan renderer is proven to MAME.
// Do not label this module playable or release RBF based on lint alone.
module chack_game_board #(parameter integer POCKET_AUDIO_PIPELINE=0) (
 input  logic clk_sys,
 input  logic reset_user,
 input  logic pause_game,
 input  logic hs_hold,
 input  logic [10:0] hs_ram_addr,
 output logic [7:0] hs_ram_dout,
 input  logic hs_ram_wr,
 input  logic [7:0] hs_ram_wdata,
 input  logic ioctl_download,
 input  logic [15:0] ioctl_index,
 input  logic ioctl_wr,
 input  logic [26:0] ioctl_addr,
 input  logic [7:0] ioctl_dout,
 input  logic [7:0] joy_p1,joy_p2,joy_system,
 input  logic [7:0] dswa,dswb,dswc,
 output logic ce_pixel,video_de,video_hs,video_vs,
 output logic [8:0] raster_hpos,
 output logic [7:0] raster_vpos,
 output logic [11:0] audio_mono,
 output logic [5:0] sprite_debug_pen, // opaque sprite pen, 6'h20=transparent
 output logic [4:0] tile_debug_pen,
 output logic [9:0] game_palette_index,
 output logic tile_line_ready,sprite_line_ready,
 output logic [7:0] video_raw_y,video_raw_x,
 output logic rom_ready,rom_reject,game_reset,
 output logic [16:0] rom_loaded_count,
 output logic [31:0] rom_crc32,
 output logic [15:0] last_hps_index,
 output logic rom0_download_seen,rom0_write_seen,hps_download_seen,
 output logic loader_initializing,
 output logic [7:0] gfxmode_out,
 output logic [15:0] cpu_debug_addr,
 output logic [10:0] mcu_debug_addr
);
 logic [8:0] hpos;
 logic [7:0] vpos;
 assign raster_hpos=hpos;
 assign raster_vpos=vpos;
 logic vblank_irq;
 chack_native_timing raster(
   .clk_sys(clk_sys),.reset(reset_user),.ce_pixel(ce_pixel),
   .hpos(hpos),.vpos(vpos),.de(video_de),
   .hs(video_hs),.vs(video_vs),.vblank_irq(vblank_irq));
 logic [4:0] cpu_div=0;
 logic ce_z80,ce_p5,ce_ay;
 always_ff @(posedge clk_sys)
   if(game_reset) cpu_div<=0;
   else cpu_div<=cpu_div+5'd1;
 assign ce_z80=(cpu_div[3:0]==4'd15) && !pause_game && !hs_hold;
 assign ce_p5=ce_z80;
 assign ce_ay=(cpu_div==5'd31) && !pause_game && !hs_hold;
 logic [16:0] loaded_bytes,rd_addr;
 logic [31:0] finished_crc32;
 logic rd_req,rd_valid;
 logic [7:0] rd_data,z80_rom,p5_rom,sprite_rom,char_rom,prom0_rom,prom1_rom;
 logic [5:0] lane_valid,lane_strobe;
 logic [13:0] sprite_fetch_addr;
 logic [5:0] sprite_scan_index;
 logic sprite_scan_ready,sprite_scan_busy;
 logic [13:0] char_fetch_addr;
 logic [9:0] tile_scan_index;
 logic [7:0] bitmap_pixel0,bitmap_pixel1,bitmap_pixel2,bitmap_pixel3;
 assign video_raw_y=vpos;
 assign video_raw_x=hpos[7:0];
 assign sprite_line_ready=sprite_scan_ready;
 logic [16:0] rom_packed_addr;
 logic [10:0] mcu_rom_addr;
 // The ROM loader must NOT be reset by the user/OSD reset button:
 // MiSTer doesn't redownload the game ROM merely because Reset is pressed.
 // A cold FPGA configure initializes this 16-cycle POR; a new ROM0 stream
 // reinitializes the internal CRC/byte counters at its start.
 logic [3:0] rom_por_counter=0;
 always_ff @(posedge clk_sys)
   if(rom_por_counter!=4'd15)rom_por_counter<=rom_por_counter+4'd1;
 assign loader_initializing=(rom_por_counter!=4'd15);
 logic any_hps_seen=0,rom0_seen=0,rom0_write_seen_latch=0;
 logic [15:0] last_hps_index_reg=16'hffff;
 always_ff @(posedge clk_sys) begin
   if(loader_initializing)begin
     any_hps_seen<=0;
     rom0_seen<=0;
     rom0_write_seen_latch<=0;
     last_hps_index_reg<=16'hffff;
   end else if(ioctl_download) begin
     any_hps_seen<=1;
     last_hps_index_reg<=ioctl_index;
     if(ioctl_index==16'd0)begin
       rom0_seen<=1;
       if(ioctl_wr)rom0_write_seen_latch<=1;
     end
   end
 end
 assign hps_download_seen=any_hps_seen;
 assign rom0_download_seen=rom0_seen;
 assign rom0_write_seen=rom0_write_seen_latch;
 assign last_hps_index=last_hps_index_reg;
 assign rom_loaded_count=loaded_bytes;
 assign rom_crc32=finished_crc32;
 wire [7:0] effective_index = (ioctl_index[15:8]==0) ? ioctl_index[7:0] : 8'hfe;
 wire [24:0] effective_address = (ioctl_addr[26:25]==0) ? ioctl_addr[24:0] : 25'h1ffffff;
 chack_rom0_loader #(.STORE_BYTES(75776)) original_rom0(
  .clk_sys(clk_sys),.reset(loader_initializing),
  .ioctl_download(ioctl_download),
  .ioctl_index(effective_index),
  .ioctl_wr(ioctl_wr),.ioctl_addr(effective_address),.ioctl_dout(ioctl_dout),
  .rom0_ready(rom_ready),.rom0_reject(rom_reject),
  .loaded_bytes(loaded_bytes),.finished_crc32(finished_crc32),
  .rd_req(rd_req),.rd_addr(rd_addr),.rd_data(rd_data),.rd_valid(rd_valid));
 chack_rom0_tdm shared_original_rom(
  .clk_sys(clk_sys),.reset(reset_user),.rom0_ready(rom_ready),
  .z80_addr(rom_packed_addr),.p5_addr(mcu_rom_addr),
  .sprite_addr(sprite_fetch_addr),.char_addr(char_fetch_addr),.prom_addr(10'd0),
  .rd_req(rd_req),.rd_addr(rd_addr),.rd_data(rd_data),.rd_valid(rd_valid),
  .z80_data(z80_rom),.p5_data(p5_rom),
  .sprite_data(sprite_rom),.char_data(char_rom),
  .prom0_data(prom0_rom),.prom1_data(prom1_rom),
  .lane_valid(lane_valid),.lane_strobe(lane_strobe));
 // The game cannot execute a single instruction until the FULL original
 // 0x13000 ROM set is CRC-checked and every read lane has been primed.
 assign game_reset=reset_user || !rom_ready || rom_reject ||
                   lane_valid!=6'b111111;
 wire [15:0] cpu_addr;
 wire [7:0] cpu_dout;
 logic [7:0] cpu_din;
 wire m1_n,mreq_n,iorq_n,rd_n,wr_n,rfsh_n,halt_n,busak_n;
 logic irq_pending=0;
 always_ff @(posedge clk_sys)
   if(game_reset) irq_pending<=0;
   else if(ce_z80 && !m1_n && !iorq_n) irq_pending<=0;
   else if(vblank_irq) irq_pending<=1;
 T80s main_z80 (
   .RESET_n(~game_reset),.CLK(clk_sys),.CEN(ce_z80),.WAIT_n(1'b1),
   .INT_n(~irq_pending),.NMI_n(1'b1),.BUSRQ_n(1'b1),.OUT0(1'b0),
   .DI(cpu_din),.M1_n(m1_n),.MREQ_n(mreq_n),.IORQ_n(iorq_n),
   .RD_n(rd_n),.WR_n(wr_n),.RFSH_n(rfsh_n),.HALT_n(halt_n),
   .BUSAK_n(busak_n),.A(cpu_addr),.DOUT(cpu_dout));
 assign cpu_debug_addr=cpu_addr;
 wire sel_rom,sel_workram,sel_mcu_data,sel_mcu_status,sel_ay1,sel_ay2;
 wire sel_dswc,sel_p1,sel_system,sel_p2,sel_gfxmode,sel_coinlock;
 wire sel_txram,sel_attrram,sel_sprram,sel_bitmap;
 wire [14:0] bitmap_addr;
 logic [7:0] gfxmode=0;
 assign gfxmode_out=gfxmode;
 chack_z80_decode cpu_decode(
   .cpu_addr(cpu_addr),.gfxmode(gfxmode),
   .sel_rom(sel_rom),.rom_packed_addr(rom_packed_addr),
   .sel_workram(sel_workram),.sel_mcu_data(sel_mcu_data),
   .sel_mcu_status(sel_mcu_status),.sel_ay1(sel_ay1),.sel_ay2(sel_ay2),
   .sel_dswc(sel_dswc),.sel_p1(sel_p1),.sel_system(sel_system),
   .sel_p2(sel_p2),.sel_gfxmode(sel_gfxmode),.sel_coinlock(sel_coinlock),
   .sel_txram(sel_txram),.sel_attrram(sel_attrram),
   .sel_sprram(sel_sprram),.sel_bitmap(sel_bitmap),.bitmap_addr(bitmap_addr));
 wire host_write=ce_z80 && !mreq_n && !wr_n && sel_mcu_data;
 wire host_read=ce_z80 && !mreq_n && !rd_n && sel_mcu_data;
 wire [7:0] mcu_dout,mcu_status;
 wire [12:0] unused_mcu_debug;
 wire unused_mcu_wr;
 chack_p5_subsystem protection_p5(
   .clk_sys(clk_sys),.reset(game_reset),.ce_68705(ce_p5),
   .host_write(host_write),.host_din(cpu_dout),.host_read(host_read),
   .host_dout(mcu_dout),.host_status(mcu_status),
   .rom_addr(mcu_rom_addr),.rom_data(p5_rom),
   .mcu_addr_debug(unused_mcu_debug),.mcu_wr_debug(unused_mcu_wr));
 assign mcu_debug_addr=mcu_rom_addr;
 wire [7:0] ay_cpu_din;
 wire [9:0] unused_sound1,unused_sound2;
 chack_dual_ay #(.POCKET_AUDIO_PIPELINE(POCKET_AUDIO_PIPELINE)) original_ays(
   .clk_sys(clk_sys),.rst(game_reset),.ce_ay(ce_ay),
   .cpu_wr(ce_z80 && !mreq_n && !wr_n && (sel_ay1 || sel_ay2)),
   .cpu_addr(cpu_addr[1:0]),.cpu_dout(cpu_dout),
   .dswa(dswa),.dswb(dswb),.cpu_din(ay_cpu_din),
   .audio_mono(audio_mono),.ay1_sound(unused_sound1),.ay2_sound(unused_sound2));
 (* ramstyle="M10K" *) logic [7:0] work_ram[0:2047];
 // Pocket P006: true dual-port synchronous work RAM. CPU addresses are
 // stable between /16 CE edges; read every system edge to prefetch before
 // the next CPU sample (same contract as the existing bitmap planes).
 // Retain high-score port priority; no simultaneous writes.
 logic [7:0] work_ram_cpu_q;
 // Pocket P006: forward the final HS restore write at CPU resume without altering RAM port inference.
 logic work_ram_cpu_forward_q;
 logic [7:0] work_ram_cpu_forward_data;
 always @(posedge clk_sys) begin
   work_ram_cpu_forward_q <= hs_ram_wr && (hs_ram_addr == cpu_addr[10:0]);
   work_ram_cpu_forward_data <= hs_ram_wdata;
 end
 always @(posedge clk_sys) begin
   work_ram_cpu_q<=work_ram[cpu_addr[10:0]];
   if(!game_reset && ce_z80 && !mreq_n && !wr_n && sel_workram && !hs_ram_wr)
     work_ram[cpu_addr[10:0]]<=cpu_dout;
 end
 always @(posedge clk_sys) begin
   hs_ram_dout<=work_ram[hs_ram_addr];
   if(hs_ram_wr) work_ram[hs_ram_addr]<=hs_ram_wdata;
 end
 (* ramstyle="M10K" *) logic [7:0] tile_ram[0:1023];
 // P007 experiment: registered CPU and renderer tile-memory ports.
 // Keep mixed-port write-forwarding outside the RAM inference pattern.
 wire tile_cpu_wr=!game_reset && ce_z80 && !mreq_n && !wr_n && sel_txram;
 logic [7:0] tile_cpu_q,tile_vid_raw_q,tile_vid_forward_q;
 logic [9:0] tile_vid_addr_q;
 logic tile_vid_collision_q,tile_vid_valid_q=0;
 always @(posedge clk_sys) begin
   tile_cpu_q<=tile_ram[cpu_addr[9:0]];
   if(tile_cpu_wr) tile_ram[cpu_addr[9:0]]<=cpu_dout;
 end
 always @(posedge clk_sys) begin
   tile_vid_raw_q<=tile_ram[tile_scan_index];
   tile_vid_addr_q<=tile_scan_index;
   tile_vid_valid_q<=1;
   tile_vid_collision_q<=tile_cpu_wr && cpu_addr[9:0]==tile_scan_index;
   tile_vid_forward_q<=cpu_dout;
 end
 wire [7:0] tile_vid_q=tile_vid_collision_q ? tile_vid_forward_q : tile_vid_raw_q;
 wire tile_vid_is_current=tile_vid_valid_q && tile_vid_addr_q==tile_scan_index;
 logic [7:0] attr_ram[0:63];
 // One sequential sprite ROM client, 6MHz refresh; scanline layer prepares
 // NEXT raw line in opposite bank. No gameplay clock retiming or ROM copy.
 // Pocket P007: four byte-banked sprite RAM. The render request is one
 // edge ahead; live writes are forwarded into the registered scan record.
 wire [5:0] sprite_prefetch_index;
 wire [31:0] sprite_rec;
 wire [7:0] sprite_cpu_q;
 wire sprite_cpu_wr=!game_reset && ce_z80 && !mreq_n && !wr_n && sel_sprram;
 wire [7:0] sprite_cpu_offset=cpu_addr[7:0]-8'h40;
 chack_sprite_records packed_sprite_records(
   .clk_sys(clk_sys),.cpu_wr(sprite_cpu_wr),.cpu_byte_addr(sprite_cpu_offset),
   .cpu_wdata(cpu_dout),.cpu_rdata(sprite_cpu_q),
   .scan_read_index(sprite_prefetch_index),.scan_record(sprite_rec));
 `ifdef VERILATOR
 // Preserve existing scene-oracle hierarchical byte-array witness without
 // synthesizing a second copy of sprite RAM or any debug read ports.
 wire [7:0] sprite_ram[0:191];
 for(genvar dr=0;dr<48;dr++)begin: sprite_debug_row
   for(genvar dl=0;dl<4;dl++)begin: sprite_debug_lane
     assign sprite_ram[dr*4+dl]=packed_sprite_records.byte_lane[dl].mem[dr];
   end
 end
 `endif
 chack_sprite_line_cache spr_scan(
   .clk_sys(clk_sys),.reset(game_reset),
   .line_start(ce_pixel && hpos==9'd0),
   .target_raw_y(vpos+8'd1),
   .flip_x(gfxmode[0]),.flip_y(gfxmode[1]),
   .sprite_index(sprite_scan_index),.sprite_prefetch_index(sprite_prefetch_index),.sprite_record(sprite_rec),
   .sprite_rom_addr(sprite_fetch_addr),.sprite_rom_data(sprite_rom),
   .sprite_rom_strobe(lane_strobe[2]),
   .query_x(hpos[7:0]),.query_raw_y(vpos),
   .query_pen(sprite_debug_pen),
   .line_ready(sprite_scan_ready),.busy(sprite_scan_busy));
 chack_tile_line_cache #(.SYNC_TILE_RAM(1)) tile_scan(
   .clk_sys(clk_sys),.reset(game_reset),
   .line_start(ce_pixel && hpos==9'd0),
   .target_raw_y(vpos+8'd1),.gfxmode(gfxmode),
   .tile_ram_addr(tile_scan_index),
   .tile_ram_data(tile_vid_q),
   .tile_ram_data_valid(tile_vid_is_current),
   .attr_color1(attr_ram[6'h0b]),.attr_color2(attr_ram[6'h01]),
   .char_rom_addr(char_fetch_addr),.char_rom_data(char_rom),
   .char_rom_strobe(lane_strobe[3]),
   .query_x(hpos[7:0]),.query_raw_y(vpos),
   .query_tile(tile_debug_pen),.line_ready(tile_line_ready));
 wire [7:0] bitmap_dout;
 wire [7:0] unused_plane0,unused_plane1,unused_plane2,unused_plane3;
 // Registered CPU VRAM reads prefetch before each 3MHz CE edge. This is
 // a READ-AHEAD testable scheduling assumption, not fitted 2-port STA.
 chack_vram_four_plane_pocket_tdm bitmap(
   .clk_sys(clk_sys),.pixel_ce(ce_pixel),
   .cpu_ce(!mreq_n && sel_bitmap && ((!rd_n) || (ce_z80 && !wr_n))),
   .cpu_wr(ce_z80 && !mreq_n && !wr_n && sel_bitmap),
   .cpu_bank(gfxmode[2]),.cpu_addr(cpu_addr[13:0]),
   .cpu_din(cpu_dout),.cpu_dout(bitmap_dout),
   .video_fetch(1'b1),
   .video_byte_addr({(gfxmode[1] ? vpos : ~vpos),
      (gfxmode[0] ? hpos[7:3] : ~hpos[7:3])}),
   .video_plane0(bitmap_pixel0),.video_plane1(bitmap_pixel1),
   .video_plane2(bitmap_pixel2),.video_plane3(bitmap_pixel3));
 // MAME exact OR priority: tile -> non-transparent sprite -> four bitmap
 // planes (physical p0=200,p1=080,p2=100,p3=040).
 wire [2:0] bitmap_bit=gfxmode[0] ? hpos[2:0] : ~hpos[2:0];
 wire [9:0] character_base=10'd32+{5'd0,tile_debug_pen};
 wire [9:0] sprite_base={5'd0,sprite_debug_pen[4:0]};
 wire [9:0] base_index=(sprite_debug_pen[5]) ? character_base : sprite_base;
 assign game_palette_index=base_index
   | (bitmap_pixel0[bitmap_bit] ? 10'h200 : 10'd0)
   | (bitmap_pixel1[bitmap_bit] ? 10'h080 : 10'd0)
   | (bitmap_pixel2[bitmap_bit] ? 10'h100 : 10'd0)
   | (bitmap_pixel3[bitmap_bit] ? 10'h040 : 10'd0);
 always_comb begin
   cpu_din=8'hff;
   if(!mreq_n && !rd_n)begin
     if(sel_rom) cpu_din=z80_rom;
     else if(sel_workram) cpu_din=work_ram_cpu_forward_q ? work_ram_cpu_forward_data : work_ram_cpu_q;
     else if(sel_mcu_data) cpu_din=mcu_dout;
     else if(sel_mcu_status) cpu_din=mcu_status;
     else if(sel_ay1 || sel_ay2) cpu_din=ay_cpu_din;
     else if(sel_dswc) cpu_din=dswc;
     else if(sel_p1) cpu_din=joy_p1;
     else if(sel_system) cpu_din=joy_system;
     else if(sel_p2) cpu_din=joy_p2;
     else if(sel_gfxmode) cpu_din=gfxmode;
     else if(sel_txram) cpu_din=tile_cpu_q;
     else if(sel_attrram) cpu_din=attr_ram[cpu_addr[5:0]];
     else if(sel_sprram) cpu_din=sprite_cpu_q;
     else if(sel_bitmap) cpu_din=bitmap_dout;
   end
 end
 always_ff @(posedge clk_sys) begin
   if(game_reset) gfxmode<=0;
   else if(ce_z80 && !mreq_n && !wr_n)begin
     if(sel_attrram) attr_ram[cpu_addr[5:0]]<=cpu_dout;
     else if(sel_gfxmode) gfxmode<=cpu_dout;
   end
 end
endmodule
