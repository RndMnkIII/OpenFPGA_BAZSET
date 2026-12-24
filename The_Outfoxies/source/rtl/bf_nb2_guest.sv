// Namco NB-2 Pocket guest (The Outfoxies / Mach Breakers) on BAZFRAME boot, reset, CDC and AV services.
// 74.25 MHz bridge, 96.768 MHz game/SDRAM, game/16 pixel bus, 12.288 MHz audio.
module bf_nb2_guest(
 input wire arst_n,bridge_clk,game_clk,pixel_clk,pixel_clk_90,audio_mclk,
 input wire game_pll_locked,audio_pll_locked,bridge_wr,bridge_rd,
 input wire [31:0] bridge_addr,bridge_wr_data,pad1_key,pad2_key,
 output wire [31:0] bridge_rd_data,output wire bridge_endian_little,
 output wire [23:0] vid_rgb,output wire vid_hs,vid_vs,vid_de,vid_skip,
 output wire video_rgb_clock,video_rgb_clock_90,aud_mclk,aud_dac,aud_lrck,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,dram_dqm,
 output wire dram_cke,dram_ras_n,dram_cas_n,dram_we_n,inout wire [15:0] dram_dq,
 output wire dram_clk,output wire [16:0] sram_a,inout wire [15:0] sram_dq,output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 output wire clocks_ready,clock_fault,game_rst_n,image_ready,
 output wire video_timing_fault,pcm_overrun
);
 parameter int GAME=0;                 // 0 The Outfoxies, 1 Mach Breakers
 localparam [31:0] ROM_BYTES=GAME==0?32'h02484000:32'h02584000;
 parameter [31:0] ROM_CRC32=GAME==0?32'ha9c808ba:32'ha7e0b4bb;
 assign video_rgb_clock=pixel_clk;assign video_rgb_clock_90=pixel_clk_90;
 assign aud_mclk=audio_mclk;assign bridge_endian_little=0;
 // One register stage on the APF bus. The bridge holds the address four clocks before it samples read data.
 reg bw;reg [31:0] ba,bd;
 always @(posedge bridge_clk)begin bw<=bridge_wr;ba<=bridge_addr;bd<=bridge_wr_data;end
 wire bridge_rst_n,game_cold_n,audio_cold_n,pixel_cold_n,game_run,board_rst_n;
 bf_reset_sync br(.clk(bridge_clk),.arst_n(arst_n),.rst_n(bridge_rst_n));
 bf_reset_sync gr(.clk(game_clk),.arst_n(arst_n),.rst_n(game_cold_n));
 bf_reset_sync ar(.clk(audio_mclk),.arst_n(arst_n),.rst_n(audio_cold_n));
 bf_reset_sync pr(.clk(pixel_clk),.arst_n(arst_n),.rst_n(pixel_cold_n));
 bf_board_clock_guard clocks(.bridge_clk(bridge_clk),.rst(!bridge_rst_n),
 .video_pll_locked(game_pll_locked),.audio_pll_locked(audio_pll_locked),
 .video_locked_sync(),.audio_locked_sync(),.clocks_ready(clocks_ready),.clock_fault(clock_fault));
 // Registered so no reset synchronizer is fed by combinational logic.
 reg board_ok,run_ok;
 always @(posedge bridge_clk or negedge bridge_rst_n)
  if(!bridge_rst_n)begin board_ok<=0;run_ok<=0;end
  else begin board_ok<=clocks_ready;run_ok<=game_rst_n&&!clock_fault;end
 // The board leaves reset before the ROM arrives: its SDRAM must be live to receive it.
 bf_reset_sync board_release(.clk(game_clk),.arst_n(board_ok),.rst_n(board_rst_n));
 bf_reset_sync run_release(.clk(game_clk),.arst_n(run_ok),.rst_n(game_run));
 reg board_reset;always @(posedge game_clk)board_reset<=!board_rst_n;
 wire sdram_up;

 wire loader_ready,mem_valid,mem_ready,mem_rsp_valid,mem_rsp_ready,mem_rsp_error;
 wire [25:0] mem_addr;wire [31:0] mem_data,pilot_rdata;wire [3:0] mem_mask;
 wire hw_valid,hw_done,stream_done;wire [25:0] hw_addr;wire [31:0] hw_data;
 bf_nb2_word_loader #(.BYTES(ROM_BYTES[25:0])) loader(.arst_n(arst_n),.bridge_clk(bridge_clk),.game_clk(game_clk),.sdram_settled(sdram_up),
 .mem_valid(mem_valid),.mem_ready(mem_ready),.mem_addr(mem_addr),.mem_data(mem_data),.mem_mask(mem_mask),
 .mem_rsp_valid(mem_rsp_valid),.mem_rsp_ready(mem_rsp_ready),.mem_rsp_error(mem_rsp_error),.initialized(loader_ready),
 .hw_valid(hw_valid),.hw_addr(hw_addr),.hw_data(hw_data),.hw_done(hw_done),.stream_done(stream_done));
 bf_pocket_pilot #(.PRIMARY_SLOT(16),.ADDR_W(26),.FIFO_WORDS(64),.MSB_FIRST(1),.EXPECTED_BYTES(ROM_BYTES),
 .EXPECTED_CRC32(ROM_CRC32),.WINDOW_BYTES(32'h04000000),.TRACE_POWER_ON_ENABLE(1),
 .LOAD_TIMEOUT_CYCLES(2100000000),.READY_TIMEOUT_CYCLES(74250000)) boot(
 .clk(bridge_clk),.rst(!bridge_rst_n),.memory_initialized(clocks_ready&&loader_ready),.abort_load(clock_fault),
 .bus_write(bw),.bus_addr(ba),.bus_wdata(bd),.bus_rdata(pilot_rdata),
 .slot_index(5'd0),.mem_valid(mem_valid),.mem_ready(mem_ready),.mem_addr(mem_addr),.mem_data(mem_data),.mem_mask(mem_mask),
 .mem_rsp_valid(mem_rsp_valid),.mem_rsp_ready(mem_rsp_ready),.mem_rsp_error(mem_rsp_error),
 .game_rst_n(game_rst_n),.image_ready(image_ready),.frame_start(1'b0),.raster_qualified(1'b0),
 .rgb_r(8'd0),.rgb_g(8'd0),.rgb_b(8'd0),.hs(1'b0),.vs(1'b0),.hblank(1'b1),.vblank(1'b1),
 .sample_valid(1'b0),.left(16'sd0),.right(16'sd0),.mute(1'b1),.safe_boundary(1'b0),
 .p1_valid(1'b0),.p2_valid(1'b0),.p1_host(16'd0),.p2_host(16'd0),
 .pause_requested(1'b0),.cfg_valid(1'b0),.cfg_dips(32'd0));

 // Core Settings menu: 0x50000000 service mode, 0x50000010 restart.
 reg set_service;reg restart_toggle;
 wire set_hit=ba[31:5]==27'h2800000;
 always @(posedge bridge_clk)begin
  if(!bridge_rst_n)begin set_service<=0;restart_toggle<=0;end
  else if(bw&&set_hit)case(ba[4:2])
   3'd0:set_service<=bd[0];
   3'd4:restart_toggle<=!restart_toggle;
   default:;
  endcase
 end
 assign bridge_rd_data=set_hit?{31'd0,set_service&&ba[4:2]==0}:pilot_rdata;
 (* async_reg="true" *) reg svc_meta,svc_sync;
 (* async_reg="true" *) reg [2:0] restart_sync;
 always @(posedge game_clk)begin
  if(!game_cold_n)begin svc_meta<=0;svc_sync<=0;restart_sync<=0;end
  else begin svc_meta<=set_service;svc_sync<=svc_meta;restart_sync<={restart_sync[1:0],restart_toggle};end
 end

 (* async_reg="true" *) reg [31:0] p1_meta,p1_sync,p2_meta,p2_sync;
 always @(posedge game_clk)begin
 if(!game_cold_n)begin p1_meta<=0;p1_sync<=0;p2_meta<=0;p2_sync<=0;end
 else begin p1_meta<=pad1_key;p1_sync<=p1_meta;p2_meta<=pad2_key;p2_sync<=p2_meta;end end
 wire [15:0] p1,p2;
 bf_portable_controls #(.FILTER_OPPOSITES(1)) controls_in(.clk(game_clk),.platform_rst(!game_run),
 .safe_boundary(1'b0),.p1_valid(p1_sync[31:28]>=1&&p1_sync[31:28]<=3),
 .p2_valid(p2_sync[31:28]>=2&&p2_sync[31:28]<=3),
 .p1_host(p1_sync[15:0]),.p2_host(p2_sync[15:0]),.pause_requested(1'b0),.cfg_valid(1'b0),.cfg_dips(32'd0),
 .p1_core(p1),.p2_core(p2),.pause_core(),.desired_dips(),.active_dips(),.settings_pending());
 // Pocket pad: 0 up,1 down,2 left,3 right,4 A,5 B,6 X,7 Y,14 Select,15 Start.
 // NB-2 order: 0 right,1 left,2 down,3 up,4-6 buttons 1-3,7 start,8 coin,9 service.
 function automatic [31:0] nb2_joy(input [15:0] p);
  nb2_joy={22'd0,1'b0,p[14],p[15],p[6]|p[7],p[5],p[4],p[0],p[1],p[2],p[3]};
 endfunction
 // Any host reset or menu restart holds the 68020, C75 and video; the ROM stays in SDRAM.
 reg [7:0] restart_hold;reg core_reset;
 always @(posedge game_clk)begin
  if(board_reset)begin restart_hold<=0;core_reset<=1;end
  else begin
   if(restart_sync[2]^restart_sync[1])restart_hold<=8'hff;else if(restart_hold!=0)restart_hold<=restart_hold-8'd1;
   core_reset<=!game_run||restart_hold!=0;
  end
 end
 wire ce_pixel,hs,vs,hblank,vblank;wire [7:0] red,green,blue;wire signed [15:0] pcm_raw_l,pcm_raw_r;
 wire dram_cs_unused;
 nb2_core #(.GAME(GAME)) board(.clk_sys(game_clk),.pll_locked(!board_reset),.reset_request(core_reset),
 .hw_valid(hw_valid),.hw_addr(hw_addr),.hw_data(hw_data),.hw_done(hw_done),.hw_finish(stream_done),.sdram_up(sdram_up),.rom_ok(),.load_error(),
 .joy0(nb2_joy(p1)),.joy1(nb2_joy(p2)),.joy2(32'd0),.joy3(32'd0),.sw_service(svc_sync),.pcache_bypass(1'b0),.osd_flip(1'b0),
 .SDRAM_DQ(dram_dq),.SDRAM_A(dram_a),.SDRAM_DQML(dram_dqm[0]),.SDRAM_DQMH(dram_dqm[1]),.SDRAM_BA(dram_ba),.SDRAM_nCS(dram_cs_unused),
 .SDRAM_nWE(dram_we_n),.SDRAM_nRAS(dram_ras_n),.SDRAM_nCAS(dram_cas_n),.SDRAM_CKE(dram_cke),.SDRAM_CLK(dram_clk),
 .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
 .ce_pix(ce_pixel),.r(red),.g(green),.b(blue),.hblank(hblank),.vblank(vblank),.hsync(hs),.vsync(vs),.hcount(),.vcount(),.line_end(),.frame_end(),
 .audio_l(pcm_raw_l),.audio_r(pcm_raw_r),.cpu_running(),.dbg_cpu_pc(),.dbg_c75_pc(),.dbg_unmap_reads(),.dbg_tile_under(),.dbg_roz_under(),.dbg_spr_drops(),.dbg_wram_sdram());

 reg prev_vs;always @(posedge game_clk)if(board_reset)prev_vs<=0;else if(ce_pixel)prev_vs<=vs;
 wire frame_start=ce_pixel&&vs&&!prev_vs&&vblank;
 wire native_ce,native_hs,native_vs,native_de,av_active,pcm_valid,sample_ce;
 wire [23:0] native_rgb;wire signed [15:0] pcm_l,pcm_r;
 bf_clock_enable #(.NUM(1),.DEN(2016)) pcm_rate(.clk(game_clk),.rst(!game_cold_n),.run(1'b1),.tick(sample_ce));
 bf_native_session_guard present(.clk(game_clk),.platform_rst(!game_cold_n),.game_rst_n(game_run),
 .frame_start(frame_start),.raster_qualified(game_run),.pixel_ce(ce_pixel),.r(red),.g(green),.b(blue),
 .hs(hs),.vs(vs),.hblank(hblank),.vblank(vblank),.sample_valid(sample_ce),.left(pcm_raw_l),.right(pcm_raw_r),.mute(!game_run),
 .safe_boundary(1'b0),.p1_valid(1'b0),.p2_valid(1'b0),.p1_host(16'd0),.p2_host(16'd0),.pause_requested(1'b0),
 .cfg_valid(1'b0),.cfg_dips(32'd0),.native_ce(native_ce),.native_rgb(native_rgb),.native_hs(native_hs),.native_vs(native_vs),
 .native_de(native_de),.pcm_valid(pcm_valid),.pcm_l(pcm_l),.pcm_r(pcm_r),.p1_core(),.p2_core(),.pause_core(),
 .desired_dips(),.active_dips(),.settings_pending(),.av_active(av_active),.waiting_frame());
 // One pixel is exactly sixteen game clocks and one pixel clock from the same PLL,
 // so a held pixel is sampled exactly once whatever the start-up phase.
 reg [26:0] hold,pix;
 always @(posedge game_clk)if(board_reset)hold<={24'd0,3'b000};else if(native_ce)hold<={native_rgb,native_hs,native_vs,native_de};
 always @(posedge pixel_clk)if(!pixel_cold_n)pix<={24'd0,3'b000};else pix<=hold;
 bf_pocket_video_emit #(.HS_ACTIVE_HIGH(1),.VS_ACTIVE_HIGH(1)) video(.clk(pixel_clk),.rst(!pixel_cold_n),.native_ce(1'b1),
 .native_rgb(pix[26:3]),.native_hs(pix[2]),.native_vs(pix[1]),.native_de(pix[0]),.vid_rgb(vid_rgb),.vid_hs(vid_hs),
 .vid_vs(vid_vs),.vid_de(vid_de),.vid_skip(vid_skip),.timing_fault(video_timing_fault),.timing_fault_code(),.frame_seen());
 wire dst_valid,dst_mute,dst_ready;wire signed [15:0] dst_l,dst_r;
 bf_pcm_cdc #(.FLUSH_ON_MUTE(1),.STARTUP_GUARD_CYCLES(3)) audio_cross(.arst_n(arst_n),
 .src_clk(game_clk),.src_valid(pcm_valid),.src_mute(!av_active),.src_left(pcm_l),.src_right(pcm_r),
 .src_accepted(),.src_overrun(pcm_overrun),.dst_clk(audio_mclk),.dst_ready(dst_ready),.dst_valid(dst_valid),
 .dst_mute(dst_mute),.dst_left(dst_l),.dst_right(dst_r));
 bf_i2s_tx i2s(.mclk(audio_mclk),.rst(!audio_cold_n),.sample_valid(dst_valid),
 .pcm_l(dst_mute?16'sd0:dst_l),.pcm_r(dst_mute?16'sd0:dst_r),.sample_ready(dst_ready),
 .aud_dac(aud_dac),.aud_lrck(aud_lrck),.debug_sclk(),.underrun(),.sample_missed());
endmodule
