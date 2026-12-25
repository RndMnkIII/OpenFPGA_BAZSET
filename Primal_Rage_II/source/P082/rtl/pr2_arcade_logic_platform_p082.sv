// Hardware-only PR2 logic seam; separate from Analogue APF top/PLL.
// All host slot commands are normalized, paced and already in clk1.
`default_nettype none
module pr2_arcade_logic_platform(
 input wire clk1,clk2,clk3,clk_sdram_pin,clkvid,rst,sdram_reset,guest_reset,pause,
 input wire media_ready,media_change,media_readonly,keys_ready,eeprom_ready,graphics_ready,
 input wire [63:0] media_size,cat_key_a,cat_key_b,
 input wire revision_verified,disable_dinosaurs,
 input wire [11:0] p1,p2,input wire service,test_mode,input wire [7:0] dsw_active_low,
 input wire ee_wr,input wire [8:0] ee_addr,ee_host_addr,input wire [31:0] ee_data,
 input wire [3:0] ee_be,input wire ee_dirty_clear,output wire [31:0] ee_host_data,
 output wire ee_dirty,ee_write_accepted,
 output reg diagnostic_vram_guard_fault=0,output wire diagnostic_transport_fault,
 (* preserve, dont_merge *) output reg [5:0] diagnostic_reset_bits=0,
 (* preserve, dont_merge *) output reg [2:0] diagnostic_board_bits=0,
 (* preserve, dont_merge *) output reg [2:0] diagnostic_vram_bits=0,
 output wire [3:0] diagnostic_init_hist,
 output wire [3:0] diagnostic_cpu_hist,
 output wire [3:0] diagnostic_cpu_request_hist,
 output wire [2:0] diagnostic_storage_hist,
 output wire [3:0] diagnostic_first_watchdog,
 output wire [2:0] diagnostic_watchdog_phase,
 input wire cmd_valid,output wire cmd_ready,input wire [1:0] cmd_op,input wire [15:0] cmd_slot,
 input wire [31:0] cmd_offset,cmd_data,output wire core_release,boot_failed,
 output wire [1:0] slots_loaded,
 output wire [7:0] video_r,video_g,video_b,output wire video_ce,hs,vs,hblank,vblank,interlace,
 output wire [15:0] audio_l,audio_r,output wire audio_tick,is_paused,game_reset_out,
 output wire block_cancel,input wire block_busy,
 output wire block_req_valid,block_req_write,output wire [31:0] block_lba,input wire block_req_ready,
 input wire block_rsp_valid,block_rsp_last,block_rsp_error,input wire [31:0] block_rsp_data,output wire block_rsp_ready,
 output wire block_payload_valid,block_payload_last,output wire [31:0] block_payload_data,input wire block_payload_ready,
 output wire vram_rd,vram_we,output wire [24:0] vram_addr,output wire [7:0] vram_count,vram_be,
 output wire [63:0] vram_din,input wire vram_busy,vram_ready,input wire [63:0] vram_dout,
 inout wire [15:0] SDRAM_DQ,output wire [12:0] SDRAM_A,output wire SDRAM_DQML,SDRAM_DQMH,
 output wire [1:0] SDRAM_BA,output wire SDRAM_nCS,SDRAM_nWE,SDRAM_nRAS,SDRAM_nCAS,SDRAM_CKE,SDRAM_CLK
);
 wire media_ok=media_ready && media_size==64'd1081737216 && keys_ready && eeprom_ready && graphics_ready;
 wire watchdog_reset;
 wire guest_reset_busy,watchdog_startup_hold;
 wire reset_request=rst || guest_reset || !core_release || watchdog_reset || !media_ok;
 wire game_reset,mem_block,native_ram_idle,ram_refresh;
 wire external_mem_block,later_mem_block,later_reset_prepare,later_reset_safe;
 assign mem_block=external_mem_block||later_mem_block;
 pr2_internal_reset_drain internal_fence(
 .clk(clk1),.rst(rst||!core_release||game_reset),
 .prepare(later_reset_prepare),.internal_reset(ram_refresh),
 .backend_idle(native_ram_idle),.hold_requests(later_mem_block),.safe_to_reset(later_reset_safe));
 pr2_runtime_reset_fence reset_fence(
 .clk(clk1),.rst(rst),.core_release(core_release),.reset_request(reset_request),
 .backend_idle(native_ram_idle),.ram_refresh(ram_refresh),
 .game_reset(game_reset),.mem_block(external_mem_block));
 assign game_reset_out=game_reset;
 // The emulated board watchdog must not count platform reset initialization
 // as CPU execution. Bound that hold to 2^25 CPU clocks (~0.99s), then the
 // unchanged original watchdog resumes even if the sequencer is stuck.
 pr2_boot_watchdog_gate launch_watchdog(.clk(clk1),.reset(game_reset),
   .reset_busy(guest_reset_busy),.hold_watchdog(watchdog_startup_hold));
 // Passive CPU-clock witnesses only. Never feed the reset fence or datapath.
 // [5] ever released, [4] watchdog ever fired, [3] drain holds reset,
 // [2] owner not released, [1] media not ready, [0] synchronized host reset.
 always @(posedge clk1) begin
   if(rst) diagnostic_reset_bits<=0;
   else begin
     diagnostic_reset_bits[0]<=guest_reset;
     diagnostic_reset_bits[1]<=!media_ok;
     diagnostic_reset_bits[2]<=!core_release;
     diagnostic_reset_bits[3]<=game_reset&&!reset_request;
     if(watchdog_reset) diagnostic_reset_bits[4]<=1;
     if(core_release&&!game_reset) diagnostic_reset_bits[5]<=1;
   end
 end
 wire [26:0] ram_addr;
 wire [31:0] ram_din,ram_dout,cache_data,dma_data,fifo_data;
 wire [3:0] ram_be,cache_wr;
 wire [1:0] ram_count;
 wire [10:0] cache_addr;
 wire ram_req,ram_rnw,ram_dma,ram_cache,ram_ack,dma_wr,dma_rp,fifo_empty,fifo_read;
 // Reset-only phase16 attempt and controller-owned response; no memory gate bypass.
 wire reset_write_attempt,reset_write_selected,reset_write_result_toggle,reset_write_admitted,reset_write_ack;
 wire [22:0] fifo_addr;
 wire source_dma_idle,source_vblank;
 reg last_vblank;
 always @(posedge clk1) if(game_reset) last_vblank<=0;else last_vblank<=source_vblank;
 wire frame_tick=source_vblank && !last_vblank && !game_reset;
 wire [28:0] ddr_addr;
 wire [7:0] ddr_count,ddr_be;
 wire [63:0] ddr_din,ddr_dout;
 wire ddr_rd,ddr_we,ddr_busy,ddr_ready;
 wire [28:0] board_addr;
 wire diagnostic_watchdog_kick;
 wire [31:0] board_wdata,board_rdata,lba;
 wire [3:0] board_mask;
 wire [1:0] board_size;
 wire board_rd,board_wr,ata_irq,ata_dma,ata_dma_read,sd_rd,sd_wr,sd_ack,sd_buff_wr;
 wire [15:0] ata_dma_data,sd_buff_dout,sd_buff_din;
 wire [8:0] sd_buff_addr;
 wire [1279:0] guest_core_debug;
 wire [95:0] guest_reset_debug;
 wire [4:0] diagnostic_first_read_taps;
 pr2_boot_progress_witness boot_progress(.clk(clk1),.cold(rst),.game_reset(game_reset),
  .guest_busy(guest_reset_busy),.ram_refresh(ram_refresh),.mem_block(mem_block),
  .cpu_ce(guest_core_debug[192]),.cpu_fetch_ready(guest_core_debug[197]),
  .native_read_request(ram_req&&ram_rnw&&!mem_block),.native_ack(ram_ack&&!mem_block),
  .first_read_taps(diagnostic_first_read_taps),.first_epoch_reset(game_reset||ram_refresh||!core_release||sdram_reset),
  .ata_read(sd_rd),.block_accept(block_req_valid&&block_req_ready),
  .block_response(block_rsp_valid&&block_rsp_ready),.watchdog(watchdog_reset),.paused(is_paused),.reset_phase(guest_reset_debug[15:8]),
  .diagnostic_init_hist(diagnostic_init_hist),.diagnostic_cpu_hist(diagnostic_cpu_hist),
  .diagnostic_cpu_request_hist(diagnostic_cpu_request_hist),
  .diagnostic_storage_hist(diagnostic_storage_hist),.diagnostic_first_watchdog(diagnostic_first_watchdog),.diagnostic_watchdog_phase(diagnostic_watchdog_phase));
 pr2_main_native #(.RESET_WRITE_HANDSHAKE(1),.FIRST_READ_HANDSHAKE(1)) main_mem(
 .clk1(clk1),.clk3(clk3),.clk_sdram_pin(clk_sdram_pin),.rst(rst),.sdram_reset(sdram_reset),.storage_ready(media_ok),
 .cmd_valid(cmd_valid),.cmd_ready(cmd_ready),.cmd_op(cmd_op),.cmd_slot(cmd_slot),
 .cmd_offset(cmd_offset),.cmd_data(cmd_data),.core_release(core_release),.boot_failed(boot_failed),.slots_loaded(slots_loaded),
 .refresh_force(ram_refresh),.revision_verified(revision_verified && !mem_block),
 .disable_dinosaurs(disable_dinosaurs),.frame_tick(frame_tick),.dma_idle(source_dma_idle && !mem_block),
 .cpu_addr(ram_addr),.cpu_req(ram_req && !mem_block),.cpu_rnw(ram_rnw),.cpu_din(ram_din),.cpu_be(ram_be),
 .runtime_read_offer_raw(ram_req&&ram_rnw&&!ram_dma),.runtime_read_hold(mem_block),.runtime_read_reset(game_reset||ram_refresh),
 .diagnostic_first_read_taps(diagnostic_first_read_taps),
 .cpu_dma(ram_dma),.cpu_dma_count(ram_count),.cpu_cache(ram_cache),.cpu_ack(ram_ack),.cpu_dout(ram_dout),
 .reset_write_attempt(reset_write_attempt),.reset_write_selected(reset_write_selected),
 .reset_write_result_toggle(reset_write_result_toggle),.reset_write_admitted(reset_write_admitted),.reset_write_ack(reset_write_ack),
 .cache_wr(cache_wr),.cache_data(cache_data),.cache_addr(cache_addr),.dma_wr(dma_wr),.dma_reqprocessed(dma_rp),.dma_data(dma_data),
 .dmafifo_addr(fifo_addr),.dmafifo_data(fifo_data),.dmafifo_empty(fifo_empty || mem_block),.dmafifo_read(fifo_read),.ram_idle(native_ram_idle),
 .run_ch3_req(1'b0),.run_ch3_rnw(1'b1),.run_ch3_addr(27'b0),.run_ch3_din(32'b0),.run_ch3_be(4'b0),
 .run_ch3_ack(),.run_ch3_dout(),
 .SDRAM_DQ(SDRAM_DQ),.SDRAM_A(SDRAM_A),.SDRAM_DQML(SDRAM_DQML),.SDRAM_DQMH(SDRAM_DQMH),.SDRAM_BA(SDRAM_BA),
 .SDRAM_nCS(SDRAM_nCS),.SDRAM_nWE(SDRAM_nWE),.SDRAM_nRAS(SDRAM_nRAS),.SDRAM_nCAS(SDRAM_nCAS),.SDRAM_CKE(SDRAM_CKE),.SDRAM_CLK(SDRAM_CLK));
 // psx_mister exports a word address with a fixed MiSTer 0011 prefix.
 // Restore the full byte address; an unexpected prefix takes the reject path.
 // Passive sticky evidence: preserve guard failures across a guest-only reset.
 // rst is the cold CPU reset; clk1 and clk2 are related PLL output clocks.
 wire vram_guard_fault;
 wire [2:0] vram_fault_class;
 always @(posedge clk1) begin
   if(rst) diagnostic_board_bits<=0;
   else if(!game_reset) diagnostic_board_bits<=diagnostic_board_bits|{diagnostic_watchdog_kick,board_wr,board_rd};
 end
 always @(posedge clk2) begin
   if(rst) diagnostic_vram_bits<=0;
   else diagnostic_vram_bits<=diagnostic_vram_bits|vram_fault_class;
 end
 always @(posedge clk2) if(rst) diagnostic_vram_guard_fault<=0;
 else if(vram_guard_fault) diagnostic_vram_guard_fault<=1;
 arcade_ddr_guard vram_guard(.clk(clk2),.reset(game_reset),
 .rd(ddr_rd),.we(ddr_we),.addr(ddr_addr[28:25]==4'b0011 ? {ddr_addr[24:0],3'b0} : 28'hfffffff),
 .count(ddr_count),.be(ddr_be),.din(ddr_din),.busy(ddr_busy),.ready(ddr_ready),.dout(ddr_dout),.fault(vram_guard_fault),.fault_class(vram_fault_class),
 .m_rd(vram_rd),.m_we(vram_we),.m_addr(vram_addr),.m_count(vram_count),.m_be(vram_be),.m_din(vram_din),
 .m_busy(vram_busy),.m_ready(vram_ready),.m_dout(vram_dout));
 pr2_board board(.clk(clk1),.reset(game_reset),.pause(is_paused||watchdog_startup_hold),
 .bus_addr(board_addr),.bus_data_write(board_wdata),.bus_write_mask(board_mask),.bus_reqsize(board_size),
 .bus_read(board_rd),.bus_write(board_wr),.bus_data_read(board_rdata),.ata_irq(ata_irq),.dma_request(ata_dma),
 .dma_read_enable(ata_dma_read),.dma_read_data(ata_dma_data),.watchdog_reset(watchdog_reset),.diagnostic_watchdog_kick(diagnostic_watchdog_kick),
 .img_readonly(media_readonly),.img_size(media_size),.sd_lba(lba),.sd_rd(sd_rd),.sd_wr(sd_wr),.sd_ack(sd_ack),
 .sd_buff_addr(sd_buff_addr),.sd_buff_dout(sd_buff_dout),.sd_buff_din(sd_buff_din),.sd_buff_wr(sd_buff_wr));
 legacy_sector_bridge disk(.clk(clk1),.reset(rst),.guest_reset(game_reset),.media_change(media_change),
 .sd_lba(lba),.sd_rd(sd_rd),.sd_wr(sd_wr),.sd_ack(sd_ack),.sd_buff_addr(sd_buff_addr),
 .sd_buff_dout(sd_buff_dout),.sd_buff_din(sd_buff_din),.sd_buff_wr(sd_buff_wr),.transport_fault(diagnostic_transport_fault),
 .block_cancel(block_cancel),.block_busy(block_busy),.req_valid(block_req_valid),.req_write(block_req_write),
 .req_lba(block_lba),.req_ready(block_req_ready),.rsp_valid(block_rsp_valid),.rsp_last(block_rsp_last),
 .rsp_error(block_rsp_error),.rsp_data(block_rsp_data),.rsp_ready(block_rsp_ready),
 .payload_valid(block_payload_valid),.payload_last(block_payload_last),.payload_data(block_payload_data),.payload_ready(block_payload_ready));
 psx_mister guest(
  .clk1x(clk1),
  .clk2x(clk2),
  .clk3x(clk3),
  .clkvid(clkvid),
  .reset(game_reset),
  .isPaused(is_paused),
  .pause(pause),
  .hps_busy(1'b0),
  .loadExe(1'b0),
  .exe_initial_pc(32'b0),
  .exe_initial_gp(32'b0),
  .exe_load_address(32'b0),
  .exe_file_size(32'b0),
  .exe_stackpointer(32'b0),
  .fastboot(1'b0),
  .ram8mb(1'b1),
  .TURBO_MEM(1'b1),
  .TURBO_COMP(1'b0),
  .TURBO_CACHE(1'b0),
  .TURBO_CACHE50(1'b0),
  .ROM_PREFETCH(1'b0),
  .FAST_BIOS(1'b0),
  .BIOS_SDRAM_PACING(1'b1),
  .FAST_MATH(1'b0),
  .CPU_LATE_READ_SKIP(1'b1),
  .REPRODUCIBLEGPUTIMING(1'b0),
  .INSTANTSEEK(1'b0),
  .FORCECDSPEED(3'b0),
  .LIMITREADSPEED(1'b0),
  .IGNORECDDMATIMING(1'b0),
  .ditherOff(1'b0),
  .interlaced480pHack(1'b0),
  .showGunCrosshairs(1'b0),
  .enableNeGconRumble(1'b0),
  .fpscountOn(1'b0),
  .cdslowOn(1'b0),
  .testSeek(1'b0),
  .pauseOnCDSlow(1'b1),
  .errorOn(1'b0),
  .LBAOn(1'b0),
  .PATCHSERIAL(1'b0),
  .noTexture(1'b0),
  .textureFilter(2'b0),
  .textureFilterStrength(2'b0),
  .textureFilter2DOff(1'b0),
  .dither24(1'b0),
  .render24(1'b0),
  .drawSlow(1'b0),
  .syncVideoOut(1'b0),
  .syncInterlace(1'b0),
  .rotate180(1'b0),
  .fixedVBlank(1'b0),
  .vCrop(2'b0),
  .hCrop(1'b0),
  .SPUon(1'b1),
  .SPUIRQTrigger(1'b0),
  .SPUSDRAM(1'b0),
  .REVERBOFF(1'b0),
  .REPRODUCIBLESPUDMA(1'b0),
  .WIDESCREEN(2'b0),
  .oldGPU(1'b0),
  .biosregion(2'b10),
  .ram_refresh(ram_refresh),
  .internal_reset_prepare(later_reset_prepare),
  .internal_reset_safe(later_reset_safe),
 // Hint only: actual admission is decided at the native after_base edge.
 .reset_write_cold(rst),.reset_write_can_offer(!mem_block && core_release),
 .runtime_mem_ready(!mem_block && core_release),
 .reset_write_attempt(reset_write_attempt),.reset_write_selected(reset_write_selected),
 .reset_write_result_toggle(reset_write_result_toggle),.reset_write_admitted(reset_write_admitted),.reset_write_ack(reset_write_ack),
  .ram_dataWrite(ram_din),
  .ram_dataRead32(ram_dout),
  .ram_Adr(ram_addr),
  .ram_cntDMA(ram_count),
  .ram_be(ram_be),
  .ram_rnw(ram_rnw),
  .ram_ena(ram_req),
  .ram_dma(ram_dma),
  .ram_cache(ram_cache),
  .ram_done(ram_ack),
  .ram_dmafifo_adr(fifo_addr),
  .ram_dmafifo_data(fifo_data),
  .ram_dmafifo_empty(fifo_empty),
  .ram_dmafifo_read(fifo_read),
  .cache_wr(cache_wr),
  .cache_data(cache_data),
  .cache_addr(cache_addr),
  .dma_wr(dma_wr),
  .dma_reqprocessed(dma_rp),
  .dma_data(dma_data),
  .DDRAM_BUSY(ddr_busy),
  .DDRAM_BURSTCNT(ddr_count),
  .DDRAM_ADDR(ddr_addr),
  .DDRAM_DOUT(ddr_dout),
  .DDRAM_DOUT_READY(ddr_ready),
  .DDRAM_RD(ddr_rd),
  .DDRAM_DIN(ddr_din),
  .DDRAM_BE(ddr_be),
  .DDRAM_WE(ddr_we),
  .region(2'b01),
  .region_out(),
  .hasCD(1'b0),
  .LIDopen(1'b0),
  .fastCD(1'b0),
  .trackinfo_data(32'b0),
  .trackinfo_addr(9'b0),
  .trackinfo_write(1'b0),
  .resetFromCD(),
  .cd_hps_req(),
  .cd_hps_lba(),
  .cd_hps_lba_sim(),
  .cd_hps_ack(1'b0),
  .cd_hps_write(1'b0),
  .cd_hps_data(16'b0),
  .spuram_dataWrite(),
  .spuram_Adr(),
  .spuram_be(),
  .spuram_rnw(),
  .spuram_ena(),
  .spuram_dataRead(32'b0),
  .spuram_done(1'b0),
  .memcard_changed(),
  .saving_memcard(),
  .memcard1_load(1'b0),
  .memcard2_load(1'b0),
  .memcard_save(1'b0),
  .memcard1_mounted(1'b0),
  .memcard1_available(1'b0),
  .memcard1_rd(),
  .memcard1_wr(),
  .memcard1_lba(),
  .memcard1_ack(1'b0),
  .memcard1_write(1'b0),
  .memcard1_addr(9'b0),
  .memcard1_dataIn(16'b0),
  .memcard1_dataOut(),
  .memcard2_mounted(1'b0),
  .memcard2_available(1'b0),
  .memcard2_rd(),
  .memcard2_wr(),
  .memcard2_lba(),
  .memcard2_ack(1'b0),
  .memcard2_write(1'b0),
  .memcard2_addr(9'b0),
  .memcard2_dataIn(16'b0),
  .memcard2_dataOut(),
  .videoout_on(1'b1),
  .isPal(1'b0),
  .pal60(1'b0),
  .hsync(hs),
  .vsync(vs),
  .hblank(hblank),
  .vblank(vblank),
  .DisplayWidth(),
  .DisplayHeight(),
  .DisplayOffsetX(),
  .DisplayOffsetY(),
  .video_ce(video_ce),
  .video_interlace(interlace),
  .video_r(video_r),
  .video_g(video_g),
  .video_b(video_b),
  .video_isPal(),
  .video_fbmode(),
  .video_fb24(),
  .video_hResMode(),
  .video_frameindex(),
  .DSAltSwitchMode(1'b0),
  .PadPortEnable1(1'b1),
  .PadPortDigital1(1'b0),
  .PadPortAnalog1(1'b0),
  .PadPortMouse1(1'b0),
  .PadPortGunCon1(1'b0),
  .PadPortneGcon1(1'b0),
  .PadPortWheel1(1'b0),
  .PadPortDS1(1'b1),
  .PadPortJustif1(1'b0),
  .PadPortStick1(1'b0),
  .PadPortPopn1(1'b0),
  .PadPortEnable2(1'b1),
  .PadPortDigital2(1'b0),
  .PadPortAnalog2(1'b0),
  .PadPortMouse2(1'b0),
  .PadPortGunCon2(1'b0),
  .PadPortneGcon2(1'b0),
  .PadPortWheel2(1'b0),
  .PadPortDS2(1'b1),
  .PadPortJustif2(1'b0),
  .PadPortStick2(1'b0),
  .PadPortPopn2(1'b0),
  .KeyTriangle(4'b0),
  .KeyCircle(4'b0),
  .KeyCross(4'b0),
  .KeySquare(4'b0),
  .KeySelect(4'b0),
  .KeyStart(4'b0),
  .KeyRight(4'b0),
  .KeyLeft(4'b0),
  .KeyUp(4'b0),
  .KeyDown(4'b0),
  .KeyR1(4'b0),
  .KeyR2(4'b0),
  .KeyR3(4'b0),
  .KeyL1(4'b0),
  .KeyL2(4'b0),
  .KeyL3(4'b0),
  .ToggleDS(4'b0),
  .Analog1XP1(8'b0),
  .Analog1YP1(8'b0),
  .Analog2XP1(8'b0),
  .Analog2YP1(8'b0),
  .Analog1XP2(8'b0),
  .Analog1YP2(8'b0),
  .Analog2XP2(8'b0),
  .Analog2YP2(8'b0),
  .Analog1XP3(8'b0),
  .Analog1YP3(8'b0),
  .Analog2XP3(8'b0),
  .Analog2YP3(8'b0),
  .Analog1XP4(8'b0),
  .Analog1YP4(8'b0),
  .Analog2XP4(8'b0),
  .Analog2YP4(8'b0),
  .multitap(1'b0),
  .multitapDigital(1'b0),
  .multitapAnalog(1'b0),
  .MouseEvent(1'b0),
  .MouseLeft(1'b0),
  .MouseRight(1'b0),
  .MouseX(9'b0),
  .MouseY(9'b0),
  .RumbleDataP1(),
  .RumbleDataP2(),
  .RumbleDataP3(),
  .RumbleDataP4(),
  .padMode(),
  .snacPort1(1'b0),
  .snacPort2(1'b0),
  .irq10Snac(1'b0),
  .actionNextSnac(1'b0),
  .receiveValidSnac(1'b0),
  .ackSnac(1'b0),
  .snacMC(1'b0),
  .receiveBufferSnac(8'b0),
  .transmitValueSnac(),
  .selectedPort1Snac(),
  .selectedPort2Snac(),
  .clk9Snac(),
  .beginTransferSnac(),
  .sound_out_left(audio_l),
  .sound_out_right(audio_r),
  .increaseSSHeaderCount(1'b0),
  .save_state(1'b0),
  .load_state(1'b0),
  .savestate_number(2'b0),
  .state_loaded(),
  .validSStates(),
  .rewind_on(1'b0),
  .rewind_active(1'b0),
  .cheat_clear(1'b0),
  .cheats_enabled(1'b0),
  .cheat_on(1'b0),
  .cheat_in(128'b0),
  .cheats_active(),
  .Cheats_BusAddr(),
  .Cheats_BusRnW(),
  .Cheats_BusByteEnable(),
  .Cheats_BusWriteData(),
  .Cheats_Bus_ena(),
  .Cheats_BusReadData(32'b0),
  .Cheats_BusDone(1'b0),
  .zn_p1_right(p1[0]),
  .zn_p1_left(p1[1]),
  .zn_p1_down(p1[2]),
  .zn_p1_up(p1[3]),
  .zn_p1_btn(p1[9:4]),
  .zn_p1_start(p1[10]),
  .zn_p1_coin(p1[11]),
  .zn_p2_right(p2[0]),
  .zn_p2_left(p2[1]),
  .zn_p2_down(p2[2]),
  .zn_p2_up(p2[3]),
  .zn_p2_btn(p2[9:4]),
  .zn_p2_start(p2[10]),
  .zn_p2_coin(p2[11]),
  .zn_service(service),
  .zn_test_mode(test_mode),
  .zn_dsw(dsw_active_low),
  .zn_cat702_key(cat_key_a),
  .zn_cat702_key_b(cat_key_b),
  .zn_platform(4'b0101),
  .pr2_bus_addr(board_addr),
  .pr2_bus_dataWrite(board_wdata),
  .pr2_bus_read(board_rd),
  .pr2_bus_write(board_wr),
  .pr2_bus_writeMask(board_mask),
  .pr2_bus_reqsize(board_size),
  .pr2_bus_dataRead(board_rdata),
  .pr2_ata_irq(ata_irq),
  .pr2_dmaRequest(ata_dma),
  .DMA_PR2_readEna(ata_dma_read),
  .DMA_PR2_read(ata_dma_data),
  .zn_ee_dl_wr(ee_wr),
  .zn_ee_dl_addr(ee_addr),
  .zn_ee_dl_data(ee_data),
  .zn_ee_dl_be(ee_be),
  .zn_ee_host_addr(ee_host_addr),
  .zn_ee_host_data(ee_host_data),
  .zn_ee_dirty(ee_dirty),
  .zn_ee_write_accepted(ee_write_accepted),
  .zn_ee_dirty_clear(ee_dirty_clear),
  .zn_debug_out(),
  .zn_debug_val(),
  .zn_debug_addr(),
  .zn_debug_words(),
  .boot_reset_debug(guest_reset_debug),
  .boot_core_debug(guest_core_debug),
  .pocket_reset_busy(guest_reset_busy),
  .pocket_dma_idle(source_dma_idle),
  .pocket_vblank(source_vblank),
  .pocket_audio_tick(audio_tick)
 );
endmodule
`default_nettype wire



