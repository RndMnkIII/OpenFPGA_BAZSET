// Diver Boy Pocket guest: C194 arcade board on BAZFRAME boot, reset, CDC and AV services.
// 74.25 MHz bridge, 62.916667 MHz game/SDRAM, game/8 pixel bus, 12.288 MHz audio.
module bf_diverboy_guest(
 input wire arst_n,bridge_clk,game_clk,pixel_clk,pixel_clk_90,audio_mclk,
 input wire game_pll_locked,audio_pll_locked,bridge_wr,bridge_rd,
 input wire [31:0] bridge_addr,bridge_wr_data,pad1_key,pad2_key,
 output wire [31:0] bridge_rd_data,output wire bridge_endian_little,
 output wire [23:0] vid_rgb,output wire vid_hs,vid_vs,vid_de,vid_skip,
 output wire video_rgb_clock,video_rgb_clock_90,aud_mclk,aud_dac,aud_lrck,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,dram_dqm,
 output wire dram_cke,dram_ras_n,dram_cas_n,dram_we_n,inout wire [15:0] dram_dq,
 output wire clocks_ready,clock_fault,game_rst_n,image_ready,
 output wire video_timing_fault,pcm_overrun
);
 // Set from the released ROM image, never from host-written metadata.
 parameter [31:0] ROM_CRC32=32'h4caa584d;
 assign video_rgb_clock=pixel_clk;assign video_rgb_clock_90=pixel_clk_90;
 assign aud_mclk=audio_mclk;assign bridge_endian_little=0;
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
 // 16384 game clocks (260 us) covers the SDRAM power-up wait, refreshes and mode registers.
 reg [14:0] settle;
 always @(posedge game_clk)if(board_reset)settle<=0;else if(!settle[14])settle<=settle+1'b1;

 wire loader_ready,mem_valid,mem_ready,mem_rsp_valid,mem_rsp_ready,mem_rsp_error;
 wire [21:0] mem_addr;wire [31:0] mem_data,pilot_rdata;wire [3:0] mem_mask;
 wire host_start,host_finish,host_valid,host_ready;wire [21:0] host_addr;wire [15:0] host_data;
 bf_diverboy_word_loader loader(.arst_n(arst_n),.bridge_clk(bridge_clk),.game_clk(game_clk),.sdram_settled(settle[14]),
 .mem_valid(mem_valid),.mem_ready(mem_ready),.mem_addr(mem_addr),.mem_data(mem_data),.mem_mask(mem_mask),
 .mem_rsp_valid(mem_rsp_valid),.mem_rsp_ready(mem_rsp_ready),.mem_rsp_error(mem_rsp_error),.initialized(loader_ready),
 .host_start(host_start),.host_finish(host_finish),.host_valid(host_valid),.host_addr(host_addr),.host_data(host_data),
 .host_ready(host_ready),.stream_done());
 bf_pocket_pilot #(.ADDR_W(22),.FIFO_WORDS(64),.MSB_FIRST(1),.EXPECTED_BYTES(32'h00268000),
 .EXPECTED_CRC32(ROM_CRC32),.WINDOW_BYTES(32'h00400000),.TRACE_POWER_ON_ENABLE(1),
 .LOAD_TIMEOUT_CYCLES(742500000),.READY_TIMEOUT_CYCLES(74250000)) boot(
 .clk(bridge_clk),.rst(!bridge_rst_n),.memory_initialized(clocks_ready&&loader_ready),.abort_load(clock_fault),
 .bus_write(bridge_wr),.bus_addr(bridge_addr),.bus_wdata(bridge_wr_data),.bus_rdata(pilot_rdata),
 .slot_index(5'd0),.mem_valid(mem_valid),.mem_ready(mem_ready),.mem_addr(mem_addr),.mem_data(mem_data),.mem_mask(mem_mask),
 .mem_rsp_valid(mem_rsp_valid),.mem_rsp_ready(mem_rsp_ready),.mem_rsp_error(mem_rsp_error),
 .game_rst_n(game_rst_n),.image_ready(image_ready),.frame_start(1'b0),.raster_qualified(1'b0),
 .rgb_r(8'd0),.rgb_g(8'd0),.rgb_b(8'd0),.hs(1'b0),.vs(1'b0),.hblank(1'b1),.vblank(1'b1),
 .sample_valid(1'b0),.left(16'sd0),.right(16'sd0),.mute(1'b1),.safe_boundary(1'b0),
 .p1_valid(1'b0),.p2_valid(1'b0),.p1_host(16'd0),.p2_host(16'd0),
 .pause_requested(1'b0),.cfg_valid(1'b0),.cfg_dips(32'd0));

 // Core Settings menu: one word per switch at 0x50000000..0x5000000C, restart at 0x50000010.
 reg [2:0] set_coin;reg set_lives;reg [1:0] set_diff;reg set_free;reg restart_toggle;
 wire set_hit=bridge_addr[31:5]==27'h2800000;
 always @(posedge bridge_clk)begin
  if(!bridge_rst_n)begin set_coin<=0;set_lives<=1;set_diff<=1;set_free<=0;restart_toggle<=0;end
  else if(bridge_wr&&set_hit)case(bridge_addr[4:2])
   3'd0:set_coin<=bridge_wr_data[2:0];
   3'd1:set_lives<=bridge_wr_data[0];
   3'd2:set_diff<=bridge_wr_data[1:0];
   3'd3:set_free<=bridge_wr_data[0];
   3'd4:restart_toggle<=!restart_toggle;
   default:;
  endcase
 end
 reg [31:0] set_rdata;
 always @*case(bridge_addr[4:2])
  3'd0:set_rdata={29'd0,set_coin};3'd1:set_rdata={31'd0,set_lives};
  3'd2:set_rdata={30'd0,set_diff};3'd3:set_rdata={31'd0,set_free};default:set_rdata=0;
 endcase
 assign bridge_rd_data=set_hit?set_rdata:pilot_rdata;
 (* async_reg="true" *) reg [7:0] dip_meta,dip_sync;
 (* async_reg="true" *) reg [2:0] restart_sync;
 always @(posedge game_clk)begin
  if(!game_cold_n)begin dip_meta<=8'hb8;dip_sync<=8'hb8;restart_sync<=0;end
  else begin dip_meta<={!set_free,set_diff,1'b1,set_lives,set_coin};dip_sync<=dip_meta;restart_sync<={restart_sync[1:0],restart_toggle};end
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
 // Pocket pad: 0 up,1 down,2 left,3 right,4 A,5 B,14 Select,15 Start.
 // C194 mapper: 0 right,1 left,2 down,3 up,4 dive,5 alt,6 start,7 coin.
 wire [31:0] joy1={24'd0,p1[14],p1[15],p1[5],p1[4],p1[0],p1[1],p1[2],p1[3]};
 wire [31:0] joy2={24'd0,p2[14],p2[15],p2[5],p2[4],p2[0],p2[1],p2[2],p2[3]};
 wire [15:0] controls,dips,coins;
 arcade_input_mapper input_map(.clk(game_clk),.reset(board_reset),.joy1(joy1),.joy2(joy2),
 .dip_write(1'b1),.dip_data(dip_sync),.controls(controls),.dips(dips),.coins(coins));

 // The board accepts one download per power-up and must not see its start-up
 // hold return, so later host resets use its own in-game reset instead.
 reg released,run_d,game_reset_request;
 always @(posedge game_clk)begin
  if(board_reset)begin released<=0;run_d<=0;game_reset_request<=0;end
  else begin
   if(game_run)released<=1;
   run_d<=game_run;
   game_reset_request<=(released&&game_run!=run_d)||(restart_sync[2]^restart_sync[1]);
  end
 end
 wire ce_pixel,hs,vs,de,hblank,vblank;wire [7:0] red,green,blue;wire signed [15:0] pcm;
 wire dram_cs_unused;
 arcade_board board(.sys_clk(game_clk),.sys_reset(board_reset),.fast_clk(game_clk),.fast_reset(board_reset),
 .game_reset_request(game_reset_request),.host_start(host_start),.host_finish(host_finish),.host_valid(host_valid),
 .host_addr(host_addr),.host_data(host_data),.startup_hold(!released),.host_ready(host_ready),
 .boot_active(),.boot_loaded(),.boot_error(),.ram_initialized(),.run_enabled(),.reload_rejected(),
 .controls(controls),.dips(dips),.coins(coins),.pause_request(1'b0),.fixed_60(1'b0),.hpos(4'd0),.vpos(4'd0),
 .ce_pixel(ce_pixel),.hsync(hs),.vsync(vs),.de(de),.hblank(hblank),.vblank_out(vblank),.video_x(),.video_y(),
 .red(red),.green(green),.blue(blue),.audio_sample(pcm),.audio_valid(),.line_underflow(),.audio_overrun(),.fast_fault(),
 .sdram_a(dram_a),.sdram_ba(dram_ba),.sdram_dqm(dram_dqm),.sdram_cke(dram_cke),.sdram_cs_n(dram_cs_unused),
 .sdram_ras_n(dram_ras_n),.sdram_cas_n(dram_cas_n),.sdram_we_n(dram_we_n),.sdram_dq(dram_dq));

 reg prev_vs;always @(posedge game_clk)if(board_reset)prev_vs<=1;else if(ce_pixel)prev_vs<=vs;
 wire frame_start=ce_pixel&&!vs&&prev_vs&&vblank;
 wire native_ce,native_hs,native_vs,native_de,av_active,pcm_valid,sample_ce;
 wire [23:0] native_rgb;wire signed [15:0] pcm_l,pcm_r;
 bf_clock_enable #(.NUM(72),.DEN(94375)) pcm_rate(.clk(game_clk),.rst(!game_cold_n),.run(1'b1),.tick(sample_ce));
 bf_native_session_guard present(.clk(game_clk),.platform_rst(!game_cold_n),.game_rst_n(game_run),
 .frame_start(frame_start),.raster_qualified(game_run),.pixel_ce(ce_pixel),.r(red),.g(green),.b(blue),
 .hs(hs),.vs(vs),.hblank(hblank),.vblank(vblank),.sample_valid(sample_ce),.left(pcm),.right(pcm),.mute(!game_run),
 .safe_boundary(1'b0),.p1_valid(1'b0),.p2_valid(1'b0),.p1_host(16'd0),.p2_host(16'd0),.pause_requested(1'b0),
 .cfg_valid(1'b0),.cfg_dips(32'd0),.native_ce(native_ce),.native_rgb(native_rgb),.native_hs(native_hs),.native_vs(native_vs),
 .native_de(native_de),.pcm_valid(pcm_valid),.pcm_l(pcm_l),.pcm_r(pcm_r),.p1_core(),.p2_core(),.pause_core(),
 .desired_dips(),.active_dips(),.settings_pending(),.av_active(av_active),.waiting_frame());
 // One pixel is exactly eight game clocks and one pixel clock from the same PLL,
 // so a held pixel is sampled exactly once whatever the start-up phase.
 reg [26:0] hold,pix;
 always @(posedge game_clk)if(board_reset)hold<={24'd0,3'b110};else if(native_ce)hold<={native_rgb,native_hs,native_vs,native_de};
 always @(posedge pixel_clk)if(!pixel_cold_n)pix<={24'd0,3'b110};else pix<=hold;
 bf_pocket_video_emit #(.HS_ACTIVE_HIGH(0),.VS_ACTIVE_HIGH(0)) video(.clk(pixel_clk),.rst(!pixel_cold_n),.native_ce(1'b1),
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
