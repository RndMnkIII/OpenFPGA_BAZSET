// Game-specific Pocket guest. Uses frozen BAZFRAME boot, reset, CDC, AV and control services.
// 74.25 MHz APF bridge, 49.152 MHz game/video, 12.288 MHz audio clocks supplied by shell.
module bf_pacman_pocket_guest_p002(
 input wire arst_n,bridge_clk,game_clk,game_clk_90,audio_mclk,
 input wire game_pll_locked,audio_pll_locked,bridge_wr,bridge_rd,
 input wire [31:0] bridge_addr,bridge_wr_data,pad1_key,pad2_key,
 output wire [31:0] bridge_rd_data,output wire bridge_endian_little,
 output wire [23:0] vid_rgb,output wire vid_hs,vid_vs,vid_de,vid_skip,
 output wire video_rgb_clock,video_rgb_clock_90,aud_mclk,aud_dac,aud_lrck,
 output wire clocks_ready,clock_fault,game_rst_n,image_ready,
 output wire video_timing_fault,pcm_overrun
);
 assign video_rgb_clock=game_clk;assign video_rgb_clock_90=game_clk_90;
 assign aud_mclk=audio_mclk;assign bridge_endian_little=0;
 wire bridge_rst_n,game_cold_n,audio_cold_n,game_run;
 bf_reset_sync br(.clk(bridge_clk),.arst_n(arst_n),.rst_n(bridge_rst_n));
 bf_reset_sync gr(.clk(game_clk),.arst_n(arst_n),.rst_n(game_cold_n));
 bf_reset_sync ar(.clk(audio_mclk),.arst_n(arst_n),.rst_n(audio_cold_n));
 bf_board_clock_guard clocks(.bridge_clk(bridge_clk),.rst(!bridge_rst_n),
 .video_pll_locked(game_pll_locked),.audio_pll_locked(audio_pll_locked),
 .video_locked_sync(),.audio_locked_sync(),.clocks_ready(clocks_ready),.clock_fault(clock_fault));
 bf_reset_sync run_release(.clk(game_clk),.arst_n(arst_n&&game_rst_n&&!clock_fault),.rst_n(game_run));
 wire loader_ready,mem_valid,mem_ready,mem_rsp_valid,mem_rsp_ready,mem_rsp_error;
 wire [17:0] mem_addr,load_addr;wire [31:0] mem_data;wire [3:0] mem_mask;wire load_we;wire [7:0] load_data;
 bf_pacman_word_loader_p002 loader(.arst_n(arst_n),.bridge_clk(bridge_clk),.game_clk(game_clk),.game_run(game_run),
 .mem_valid(mem_valid),.mem_ready(mem_ready),.mem_addr(mem_addr),.mem_data(mem_data),.mem_mask(mem_mask),
 .mem_rsp_valid(mem_rsp_valid),.mem_rsp_ready(mem_rsp_ready),.mem_rsp_error(mem_rsp_error),
 .initialized(loader_ready),.load_we(load_we),.load_addr(load_addr),.load_data(load_data));
 bf_pocket_pilot #(.PRIMARY_SLOT(16),.ADDR_W(18),.FIFO_WORDS(16),.MSB_FIRST(1),.EXPECTED_BYTES(147712),
 .EXPECTED_CRC32(32'h00000000),.WINDOW_BYTES(32'h00040000),.TRACE_POWER_ON_ENABLE(1),
 .LOAD_TIMEOUT_CYCLES(742500000),.READY_TIMEOUT_CYCLES(74250000)) boot(
 .clk(bridge_clk),.rst(!bridge_rst_n),.memory_initialized(clocks_ready&&loader_ready),.abort_load(clock_fault),
 .bus_write(bridge_wr),.bus_addr(bridge_addr),.bus_wdata(bridge_wr_data),.bus_rdata(bridge_rd_data),
 .slot_index(5'd0),.mem_valid(mem_valid),.mem_ready(mem_ready),.mem_addr(mem_addr),.mem_data(mem_data),.mem_mask(mem_mask),
 .mem_rsp_valid(mem_rsp_valid),.mem_rsp_ready(mem_rsp_ready),.mem_rsp_error(mem_rsp_error),
 .game_rst_n(game_rst_n),.image_ready(image_ready),.frame_start(1'b0),.raster_qualified(1'b0),
 .rgb_r(8'd0),.rgb_g(8'd0),.rgb_b(8'd0),.hs(1'b0),.vs(1'b0),.hblank(1'b1),.vblank(1'b1),
 .sample_valid(1'b0),.left(16'sd0),.right(16'sd0),.mute(1'b1),.safe_boundary(1'b0),
 .p1_valid(1'b0),.p2_valid(1'b0),.p1_host(16'd0),.p2_host(16'd0),
 .pause_requested(1'b0),.cfg_valid(1'b0),.cfg_dips(32'd0));
 // Synchronize independent button levels. Control assignment is experimental until Pocket test.
 (* async_reg="true" *) reg [31:0] p1_meta,p1_sync,p2_meta,p2_sync;
 always @(posedge game_clk)begin
 if(!game_cold_n)begin p1_meta<=0;p1_sync<=0;p2_meta<=0;p2_sync<=0;end
 else begin p1_meta<=pad1_key;p1_sync<=p1_meta;p2_meta<=pad2_key;p2_sync<=p2_meta;end end
 wire [15:0] p1,p2;wire paused;
 bf_portable_controls #(.FILTER_OPPOSITES(1)) controls(.clk(game_clk),.platform_rst(!game_run),
 .safe_boundary(1'b0),.p1_valid(p1_sync[31:28]>=1&&p1_sync[31:28]<=3),
 .p2_valid(p2_sync[31:28]>=2&&p2_sync[31:28]<=3),
 .p1_host(p1_sync[15:0]),.p2_host(p2_sync[15:0]),.pause_requested(1'b0),.cfg_valid(1'b0),.cfg_dips(32'd0),
 .p1_core(p1),.p2_core(p2),.pause_core(paused),.desired_dips(),.active_dips(),.settings_pending());
 wire [7:0] red,green,blue;wire hs,vs,hblank,vblank,pixel_ce;wire signed [15:0] pcm;
 wire [1:0] screen_rot;
 bf_pacman_multi_game_p005 game(.clk(game_clk),.reset(!game_run),.load_we(load_we),.load_addr(load_addr),
 .load_data(load_data),.pad1(p1),.pad2(p2),.pause(paused),.screen_rot(screen_rot),
 .red(red),.green(green),.blue(blue),.hs(hs),.vs(vs),.hblank(hblank),.vblank(vblank),.pixel_ce(pixel_ce),.audio(pcm));
 // Delay horizontal sync by a pixel to avoid simultaneous native HS/VS edges on the APF bus.
 reg hs_d,prev_vs;
 always @(posedge game_clk)begin
 if(!game_run)begin hs_d<=0;prev_vs<=0;end
 else if(pixel_ce)begin hs_d<=hs;prev_vs<=vs;end end
 wire frame_start=pixel_ce&&vs&&!prev_vs&&vblank;
 wire native_ce,native_hs,native_vs,native_de,av_active,pcm_valid;
 wire [23:0] native_rgb;wire signed [15:0] pcm_l,pcm_r;wire sample_ce;
 bf_clock_enable #(.NUM(1),.DEN(1024)) pcm_rate(.clk(game_clk),.rst(!game_cold_n),.run(1'b1),.tick(sample_ce));
 bf_native_session_guard present(.clk(game_clk),.platform_rst(!game_cold_n),.game_rst_n(game_run),
 .frame_start(frame_start),.raster_qualified(game_run),.pixel_ce(pixel_ce),.r(red),.g(green),.b(blue),
 .hs(hs_d),.vs(vs),.hblank(hblank),.vblank(vblank),.sample_valid(sample_ce),.left(pcm),.right(pcm),.mute(!game_run),
 .safe_boundary(1'b0),.p1_valid(1'b0),.p2_valid(1'b0),.p1_host(16'd0),.p2_host(16'd0),.pause_requested(1'b0),
 .cfg_valid(1'b0),.cfg_dips(32'd0),.native_ce(native_ce),.native_rgb(native_rgb),.native_hs(native_hs),.native_vs(native_vs),
 .native_de(native_de),.pcm_valid(pcm_valid),.pcm_l(pcm_l),.pcm_r(pcm_r),.p1_core(),.p2_core(),.pause_core(),
 .desired_dips(),.active_dips(),.settings_pending(),.av_active(av_active),.waiting_frame());
 wire [23:0] emit_rgb;
 bf_pocket_video_emit video(.clk(game_clk),.rst(!game_run),.native_ce(native_ce),.native_rgb(native_rgb),
 .native_hs(native_hs),.native_vs(native_vs),.native_de(native_de),.vid_rgb(emit_rgb),.vid_hs(vid_hs),
 .vid_vs(vid_vs),.vid_de(vid_de),.vid_skip(vid_skip),.timing_fault(video_timing_fault),.timing_fault_code(),.frame_seen());
 wire dst_valid,dst_mute,dst_ready;wire signed [15:0] dst_l,dst_r;
 bf_pcm_cdc #(.FLUSH_ON_MUTE(1),.STARTUP_GUARD_CYCLES(3)) audio_cross(.arst_n(arst_n),
 .src_clk(game_clk),.src_valid(pcm_valid),.src_mute(!av_active),.src_left(pcm_l),.src_right(pcm_r),
 .src_accepted(),.src_overrun(pcm_overrun),.dst_clk(audio_mclk),.dst_ready(dst_ready),.dst_valid(dst_valid),
 .dst_mute(dst_mute),.dst_left(dst_l),.dst_right(dst_r));
 bf_i2s_tx i2s(.mclk(audio_mclk),.rst(!audio_cold_n),.sample_valid(dst_valid),
 .pcm_l(dst_mute?16'sd0:dst_l),.pcm_r(dst_mute?16'sd0:dst_r),.sample_ready(dst_ready),
 .aud_dac(aud_dac),.aud_lrck(aud_lrck),.debug_sclk(),.underrun(),.sample_missed());
 // APF "set scaler slot" word, sent once on the first blank pixel after each line.
 reg de_d;
 always @(posedge game_clk)begin if(!game_run)de_d<=0;else if(!vid_skip)de_d<=vid_de;end
 assign vid_rgb=(de_d&&!vid_de)?{9'd0,screen_rot,13'd0}:emit_rgb;
endmodule