`default_nettype none
// Runtime reset ownership fence. CPU/memory clocks are PLL-related.
// The guest's internal reset is generated only after external reset falls.
// Preserve accepted memory completions; prevent unowned new operations
// during the external-reset release to first reset_intern interval.
module pr2_runtime_reset_fence(
 input wire clk,rst,core_release,reset_request,
 input wire backend_idle,ram_refresh,
 output wire game_reset,mem_block
);
 localparam [1:0] RUN=0,DRAIN=1,WAIT_INTERNAL=2;
 reg [1:0] state=RUN;
 reg runtime_armed=0;
 reg [3:0] quiet=0;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *)
 reg idle_meta=0,idle_sync=0;
 assign game_reset=reset_request || state==DRAIN;
 assign mem_block=state!=RUN || game_reset;
 always @(posedge clk) begin
   if(rst || !core_release) begin
     state<=RUN;runtime_armed<=0;quiet<=0;idle_meta<=0;idle_sync<=0;
   end else begin
     idle_meta<=backend_idle;idle_sync<=idle_meta;
     case(state)
     RUN: begin
       quiet<=0;
       if(!reset_request) runtime_armed<=1;
       else if(runtime_armed) state<=DRAIN;
     end
     DRAIN: begin
       if(reset_request || !idle_sync) quiet<=0;
       else if(quiet==8) begin state<=WAIT_INTERNAL;quiet<=0;end
       else quiet<=quiet+1'b1;
     end
     WAIT_INTERNAL: begin
       if(reset_request) begin state<=DRAIN;quiet<=0;end
       else if(ram_refresh) state<=RUN;
     end
     default: state<=RUN;
     endcase
   end
 end
endmodule
`default_nettype wire



