// Diamond Run B160 - FIRST SELECTABLE ACTUAL NATIVE GAME DATAPATH.
 // Uses original MAME-checked 6809 bus/raster/FG tilemap/palette, and the
 // existing JTFRAME SDRAM read and input/game interfaces. ROM required from
 // HPS; no embedded ROM. Unfinished BG/sprite graphics, sound subsystem,
 // cache miss/CPU timing, pixel fetch latency and MiSTer CRT MUST be closed
 // before claiming full gameplay or a qualified RBF.
module diamrun_native_game_b160 (
  `include "jtframe_game_ports.inc"
  // This local-only port set bridges the ORIGINAL HPS ROM index0 bytes
  // across the generated SDRAM wrapper without changing JTFRAME macros.
  ,input wire bg_ioctl_rom
  ,input wire bg_ioctl_wr
  ,input wire [25:0] bg_ioctl_addr
  ,input wire [7:0] bg_ioctl_dout
  // B204: independent native PSG channels from two true YM2203s.
  // MAME routes six voices separately before mixing.
  ,output wire [7:0] b204_psg0a,b204_psg0b,b204_psg0c
  ,output wire [7:0] b204_psg1a,b204_psg1b,b204_psg1c
  // B207: separately phased native sample-commit strobes from the two
  // actual JT03 FM chips. Not common, must not AND or combine.
  ,output wire b207_ym0_sample,b207_ym1_sample
);
wire ce_pix,ce6809,ce_z80,ce_ym,sound_tick;
wire [8:0] hp,vp;
wire hb,vb,vb_start,irq_n,irq_ack;
wire [31:0] frames,irq_events;
diamrun_clock_enables_v2 #(.SYS_HZ(48000000)) u_ce(
 .clk_sys(clk),.reset(rst),.ce_pixel_6m(ce_pix),
 .ce_6809_input_6m(ce6809),.ce_z80_3m(ce_z80),
 .ce_ym2203_1m5(ce_ym),.sound_irq_240hz(sound_tick)
);
diamrun_raster_irq u_timing(
 // DR-B169: use the ACTUAL JTFRAME video pixel enable, not a second
 // independent divider with a different reset/phase. This aligns raster
 // H/V blanking and RGB pipeline to the MiSTer arcade_video sampling CE.
 // DR-B174: keep raster reset asserted for the same 1024-clock VRAM clear
 // interval as the original CPU; start native raster and CPU together.
 .clk_sys(clk),.reset(native_game_reset),.ce_pixel_6m(pxl_cen),.irq_ack(irq_ack),
 .hpos(hp),.vpos(vp),.hblank(hb),.vblank(vb),
 .vblank_rise(vb_start),.irq_n(irq_n),
 .frame_count(frames),.irq_event_count(irq_events)
);
wire active,hs_n,vs_n,blank,unused_hb,unused_vb;
diamrun_native_sync u_sync(
 .hpos(hp),.vpos(vp),.visible(active),
 .hblank(unused_hb),.vblank(unused_vb),
 .hsync_n(hs_n),.vsync_n(vs_n),.blank(blank)
);
// DR-B181: jtframe_resync and the original jtgng_timer expect HS/VS
// asserted HIGH during sync pulses. diamrun_native_sync outputs *_n
// asserted LOW. B180 drove them straight through: 356/384 pixels of
// HS high, and 259/262 scanlines of VS high, mangling MiSTer video.
// Keep original MAME 384x262 geometry; invert ONLY these two pins.
assign HS=!hs_n;
assign VS=!vs_n;
assign LHBL=!hb;
assign LVBL=!vb;
assign dip_flip=1'b0;
assign debug_view={irq_n,rom_read,main_ok,fg_write,bg_write,
                   palette_ext_write,palette_write,active};

wire [15:0] cpu_addr;
wire [7:0] cpu_wdata,cpu_rdata;
wire [16:0] native_rom_addr;
wire [2:0] bank_entry;
wire ram_read,ram_write,rom_read,fg_write,bg_write,palette_ext_write;
wire palette_write,sound_write,scrollx_write,scrolly_write,sprite_copy;
wire bank_write,noop_write,rnw,vma,opcode_fetch,ce_e,ce_q;
wire [111:0] debug_cpu;
// DR-B176: actual selected native 6809 8 KiB work RAM. Quartus B174
// MAP explicitly says "wram is uninferred due to asynchronous read logic"
// (and charges ~65,536 CPU-RAM bits as fabric registers). Replace the
// asynchronous read with the 48 MHz synchronous M10K port. A real 6809
// bus cycle lasts multiple 48 MHz clocks; the next sampled 6809 E/Q
// cycle therefore observes the valid RAM read data. No reset or ROM data.
(* ramstyle = "M10K" *) reg [7:0] wram [0:8191];
reg [7:0] wram_data;
always @(posedge clk) begin
    wram_data <= wram[cpu_addr[12:0]];
    if (ram_write && cpu_addr < 16'h2000)
        wram[cpu_addr[12:0]] <= cpu_wdata;
end
wire [7:0] native_tile_cpu_read;
wire [7:0] native_ram_data=(cpu_addr<16'h2000) ? wram_data :
                            (cpu_addr<16'h3000) ? native_tile_cpu_read : 8'hff;
// B163: real MAME Diamond Run active-low P1/cabinet and one-button logic,
// not the donor 6-button/2-player mapping.
wire [7:0] native_system_port,native_p1_port,native_p2_port;
// DR-B190: true production JTFRAME -> MAME input adapter (directly unit
// tested with active-low Start/Coin/4-way/Action before Quartus fit).
diamrun_jtframe_input_adapter_b190 u_native_inputs(
 .cab_1p(cab_1p),.coin(coin),.joystick1(joystick1[4:0]),
 .system_port(native_system_port),
 .p1_port(native_p1_port),.p2_port(native_p2_port)
);
// Cache miss: stall the CPU's E/Q enables until valid ROM data;
// this is a first integration hypothesis and requires real bus testing.
// B183 original 3c00 sprite DMA halts the 6809 while its original
// 512-byte RAM image is copied; preserve normal ROM cache stalling.
wire sprite_dma_busy;
// B186: the real B184 owner video is 100% black in the game area.
// Remove the unverified JTFRAME bank0 main ROM cache handshake.
// HPS original index0 program bytes are now true downloaded M10K reads;
// the 6809 only advances when its entire authentic ROM stream is ready.
wire [7:0] native_mainrom_byte;
wire native_mainrom_valid,native_mainrom_bad;
wire [17:0] native_mainrom_downloaded;
// B279: ORIGINAL-ROM native MAME IRQ1..15 parity: 2/15 with the
// invented 512-system-clock CPU halt on each B183 sprite DMA, 13/15
// when the CPU is NOT stalled. The sprite copy still completes in its
// private bank; original MAME's 3C00 DMA trigger is not emulated as CPU
// halting. The original KH PCB BUSREQ/HALT wiring remains unverified;
// therefore this is the best current MAME-aligned integration choice,
// NOT evidence of an original-board electrical acceptance test.
// Do not stall the CPU solely to make the internal copy RAM port idle.
// Keep download wait behavior; CPU may stall before program ROM ready.
wire rom_allow=(!rom_read || native_mainrom_valid);
diamrun_cpu_frontend u_native_6809(
 .clk_sys(clk),.reset(native_game_reset),
 .cen_6mhz(ce6809 && rom_allow),
 .irq_n(irq_n),.firq_n(1'b1),.nmi_n(1'b1),
 .ram_data(native_ram_data),.rom_data(native_mainrom_byte),
 .system_in(native_system_port),
 .p1_in(native_p1_port),
 .p2_in(native_p2_port),
 .dsw1_in(dipsw[7:0]),.dsw2_in(dipsw[15:8]),
 .cpu_addr(cpu_addr),.cpu_wdata(cpu_wdata),.cpu_rdata(cpu_rdata),
 .rom_addr(native_rom_addr),.bank_entry(bank_entry),
 .ram_read(ram_read),.ram_write(ram_write),.rom_read(rom_read),
 .fg_write(fg_write),.bg_write(bg_write),
 .palette_ext_write(palette_ext_write),.palette_write(palette_write),
 .sound_write(sound_write),.scrollx_write(scrollx_write),
 .scrolly_write(scrolly_write),.sprite_copy(sprite_copy),
 .bank_write(bank_write),.noop_write(noop_write),
 .cpu_rnw(rnw),.cpu_vma(vma),.opcode_fetch(opcode_fetch),
 .ce_e(ce_e),.ce_q(ce_q),.irq_ack(irq_ack),
 .debug_regdata(debug_cpu)
);
// Donor main SDRAM bank0 intentionally disconnected on selected game.
// B186 raw HPS downloaded program ROM byte-for-byte equals original MAME
// at every ROM fetch, with unconditional synchronous M10K read.
diamrun_mainrom_download_bram_compact u_original_6809_rom(
 .clk(clk),.ioctl_rom(bg_ioctl_rom),.ioctl_wr(bg_ioctl_wr),
 .ioctl_addr(bg_ioctl_addr),.ioctl_dout(bg_ioctl_dout),
 .cpu_rom_byte_addr(native_rom_addr),.cpu_rom_byte(native_mainrom_byte),
 .rom_valid(native_mainrom_valid),
 .downloaded_bytes(native_mainrom_downloaded),.bad_download(native_mainrom_bad)
);
assign main_addr=native_rom_addr;
assign main_cs=1'b0;
wire [7:0] fg_code,fg_attr,bg_code,bg_attr;
wire [9:0] fg_slot,bg_slot;
wire [2:0] fg_x,fg_y;
wire [3:0] bg_x,bg_y;
wire [15:0] scrollx,scrolly;
wire [31:0] fg_writes,bg_writes,sx_writes,sy_writes;
wire tile_clear_busy;
// GPT6 DR-001: hold the native CPU and raster in reset until the complete
// original 128 KiB HPS main program image is validated. A new download
// invalidates ROM, so reset before any further accepted CPU bus edge.
wire native_mra_epoch_valid;
// B566 common ROM0 epoch: reject a mixed old/new five-region image.
diamrun_rom_epoch_guard_b564 u_original_rom_epoch(
 .clk(clk),.ioctl_rom(bg_ioctl_rom),.ioctl_wr(bg_ioctl_wr),
 .ioctl_addr(bg_ioctl_addr),.epoch_valid(native_mra_epoch_valid)
);
wire native_game_reset=rst || tile_clear_busy || !native_mainrom_valid ||
                       !fg_rom_valid || !bg_rom_valid || !sprite_rom_valid ||
                       !native_sound_rom_valid || !native_mra_epoch_valid;
// B164 actual M10K-friendly four-bank VRAM with bounded reset clear.
diamrun_tile_vram_bram_b164 u_native_tiles(
 .clk(clk),.reset(rst),.fg_write_accepted(fg_write),
 .bg_write_accepted(bg_write),
 .scrollx_write_accepted(scrollx_write),
 .scrolly_write_accepted(scrolly_write),
 .cpu_addr(cpu_addr),.cpu_write_data(cpu_wdata),
 .screen_x(hp[7:0]),.screen_y(vp[7:0]),
 .fg_code(fg_code),.fg_attr(fg_attr),
 .cpu_read_data(native_tile_cpu_read),
 .bg_code(bg_code),.bg_attr(bg_attr),
 .fg_slot(fg_slot),.bg_slot(bg_slot),
 .fg_x(fg_x),.fg_y(fg_y),.bg_x(bg_x),.bg_y(bg_y),
 .scrollx(scrollx),.scrolly(scrolly),
 .fg_writes(fg_writes),.bg_writes(bg_writes),
 .scrollx_writes(sx_writes),.scrolly_writes(sy_writes),
 .clear_busy(tile_clear_busy)
);
wire [9:0] fg_index={fg_attr[7:6],fg_code};
wire [13:0] fg_rom_byte_addr;
wire [1:0] fg_pen;
// DR-B185 hardware owner B184 black screen: use MRA's exact original
// 0x20000 16 KiB char bytes, rather than a char_ok-gated donor SDRAM
// 16-bit slot. One-clock M10K read settles within the 6MHz pixel period.
wire [7:0] fg_rom_byte;
wire fg_rom_valid;
wire [15:0] fg_rom_download_bytes;
wire fg_rom_download_bad;
diamrun_char_download_bram_b185 u_original_char_bram(
 .clk(clk),.ioctl_rom(bg_ioctl_rom),.ioctl_wr(bg_ioctl_wr),
 .ioctl_addr(bg_ioctl_addr),.ioctl_dout(bg_ioctl_dout),
 .char_byte_addr(fg_rom_byte_addr),.char_byte(fg_rom_byte),
 .valid(fg_rom_valid),.accepted_bytes(fg_rom_download_bytes),
 .bad_download(fg_rom_download_bad)
);
// GPT6 B645: original MAME gng_v.cpp TILE_FLIPYX(attr[5:4]).
// The selected BG ROM already applies its own flips; only FG needed repair.
// This changes ROM pixel addressing, not native raster/CE/CPU/SDRAM clocks.
wire [2:0] fg_render_x=fg_x ^ {3{fg_attr[4]}};
wire [2:0] fg_render_y=fg_y ^ {3{fg_attr[5]}};
diamrun_char_pixel u_fg_2bpp(
 .char_index(fg_index),.char_x(fg_render_x),.char_y(fg_render_y),
 .rom_byte(fg_rom_byte),.rom_byte_addr(fg_rom_byte_addr),
 .pixel_index(fg_pen)
);
assign char_addr=fg_rom_byte_addr[13:1];
// char ROM request is generated by the real wrapper from char_addr; no char_cs port.
// DR-B179: MRA-index0 raw background ROM bytes are mirrored into 3 M10K
// plane memories on actual HPS download. No ROM image is embedded in RBF.
// Fail-closed to the pre-B179 foreground-only path on incomplete transfers.
wire [2:0] bg_pen;
wire bg_rom_valid;
diamrun_bg_download_bram_b179 u_native_bg_rom(
 .clk(clk),.ioctl_rom(bg_ioctl_rom),.ioctl_wr(bg_ioctl_wr),
 .ioctl_addr(bg_ioctl_addr),.ioctl_dout(bg_ioctl_dout),
 .bg_code(bg_code),.bg_attr(bg_attr),.bg_x(bg_x),.bg_y(bg_y),
 .pixel(bg_pen),.valid(bg_rom_valid)
);
// DR-B183 genuine selected-game original 512-byte buffered sprite DMA
// plus 128-object scanline renderer. Original MRA sprite graphics are loaded
// through the same untransformed index0 HPS byte bus as background graphics.
wire [7:0] sprite_pal;
wire sprite_opaque,sprite_rom_valid,sprite_line_overrun;
wire [31:0] sprite_copies;
diamrun_native_sprite_line_sync_exp u_original_sprites(
 .clk(clk),.reset(native_game_reset),.pxl_cen(pxl_cen),
 .hpos(hp),.vpos(vp),.cpu_addr(cpu_addr),.cpu_wdata(cpu_wdata),
 .live_write(ram_write && cpu_addr>=16'h1e00 && cpu_addr<=16'h1fff),
 .copy_request(sprite_copy),
 .ioctl_rom(bg_ioctl_rom),.ioctl_wr(bg_ioctl_wr),
 .ioctl_addr(bg_ioctl_addr),.ioctl_dout(bg_ioctl_dout),
 .palette_index(sprite_pal),.opaque(sprite_opaque),
 .copy_busy(sprite_dma_busy),.sprite_rom_valid(sprite_rom_valid),
 .overrun(sprite_line_overrun),.snapshot_count(sprite_copies)
);
// Original pinned MAME screen_update: BG behind sprites -> sprites ->
// BG front split pass -> foreground; group0 front mask=ff (none),
// group1 front mask=41 (pens 0 and 6 transparent), group1 back mask=be.
wire fg_opaque=(fg_pen!=2'd3) && fg_rom_valid;
wire bg_front_opaque=bg_rom_valid && bg_attr[3] &&
                     bg_pen!=3'd0 && bg_pen!=3'd6;
wire bg_back_opaque=bg_rom_valid &&
                     (!bg_attr[3] || bg_pen==3'd0 || bg_pen==3'd6);
wire [7:0] bg_pal={2'b00,bg_attr[2:0],bg_pen};
wire [7:0] palette_addr=fg_opaque ?
    {2'b10,fg_attr[3:0],fg_pen} : bg_front_opaque ? bg_pal :
    sprite_opaque ? sprite_pal : bg_pal;
wire [11:0] rgb444;
wire [7:0] out_r,out_g,out_b;
diamrun_palette_rgbx444 u_palette(
 .clk(clk),.reset(native_game_reset),
 .ext_write_accepted(palette_ext_write),
 .base_write_accepted(palette_write),
 .cpu_addr_low(cpu_addr[7:0]),.cpu_write_data(cpu_wdata),
 .pixel_palette_index(palette_addr),
 .red(out_r),.green(out_g),.blue(out_b),
 .rgb444(rgb444),.rgb888_hi16(),
 .ext_count(),.base_count()
);
wire native_pixel_valid=active &&
    (fg_opaque || bg_front_opaque || sprite_opaque || bg_back_opaque);
assign red=native_pixel_valid ? out_r[7:4] : 4'h0;
assign green=native_pixel_valid ? out_g[7:4] : 4'h0;
assign blue=native_pixel_valid ? out_b[7:4] : 4'h0;
// B179 background uses exact raw HPS ROM0 bytes, not the donor GnG
// SDRAM bank2 packed layout. Sprite fetch/composition remains OPEN.
assign scr_addr=15'd0;

assign obj_addr=16'd0;

// B162: ACTUAL original Z80 + both YM2203 audio from ROM slot1.
// SDRAM cache sound ROM wait states/physical mixer calibration pending.
wire [14:0] actual_snd_rom_addr;
wire [10:0] actual_snd_ram_addr;
wire [7:0] actual_snd_ram_wdata,actual_snd_cmd;
wire [7:0] actual_snd_ram_rdata;
wire actual_snd_rom_req,actual_snd_ram_rd,actual_snd_ram_wr;
wire signed [15:0] actual_audio_mono;
wire [31:0] actual_ym_in,actual_ym_done;
reg [7:0] actual_snd_ram[0:2047];
assign actual_snd_ram_rdata=actual_snd_ram[actual_snd_ram_addr];
always @(posedge clk) if(actual_snd_ram_wr)
    actual_snd_ram[actual_snd_ram_addr]<=actual_snd_ram_wdata;
// DR-B192 P0 HARDWARE NO MUSIC/SFX: original Z80 d2 sound ROM was still
// the sole CPU using the donor's unverified JTFRAME SDRAM cache. Main 6809
// was fixed by the B186 original HPS-M10K ROM path after the black screen.
// Mirror EXACT MRA index0 0x24000..0x2bfff 32768-byte d2 into new M10K.
// No ROM content embedded. Never run the Z80 on a partial HPS download.
wire [7:0] native_sound_rom_byte;
wire native_sound_rom_valid,native_sound_rom_bad;
wire [15:0] native_sound_rom_downloaded;
diamrun_soundrom_download_bram_b192 u_original_d2_sound_rom(
 .clk(clk),.ioctl_rom(bg_ioctl_rom),.ioctl_wr(bg_ioctl_wr),
 .ioctl_addr(bg_ioctl_addr),.ioctl_dout(bg_ioctl_dout),
 .z80_rom_addr(actual_snd_rom_addr),
 .z80_rom_byte(native_sound_rom_byte),
 .valid(native_sound_rom_valid),
 .accepted_bytes(native_sound_rom_downloaded),
 .bad_download(native_sound_rom_bad)
);
// Selected native core does NOT request the old donor SDRAM sound cache;
// direct verified 32KiB HPS shadow makes Z80 ROM WAIT deterministic.
assign snd_addr=actual_snd_rom_addr;
assign snd_cs=1'b0;
diamrun_audio_subsystem_v2 #(.ROM_WAIT(1)) u_native_z80_dual_ym(
 .clk_sys(clk),.reset(native_game_reset || !native_sound_rom_valid),.cen_z80_3m(ce_z80),
 .cen_ym_1p5(ce_ym),.sound_irq_240hz(sound_tick),
 .main_sound_write_accepted(sound_write),.main_write_data(cpu_wdata),
 .rom_read_data(native_sound_rom_byte),.rom_ready(native_sound_rom_valid),
 .ram_read_data(actual_snd_ram_rdata),
 .rom_addr(actual_snd_rom_addr),.ram_addr(actual_snd_ram_addr),
 .ram_write_data(actual_snd_ram_wdata),
 .rom_read(actual_snd_rom_req),.ram_read(actual_snd_ram_rd),
 .ram_write(actual_snd_ram_wr),.command_latch(actual_snd_cmd),
 .audio_mono(actual_audio_mono),.ym0_fm(fm0),.ym1_fm(fm1),
 .ym0_psg(psg0),.ym1_psg(psg1),
 .ym0_psg_a(b204_psg0a),.ym0_psg_b(b204_psg0b),.ym0_psg_c(b204_psg0c),
 .ym1_psg_a(b204_psg1a),.ym1_psg_b(b204_psg1b),.ym1_psg_c(b204_psg1c),
 .ym0_sample(b207_ym0_sample),.ym1_sample(b207_ym1_sample),
 .ym_writes_in(actual_ym_in),.ym_writes_done(actual_ym_done)
);


endmodule