// Isolated later reset handshake for evaluation. Never gates on savestate_busy.
// No change to native boot owner. Synchronize the actual controller idle back
// to the CPU clock. Not safe to connect only the acknowledgment without gate.
module pr2_internal_reset_drain(
 input wire clk,rst,prepare,internal_reset,backend_idle,
 output wire hold_requests,safe_to_reset
);
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg idle_meta=0,idle_sync=0;
 reg [3:0] quiet=0;
 always @(posedge clk) begin
   idle_meta<=backend_idle; idle_sync<=idle_meta;
   if(rst||!prepare||!idle_sync) quiet<=0;
   else if(quiet!=9) quiet<=quiet+1'b1;
 end
 assign hold_requests=prepare||internal_reset;
 assign safe_to_reset=!rst&&prepare&&(quiet==9);
endmodule

`default_nettype none
// Startup-only watchdog grace. No CPU, memory, reset-fence or game-data
// changes. Arm on completed internal reset, or finite timeout if no such
// completion is observed; a later real watchdog still resets the core.
module pr2_boot_watchdog_gate #(parameter integer GRACE_BITS=25)(
 input wire clk,reset,reset_busy,output wire hold_watchdog
);
 localparam integer LO_BITS=GRACE_BITS/2;
 localparam integer HI_BITS=GRACE_BITS-LO_BITS;
 reg [LO_BITS-1:0] lo=0;
 reg [HI_BITS-1:0] hi=0;
 reg seen_busy=0,armed=0;
 assign hold_watchdog=!armed;
 always @(posedge clk) begin
   if(reset) begin lo<=0;hi<=0;seen_busy<=0;armed<=0;end
   else if(!armed) begin
     if(reset_busy) seen_busy<=1;
     if((seen_busy&&!reset_busy)||((&lo)&&(&hi))) armed<=1;
     else begin lo<=lo+1'b1;if(&lo)hi<=hi+1'b1;end
   end
 end
endmodule
`default_nettype wire


// Passive generic boot milestones. These registers never feed the guest,
// bus, reset fence, watchdog, or video selector. Clear only on cold reset.
// A first watchdog sample captures the preceding non-reset cycle, before
// the combinational watchdog reset request can change the live state.
module pr2_boot_progress_witness(
 input wire clk,cold,game_reset,guest_busy,ram_refresh,mem_block,
 input wire cpu_ce,cpu_fetch_ready,native_read_request,native_ack,
 input wire [4:0] first_read_taps,input wire first_epoch_reset,
 input wire ata_read,block_accept,block_response,watchdog,paused,
 input wire [7:0] reset_phase,
 (* preserve, dont_merge *) output reg [3:0] diagnostic_init_hist=0,
 (* preserve, dont_merge *) output reg [3:0] diagnostic_cpu_hist=0,
 (* preserve, dont_merge *) output reg [3:0] diagnostic_cpu_request_hist=0,
 (* preserve, dont_merge *) output reg [2:0] diagnostic_storage_hist=0,
 (* preserve, dont_merge *) output reg [3:0] diagnostic_first_watchdog=0,
 (* preserve, dont_merge *) output reg [2:0] diagnostic_watchdog_phase=0
);
 // No connection back to the datapath. Track first admission only; the
 // receiver toggle is a related-clock signal sampled on clk1 just like relay.
 // Source register name/hierarchy retained for the P065 exact CDC constraint.
 reg [4:0] first_hist=0;
 reg first_cap_prev=0;
 wire [4:0] first_events={first_read_taps[4],first_read_taps[3]^first_cap_prev,first_read_taps[2:0]};
 wire [4:0] first_next=first_hist|first_events;
 function automatic [3:0] first_read_code(input [4:0] h);
  begin
   case(h)
    5'b00000:first_read_code=0;
    5'b00001:first_read_code=1;
    5'b00011:first_read_code=2;
    5'b00111:first_read_code=3;
    5'b01111:first_read_code=4;
    5'b11111:first_read_code=5;
    default: begin
     if(h[4]&&!h[3])first_read_code=6;
     else if(h[3]&&!h[2])first_read_code=7;
     else if(h[2]&&!h[1])first_read_code=8;
     else if(h[1]&&!h[0])first_read_code=9;
     else first_read_code=15;
    end
   endcase
  end
 endfunction
 // Watchdog freezes the preceding sample ahead of reset-side changes.
 // Cold reset clears all; epoch reset rebaselines the receiver toggle.
 // Sticky anomaly codes survive until the epoch boundary or first watchdog.
 always @(posedge clk) begin
  if(cold)begin
   first_hist<=0;first_cap_prev<=first_read_taps[3];
   diagnostic_cpu_request_hist<=0;
  end else begin
   first_cap_prev<=first_read_taps[3];
   if(!watchdog&&!diagnostic_first_watchdog[0])begin
    if(first_epoch_reset)begin
     first_hist<=0;
     diagnostic_cpu_request_hist<=0;
    end else begin
     first_hist<=first_next;
     if(diagnostic_cpu_request_hist<6)
      diagnostic_cpu_request_hist<=first_read_code(first_next);
    end
   end
  end
 end
 reg epoch_busy=0;
 reg prior_busy=0,prior_block=0,prior_pause=0;
 reg [2:0] prior_phase=0;
 always @(posedge clk) begin
  if(cold)begin
   epoch_busy<=0;prior_busy<=0;prior_block<=0;prior_pause<=0;prior_phase<=0;
   diagnostic_init_hist<=0;diagnostic_cpu_hist<=0;diagnostic_storage_hist<=0;
   diagnostic_first_watchdog<=0;diagnostic_watchdog_phase<=0;
  end else begin
   if(game_reset)epoch_busy<=0;
   else begin
    if(guest_busy)epoch_busy<=1;
    diagnostic_init_hist<=diagnostic_init_hist|{!mem_block,ram_refresh,epoch_busy&&!guest_busy,guest_busy};
    prior_busy<=guest_busy;prior_block<=mem_block;prior_pause<=paused;
    // Read-only category from the real savestate FSM phase output.
    // Source clk2x and this clk1x are related PLL clocks; no CDC cut here.
    if(!guest_busy)prior_phase<=3'd5;
    else case(reset_phase)
     8'd14:prior_phase<=3'd2;
     8'd15:prior_phase<=3'd3;
     8'd16:prior_phase<=3'd4;
     default:prior_phase<=(reset_phase<8'd14)?3'd1:3'd6;
    endcase
    if(!guest_busy)
     diagnostic_cpu_hist<=diagnostic_cpu_hist|{native_ack,native_read_request,cpu_fetch_ready,cpu_ce};
    diagnostic_storage_hist<=diagnostic_storage_hist|{block_response,block_accept,ata_read};
   end
   if(watchdog&&!diagnostic_first_watchdog[0])begin
    diagnostic_first_watchdog<={prior_pause,prior_block,prior_busy,1'b1};
    diagnostic_watchdog_phase<=prior_phase;
   end
  end
 end
endmodule
