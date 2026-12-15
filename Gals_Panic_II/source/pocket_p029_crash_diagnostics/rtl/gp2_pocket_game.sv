// Generated P001 native game boundary. NOT an APF top or qualified memory PHY.
`default_nettype none
module gp2_pocket_game(
 input wire clk_sys, clk_sdram, pll_locked, RESET,
 input wire [127:0] hps_status_raw,
 input wire [1:0] buttons,
 input wire [15:0] joystick_0, joystick_1, joystick_2,
 input wire ioctl_download, ioctl_wr, ioctl_upload,
 input wire [15:0] ioctl_index, ioctl_dout,
 input wire [26:0] ioctl_addr,
 output wire ioctl_wait,
 output wire [15:0] ioctl_din,
 output wire save_request, game_ready, rom_loaded, load_error, host_ready,
 output wire SDRAM_CKE, SDRAM_nCS, SDRAM_nRAS, SDRAM_nCAS, SDRAM_nWE,
 output wire [1:0] SDRAM_BA,
 output wire [12:0] SDRAM_A,
 output wire SDRAM_DQMH, SDRAM_DQML,
 input wire [15:0] SDRAM_DQ_IN,
 output wire [15:0] SDRAM_DQ_OUT,
 output wire SDRAM_DQ_OE,
 output wire video_ce, video_hs, video_vs, video_de,
 output wire [23:0] video_rgb,
 output wire [15:0] AUDIO_L, AUDIO_R,
 output wire [191:0] diag_sys_payload
);
// U1881 B20: physical reset epoch is CLOCKED through the actual fast controller.
// Raw PLL lock is not a safe synchronous controller-reset release.
wire u1881_controller_rst_n,u1881_owner_epoch_invalidated;
wire u1881_sdram_raw_ready;
gp2_sdram_reset_epoch_b20 u1881_RESET_EPOCH(
 .clk_sdram(clk_sdram),.pll_locked(pll_locked),
 .controller_rst_n(u1881_controller_rst_n),
 .owner_epoch_invalidated(u1881_owner_epoch_invalidated));
// B01 hides retired developer status bits even in old saved MiSTer configs.
// Preserve status59 Save Highscores, status63 Adult DIP and normal gameplay.
// Host status supplied by platform adapter.
localparam [63:0] B01_DEBUG_MASK =
 (64'h1<<4)|(64'h1<<52)|(64'h1<<55)|(64'h1<<60)|(64'h1<<61);
wire [63:0] status=hps_status_raw[63:0] & ~B01_DEBUG_MASK;
// Host transfer and inputs supplied by platform adapter.
wire clean_visible,clean_yes,clean_hold,clean_we,clean_save; wire [5:0] clean_addr; wire [2:0] clean_state;
wire [5:0] backup_addr=clean_we?clean_addr:ioctl_addr[6:1];
wire [15:0] backup_q;wire backup_dirty,backup_busy;
wire [15:0] u19_tier_backup_q;
// U869 PRIVATE GP2-only 128-byte HPS EEPROM restore. Never write other games.
wire u869_gp2_hps_we=uni_gp_active&&ioctl_download&&ioctl_wr&&
  (ioctl_index[7:0]==8'd2)&&ioctl_addr<128;

wire u19_tier_backup_dirty;
wire [15:0] u30_calc3_hps_q,u30_calc3_eeprom_q;
wire u30_calc3_dirty;
wire u30_calc3_host_we=u25_calc3_candidate&&ioctl_download&&ioctl_wr&&
  (ioctl_index[7:0]==8'd2)&&ioctl_addr<128;
wire [5:0] u30_cmd_eeprom_addr;
wire u30_cmd_eeprom_rd;
reg backup_save_req,backup_dirty_clr,upload_d;
wire backup_we=uni_family_active&&(clean_we||
 (ioctl_download&&ioctl_wr&&(ioctl_index[7:0]==8'd2)&&ioctl_addr<128&&!clean_hold));
wire u19_tier_backup_we=uni_tier_active&&ioctl_download&&ioctl_wr&&
 (ioctl_index[7:0]==8'd2)&&ioctl_addr<128;
wire [15:0] backup_data=clean_we?16'hffff:ioctl_dout;
wire hs_upload_req,hs_busy,hs_restored,hs_req,hs_hi,hs_lo,hs_grant;
wire [14:0] hs_addr;wire [7:0] hs_data;wire [15:0] hs_q,hs_host_q;
wire nv_download=ioctl_download&&ioctl_index[7:0]==8'd2;
wire nv_upload=ioctl_upload&&ioctl_index[7:0]==8'd2;
assign ioctl_din=ioctl_upload?
 (ioctl_addr<128?(uni_gp_active?u863_gp2_eeprom_bk_q:(uni_tier_active?u19_tier_backup_q:(u25_calc3_candidate?u30_calc3_hps_q:backup_q))):
    uni_family_active?hs_host_q:16'd0):16'd0;
wire gp2_eeprom_save_req,gp2_eeprom_saved_upload,gp2_eeprom_failed_upload;
gp2_eeprom_manual_save_m363 u_m363_manual_GP2_HPS_93C46(
 .clk(clk_sys),.reset(rst_por),.active(uni_gp_active && !clean_hold),
 .frame_tick(frame_tick),.save_button(status[59]),.hps_index2_upload(nv_upload),
 .hps_auto_pending(backup_save_req || nv_upload || backup_busy || u863_gp2_eeprom_dirty),
 .hps_upload_stale(u863_gp2_hps_upload_stale),
 .request(gp2_eeprom_save_req),.completed(gp2_eeprom_saved_upload),.refused(gp2_eeprom_failed_upload));
wire hs_saved,hs_refused;
kaneko_family_hiscore u_hiscore(.clk(clk_sys),.reset(rst_sys|~game_ready|~u08_vmem_ready|uni_gp_active),.erase(clean_hold),.game_id(game_id),.save_req(status[59] && !uni_gp_active),
 .download(nv_download&&!clean_hold),.upload(nv_upload),.host_we(ioctl_wr),.host_addr(ioctl_addr),.host_data(ioctl_dout),.host_q(hs_host_q),
 .upload_req(hs_upload_req),.busy(hs_busy),.restored(hs_restored),.saved(hs_saved),.refused(hs_refused),
 .ram_req(hs_req),.ram_addr(hs_addr),.ram_data(hs_data),.ram_hi(hs_hi),.ram_lo(hs_lo),.ram_grant(hs_grant),.ram_q(hs_q));
reg [27:0] score_notice_timer=0;reg [1:0] score_notice=0;
always @(posedge clk_sys)begin
 if(uni_gp_active ? u654_gp2_reset : rst_sys)begin score_notice_timer<=0;score_notice<=0;end
 else if(hs_saved||hs_refused||gp2_eeprom_saved_upload||gp2_eeprom_failed_upload)begin score_notice_timer<=28'd144000000;score_notice<=(hs_saved||gp2_eeprom_saved_upload)?2'd1:2'd2;end
 else if(score_notice_timer!=0)score_notice_timer<=score_notice_timer-1'b1;
 else score_notice<=0;
end
always @(posedge clk_sys)begin upload_d<=nv_upload;backup_dirty_clr<=0;if(rst_por)begin backup_save_req<=0;backup_dirty_clr<=0;end else if(uni_gp_active&&gp2_eeprom_failed_upload&&!nv_upload)begin backup_save_req<=0;end else if(((((uni_family_active&&backup_dirty)||(uni_tier_active&&u19_tier_backup_dirty)||(u25_calc3_candidate&&u30_calc3_dirty)||(uni_gp_active&&u863_gp2_eeprom_dirty&&!backup_dirty_clr))&&!hs_busy&&!clean_hold)||hs_upload_req||clean_save||gp2_eeprom_save_req)&&!backup_busy&&!backup_save_req)begin backup_save_req<=1;backup_dirty_clr<=!uni_gp_active;end else if(upload_d&&!nv_upload)begin backup_save_req<=0;backup_dirty_clr<=uni_gp_active;end end
assign save_request=backup_save_req;
// B21: the post-lock reset window is real physical clock time.
 // All preexisting rst_por consumers now sample at least six sys edges
 // of synchronous reset after the PLL becomes stable.
 // R58: deassert each SYS48 consumer reset only after controller readiness
 // crosses from the 96MHz PLL domain through 3 SYS48 flip-flops.
 // Raw controller reset remains on the 96MHz SDRAM/x2 modules only.
 // PLL unlock asynchronously asserts the 48MHz reset even if clocks stop.
 reg [2:0] uR58_sys48_released=3'b000;
 always @(posedge clk_sys or negedge pll_locked) begin
  if (!pll_locked) uR58_sys48_released <= 3'b000;
  else uR58_sys48_released <= {uR58_sys48_released[1:0],u1881_controller_rst_n};
 end
 wire rst_por=~uR58_sys48_released[2];
 // M2559: keep fast-domain reset proofs at the SYS48 boundary.
 // The controller and x2 remain on their original fast reset.
 reg [1:0] gp2_sys_epoch_pipe=2'b0;
 reg [1:0] gp2_sys_ready_pipe=2'b0;
 always @(posedge clk_sys or negedge pll_locked)begin
  if(!pll_locked)begin gp2_sys_epoch_pipe<=0;gp2_sys_ready_pipe<=0;end
  else begin
   gp2_sys_epoch_pipe<={gp2_sys_epoch_pipe[0],u1881_owner_epoch_invalidated};
   gp2_sys_ready_pipe<={gp2_sys_ready_pipe[0],u1881_sdram_raw_ready};
  end
 end
 wire gp2_sys_epoch_invalidated=gp2_sys_epoch_pipe[1];
 wire gp2_sys_controller_released=~rst_por;
 wire gp2_sys_mem_ready=gp2_sys_controller_released&&gp2_sys_ready_pipe[1];

// One identifier for 19 board/revision profiles. The six existing Family
// modes are the only IMPLEMENTED backends in U05; every other game ID holds
// its CPU, audio and graphics path in reset (never pretends to boot).
wire [7:0] uni_game_id;
wire uni_valid,uni_marker_seen,uni_invalid_marker,uni_legacy_seen;
// rom_loaded exported.
wire [26:0] unified_required_rom_bytes;
wire [26:0] gp2_qualified_rom_bytes;
wire [15:0] gp2_normalized_rom_index;
wire gp2_compact_mode,gp2_compact_descriptor_error;
wire [1:0] gp2_compact_variant;
gp2_compact_transport_index u_compact_index(
 .clk(clk_sys),.reset(rst_por),.download(ioctl_download),.wr(ioctl_wr),
 .raw_index(ioctl_index),.header_valid(uni_valid),.header_game(uni_game_id),
 .header_bytes(unified_required_rom_bytes),.normalized_index(gp2_normalized_rom_index),
 .compact_mode(gp2_compact_mode),.compact_variant(gp2_compact_variant),
 .qualified_bytes(gp2_qualified_rom_bytes),.descriptor_error(gp2_compact_descriptor_error));
gp2_m1415_header_epoch u_one_mra_mode_selector(
 .clk(clk_sys),.reset(rst_por),.ioctl_download(ioctl_download),.ioctl_wr(ioctl_wr),
 .ioctl_index(gp2_normalized_rom_index),.ioctl_addr(ioctl_addr),.ioctl_dout(ioctl_dout),
 .rom_loaded(rom_loaded),.game_id(uni_game_id),.game_valid(uni_valid),
 .marker_seen(uni_marker_seen),.invalid_marker(uni_invalid_marker),
 .legacy_family_signature_seen(uni_legacy_seen),.expected_rom_bytes(unified_required_rom_bytes));
wire uni_family_active=1'b0; // GP2 U1570 PRIVATE ONLY
wire uni_tier_active=1'b0; // GP2 U1570 PRIVATE ONLY
// U644 BW002 one 12MHz 68000; GP2 remains dual-CPU gated separately.
wire uni_bw_active=1'b0; // GP2 U1570 PRIVATE ONLY
wire uni_gp_active=uni_valid && (uni_game_id==8'h40||uni_game_id==8'h41||uni_game_id==8'h42);
wire gp2_quiz_profile=uni_valid&&uni_game_id==8'h42;
wire gp2_special_profile=uni_valid&&uni_game_id==8'h41;
// M2628: isolate the long loader index -> palette -> photo blend path.
// The original immediate game_ready/reset/commit gates are NOT delayed.
// The profile settles during the reset/training interval, before pixels run.
(* preserve *) reg gp2_render_special_q=1'b0;
always @(posedge clk_sys) begin
 if(rst_por) gp2_render_special_q<=1'b0;
 else gp2_render_special_q<=gp2_special_profile;
end
wire [8:0] gp2_field_origin=gp2_special_profile?9'd32:9'd48;
wire gp2_se_capture_allowed;
wire [23:0] gp2_se_expected_param;
// B02 forward source: priority boost for actual GP2 BG15 scanline fetch.
wire gp2_native_bg15_sdram_deadline;
wire [2:0] game_id =
    uni_game_id==8'h31 ? 3'd0 : // Blood Warrior
    uni_game_id==8'h32 ? 3'd1 : // 1000 Miglia
    uni_game_id==8'h33 ? 3'd2 : // Evolution
    uni_game_id==8'h34 ? 3'd3 : // GTMR USA
    uni_game_id==8'h35 ? 3'd4 : // GTMR2
    uni_game_id==8'h30 ? 3'd5 : 3'd0; // Bonk or safe-reset placeholder
wire family_signature_seen=uni_legacy_seen;
wire family_marker_seen=uni_marker_seen;
reg [2:0] game_id_d=3'd0;
always @(posedge clk_sys) game_id_d<=game_id;
wire rst_sys=rst_por|RESET|status[12]|buttons[1]|(game_id!=game_id_d)|clean_hold|!uni_family_active;
kaneko_family_beta_reset u_beta_reset(.clk(clk_sys),.rst(rst_por|RESET|status[12]|(game_id!=game_id_d)),.trigger(status[60]),
 .left(joystick_0[1]),.right(joystick_0[0]),.confirm(joystick_0[4]),.upload(nv_upload),.busy(backup_busy|nv_upload|backup_save_req),
 .visible(clean_visible),.hold_reset(clean_hold),.write_word(clean_we),.save_request(clean_save),.address(clean_addr),.state_o(clean_state),.yes_selected(clean_yes));
localparam integer SDR_COL=10,SDR_AW=25,NPORTS=10;
// U644 isolated BW002 CPU bus backend; ROM uses the EXISTING CPU SDRAM slot.
wire u644_bw_rom_req,u644_bw_dtack_n,u644_bw_unmapped;
wire [SDR_AW:1] u644_bw_rom_addr;
wire [15:0] u644_bw_rdata,u644_bw_bus_cs;
wire [14:0] u644_bw_wram_addr;
wire [15:0] u644_bw_wram_din;
wire u644_bw_wram_hi,u644_bw_wram_lo;
wire [23:1] u644_bw_bad_addr;
wire [2:0] u644_bw_ipl_n;
wire u644_bw_vpa_n;
wire mem_ready,ldr_wr_req,ldr_wr_ack;
// All game/video/ROM readiness stays low until physical controller reset
// has been sampled and released. No false 1-cycle stale ready after PLL drop.
assign mem_ready=gp2_sys_mem_ready;wire [SDR_AW:1] ldr_wr_addr;wire [15:0] ldr_wr_din;wire [1:0] ldr_wr_be;wire ldr_overflow;
// BONK147: keep the CPU, tile/sprite/audio renderer in reset until real ROM
// data survives an SDRAM readback across every selectable capture tap.
wire train_req,train_ack,train_done,train_failed;
wire [SDR_AW:1] train_addr;
wire [63:0] train_data;
wire [1:0] train_sel;
wire [3:0] train_pass_mask;
wire [1:0] user_cap_sel=train_sel; // Autotrain-only, manual SDRAM phase diagnostic removed.
wire gp2_qualified_rom_epoch=rom_loaded&&uni_valid&&!gp2_compact_descriptor_error&&!ldr_overflow;
assign game_ready=gp2_qualified_rom_epoch&&train_done;
gp2_m1422_training_wrapper u_autotrain(
 .clk(clk_sys),.reset(rst_por),.pll_locked(pll_locked),.rom_loaded(gp2_qualified_rom_epoch),
 .ioctl_download(ioctl_download),.ioctl_wr(ioctl_wr),.ioctl_index(ioctl_index),
 .ioctl_addr(ioctl_addr),.ioctl_dout(ioctl_dout),
 .rd_req(train_req),.rd_addr(train_addr),.rd_ack(train_ack),.rd_data(train_data),
 .capture_sel(train_sel),.done(train_done),.failed(train_failed),.passing_phases(train_pass_mask));
wire cpu_req,cpu_ack;wire [SDR_AW:1] cpu_addr;wire [63:0] cpu_dout;
wire [1:0] aud_req,aud_ack;
wire [1:0][SDR_AW:1] aud_addr;
wire [1:0][63:0] aud_dout;
wire u22_z80_req;
wire [SDR_AW:1] u22_z80_addr;
wire [1:0] family_aud_req;
wire [1:0][SDR_AW:1] family_aud_addr;
wire u20_tier_oki_req;
wire [SDR_AW:1] u20_tier_oki_addr;
assign aud_req=uni_tier_active?{u22_z80_req,u20_tier_oki_req}:family_aud_req;
assign aud_addr=uni_tier_active?
 {u22_z80_addr,u20_tier_oki_addr}:family_aud_addr;
wire [3:0] tile_req,tile_ack;wire [3:0][SDR_AW:1] tile_addr;wire [3:0][63:0] tile_dout;
wire spr_req,spr_ack;wire [SDR_AW:1] spr_addr;wire [63:0] spr_dout;
// U883 true existing sprite SDRAM x2 port8, mutually exclusive owners:
wire u883_gp2_spr_req;
wire[SDR_AW:1]u883_gp2_spr_addr;
wire u883_selected_spr_req=uni_gp_active?u883_gp2_spr_req:spr_req;
wire[SDR_AW:1]u883_selected_spr_addr=uni_gp_active?u883_gp2_spr_addr:spr_addr;
wire toy_sreq,toy_sack;wire [SDR_AW:1] toy_saddr;wire [63:0] toy_sdout;
wire [NPORTS-1:0] f_req,f_ack,f_we;wire [NPORTS-1:0][SDR_AW:1] f_addr;wire [NPORTS-1:0][63:0] f_dout;wire [NPORTS-1:0][15:0] f_din;wire [NPORTS-1:0][1:0] f_be;
wire f_wr_req,f_wr_ack;wire [SDR_AW:1] f_wr_addr;wire [15:0] f_wr_din;wire [1:0] f_wr_be;wire [NPORTS-1:0] dbg_req,dbg_grant;

// U873 GP2-only second-level original SDRAM PORT0 client.
// Inside original U855 remains exactly the same 4-client round robin;
// this outer private arbiter shares its physical P0 with new NMI1 DMA.
wire u873_p0_req,u873_p0_we,u873_p0_ack;
wire[25:1]u873_p0_addr;
wire[15:0]u873_p0_din;
wire[1:0]u873_p0_be;
wire[63:0]u873_p0_data;
wire u873_n_req,u873_n_we,u873_n_ack;
wire[25:1]u873_n_addr;
wire[15:0]u873_n_din;
wire[1:0]u873_n_be;
wire[63:0]u873_n_data;
wire u873_old_ack;
wire[63:0]u873_old_data;
// U1878 SOURCE ONLY: B13+B16 transactional P0 original/NMI1/trainer.
// Critical: REAL physical controller epoch invalidation NOT wired, so no RBF.
wire u1878_phy_ack;
wire gp2_palette_phys_commit;
wire[24:0] gp2_palette_phys_addr;
wire[15:0] gp2_palette_phys_data;
wire[1:0] gp2_palette_phys_be;
wire u1880_p0_fence_busy;
wire[63:0]u1878_phy_data;
gp2_p0_game_nmi_train_bridge_b19 u1880_PORT0_INTEGRATED(
 .clk(clk_sys),.game_reset(u654_gp2_reset||ioctl_download||!gp2_sys_controller_released),
 .game_eligible(u696_gp2_ram_owns_port0&&gp2_sys_controller_released),
 .train_eligible(gp2_qualified_rom_epoch&&train_req&&!game_ready&&!ioctl_download&&gp2_sys_controller_released),
 .owner_ready(mem_ready),.owner_epoch_invalidated(gp2_sys_epoch_invalidated),
 .p0_fence_busy(u1880_p0_fence_busy),
 .old_req(u696_ram_req),.old_we(u696_ram_we),.old_addr(u696_ram_word_addr),
 .old_din(u696_ram_din),.old_be(u696_ram_be),
 .old_ack(u873_old_ack),.old_dout(u873_old_data),
 .n_req(u873_n_req),.n_we(u873_n_we),.n_addr(u873_n_addr),
 .n_din(u873_n_din),.n_be(u873_n_be),
 .n_ack(u873_n_ack),.n_dout(u873_n_data),
 .train_req(train_req),.train_addr(train_addr),
 .train_ack(train_ack),.train_dout(train_data),
 .p_req(u873_p0_req),.p_we(u873_p0_we),.p_addr(u873_p0_addr),
 .p_din(u873_p0_din),.p_be(u873_p0_be),
 .p_ack(u1878_phy_ack),.p_dout(u1878_phy_data),
 .p_commit_write(gp2_palette_phys_commit),.p_commit_addr(gp2_palette_phys_addr),
 .p_commit_data(gp2_palette_phys_data),.p_commit_be(gp2_palette_phys_be)
);

kaneko_sdram_x2 #(.NP(NPORTS),.AW(SDR_AW),.CONTROLLER_HOLDS_DATA(0),.SYSTEM_RELEASE(1)) u_x2(.clk_fast(clk_sdram),.sys_release_n(gp2_sys_controller_released),.rst_n(u1881_controller_rst_n),.s_req({(game_ready?{toy_sreq,u883_selected_spr_req,tile_req,aud_req,u09_cpu_rom_req}:9'b0),u873_p0_req}),.s_addr({toy_saddr,u883_selected_spr_addr,tile_addr,aud_addr[1],aud_addr[0],u09_cpu_rom_addr,
 u873_p0_addr}),
 .s_we({9'b0,(u873_p0_we)}),
 .s_din({{9{16'd0}},u873_p0_din}),
 .s_be({{9{2'b11}},u873_p0_be}),.s_ack({toy_sack,spr_ack,tile_ack,aud_ack,cpu_ack,u1878_phy_ack}),.s_dout({toy_sdout,spr_dout,tile_dout,aud_dout,cpu_dout,u1878_phy_data}),
 .s_wr_req(ldr_wr_req),.s_wr_addr(ldr_wr_addr),.s_wr_din(ldr_wr_din),.s_wr_be(ldr_wr_be),.s_wr_ack(ldr_wr_ack),
 .f_req(f_req),.f_addr(f_addr),.f_ack(f_ack),.f_dout(f_dout),.f_we(f_we),.f_din(f_din),.f_be(f_be),.f_wr_req(f_wr_req),.f_wr_addr(f_wr_addr),.f_wr_din(f_wr_din),.f_wr_be(f_wr_be),.f_wr_ack(f_wr_ack));
wire sd_dq_oe; wire [15:0] sd_dq_o;
assign SDRAM_DQ_OUT=sd_dq_o;
assign SDRAM_DQ_OE=sd_dq_oe;
kaneko_sdram #(.COL_BITS(SDR_COL),.NP(NPORTS),.T_REFI(700),.URGENT(10'b0111110010),.AUDIO_CRIT(10'b0000001100),.BOOST(10'b0011110000)) u_sdram(.clk(clk_sdram),.rst_n(u1881_controller_rst_n),.ready(u1881_sdram_raw_ready),
 .rd_lat_sel(user_cap_sel),.deadline_boost(line_busy | gp2_native_bg15_sdram_deadline),
  .gp2_p0_fair_mode(uni_gp_active),
 .sd_cke(SDRAM_CKE),.sd_cs_n(SDRAM_nCS),.sd_ras_n(SDRAM_nRAS),.sd_cas_n(SDRAM_nCAS),.sd_we_n(SDRAM_nWE),.sd_ba(SDRAM_BA),.sd_a(SDRAM_A),.sd_dqm({SDRAM_DQMH,SDRAM_DQML}),.sd_dq_o(sd_dq_o),.sd_dq_oe(sd_dq_oe),.sd_dq_i(SDRAM_DQ_IN),
 .wr_req(f_wr_req),.wr_addr(f_wr_addr),.wr_din(f_wr_din),.wr_be(f_wr_be),.wr_ack(f_wr_ack),.p_req(f_req),.p_addr(f_addr),.dbg_req(dbg_req),.dbg_grant(dbg_grant),.p_din(f_din),.p_be(f_be),.p_we(f_we),.p_ack(f_ack),.p_dout(f_dout));
// Blood Warrior candidate MRA: 0x000000..0x231FFFF (35.125MiB).
// Do not release the CPU after a partial/corrupt HPS ROM transfer.
// Unified ROM download contract. Only six physically connected Family
// profiles can assert a nonzero full-image length in U06. Other 10 game
// groups MUST be routed to exact MRA layout lengths before enabling their
// future CPU backends. Missing contract never releases the CPU.
// New universal MRA index1 metadata: BAxx followed by 32-bit byte count.
 // Metadata can arrive AFTER index0. The loader holds the CPU until length
 // arrives, and refuses wrong, odd, zero or oversized ROM byte counts.
 // Legacy Family b02 streams still use original 0x2920000 ROM contract.
wire mra_length_valid=uni_valid,mra_is_legacy=1'b0,mra_bad_length=uni_invalid_marker||gp2_compact_descriptor_error;
kaneko_unified_rom_loader #(.SDR_AW(SDR_AW)) u_loader(
 .expected_rom_bytes(gp2_qualified_rom_bytes),.compact_mode(gp2_compact_mode),.compact_variant(gp2_compact_variant),.clk(clk_sys),.rst(rst_por),.mem_ready(mem_ready),.allow_write_launch(!u1880_p0_fence_busy&&gp2_sys_controller_released),.ioctl_download(ioctl_download),.ioctl_index(gp2_normalized_rom_index),.ioctl_wr(ioctl_wr),.ioctl_addr(ioctl_addr),.ioctl_dout(ioctl_dout),.ioctl_wait(ioctl_wait),
 .sdr_wr_req(ldr_wr_req),.sdr_wr_addr(ldr_wr_addr),.sdr_wr_din(ldr_wr_din),.sdr_wr_be(ldr_wr_be),.sdr_wr_ack(ldr_wr_ack),.rom_loaded(rom_loaded),.overflow(ldr_overflow));
// U11: one shared native scanline counter pair across six Family profiles and
// four Tier1 games. Do NOT reset native raster just because Family is inactive.
// U1580 B02 SYNCFIRST, GP2-only private image: never hold H/V video sync
// in reset during HPS marker load or SDRAM autotrain. Keep all 68000/SDRAM
// video DMA and protection reset gates unchanged until game_ready.
wire u11_raster_reset=rst_por|RESET|status[12]|buttons[1]|
    u08_mode_change|clean_hold;
// Only PLL/user reset may stop video raster; ROM training cannot.
wire u15_video_reset=u11_raster_reset;
wire u15_present_enable=u28_tier_or_calc3||uni_bw_active||uni_gp_active||display_enable; // U78: CALC3 RGB must not use Family-only display_enable.
wire u15_present_overlay=status[55] || (uni_valid && (uni_family_active||uni_tier_active||u25_calc3_candidate||uni_bw_active||uni_gp_active) && pause_on);
// U651: authenticated raw high-colour BG first, VIEW2/sprite priority
// is still the NEXT integration gate. Invalid/late row always black.
// MAME draws true 15bpp ROM backdrop, then one VIEW2 tilemap, then
// VU002 priority sprites. Missing bitmap data must never show stale color.
wire u652_bw_foreground=u652_sprite_priority_won||u652_layer_present;
// U743 GP2 MAME source backgrounds only; missing sprites remain a release blocker.
// U892 PRIVATE GP2 palette is already registered one 48MHz clock.
// V3 presenter receives DE de_d[1] (two clocks), so delay ONLY GP2
// palette RGB and valid one more clock. Family/Tier/BW video untouched.
// M2766: output-register cycle relocated to prepared compositor inputs.
reg u892_video_reset_d=1'b1;
always @(posedge clk_sys) u892_video_reset_d<=u15_video_reset;
wire [23:0] u892_gp2_rgb_d=u892_video_reset_d?24'd0:u886_gp2_palette_rgb;
wire u892_gp2_valid_d=!u892_video_reset_d&&u886_gp2_palette_rgb_valid;
// U1604 native game RGB invalid until MCU init6 finishes source-real
// RAM-to-RAM transfer, not simply HPS ROM loaded. OSD remains independent.
reg u1604_gp2_gfx_enable=0;
always @(posedge clk_sys)
 if(u654_gp2_reset)u1604_gp2_gfx_enable<=0;
 else if(u858_init_done)u1604_gp2_gfx_enable<=1;
// U1700 B06 PRIVATE: The B05 MAIN MCU init6 pulse is EARLY, BEFORE the
// original MAIN GP2 game ROM has finished clearing RAM and programming
// sprite/graphics control registers at 304000 and 314000.
// Only after actual B05 source sees original PC007A5C's exact full ZERO
// write at 314000 do we release native game RGB. Preserve HDMI raster,
// CRT, OSD, CPU cadence, MAME NONZERO 314000 ACK, and existing NMI2/MCU.
reg u1700_gp2_original_sprite_setup_seen=0;
always @(posedge clk_sys)
 if(u654_gp2_reset)u1700_gp2_original_sprite_setup_seen<=0;
 else if(u1594_nopw_zero_314000)
  u1700_gp2_original_sprite_setup_seen<=1;
wire u1700_gp2_video_release_ready=
 u1604_gp2_gfx_enable && u1700_gp2_original_sprite_setup_seen;

// U1580 preboot diagnostic COLOR BARS (video presentation only).
// Game RAM/MCU/CPU/P0/SDRAM clocks untouched. On ROM/SDRAM failure,
// native sync keeps running, with visible bars rather than NO SYNC.
wire [23:0] u1580_preboot_rgb =
 hcnt<10'd54  ? 24'hc00000 :
 hcnt<10'd108 ? 24'h00c000 :
 hcnt<10'd162 ? 24'h0000c0 :
 hcnt<10'd216 ? 24'hc0c000 :
 hcnt<10'd270 ? 24'h00c0c0 : 24'hc000c0;
// Never show preboot color bars without explicit on-screen diagnostic OSD.
wire [23:0] u15_rgb_in=!game_ready ? (status[55] ? u1580_preboot_rgb : 24'd0) :
 uni_gp_active ?
 (u1700_gp2_video_release_ready && u892_gp2_valid_d ? u892_gp2_rgb_d : 24'd0) :
 uni_bw_active ?
  (de ? (u652_bw_foreground?{game_r,game_g,game_b}:
          (u650_bg_valid?u650_bg_rgb:24'h000000)) :24'h000000) :
  (u15_present_enable ? {game_r,game_g,game_b}:24'h000000);
reg [2:0] pixdiv;
always @(posedge clk_sys) if(u11_raster_reset)pixdiv<=3'd0;
 else pixdiv<=pixdiv+1'b1;
wire ce_pix=uni_gp_active?u752_gp2_ce:(pixdiv==0);
wire [9:0] hcnt,vcnt;
wire [8:0] sx,sy;wire hs,vs,hb,vb,de,vbr;
// B01 DV equivalent to RI TVQA1057: fixed 8 clocks/pixel, 3120 clocks/line.
// No fractional phase accumulator is present; do not introduce one.
// B06 source R2/R8: 48MHz/8 constant CE, 390x256 ~60.096Hz,
// native 320x240 visible. Game video and MCU/CPU clocks remain separate.
// Family 384x260 & Tier 384x264 remain entirely on their existing u_timing.
wire u752_gp2_ce,u752_gp2_hs,u752_gp2_vs,u752_gp2_de;
wire u752_gp2_line_start,u752_gp2_frame_start,u752_gp2_irq128,u752_gp2_irq240;
wire [9:0]u752_gp2_h,u752_gp2_v;
wire [31:0]u752_gp2_lines,u752_gp2_frames;
wire [9:0]u752_family_h,u752_family_v;
wire [8:0]u752_family_x,u752_family_y;
wire u752_family_hs,u752_family_vs,u752_family_hb,u752_family_vb,u752_family_de,u752_family_vbr;
gp2_mame_frame60_raster u752_GP2_native_MAME60Hz(
 .clk48(clk_sys),.reset(u11_raster_reset),.gp2_active(uni_gp_active),
 .ce_pix(u752_gp2_ce),.hcnt(u752_gp2_h),.vcnt(u752_gp2_v),
 .hs(u752_gp2_hs),.vs(u752_gp2_vs),.de(u752_gp2_de),
 .line_start(u752_gp2_line_start),.frame_start(u752_gp2_frame_start),
 .irq128(u752_gp2_irq128),.irq240(u752_gp2_irq240),
 .line_count(u752_gp2_lines),.frame_count(u752_gp2_frames));
assign hcnt=uni_gp_active?u752_gp2_h:u752_family_h;
assign vcnt=uni_gp_active?u752_gp2_v:u752_family_v;
assign sx=uni_gp_active?u752_gp2_h[8:0]:u752_family_x;
assign sy=uni_gp_active?u752_gp2_v[8:0]:u752_family_y;
assign hs=uni_gp_active?u752_gp2_hs:u752_family_hs;
assign vs=uni_gp_active?u752_gp2_vs:u752_family_vs;
assign de=uni_gp_active?u752_gp2_de:u752_family_de;
assign hb=uni_gp_active?(u752_gp2_h>=10'd320):u752_family_hb;
assign vb=uni_gp_active?(u752_gp2_v>=10'd240):u752_family_vb;
assign vbr=uni_gp_active?u752_gp2_irq240:u752_family_vbr;
wire [9:0] u11_t_hvis,u11_t_vvis,u11_t_vstart,u11_t_hsync;
wire [8:0] u11_t_hstart;
kaneko_unified_video_timing u_timing(
 .clk(clk_sys),.reset(u11_raster_reset),.ce_pix(ce_pix),
 .tier_mode(u28_tier_or_calc3||uni_bw_active),.bw_mode(uni_bw_active),.tier_h_vis(uni_bw_active?10'd256:u11_t_hvis),
 .tier_v_vis(uni_bw_active?10'd224:u11_t_vvis),.tier_v_start(uni_bw_active?10'd16:u11_t_vstart),
 .tier_hsync_start(uni_bw_active?10'd336:u11_t_hsync),.tier_h_start(uni_bw_active?9'd0:u11_t_hstart),
 .hcnt(u752_family_h),.vcnt(u752_family_v),
 .screen_x(u752_family_x),.screen_y(u752_family_y),
 .hsync(u752_family_hs),.vsync(u752_family_vs),
 .hblank(u752_family_hb),.vblank(u752_family_vb),
 .de(u752_family_de),.vblank_rise(u752_family_vbr));
// BONK-166: J1's first five labels map to host bits 4..8; B.Rap uses same contract.
wire start1=joystick_0[6]|joystick_0[11],coin1_raw=joystick_0[7];
wire start2=joystick_1[6]|joystick_1[11],coin2_raw=joystick_1[7];
wire pause_button=joystick_0[8]|joystick_1[8];
// Proven B.Rap behavior: pause toggles once per rising edge, not while held.
wire u89_controls_reset=uni_family_active ? rst_sys : u11_raster_reset;
reg pause_button_d,pause;
always @(posedge clk_sys) begin
 if(u89_controls_reset) begin pause_button_d<=1'b0; pause<=1'b0; end
 else begin pause_button_d<=pause_button; if(pause_button&&!pause_button_d) pause<=~pause; end
end
// M376 original MAME galpani2 P1/P2 PORT_IMPULSE(1);\n// keep Bonk-only other-game PORT_IMPULSE(2) when GP2 not selected.
reg coin1_d,coin2_d;reg [1:0] coin1_frames,coin2_frames;wire frame_tick=ce_pix&&(hcnt==0)&&(vcnt==0);
always @(posedge clk_sys)begin coin1_d<=coin1_raw;coin2_d<=coin2_raw;if(u89_controls_reset)begin coin1_d<=0;coin2_d<=0;coin1_frames<=0;coin2_frames<=0;end else begin if(coin1_raw&&!coin1_d)coin1_frames<=uni_gp_active?2'd1:2'd2;else if(frame_tick&&coin1_frames!=0)coin1_frames<=coin1_frames-1'b1;if(coin2_raw&&!coin2_d)coin2_frames<=uni_gp_active?2'd1:2'd2;else if(frame_tick&&coin2_frames!=0)coin2_frames<=coin2_frames-1'b1;end end
wire coin1=(coin1_frames!=0),coin2=(coin2_frames!=0);
// MAME P1/P2 bits 8..15: U,D,L,R,B1,B2,B3,B4 active-low.
// Keep optional B3/B4 on J1 entries six/seven (bits 9/10), not Start/Coin.
// MAME directional bit order is UP, DOWN, LEFT, RIGHT (active-low bits 8..11).
// MiSTer digital host order is RIGHT, LEFT, DOWN, UP (host bits 0..3).
// b06 orientation uses hardware-observed b05 inversions: Standard is the
// MAME CPU bit convention, selected by status==0. Per-axis Reverse is
// opt-in ONLY for Blood Warrior. Verify on real MiSTer before release.
// MiSTer game-specific action text comes from each MRA <buttons names>.
wire bw_lr_swap=1'b0; // Working standard Blood Warrior mapping.
wire bw_ud_swap=1'b0;
wire p1right=bw_lr_swap?joystick_0[1]:joystick_0[0];
wire p1left =bw_lr_swap?joystick_0[0]:joystick_0[1];
wire p1down =bw_ud_swap?joystick_0[3]:joystick_0[2];
wire p1up   =bw_ud_swap?joystick_0[2]:joystick_0[3];
wire p2right=bw_lr_swap?joystick_1[1]:joystick_1[0];
wire p2left =bw_lr_swap?joystick_1[0]:joystick_1[1];
wire p2down =bw_ud_swap?joystick_1[3]:joystick_1[2];
wire p2up   =bw_ud_swap?joystick_1[2]:joystick_1[3];
wire [15:0] p1={~joystick_0[10],~joystick_0[9],~joystick_0[5],~joystick_0[4],~p1right,~p1left,~p1down,~p1up,8'h00};
wire [15:0] p2={1'b1,~joystick_1[9],~joystick_1[5],~joystick_1[4],~p2right,~p2left,~p2down,~p2up,8'h00};
wire [15:0] extra={5'h1f,~joystick_1[10],2'b11,8'h00};
wire [15:0] sys={2'b11,1'b1,~status[14],~coin2,~coin1,~start2,~start1,8'h00};
// U155: restore the EXACT per-board P1/P2/SYSTEM low-byte/DIP contracts
// from the already-working B07 Tier1 donor. Neither Family nor CALC3
// host controls are changed; Wing Force receives the same Blaze On input
// word format as in its donor, preserving its proven hardware startup.
// U230: exact B07 Tier1 physical host lines, isolated from Family and CALC3.
// B07 accepts the bit10 SELECT alias for coins, union J1/J2 Pause as a
// momentary TILT input, and J1/J2 bit9 for SERVICE COIN (not DIP service).
// Keep the separate global latched MiSTer pause for CPU freeze/pause overlay.
wire u230_tier_coin1=joystick_0[7]|joystick_0[10];
wire u230_tier_coin2=joystick_1[7]|joystick_1[10];
wire u230_tier_tilt=joystick_0[8]|joystick_1[8];
wire u230_tier_service_coin=joystick_0[9]|joystick_1[9];
wire [7:0] u155_eb_lo = (uni_game_id==8'h01) ? 8'hff : 8'h00;
wire [15:0] u155_p1_eb = {2'b11,p1[13:8],6'b111111,~status[14],1'b1};
wire [15:0] u155_p2_eb = {2'b11,p2[13:8],u155_eb_lo};
wire [15:0] u155_sys_eb = {1'b1,~u230_tier_service_coin,~u230_tier_tilt,1'b1,
                           ~u230_tier_coin2,~u230_tier_coin1,~start2,~start1,u155_eb_lo};
wire [7:0] u155_dsw2 = {~status[14],7'h7f};
wire [15:0] u155_p1_bz = {~u230_tier_coin1,~start1,p1[13:8],u155_dsw2};
wire [15:0] u155_p2_bz = {~u230_tier_coin2,~start2,p2[13:8],8'hff};
wire [15:0] u155_sys_bz = {~u230_tier_service_coin,~u230_tier_tilt,~status[14],5'h1f,8'h00};
wire u155_is_bz = (uni_game_id==8'h02)||(uni_game_id==8'h03);
wire [15:0] u155_bus_p1 = uni_tier_active ? (u155_is_bz?u155_p1_bz:u155_p1_eb) : p1;
wire [15:0] u155_bus_p2 = uni_tier_active ? (u155_is_bz?u155_p2_bz:u155_p2_eb) : p2;
wire [15:0] u155_bus_sys= uni_tier_active ? (u155_is_bz?u155_sys_bz:u155_sys_eb) : sys;
// U170 B07 original CALC3 inputs: coin/start in b15/b14 per player, not
// generic Family ATTACK3/4 slots. B.Rap needs third HPS joystick input.
wire [5:0] u170_p3_bits = {~joystick_2[5],~joystick_2[4],
 ~joystick_2[0],~joystick_2[1],~joystick_2[2],~joystick_2[3]};
wire [15:0] u170_p1_c3 = {~(joystick_0[7]|joystick_0[10]),~start1,p1[13:8],8'h00};
wire [15:0] u170_p2_c3 = {~(joystick_1[7]|joystick_1[10]),~start2,p2[13:8],8'h00};
wire [15:0] u170_sys_c3 = {~(joystick_2[7]|joystick_2[10]),
 ~(joystick_2[6]|joystick_2[11]),u170_p3_bits,8'h00};
wire [15:0] u170_bus_p1=u25_calc3_candidate ? u170_p1_c3 : u155_bus_p1;
wire [15:0] u170_bus_p2=u25_calc3_candidate ? u170_p2_c3 : u155_bus_p2;
wire [15:0] u170_bus_sys=u25_calc3_candidate ? u170_sys_c3 : u155_bus_sys;
// Blood Warrior MAME DSW1 defaults FE00: demo sounds on, service off,
 // flip off, difficulty 1, join enabled, two-credit start off.
wire [19:0] bus_cycles;wire unmapped;wire [23:1] unmapped_addr;wire display_enable;wire oki0_we,oki1_we,b0we,b1we;wire [7:0] oki_din,oki_q0,oki_q1;wire [3:0] bank;wire signed [15:0] audio_mono;
wire [31:0] c0t0q,c0t1q,c1t0q,c1t1q;wire [15:0] c0s0q,c0s1q,c1s0q,c1s1q,vsprq,vpalq;wire [255:0] v2flat0=u12_v2_flat0,v2flat1=u12_v2_flat1,sprflat=u12_spr_flat;
wire [9:0] c0t0a,c0t1a,c1t0a,c1t1a;wire [10:0] c0s0a,c0s1a,c1s0a,c1s1a;wire [14:0] vpala;wire [11:0] vspra;
wire [2559:0] machine_debug;
// U12: one physical VIEW2 register bank pair + VU002 control bank.
 // The Family and Tier1 CPU buses share register storage, including native
 // MAME readback, layer enable, line scroll, sprite flip, and byte enables.
wire [3:0] u12_faddr,u12_taddr;
wire [15:0] u12_fdin,u12_tdin;
wire u12_fwe0,u12_fwe1,u12_fwespr,u12_fuds,u12_flds;
wire u12_twe0,u12_twe1,u12_twespr,u12_twespr2;
wire [15:0] u12_r0q,u12_r1q,u12_srq,u12_sr2q;
wire [255:0] u12_v2_flat0,u12_v2_flat1,u12_spr_flat;
wire [3:0] u12_addr=uni_bw_active ? (u644_bw_bus_cs[7]?u644_bw_sprreg_addr:u644_bw_v2reg_addr) : u28_tier_or_calc3 ? u12_taddr : u12_faddr;
wire [15:0] u12_din=uni_bw_active ? u644_bw_palette_din : u28_tier_or_calc3 ? u12_tdin : u12_fdin;
wire u12_uds=uni_bw_active ? !u04_uds_n[2] : u28_tier_or_calc3 ? ~(u25_calc3_candidate?u04_uds_n[1]:u04_uds_n[0]) : u12_fuds;
wire u12_lds=uni_bw_active ? !u04_lds_n[2] : u28_tier_or_calc3 ? ~(u25_calc3_candidate?u04_lds_n[1]:u04_lds_n[0]) : u12_flds;
wire u12_we0=uni_bw_active ? (u644_bw_v2reg_we&&u08_vmem_ready) : u28_tier_or_calc3 ? u12_twe0 : uni_family_active ? u12_fwe0 : 1'b0;
wire u12_we1=u28_tier_or_calc3 ? u12_twe1 : uni_family_active ? u12_fwe1 : 1'b0;
wire u12_wespr=uni_bw_active ? (u644_bw_sprreg_we&&u08_vmem_ready) : u28_tier_or_calc3 ? u12_twespr : uni_family_active ? u12_fwespr : 1'b0;
kaneko_unified_regs16 u_one_v2r0(
 .clk(clk_sys),.reset(u08_scrub_reset),.we(u12_we0),
 .addr(u12_addr),.din(u12_din),.uds(u12_uds),.lds(u12_lds),
 .rd_addr(u12_addr),.rd_q(u12_r0q),.regs_flat(u12_v2_flat0));
kaneko_unified_regs16 u_one_v2r1(
 .clk(clk_sys),.reset(u08_scrub_reset),.we(u12_we1),
 .addr(u12_addr),.din(u12_din),.uds(u12_uds),.lds(u12_lds),
 .rd_addr(u12_addr),.rd_q(u12_r1q),.regs_flat(u12_v2_flat1));
kaneko_unified_regs16 u_one_sprite_ctl(
 .clk(clk_sys),.reset(u08_scrub_reset),.we(u12_wespr),
 .addr(u12_addr),.din(u12_din),.uds(u12_uds),.lds(u12_lds),
 .rd_addr(u12_addr),.rd_q(u12_srq),.regs_flat(u12_spr_flat));
kaneko_unified_regs16 u_blaze_wing_sprite_ctl2(
 .clk(clk_sys),.reset(u08_scrub_reset),
 .we(u28_tier_or_calc3&&u12_twespr2),
 .addr(u12_addr),.din(u12_din),.uds(u12_uds),.lds(u12_lds),
 .rd_addr(u12_addr),.rd_q(u12_sr2q),.regs_flat());
// U09: Original MAME Tier1 bus joins ONE shared main fx68k / M10K / SDRAM.
// U10: physically single 64KiB WORK RAM for Family+Tier1. This is the
// second large shared M10K block (alongside VIEW2, sprite and palette).
wire [15:0] u10_wram_q;
wire [14:0] u10_fam_wram_addr,u10_tier_wram_addr;
wire [15:0] u10_fam_wram_din,u10_tier_wram_din;
wire u10_fam_wram_hi,u10_fam_wram_lo;
wire u10_tier_wram_hi,u10_tier_wram_lo;
kaneko_unified_wram64k u_only_physical_cpu_work_ram(
 .clk48(clk_sys),.scrub_enable(u08_scrub_busy),.scrub_complete(),
 .family_active(uni_family_active),
 .tier_active(u28_tier_or_calc3||uni_bw_active),
 .family_addr(u10_fam_wram_addr),.family_data(u10_fam_wram_din),
 .family_we_hi(u10_fam_wram_hi),.family_we_lo(u10_fam_wram_lo),
 .tier_addr(uni_bw_active?u644_bw_wram_addr:u10_tier_wram_addr),.tier_data(uni_bw_active?u644_bw_wram_din:u10_tier_wram_din),
 .tier_we_hi(uni_bw_active?u644_bw_wram_hi:u10_tier_wram_hi),.tier_we_lo(uni_bw_active?u644_bw_wram_lo:u10_tier_wram_lo),
 .family_q(u10_wram_q),.tier_q());
wire [15:0] u09_t1_data,u09_t1_mem_din;
wire u09_t1_ack_n,u09_t1_rom_req;
wire [SDR_AW:1] u09_t1_rom_addr;
wire [12:0] u09_t1_mem_addr;
wire u09_t1_w0,u09_t1_w1,u09_t1_wspr,u09_t1_wpal;
wire [7:0] u09_t1_cfg_id;
wire u19_ym0_we,u19_ym1_we,u19_eeprom_we;
wire [3:0] u19_ym_addr;
wire [7:0] u19_ym_din,u19_eeprom_din;
wire u20_oki_we,u82_calc3_oki2_we,u82_calc3_bank_we;
wire [7:0] u20_oki_din,u20_oki_q;
wire [SDR_AW:1] u82_calc3_oki2_base;
wire [SDR_AW:1] u20_oki_base;
wire signed [15:0] u20_tier_mono;
wire signed [13:0] u22_oki_raw;
wire [SDR_AW-1:0] u22_z80_base;
wire u22_has_z80,u22_oki_on_z80,u22_oki_cen_half;
wire [2:0] u22_oki_max_bank;
wire u22_snd_we,u22_oki_we;
wire [7:0] u22_snd_din,u22_oki_din;
wire [2:0] u22_oki_bank;
wire signed [15:0] u22_ym_l,u22_ym_r;
wire [31:0] u22_z80_ce_total,u22_z80_ce_missed;
wire u22_sound_active=uni_tier_active&&(uni_game_id==8'h02||uni_game_id==8'h03);
wire u25_calc3_candidate=1'b0; // GP2 U1570 PRIVATE ONLY
wire [3:0] u26_strobe;
wire u26_en,u26_we,u26_done;
wire [15:0] u26_addr;
wire [7:0] u26_data,u26_read;
wire u31_xfer_valid,u31_xfer_ready,u31_save_start,u31_save_busy,u31_save_done;
wire [7:0] u31_xfer_table;
wire [15:0] u31_ee_src,u31_save_addr,u31_save_data;
wire [5:0] u31_ee_dst;
wire u31_save_mem_en,u31_ee_we;
reg[19:0] u26_tick_count=0;
wire u26_reset=u08_main_cpu_reset||!u25_calc3_candidate;
wire u26_tick=u25_calc3_candidate&&!pause&&(u26_tick_count==20'd811010);
always @(posedge clk_sys)
 if(u26_reset)u26_tick_count<=0;
 else if(!pause)u26_tick_count<=u26_tick?20'd0:u26_tick_count+1'b1;
wire u26_ready;
// U46: never acknowledge command accesses while save has MCU RAM port-B.
wire u46_ram_mcu_en,u46_ram_mcu_we,u46_save_owner,u46_dma_grant,u46_cmd_grant;
wire [15:0] u46_ram_mcu_addr;
wire [7:0] u46_ram_mcu_din;
// Reserve distinct DMA WANT/grant interface for future authenticated U44
// transfer writer. No U44 live CPU command enable/false completion here.
// U49 actual decrypted DMA is a third exclusive MCU RAM port-B client.
wire u46_dma_want=u49_dma_busy;
wire u46_dma_en=u49_dma_en,u46_dma_we=u49_dma_we;
wire [15:0] u46_dma_addr=u49_dma_addr;
wire [7:0] u46_dma_data=u49_dma_data;
kaneko_calc3_mcuram_port_arbiter u46_mcu_ram_owner(
 .clk(clk_sys),.reset(u26_reset),
 .save_busy(u31_save_busy),.save_en(u31_save_mem_en),.save_addr(u31_save_addr),
 .cmd_en(u26_en),.cmd_we(u26_we),.cmd_addr(u26_addr),.cmd_data(u26_data),
 .dma_want(u46_dma_want),.dma_en(u46_dma_en),.dma_we(u46_dma_we),
 .dma_addr(u46_dma_addr),.dma_data(u46_dma_data),
 .save_owner(u46_save_owner),.dma_grant(u46_dma_grant),.cmd_grant(u46_cmd_grant),
 .cmd_ready(u26_ready),
 .mcu_en(u46_ram_mcu_en),.mcu_we(u46_ram_mcu_we),
 .mcu_addr(u46_ram_mcu_addr),.mcu_data(u46_ram_mcu_din));
wire [7:0] u26_dsw=(uni_game_id==8'h12)?
 {6'd0,status[14],1'b0}:
 {status[21:20],status[19],status[18],status[17],status[16],status[14],status[15]};
// Real MAME 0.289 128KiB original CALC3 ROM 16bit byte sums:
 // B.Rap 0x9ed2, Special 0x7a13, Shogun 0x8ed1.
 wire [15:0] u26_crc=(uni_game_id==8'h12)?16'h8ed1:
                    (uni_game_id==8'h11)?16'h7a13:16'h9ed2;
// Independent 128B NVRAM for CALC3 only, restoring game EEPROM word-for-word.
kaneko_unified_calc3_eeprom u30_actual_calc3_eeprom(
 .clk(clk_sys),.rst_por(rst_por),.active(u25_calc3_candidate),
 .hps_we(u30_calc3_host_we),.hps_addr(ioctl_addr[6:1]),.hps_din(ioctl_dout),
 .hps_q(u30_calc3_hps_q),
 .read_en(u30_cmd_eeprom_rd),.read_addr(u30_cmd_eeprom_addr),
 .read_q(u30_calc3_eeprom_q),
 .game_write(u31_ee_we),.game_addr(u31_ee_dst),.game_data(u31_save_data),
 .dirty(u30_calc3_dirty),.dirty_clr(backup_dirty_clr));
kaneko_calc3_cmd u26_real_command_parser(
 .clk(clk_sys),.reset(u26_reset),.com_strobe(u26_strobe),
 .run_tick(u26_tick),.mcu_crc(u26_crc),.dsw_data(u26_dsw),
 .eeprom_rd_en(u30_cmd_eeprom_rd),.eeprom_rd_addr(u30_cmd_eeprom_addr),.eeprom_rd_data(u30_calc3_eeprom_q),
 .ram_en(u26_en),.ram_we(u26_we),.ram_addr(u26_addr),
 .ram_wdata(u26_data),.ram_rdata(u26_read),.ram_ready(u26_ready),
 .init_done(u26_done),.dsw_addr(),.eeprom_addr(u31_ee_src),
 .command_offset(),.poll_addr(),.checksum_addr(),.write_addr(u49_init_ptr),
 .transfer_valid(u31_xfer_valid),.transfer_ready(u49_cpu_xfer_ready),
 .transfer_table(u31_xfer_table),
 .transfer_unk(u49_cmd_unk),.transfer_addr(u49_cmd_addr));
kaneko_unified_calc3_mode08_dispatch u31_real_mode08_selector(
 .clk(clk_sys),.reset(u26_reset),.pause(pause),
 .game_id(uni_game_id),.metadata_ok(u53_mode08_verified),
 .desc_valid(u31_xfer_valid),.table_id(u31_xfer_table),
 .scanned_table_id(u53_scanned_table),
 .ee_busy(u31_save_busy),.ee_done(u31_save_done),
 .ee_start(u31_save_start),.desc_ready(u31_xfer_ready));
kaneko_calc3_eesave u31_real_calc3_ee_saver(
 .clk(clk_sys),.reset(u26_reset),.pause(pause),.start(u31_save_start),
 .src_base(u31_ee_src),.busy(u31_save_busy),.done(u31_save_done),
 .ram_en(u31_save_mem_en),.ram_addr(u31_save_addr),.ram_rdata(u26_read),
 .ee_we(u31_ee_we),.ee_addr(u31_ee_dst),.ee_data(u31_save_data));
wire u60_shared_mcu_ready,u60_shared_mcu_scrub;
wire u60_f_cpu_en,u60_f_cpu_we,u60_f_mcu_en,u60_f_mcu_we;
wire [1:0] u60_f_cpu_be;
wire [14:0] u60_f_cpu_addr;
wire [15:0] u60_f_cpu_din,u60_f_cpu_q,u60_f_mcu_addr;
wire [7:0] u60_f_mcu_din,u60_f_mcu_q;
wire u25_calc3_mode,u25_mcu_cpu_we;
wire [14:0] u25_mcu_cpu_addr;
wire [15:0] u25_mcu_cpu_din,u25_mcu_cpu_q;
wire [1:0] u25_mcu_cpu_be;
// Original b06 donor 64KiB MCU SRAM - dual port, 16b main CPU + 8b MCU.
// MCU port stays idle until the actual CALC3 protection engine is integrated.
kaneko_unified_mcu_ram_owner u60_single_physical_mcu_mem(
 .clk(clk_sys),.reset(rst_por),.rom_loaded(game_ready),
 .game_id(uni_game_id),.family_active(uni_family_active),
 .calc3_active(u25_calc3_candidate),.ready(u60_shared_mcu_ready),
 .scrubbing(u60_shared_mcu_scrub),
 .f_cpu_en(u60_f_cpu_en),.f_cpu_we(u60_f_cpu_we),
 .f_cpu_be(u60_f_cpu_be),.f_cpu_addr(u60_f_cpu_addr),
 .f_cpu_din(u60_f_cpu_din),.f_cpu_dout(u60_f_cpu_q),
 .f_mcu_en(u60_f_mcu_en),.f_mcu_we(u60_f_mcu_we),
 .f_mcu_addr(u60_f_mcu_addr),.f_mcu_din(u60_f_mcu_din),
 .f_mcu_dout(u60_f_mcu_q),
 .c_cpu_en(u25_calc3_candidate),.c_cpu_we(u25_mcu_cpu_we),
 .c_cpu_be(u25_mcu_cpu_be),.c_cpu_addr(u25_mcu_cpu_addr),
 .c_cpu_din(u25_mcu_cpu_din),.c_cpu_dout(u25_mcu_cpu_q),
 .c_mcu_en(u46_ram_mcu_en),.c_mcu_we(u46_ram_mcu_we),
 .c_mcu_addr(u46_ram_mcu_addr),.c_mcu_din(u46_ram_mcu_din),
 .c_mcu_dout(u26_read));

wire [7:0] u19_ym0_q,u19_ym1_q;
wire [9:0] u19_ym0_sound,u19_ym1_sound;
wire [2:0] u19_oki_bank;
kaneko_unified_tier1_ym_eeprom u_tier1_real_ym_eeprom(
 .clk(clk_sys),.reset_cpu(u08_main_cpu_reset),.reset_por(rst_por),
 .active(uni_tier_active&&(uni_game_id<=8'h01)),
 .ym0_we(u19_ym0_we),.ym1_we(u19_ym1_we),
 .ym_addr(u19_ym_addr),.ym_din(u19_ym_din),
 .eeprom_we(u19_eeprom_we),.eeprom_din(u19_eeprom_din),
 .ym0_q(u19_ym0_q),.ym1_q(u19_ym1_q),
 .ym0_sound(u19_ym0_sound),.ym1_sound(u19_ym1_sound),
 .bank(u19_oki_bank),
 .bk_addr(backup_addr),.bk_din(ioctl_dout),
 .bk_we(u19_tier_backup_we),.bk_q(u19_tier_backup_q),
 .bk_dirty(u19_tier_backup_dirty),.bk_dirty_clr(backup_dirty_clr));

wire u13_view2_2_pri;
wire [15:0] u13_sprite_priority;
wire [10:0] u13_tile_colbase,u13_sprite_colbase;
wire [10:0] u18_spr_count;
wire [17:0] u18_spr_elements;
wire [15:0] u18_spr_xoffs,u18_spr_yoffs;
wire [8:0] u18_spr_miny;
wire u18_spr_wide,u18_spr_fliptype;
wire signed [10:0] u14_tier_dx,u14_tier_dy;
wire u14_tier_twochips;
wire [SDR_AW:1] u14_tier_rom_base0,u14_tier_rom_base1,u18_tier_spr_base;
// U55 Quartus17 compatibility: named equivalent ternary net.
wire [7:0] u55_tier_oki_cpu_read=(uni_game_id==8'h02) ? 8'hff : u20_oki_q;
kaneko_unified_tier1_bus_bridge #(.SDR_AW(SDR_AW)) u_tier1_cpu_bus(
 .calc3_protection_ready(u56_cpu_protection_ready && u60_shared_mcu_ready),.calc3_mode(u25_calc3_mode),
 .calc3_strobe(u26_strobe),
 .mcu_cpu_we(u25_mcu_cpu_we),.mcu_cpu_addr(u25_mcu_cpu_addr),
 .mcu_cpu_din(u25_mcu_cpu_din),.mcu_cpu_be(u25_mcu_cpu_be),
 .mcu_cpu_q(u25_mcu_cpu_q),
 .clk(clk_sys),.reset(u08_main_cpu_reset||!(uni_tier_active||u25_calc3_candidate)),
 .unified_game_id(uni_game_id),.cpu_eab(u04_cpu_eab),
 .cpu_as_n(u28_tier_or_calc3 && u25_calc3_candidate?u04_as_n[1]:u04_as_n[0]),
 .cpu_uds_n(u25_calc3_candidate?u04_uds_n[1]:u04_uds_n[0]),
 .cpu_lds_n(u25_calc3_candidate?u04_lds_n[1]:u04_lds_n[0]),.cpu_rw_n(u04_cpu_rw_n),
 .cpu_fc(u04_cpu_fc),.cpu_wdata(u04_cpu_out),
 .cpu_rdata(u09_t1_data),.cpu_dtack_n(u09_t1_ack_n),
 .rom_req(u09_t1_rom_req),.rom_addr(u09_t1_rom_addr),
 .rom_ack(cpu_ack),.rom_dout(cpu_dout),
 .vmem_addr(u09_t1_mem_addr),.vmem_din(u09_t1_mem_din),
 .vmem_we0(u09_t1_w0),.vmem_we1(u09_t1_w1),
 .vmem_wespr(u09_t1_wspr),.vmem_wepal(u09_t1_wpal),
 .vmem_q0(vmem_q_vram0),.vmem_q1(vmem_q_vram1),
 .vmem_qspr(vmem_q_spr),.vmem_qpal(vmem_q_pal),
 .ym0_we(u19_ym0_we),.ym1_we(u19_ym1_we),
 .ym_addr(u19_ym_addr),.ym_din(u19_ym_din),
 .ym0_q(u19_ym0_q),.ym1_q(u19_ym1_q),
 .eeprom_we(u19_eeprom_we),.eeprom_din(u19_eeprom_din),
 .oki_we(u20_oki_we),.oki2_we(u82_calc3_oki2_we),.okibk_we(u82_calc3_bank_we),
 .oki_din(u20_oki_din),
 .oki_q(u25_calc3_candidate?oki_q0:u55_tier_oki_cpu_read),.oki2_q(oki_q1),
 .snd_we(u22_snd_we),.snd_din(u22_snd_din),
 .v2r0_q(u12_r0q),.v2r1_q(u12_r1q),
 .sprreg_q(u12_srq),.sprreg2_q(u12_sr2q),
 .v2r0_we(u12_twe0),.v2r1_we(u12_twe1),
 .sprreg_we(u12_twespr),.sprreg2_we(u12_twespr2),
 .reg_addr(u12_taddr),.reg_din(u12_tdin),
 .p1(u170_bus_p1),.p2(u170_bus_p2),.sys(u170_bus_sys),.cfg_game_id(u09_t1_cfg_id),
 .tier_v2_dx(u14_tier_dx),.tier_v2_dy(u14_tier_dy),
 .tier_two_chips(u14_tier_twochips),
 .base_trom0(u14_tier_rom_base0),.base_trom1(u14_tier_rom_base1),
 .base_spr(u18_tier_spr_base),.base_oki(u20_oki_base),.base_oki2(u82_calc3_oki2_base),
 .base_z80(u22_z80_base),.has_z80(u22_has_z80),
 .oki_on_z80(u22_oki_on_z80),.oki_cen_half(u22_oki_cen_half),
 .oki_max_bank(u22_oki_max_bank),
 .tier_view2_2_pri(u13_view2_2_pri),
 .tier_sprite_pri_f(u13_sprite_priority),
 .tier_tile_colbase(u13_tile_colbase),
 .tier_spr_colbase(u13_sprite_colbase),
 .tier_sprite_count(u18_spr_count),
 .tier_sprite_elements(u18_spr_elements),
 .tier_sprite_xoffs(u18_spr_xoffs),
 .tier_sprite_yoffs(u18_spr_yoffs),
 .tier_visarea_min_y(u18_spr_miny),
 .tier_sprite_wide(u18_spr_wide),
 .tier_sprite_fliptype(u18_spr_fliptype),
 .h_vis(u11_t_hvis),.v_vis(u11_t_vvis),.v_start(u11_t_vstart),
 .h_sync_start(u11_t_hsync),.h_start(u11_t_hstart),
 .shared_wram_q(u10_wram_q),
 .shared_wram_addr(u10_tier_wram_addr),
 .shared_wram_din(u10_tier_wram_din),
 .shared_wram_we_hi(u10_tier_wram_hi),
 .shared_wram_we_lo(u10_tier_wram_lo));
wire u28_tier_or_calc3=uni_tier_active||u25_calc3_candidate;
wire u09_cpu_rom_req=uni_bw_active ? u644_bw_rom_req : u28_tier_or_calc3 ? u09_t1_rom_req : cpu_req;
wire [SDR_AW:1] u09_cpu_rom_addr=uni_bw_active ? u644_bw_rom_addr : u28_tier_or_calc3 ? u09_t1_rom_addr : cpu_addr;
// U08: ONE physical shared M10K RAM is cleared when the game mode changes.
reg [7:0] u08_last_game=8'hff;
always @(posedge clk_sys) if(rst_por) u08_last_game<=8'hff;
  else u08_last_game<=uni_game_id;
wire u08_mode_change=(uni_game_id!=u08_last_game);
wire u08_scrub_reset=rst_por|RESET|status[12]|buttons[1]|u08_mode_change;
wire u08_scrub_busy,u08_scrub_done;
wire [14:0] u08_scrub_addr;
wire [15:0] u08_scrub_data;
wire u08_sv0,u08_sv1,u08_sspr,u08_spal,u08_suds,u08_slds;
reg u08_vmem_ready=1'b0;
wire u08_scrub_start=!u08_scrub_reset && !u08_vmem_ready &&
                      !u08_scrub_busy && !u08_scrub_done;
always @(posedge clk_sys)
 if(u08_scrub_reset)u08_vmem_ready<=0;
 else if(u08_scrub_done)u08_vmem_ready<=1;
kaneko_unified_vmem_scrub u_shared_m10k_clean(
 .clk48(clk_sys),.reset(u08_scrub_reset),.start(u08_scrub_start),
 .busy(u08_scrub_busy),.done(u08_scrub_done),
 .cpu_addr(u08_scrub_addr),.cpu_din(u08_scrub_data),
 .we_vram0(u08_sv0),.we_vram1(u08_sv1),
 .we_spr(u08_sspr),.we_pal(u08_spal),
 .uds(u08_suds),.lds(u08_slds));
// U167: the one shared Family 68000 MUST NOT start power-up vectors
// until the 64KB common TOYBOX/MCU M10K scrub is complete. Formerly the
// CPU reset was released when the VIEW2 scrub completed; the Family BUS
// itself remained in reset (u_machine .rst(...|~u60_shared_mcu_ready))
// for another 32,768 clocks, making CPU vector fetch issue into a held
// peripheral bus. This is Family-only, no change to Tier1/CALC3 timing.
wire u08_main_cpu_reset=
 u08_scrub_reset | !game_ready | !u08_vmem_ready | clean_hold |
 (uni_family_active && !u60_shared_mcu_ready) |
 !(uni_family_active||u28_tier_or_calc3||uni_bw_active);
// Unified U04: ONE physical 48MHz-domain fx68k lives at the FPGA top.
// Other boards will plug into backend slots 0-2, not duplicate the CPU.
wire [3:0] u04_as_n,u04_uds_n,u04_lds_n;
wire [23:1] u04_cpu_eab;
wire [15:0] u04_cpu_out;
wire u04_cpu_rw_n,u04_active,u04_phi1,u04_phi2,u04_cpu_paused_safe;
wire [2:0] u04_cpu_fc;
wire [1:0] u04_cpu_target;
wire [15:0] u04_fam_rdata;
wire u04_fam_dtack_n,u04_fam_vpa_n,u04_fam_blocked,u04_fam_paused;
wire [2:0] u04_fam_ipl_n;
wire [2:0] u11_tier_ipl_n;
wire u11_tier_vpa_n,u11_tier_iack;
kaneko_irq #(.LINE_IRQ5(224),.LINE_IRQ4(64),.LINE_IRQ3(144))
 u_only_tier1_irq(
 .clk(clk_sys),.rst(u08_main_cpu_reset||!(u28_tier_or_calc3||uni_bw_active)),
 .calc3_io(u25_calc3_candidate),.vcnt(vcnt),
 .fc(u04_cpu_fc),.as(~(uni_bw_active?u04_as_n[2]:u25_calc3_candidate?u04_as_n[1]:u04_as_n[0])),.a_level(u04_cpu_eab[3:1]),
 .ipl_n(u11_tier_ipl_n),.vpa_n(u11_tier_vpa_n),
 .iack(u11_tier_iack));
wire [7:0] u04_unified_id=(uni_family_active||u28_tier_or_calc3||uni_bw_active) ? uni_game_id : 8'hff;
kaneko_unified_m68k_socket u_one_physical_main_68000(
 .clk48(clk_sys),.reset(u08_main_cpu_reset),.pause(uni_family_active?u04_fam_paused:pause),
 .game_id(u04_unified_id),
 .backend_read_data({u04_fam_rdata,u644_bw_rdata,u09_t1_data,u09_t1_data}),
 .backend_dtack_n({u04_fam_dtack_n,u644_bw_dtack_n,u09_t1_ack_n,u09_t1_ack_n}),
 .backend_ipl_n({u04_fam_ipl_n,u644_bw_ipl_n,u11_tier_ipl_n,u11_tier_ipl_n}),
 .backend_vpa_n({u04_fam_vpa_n,u644_bw_vpa_n,u11_tier_vpa_n,u11_tier_vpa_n}),
 .backend_as_n(u04_as_n),.backend_uds_n(u04_uds_n),
 .backend_lds_n(u04_lds_n),.cpu_word_address(u04_cpu_eab),
 .cpu_write_data(u04_cpu_out),.cpu_read_n(u04_cpu_rw_n),
 .cpu_function_code(u04_cpu_fc),.active(u04_active),
 .cpu_target(u04_cpu_target),.cpu_phi1(u04_phi1),.cpu_phi2(u04_phi2),.cpu_paused_safe(u04_cpu_paused_safe));

// U644 FIRST REAL BW002 SLOT-2 68000 CPU bus + physical SDRAM ROM + workRAM.
// Other board types and all GP2 dual CPU requests remain protected.
wire u644_bw_oki_write,u644_bw_ym0_we,u644_bw_ym1_we;
wire [7:0] u644_bw_oki_byte,u644_bw_ym_byte;
wire [3:0] u644_bw_ym_reg;
wire u644_bw_bgscroll_write,u644_bw_bright_write,u644_bw_page_write;
wire [15:0] u644_bw_palette_din;
wire [11:0] u644_bw_sprite_addr;
wire [12:0] u644_bw_view2_addr;
wire [10:0] u644_bw_palette_addr;
wire [3:0] u644_bw_sprreg_addr,u644_bw_v2reg_addr;
wire u644_bw_spr_we,u644_bw_pal_we,u644_bw_v2_we;
wire u644_bw_sprreg_we,u644_bw_v2reg_we;
wire [14:0] u644_bw_mem_addr =
 u644_bw_bus_cs[2]?{3'd0,u644_bw_sprite_addr} :
 u644_bw_bus_cs[3]?{4'd0,u644_bw_palette_addr} :
 {2'd0,u644_bw_view2_addr};
wire [15:0] u649_bw_scroll;
wire [7:0] u649_bw_brightness,u649_bw_selection;
kaneko_bw002_bg15_cpu_regs u649_real_bw002_bg_registers(
 .clk(clk_sys),.reset(u08_main_cpu_reset),.active(uni_bw_active),
 .scroll_we(u644_bw_bgscroll_write),.bright_we(u644_bw_bright_write),
 .select_we(u644_bw_page_write),
 .uds(!u04_uds_n[2]),.lds(!u04_lds_n[2]),
 .cpu_wdata(u644_bw_palette_din),
 .scroll(u649_bw_scroll),.brightness(u649_bw_brightness),
 .selection(u649_bw_selection));
kaneko_bw002_cpu_bus_backend #(.AW(SDR_AW)) u644_actual_bw002_bus(
 .clk(clk_sys),.reset(u08_main_cpu_reset),.active(uni_bw_active),
 .game_profile(uni_game_id[2:0]),
 .cpu_eab(u04_cpu_eab),.cpu_as_n(u04_as_n[2]),
 .cpu_uds_n(u04_uds_n[2]),.cpu_lds_n(u04_lds_n[2]),
 .cpu_rw_n(u04_cpu_rw_n),.cpu_fc(u04_cpu_fc),
 .cpu_wdata(u04_cpu_out),.cpu_rdata(u644_bw_rdata),
 .cpu_dtack_n(u644_bw_dtack_n),
 .rom_req(u644_bw_rom_req),.rom_addr(u644_bw_rom_addr),
 .rom_ack(cpu_ack),.rom_data(cpu_dout),
 .bus_cs(u644_bw_bus_cs),
 .wram_addr(u644_bw_wram_addr),.wram_wdata(u644_bw_wram_din),
 .wram_we_hi(u644_bw_wram_hi),.wram_we_lo(u644_bw_wram_lo),
 .wram_rdata(u10_wram_q),
 .sprite_addr(u644_bw_sprite_addr),.view2_addr(u644_bw_view2_addr),
 .palette_addr(u644_bw_palette_addr),
 .sprite_reg_addr(u644_bw_sprreg_addr),.view2_reg_addr(u644_bw_v2reg_addr),
 .ram_write_data(u644_bw_palette_din),
 .sprite_we(u644_bw_spr_we),.view2_we(u644_bw_v2_we),
 .palette_we(u644_bw_pal_we),
 .sprite_reg_we(u644_bw_sprreg_we),.view2_reg_we(u644_bw_v2reg_we),
 .sprite_rdata(vmem_q_spr),.view2_rdata(vmem_q_vram0),
 .palette_rdata(vmem_q_pal),.sprite_reg_rdata(u12_srq),
 .view2_reg_rdata(u12_r0q),
 .bg_scroll_we(u644_bw_bgscroll_write),.bg_bright_we(u644_bw_bright_write),
 .bg_select_we(u644_bw_page_write),
 .ym0_we(u644_bw_ym0_we),.ym1_we(u644_bw_ym1_we),
 .oki_we(u644_bw_oki_write),.ym_reg(u644_bw_ym_reg),
 .ym_data(u644_bw_ym_byte),.oki_data(u644_bw_oki_byte),
 .ym0_rdata(u19_ym0_q),.ym1_rdata(u19_ym1_q),.oki_rdata(u20_oki_q),
 .in_p1(p1),.in_p2(p2),.in_system(sys),
 .bg_scroll_rdata(u649_bw_scroll),
 .bg_bright_rdata(u649_bw_brightness),
 .bg_select_rdata(u649_bw_selection),
 .unmapped(u644_bw_unmapped),.unmapped_addr(u644_bw_bad_addr));
// Reuse original IRQ generator: BW002 MAME uses IRQ4/3/5 at 64/144/224,
// same shared 12MHz CPU and IACK/VPA scheduling as Tier1.
assign u644_bw_ipl_n=uni_bw_active?u11_tier_ipl_n:3'b111;
assign u644_bw_vpa_n=uni_bw_active?u11_tier_vpa_n:1'b1;

// DIAGNOSTIC SOURCE STAGE ONLY: sprite palettes/VIEW2, bitmap brightness,
// native high-colour ROM DMA and 2x YM+OKI audio are not yet multiplexed,
// therefore BW002 must not be advertised or physically released as playable.

// Unified U03: physical RAM is now owned by main FPGA top, not Family backend.
// Exactly one instance is re-used when Tier1/CALC3/BW002 are wired.
wire [14:0] vmem_cpu_addr;
wire [15:0] vmem_cpu_din;
wire vmem_we_vram0,vmem_we_vram1,vmem_we_spr,vmem_we_pal;
wire vmem_uds,vmem_lds;
wire [15:0] vmem_q_vram0,vmem_q_vram1,vmem_q_spr,vmem_q_pal;
// M2638 candidate: inherited GP2-inactive RAM. Preserve scrub timing.
assign vmem_q_vram0='0;
assign vmem_q_vram1='0;
assign vmem_q_spr='0;
assign vmem_q_pal='0;
assign c0t0q='0;
assign c0t1q='0;
assign c1t0q='0;
assign c1t1q='0;
assign c0s0q='0;
assign c0s1q='0;
assign c1s0q='0;
assign c1s1q='0;
assign vsprq='0;
assign vpalq='0;
wire toyrom_req,toyrom_ready;wire [15:0] toyrom_addr;wire [7:0] toyrom_data;
kaneko_bloodwar_machine #(.SDR_AW(SDR_AW)) u_machine(
 .shared_cpu_eab(u04_cpu_eab),.shared_cpu_wdata(u04_cpu_out),
 .shared_cpu_as_n(u04_as_n[3]),.shared_cpu_uds_n(u04_uds_n[3]),
 .shared_cpu_lds_n(u04_lds_n[3]),.shared_cpu_rw_n(u04_cpu_rw_n),
 .shared_cpu_fc(u04_cpu_fc),
 .shared_cpu_phi1(u04_phi1),.shared_cpu_phi2(u04_phi2),
 .shared_cpu_paused(u04_cpu_paused_safe),
 .family_cpu_rdata(u04_fam_rdata),.family_cpu_dtack_n(u04_fam_dtack_n),
 .family_cpu_ipl_n(u04_fam_ipl_n),.family_cpu_vpa_n(u04_fam_vpa_n),
 .family_cpu_blocked_out(u04_fam_blocked),
 .family_cpu_pause_out(u04_fam_paused),
 .shared_mcu_cpu_q(u60_f_cpu_q),.shared_mcu_byte_q(u60_f_mcu_q),
 .shared_mcu_cpu_en(u60_f_cpu_en),.shared_mcu_cpu_we(u60_f_cpu_we),
 .shared_mcu_cpu_be(u60_f_cpu_be),.shared_mcu_cpu_addr(u60_f_cpu_addr),
 .shared_mcu_cpu_data(u60_f_cpu_din),
 .shared_mcu_side_en(u60_f_mcu_en),.shared_mcu_side_we(u60_f_mcu_we),
 .shared_mcu_side_addr(u60_f_mcu_addr),.shared_mcu_side_data(u60_f_mcu_din),
 .shared_vmem_ready(u08_vmem_ready),
 .external_shared_wram_q(u10_wram_q),
 .family_wram_addr(u10_fam_wram_addr),
 .family_wram_din(u10_fam_wram_din),
 .family_wram_we_hi(u10_fam_wram_hi),
 .family_wram_we_lo(u10_fam_wram_lo),
 .clk(clk_sys),.rst(rst_sys|~game_ready|~u60_shared_mcu_ready),.pause(pause),.vcnt(vcnt),.rom_req(cpu_req),.rom_addr(cpu_addr),.rom_ack(cpu_ack),.rom_dout(cpu_dout),
 .in_p1(p1),.in_p2(p2),.in_system(sys),.in_extra(extra),.dsw((game_id==3'd0)?16'hfe00:16'hff00),.game_id(game_id),
 .vmem_cpu_addr(vmem_cpu_addr),.vmem_cpu_din(vmem_cpu_din),
 .vmem_we_vram0(vmem_we_vram0),.vmem_we_vram1(vmem_we_vram1),
 .vmem_we_spr(vmem_we_spr),.vmem_we_pal(vmem_we_pal),
 .vmem_uds(vmem_uds),.vmem_lds(vmem_lds),
 .vmem_q_vram0(vmem_q_vram0),.vmem_q_vram1(vmem_q_vram1),
 .vmem_q_spr(vmem_q_spr),.vmem_q_pal(vmem_q_pal),
 .oki0_q(oki_q0),.oki1_q(oki_q1),.oki0_we(oki0_we),.oki1_we(oki1_we),.oki_din(oki_din),.oki_bank0_we(b0we),.oki_bank1_we(b1we),.oki_bank_data(bank),.display_enable(display_enable),.bus_cycles(bus_cycles),.unmapped_hit(unmapped),.unmapped_addr(unmapped_addr),
 .c0_t0_addr(c0t0a),.c0_t1_addr(c0t1a),.c1_t0_addr(c1t0a),.c1_t1_addr(c1t1a),.c0_t0_q(c0t0q),.c0_t1_q(c0t1q),.c1_t0_q(c1t0q),.c1_t1_q(c1t1q),
 .c0_s0_addr(c0s0a),.c0_s1_addr(c0s1a),.c1_s0_addr(c1s0a),.c1_s1_addr(c1s1a),.c0_s0_q(c0s0q),.c0_s1_q(c0s1q),.c1_s0_q(c1s0q),.c1_s1_q(c1s1q),
 .video_spr_addr(vspra),.video_spr_q(vsprq),.video_pal_addr(vpala),.video_pal_q(vpalq),
 .v2r0_flat(u12_v2_flat0),.v2r1_flat(u12_v2_flat1),.sprreg_flat(u12_spr_flat),
 .family_reg_r0_q(u12_r0q),.family_reg_r1_q(u12_r1q),
 .family_reg_sr_q(u12_srq),.family_reg_r0_we(u12_fwe0),
 .family_reg_r1_we(u12_fwe1),.family_reg_sr_we(u12_fwespr),
 .family_reg_addr(u12_faddr),.family_reg_din(u12_fdin),
 .family_reg_uds(u12_fuds),.family_reg_lds(u12_flds),
 .toyrom_req(toyrom_req),.toyrom_addr(toyrom_addr),.toyrom_ready(toyrom_ready),.toyrom_data(toyrom_data),
 .backup_addr(backup_addr),.backup_din(backup_data),.backup_we(backup_we),.backup_q(backup_q),.backup_dirty(backup_dirty),.backup_busy(backup_busy),.backup_dirty_clr(backup_dirty_clr),
 .hs_req(hs_req),.hs_addr(hs_addr),.hs_data(hs_data),.hs_hi(hs_hi),.hs_lo(hs_lo),.hs_busy(hs_busy),.hs_grant(hs_grant),.hs_q(hs_q),.debug_machine(machine_debug));
// U981 private: HPS-loaded 64KiB TOYBOX data is ALREADY at SDRAM byte 0x2910000.
// Its original word-swapped byte lane is preserved in U978. DO NOT reinstantiate the
// 64 M10K ROM. Family requests cross 48->96 via a stable-address toggle mailbox.
wire u981_toy48_sreq,u981_toy48_sack,u981_toy96_sreq,u981_toy96_sack,u981_toy_cdc_busy;
wire [SDR_AW:1] u981_toy48_saddr,u981_toy96_saddr;
wire [63:0] u981_toy48_sdata,u981_toy96_sdata;
kaneko_toybox_sdram_reader_u978 #(.AW(SDR_AW),.BASE_BYTE(26'h2910000))
 u981_toybox_rom_from_sdram(
 .clk(clk_sys),.reset(rst_sys|~game_ready),.rom_loaded(game_ready),
 .req(toyrom_req),.addr(toyrom_addr),.ready(toyrom_ready),.data(toyrom_data),
 .s_req(u981_toy48_sreq),.s_addr(u981_toy48_saddr),
 .s_ack(u981_toy48_sack),.s_data(u981_toy48_sdata));
kaneko_family_port9_48to96_cdc_u980 #(.AW(SDR_AW)) u981_family_48_96(
 .clk48(clk_sys),.clk96(clk_sdram),.reset(rst_sys|~game_ready),
 .family_active(uni_game_id>=8'h30 && uni_game_id<=8'h35),
 .rom_loaded(game_ready),
 .cpu_s_req(u981_toy48_sreq),.cpu_s_word_addr(u981_toy48_saddr),
 .cpu_s_ack(u981_toy48_sack),.cpu_s_burst(u981_toy48_sdata),
 .port_s_req(u981_toy96_sreq),.port_s_word_addr(u981_toy96_saddr),
 .port_s_ack(u981_toy96_sack),.port_s_burst(u981_toy96_sdata),
 .busy(u981_toy_cdc_busy));
// U34 CALC3 user-ROM table index15 validation, original ROM only.
 // The Family TOYBOX ROM is a dedicated 48MHz M10K cache, so the 10th
 // SDRAM read channel was physically IDLE in the U33 top.
 // No 11th port; no raster/gameplay clock adjustments, read-only client.
 // MRA index0 order: 0x40000 main 68000 bytes then 0x20000 CALC3 raw ROM.
 wire u34_scan_reset=rst_por||!game_ready||!u25_calc3_candidate||
                     u08_main_cpu_reset;
 reg u34_scan_started=0;
 wire u34_scan_start=!u34_scan_reset&&!u34_scan_started;
 always_ff @(posedge clk_sys)
   if(u34_scan_reset)u34_scan_started<=0;
   else if(u34_scan_start)u34_scan_started<=1;
 wire u34_scan_req,u34_scan_ack,u34_scan_valid,u34_scan_error;
 wire u34_scan_busy;
 wire [16:0] u34_scan_addr;
 wire [7:0] u34_scan_byte,u34_scan_count,u34_scan_mode;
 wire [15:0] u34_scan_len;
 // U51 original-ROM preboot classifier: candidate computed but CPU
 // protection gate remains fail-closed until 68000 bootstrap testing.
 wire u51_boot_candidate;
 kaneko_calc3_boot_auth_gate u51_proposed_boot_gate(
 .reset(u34_scan_reset),.rom_loaded(game_ready),
 .scan_valid(u34_scan_valid),.scan_error(u34_scan_error),
 .game_id(uni_game_id),.count(u34_scan_count),
 .mode(u34_scan_mode),.payload_length(u34_scan_len),
 .boot_candidate(u51_boot_candidate));
// U54 registered boot profile candidate; NEVER wired to CPU readiness.
wire u54_boot_profile_authorized;
wire u56_cpu_protection_ready,u56_fatal_latched;
kaneko_calc3_cpu_boot_permit u56_staged_cpu_release(
 .clk(clk_sys),.reset(u34_scan_reset),
 .game_active(u25_calc3_candidate),.rom_loaded(game_ready),
 .boot_profile_authenticated(u54_boot_profile_authorized),
 .runtime_scan_error(u48_scan_error),.stream_error(u49_stream_error),
 .dma_error(u49_dma_error),.pointer_error(u49_ptr_fault),
 .cpu_protection_ready(u56_cpu_protection_ready),
 .fatal_latched(u56_fatal_latched));
kaneko_calc3_boot_auth_lifetime u54_profile_lifetime(
 .clk(clk_sys),.reset(u34_scan_reset),.rom_loaded(game_ready),
 .boot_scan_valid(u34_scan_valid),.boot_scan_error(u34_scan_error),
 .runtime_critical_error(u48_scan_error),
 .game_id(uni_game_id),.count(u34_scan_count),
 .mode(u34_scan_mode),.payload_length(u34_scan_len),
 .profile_authorized(u54_boot_profile_authorized));
 wire u34_mode08_verified=u34_scan_valid&&!u34_scan_error&&
   u34_scan_mode==8'h08&&u34_scan_len==16'd0&&
   ((uni_game_id==8'h10&&u34_scan_count==8'd44)||
    (uni_game_id==8'h11&&u34_scan_count==8'd46));
 kaneko_calc3_rawrom_table_scan u34_real_rom_table15(
 .clk(clk_sys),.reset(u34_scan_reset),.start(u34_scan_start),
 .target(8'd15),.rom_req(u34_scan_req),.rom_addr(u34_scan_addr),
 .rom_ack(u34_scan_ack),.rom_byte(u34_scan_byte),
 .busy(u34_scan_busy),.valid(u34_scan_valid),.error(u34_scan_error),
 .count(u34_scan_count),.mode(u34_scan_mode),.flags(),.key(),
 .inline_size(),.inline_start(),.payload_start(),.payload_length(u34_scan_len));
 // U47: one authentic original-ROM SDRAM reader shared by three
 // exclusively acknowledged byte clients. Runtime scan/decrypt requests
 // stay disabled until command-descriptor integration has been proven.
 wire u47_physical_byte_req,u47_physical_byte_ack,u47_busy;
 wire [16:0] u47_physical_byte_addr;
 wire [7:0] u47_physical_byte_data;
 // U48: command-parser's ACTUAL table index selects a second ROM
 // metadata scanner. Runtime DMA and CPU are intentionally fail-closed.
 wire u47_runtime_scan_req,u47_stream_req;
 wire [16:0] u47_runtime_scan_addr,u47_stream_addr;
 // U53: only current user-ROM table metadata can authorize EEPROM save.
 // A latched table-ID equality prevents stale metadata cross-command ACK.
 reg [7:0] u53_scanned_table=0;
 always_ff @(posedge clk_sys)
   if(u26_reset)u53_scanned_table<=0;
   else if(u48_command_start)u53_scanned_table<=u31_xfer_table;
 wire u53_mode08_verified=u31_xfer_valid&&u48_command_seen&&
        (u53_scanned_table==u31_xfer_table)&&
        u48_scan_valid&&!u48_scan_busy&&!u48_scan_error&&u48_scan_mode==8'h08&&
        u48_scan_payload_len==16'd0;
 wire u48_scan_busy,u48_scan_valid,u48_scan_error;
 wire [7:0] u48_scan_count,u48_scan_mode,u48_scan_flags,u48_scan_key;
 wire [7:0] u48_scan_inline_size;
 wire [16:0] u48_scan_inline_start,u48_scan_payload_start;
 wire [15:0] u48_scan_payload_len;
 reg u48_command_seen=0;
 wire u48_command_start=u31_xfer_valid&&!u48_command_seen&&
      u34_scan_valid&&!u34_scan_busy&&!u34_scan_error;
 always_ff @(posedge clk_sys)begin
   if(u34_scan_reset||!u31_xfer_valid)u48_command_seen<=0;
   else if(u48_command_start)u48_command_seen<=1;
 end
 kaneko_calc3_rawrom_table_scan u48_runtime_original_table(
 .clk(clk_sys),.reset(u34_scan_reset),.start(u48_command_start),
 .target(u31_xfer_table),
 .rom_req(u47_runtime_scan_req),.rom_addr(u47_runtime_scan_addr),
 .rom_ack(u47_runtime_scan_ack),.rom_byte(u47_runtime_scan_data),
 .busy(u48_scan_busy),.valid(u48_scan_valid),.error(u48_scan_error),
 .count(u48_scan_count),.mode(u48_scan_mode),.flags(u48_scan_flags),
 .key(u48_scan_key),.inline_size(u48_scan_inline_size),
 .inline_start(u48_scan_inline_start),
 .payload_start(u48_scan_payload_start),
 .payload_length(u48_scan_payload_len));
 wire u47_runtime_scan_ack,u47_stream_ack;
 wire [7:0] u47_runtime_scan_data,u47_stream_data;

 // U49 staged real descriptor -> original ROM stream -> MAME-correct RAM
 // header/body/writeback. CPU remains PROTECTION-HELD and no hardware RBF.
 wire [31:0] u49_init_ptr,u49_current_ptr,u49_next_ptr;
 wire [15:0] u49_cmd_addr;
 wire [7:0] u49_cmd_unk;
 wire u49_ptr_ready,u49_ptr_active,u49_ptr_fault,u49_ptr_allowed;
 wire u49_stream_valid,u49_stream_last,u49_stream_ready;
 wire [7:0] u49_stream_byte;
 wire [15:0] u49_stream_index;
 wire u49_stream_busy,u49_stream_done,u49_stream_error;
 wire u49_dma_busy,u49_dma_done,u49_dma_error,u49_dma_en,u49_dma_we;
 wire [15:0] u49_dma_addr;
 wire [7:0] u49_dma_data;
 reg u49_started=0;
 // U50: original-ROM MAME nonzero payload tables are mode 00/01/02/03
 // only. Do NOT transfer on unrecognised 04/05/06/07/08/09..FF modes.
 // MAME verified 89 nonempty CALC3 tables across the three originals.
 wire u49_mode_auth=(u48_scan_mode<=8'h03)&&
                    (u48_scan_payload_len>=16'd2);
 wire u49_transfer_start=u31_xfer_valid&&!u49_started&&
            u48_command_seen&&(u53_scanned_table==u31_xfer_table)&&
            u48_scan_valid&&!u48_scan_busy&&!u48_scan_error&&
            u49_ptr_allowed&&
            u49_mode_auth&&!u31_save_busy;
 always_ff @(posedge clk_sys)
   if(u26_reset||!u31_xfer_valid)u49_started<=0;
   else if(u49_transfer_start)u49_started<=1;
 // One user command is accepted by U26 only after authentic EEPROM save
 // OR full U44 MCU RAM body, header and pointer writeback, never on start.
 // U52: pinned MAME calc3.cpp mode07 with zero payload returns length=0
 // and performs NO RAM/EEPROM writes and NO current-pointer update.
 // Acknowledge only the genuinely scanned current descriptor, after init.
 // u48_command_seen prevents ACK of stale previous scanner.valid.
 wire u52_mode07_noop_ready=u31_xfer_valid&&u26_done&&
   u48_command_seen&&(u53_scanned_table==u31_xfer_table)&&
   u48_scan_valid&&!u48_scan_busy&&!u48_scan_error&&
   u48_scan_mode==8'h07&&u48_scan_payload_len==16'd0&&
   !u49_dma_busy&&!u31_save_busy;
 // U365 genuine MAME CALC3 mode 06: zero-length table has NO byte DMA,
 // it resets the active MCU ROM write/stack address to 0x00202000.
 // Original ROM metadata: 4 mode06 entries each B.Rap version, 26 Shogun.
 // No fake payload, no corrupted 4-byte pointer side effect.
 // Exact current descriptor/CPU-originating transfer, not a stale scanner.
 wire u365_mode06_desc=u31_xfer_valid&&u26_done&&u48_command_seen&&
    u53_scanned_table==u31_xfer_table&&
    u48_scan_valid&&!u48_scan_busy&&!u48_scan_error&&
    u48_scan_mode==8'h06&&u48_scan_payload_len==16'd0&&
    !u31_save_busy&&!u49_dma_busy&&!u49_stream_busy&&
    u49_ptr_ready&&!u49_ptr_active&&!u49_ptr_fault;
 reg u365_mode06_issued=1'b0;
 wire u365_mode06_reset=u365_mode06_desc&&!u365_mode06_issued;
 always_ff @(posedge clk_sys) begin
  if(u26_reset||!u31_xfer_valid)u365_mode06_issued<=1'b0;
  else if(u365_mode06_reset)u365_mode06_issued<=1'b1;
 end
 // Two-phase real pointer update: ACK only after the next address is
 // visibly registered to original MAME 0x202000, never merely at start.
 wire u365_mode06_cpu_ready=u365_mode06_desc&&u365_mode06_issued&&
    (u49_current_ptr==32'h00202000);
 wire u49_cpu_xfer_ready=u31_xfer_ready||u52_mode07_noop_ready||
     u365_mode06_cpu_ready||
     (u31_xfer_valid&&u49_dma_done&&!u49_dma_error&&
      !u49_stream_error&&u49_ptr_active);
 kaneko_calc3_runtime_pointer u49_real_stack_pointer(
 .clk(clk_sys),.reset(u26_reset),.game_id(uni_game_id),
 .init_done_level(u26_done),.init_address(u49_init_ptr),
 .transfer_begin(u49_transfer_start),
 .transfer_commit(u49_dma_done),
 .transfer_error(u49_stream_error||u49_dma_error),
 .transfer_next_address(u49_next_ptr),
 .mode06_reset(u365_mode06_reset),
 .transfer_allowed(u49_ptr_allowed),.current_address(u49_current_ptr),
 .ready(u49_ptr_ready),.active(u49_ptr_active),.fault(u49_ptr_fault));
 kaneko_calc3_rom_decrypt_stream u49_authentic_calc3_rom_stream(
 .clk(clk_sys),.reset(u26_reset),.start(u49_transfer_start),
 .payload_base(u48_scan_payload_start),
 .inline_base(u48_scan_inline_start),
 .payload_length(u48_scan_payload_len),
 .inline_size(u48_scan_inline_size),.flags(u48_scan_flags),
 .key_id(u48_scan_key),
 .rom_req(u47_stream_req),.rom_addr(u47_stream_addr),
 .rom_ack(u47_stream_ack),.rom_data(u47_stream_data),
 .out_valid(u49_stream_valid),.out_data(u49_stream_byte),
 .out_index(u49_stream_index),.out_last(u49_stream_last),
 .out_ready(u49_stream_ready),
 .busy(u49_stream_busy),.done(u49_stream_done),
 .error(u49_stream_error));
 kaneko_calc3_mame_transfer_writer u49_real_mame_ram_dma(
 .clk(clk_sys),.reset(u26_reset),.start(u49_transfer_start),
 .current_write_address(u49_current_ptr),
 .command_address(u49_cmd_addr),.command_unknown(u49_cmd_unk),
 .payload_length(u48_scan_payload_len),
 .stream_valid(u49_stream_valid),.stream_data(u49_stream_byte),
 .stream_index(u49_stream_index),.stream_last(u49_stream_last),
 .stream_done(u49_stream_done),.stream_error(u49_stream_error),
 .memory_grant(u46_dma_grant),
 .stream_ready(u49_stream_ready),
 .mcu_en(u49_dma_en),.mcu_we(u49_dma_we),
 .mcu_addr(u49_dma_addr),.mcu_data(u49_dma_data),
 .busy(u49_dma_busy),.done(u49_dma_done),
 .error(u49_dma_error),.next_write_address(u49_next_ptr));
 kaneko_calc3_port9_byte_arbiter u47_original_rom_owner(
 .clk(clk_sys),.reset(u34_scan_reset),
 .boot_req(u34_scan_req),.boot_addr(u34_scan_addr),
 .boot_ack(u34_scan_ack),.boot_data(u34_scan_byte),
 .scan_req(u47_runtime_scan_req),.scan_addr(u47_runtime_scan_addr),
 .scan_ack(u47_runtime_scan_ack),.scan_data(u47_runtime_scan_data),
 .stream_req(u47_stream_req),.stream_addr(u47_stream_addr),
 .stream_ack(u47_stream_ack),.stream_data(u47_stream_data),
 .byte_req(u47_physical_byte_req),.byte_addr(u47_physical_byte_addr),
 .byte_ack(u47_physical_byte_ack),.byte_data(u47_physical_byte_data),
 .active(u47_busy));
 kaneko_calc3_sdram_byte_reader #(.AW(SDR_AW),.BASE_BYTE(26'h0040000))
 u34_original_rom_byte_bus(
 .clk(clk_sys),.reset(u34_scan_reset),
 .byte_req(u47_physical_byte_req),.byte_offset(u47_physical_byte_addr),
 .byte_ack(u47_physical_byte_ack),.byte_data(u47_physical_byte_data),
 .s_req(u76_calc3_native_req),.s_addr(u76_calc3_native_addr),
 .s_ack(u76_calc3_native_ack),.s_data(u76_calc3_native_burst));

// Original CALC3 SDRAM 64-bit burst request originates in 48MHz clk_sys.
// A separate CDC moves that request and reply safely into clk_sdram96.
// All board modes share EXACTLY ONE physical SDRAM port9.
wire u76_calc3_native_req,u76_calc3_native_ack;
wire [SDR_AW:1] u76_calc3_native_addr;
wire [63:0] u76_calc3_native_burst;
wire u76_calc3_96_req,u76_calc3_96_ack,u76_calc3_96_busy;
wire [SDR_AW:1] u76_calc3_96_addr;
wire [63:0] u76_calc3_96_burst;
kaneko_calc3_port9_48to96_cdc #(.AW(SDR_AW)) u76_real_calc3_clock_bridge(
 .clk48(clk_sys),.clk96(clk_sdram),.reset(u34_scan_reset),
 .calc3_active(u25_calc3_candidate),.rom_loaded(game_ready),
 .cpu_s_req(u76_calc3_native_req),.cpu_s_word_addr(u76_calc3_native_addr),
 .cpu_s_ack(u76_calc3_native_ack),.cpu_s_burst(u76_calc3_native_burst),
 .port_s_req(u76_calc3_96_req),.port_s_word_addr(u76_calc3_96_addr),
 .port_s_ack(u76_calc3_96_ack),.port_s_burst(u76_calc3_96_burst),
 .busy(u76_calc3_96_busy));

// The game epoch must come from ACTUAL ROM loader state, not a constant
// or manually injected test number, to reject same-game stale replies.
wire u76_loaded_96;
wire [7:0] u76_game_id_96;
wire [15:0] u76_rom_epoch;
kaneko_unified_rom_epoch_96 u76_real_rom_epoch(
 .clk48(clk_sys),.clk96(clk_sdram),.por_reset(rst_por),
 .rom_loaded_48(game_ready),.game_id_48(uni_game_id),
 .rom_loaded_96(u76_loaded_96),.game_id_96(u76_game_id_96),
 .rom_epoch(u76_rom_epoch));
wire u76_gp2_unused_ack,u76_dual_fault,u76_bad_gp2_addr,u76_pending;
wire [63:0] u76_gp2_unused_data;

// U654 GP2: ACTUAL two physical fx68k CPU instances @ 13.5MHz fractional
// CE from existing 48MHz SYS=VIDEO; SDRAM96 remains exact 2x clock.
// Both CPU program ROM fetch streams arbitrate through ONE GP2 fabric,
// through ONE epoch-guarded existing SDRAM port9. No new memory port.
// Fail CLOSED on unmapped peripherals: until CPU1/2 workRAM, palette,
// graphics, NMI/MCU, EEPROM, control and audio backends are finished,
// the CPU will safely WAIT rather than fake gameplay success.
wire u654_gp2_native_req,u654_gp2_main_bad_rom,u654_gp2_sub_bad_rom;
wire u654_gp2_main_rom_ack,u654_gp2_sub_rom_ack,u654_gp2_busy;
wire [26:0] u654_gp2_native_byte_addr;
wire [23:1] u654_gp2_main_addr,u654_gp2_sub_addr;
wire u654_gp2_main_as_n,u654_gp2_sub_as_n;
wire [15:0] u696_main_wdata,u696_sub_wdata;
wire u696_main_uds_n,u696_main_lds_n,u696_main_rw_n;
wire u696_sub_uds_n,u696_sub_lds_n,u696_sub_rw_n;
wire [23:0] u696_main_cs;
wire [4:0] u696_main_aux_cs;
wire [6:0] u696_sub_cs;
wire [15:0] u696_main_ram_data,u696_sub_ram_data;
wire [15:0]u757_scrollx0,u757_scrolly0,u757_scrollx1,u757_scrolly1;
wire [15:0]u757_gp2_scroll_rdata;
wire [15:0]u763_gp2_input_rdata;
wire u763_gp2_input_dtack_n;
wire u763_main_complete_ext_dtack_n=u757_main_bus_dtack_n&&u763_gp2_input_dtack_n;
wire [15:0]u763_main_complete_ext_rdata=u763_gp2_input_dtack_n?
  u757_main_bus_rdata:u763_gp2_input_rdata;
// M283: original GP2 P1/P2 START held until authentic MAIN 68000
// input register 780000/780002 bit14 read is physically ACKed.
// Prevents original 88-frame CPU polling gap losing a six-frame press.
wire[1:0]u1857_gp2_stable_start;
wire[15:0]u1857_start_host_edges;
wire [1:0]u1857_real_phys_start_seen;
wire [15:0]u1857_real_phys_start_ACK_events;
gp2_m963_start_until_real_main_input_ack u1857_real_GP2_missed_start_repair(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active),
 .game_ready(game_ready),.frame_tick(frame_tick),
 .host_start({start2,start1}),
 .main_as_n(u654_gp2_main_as_n),.main_rw_n(u696_main_rw_n),
 .main_dtack_n(u1845_main_ack_n),.main_fc(u747_main_fc),
 .main_addr(u654_gp2_main_addr),.main_rdata(u1845_main_rdata),
 .start_to_gp2_68000(u1857_gp2_stable_start),
 .real_cpu_ack_seen(u1857_real_phys_start_seen),
 .host_start_edges(u1857_start_host_edges),
 .acknowledged_start_events(u1857_real_phys_start_ACK_events));
wire [7:0] gp2_m372_dsw1,gp2_m372_dsw2;
gp2_mame_osd_dsw_m372 uM372_GP2_ORIGINAL_DIP_SWITCHES(
 .status(status),.dsw1(gp2_m372_dsw1),.dsw2(gp2_m372_dsw2));
// M735 GP2-only 68000 input-ack-qualified credit events, one physical
// host press = one real accepted MAME CPU1 coin, never a fake MCU ACK.
// This is INDEPENDENT of existing Family/Tier coin pulse and MiSTer map.
wire[1:0] uM733_coin_wait_for_real_68k,uM733_CPUACK_seen;
wire[15:0] uM733_host_presses,uM733_real_ack_events;
gp2_m733_coin_until_real_main_input_ack uM733_GP2_REAL_COIN_EVENT(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active),
 .game_ready(game_ready),.frame_tick(frame_tick),
 .host_coin({coin2_raw,coin1_raw}),
 .main_as_n(u654_gp2_main_as_n),.main_rw_n(u696_main_rw_n),
 .main_dtack_n(u1845_main_ack_n),.main_fc(u747_main_fc),
 .main_addr(u654_gp2_main_addr),.main_rdata(u1845_main_rdata),
 .coin_to_gp2_68000(uM733_coin_wait_for_real_68k),
 .real_cpu_ack_seen(uM733_CPUACK_seen),
 .host_coin_edges(uM733_host_presses),
 .acknowledged_coin_events(uM733_real_ack_events));
gp2_mame_main_input_regs u763_gp2_MAME_CPU1_4_INPUT_WORDS(
 .clk48(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active),
 .game_ready(game_ready),.ioctl_download(ioctl_download),
 .main_addr(u654_gp2_main_addr),.main_cs(u696_main_cs),
 .main_as_n(u654_gp2_main_as_n),.main_rw_n(u696_main_rw_n),
 .main_uds_n(u696_main_uds_n),.main_lds_n(u696_main_lds_n),
 .main_fc(u747_main_fc),
 // GP2 default DSW1 & DSW2 easy/normal; OSD DIP expansion NOT yet done.
 .dsw1(gp2_m372_dsw1),.dsw2(gp2_m372_dsw2),
 .dir_up({joystick_1[3],joystick_0[3]}),
 .dir_down({joystick_1[2],joystick_0[2]}),
 .dir_left({joystick_1[1],joystick_0[1]}),
 .dir_right({joystick_1[0],joystick_0[0]}),
 .button1({joystick_1[4],joystick_0[4]}),
 .button2({joystick_1[5],joystick_0[5]}),
 .button3({joystick_1[9],joystick_0[9]}),
 .start(u1857_gp2_stable_start),.coin(uM733_coin_wait_for_real_68k),
 .service1(joystick_0[10]),.service2(joystick_1[10]),
 // Unassigned physical TILT is INACTIVE, not the MiSTer Pause button.
 .tilt(1'b0),
 .main_rdata(u763_gp2_input_rdata),
 .main_dtack_n(u763_gp2_input_dtack_n));

wire u783_oki_bank_dtack_n;
wire[15:0]u783_oki_bank_read_data;
wire[3:0]u783_oki1_bank,u783_oki2_bank;
wire[20:0]u783_oki1_sample_copy_src;
wire[21:0]u783_oki2_sample_bank_base;
// Only known MAME 0xc80001 / 0xcc0001 LOW-byte bank writes receive ACK.
// The two OKIM6295 STATUS/ADPCM DATA registers at c00001/c40001
// remain fail-closed until both authentic audio cores are connected.
gp2_mame_dual_oki_bank_ctrl u783_GP2_real_MAME_2_OKI_BankMMIO(
 .clk48(clk_sys),.reset(u654_gp2_reset),
 .active(uni_gp_active),.game_ready(game_ready),.ioctl_download(ioctl_download),
 .main_cs(u696_main_cs),
 .main_as_n(u654_gp2_main_as_n),.main_rw_n(u696_main_rw_n),
 .main_lds_n(u696_main_lds_n),.main_fc(u747_main_fc),
 .main_wdata(u696_main_wdata),
 .dtack_n(u783_oki_bank_dtack_n),.read_data(u783_oki_bank_read_data),
 .oki1_bank(u783_oki1_bank),.oki2_bank(u783_oki2_bank),
 .oki1_sample_src_byte(u783_oki1_sample_copy_src),
 .oki2_bank_byte_base(u783_oki2_sample_bank_base));
wire u1064_oki_sound_dtack_n,u1064_gp2_wr0,u1064_gp2_wr1;
 wire [15:0] u1064_oki_sound_read;
 wire signed [15:0]u1064_gp2_pcm_left,u1064_gp2_pcm_right;
 gp2_mame_oki_sound_mmio_u1064 u1064_GP2_actual_CPU1_c00001_c40001(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active),
 .rom_loaded(game_ready),.ioctl_download(ioctl_download),
 .main_cs(u696_main_cs),.main_as_n(u654_gp2_main_as_n),
 .main_rw_n(u696_main_rw_n),.main_lds_n(u696_main_lds_n),.main_fc(u747_main_fc),
 .main_wdata(u696_main_wdata),.status0(oki_q0),.status1(oki_q1),
 .dtack_n(u1064_oki_sound_dtack_n),.wr0(u1064_gp2_wr0),.wr1(u1064_gp2_wr1),
 .read_data(u1064_oki_sound_read));
 wire u783_complete_main_dtack_n=
  u763_main_complete_ext_dtack_n&&u783_oki_bank_dtack_n&&u1064_oki_sound_dtack_n;

// U863 GP2 MAME 318000 EEPROM LOW byte DI(bit1), SK(bit2), CS(bit3),
// DO(read bit0). GP2-specific blank 93C46 64x16 NVRAM, not B.Rap image.
// U869 PRIVATE: HPS 128-byte save/restore and dirty upload routed through
// existing index2 HPS path. Physical MiSTer reload & GP2 MRA still UNVERIFIED.
wire u863_gp2_eeprom_dtack_n;
wire[15:0]u863_gp2_eeprom_read_data,u863_gp2_eeprom_latch;
wire u863_ee_cs,u863_ee_sk,u863_ee_di,u863_ee_do;
wire[15:0]u863_gp2_eeprom_bk_q;
wire u863_gp2_eeprom_dirty,u863_gp2_hps_upload_stale;
gp2_mame_eeprom_gpio_318000 u863_MAME_GP2_CPU1_318000_EEPROM(
 .clk(clk_sys),.reset(u654_gp2_reset),.gp_active(uni_gp_active),
 .rom_loaded(game_ready),.ioctl_download(ioctl_download),
 .main_cs(u696_main_cs),.main_as_n(u654_gp2_main_as_n),
 .main_rw_n(u696_main_rw_n),.main_uds_n(u696_main_uds_n),
 .main_lds_n(u696_main_lds_n),.main_fc(u747_main_fc),
 .main_wdata(u696_main_wdata),.eeprom_do(u863_ee_do),
 .eeprom_cs(u863_ee_cs),.eeprom_sk(u863_ee_sk),.eeprom_di(u863_ee_di),
 .main_dtack_n(u863_gp2_eeprom_dtack_n),
 .main_read_data(u863_gp2_eeprom_read_data),
 .eeprom_latch(u863_gp2_eeprom_latch));
kaneko_eeprom93c46_GP2_private #(.CLK_HZ(48000000)) u863_REAL_GP2_93C46(
 .clk(clk_sys),.rst(u654_gp2_reset),
 .cs(u863_ee_cs),.sk(u863_ee_sk),.di(u863_ee_di),
 .do_out(u863_ee_do),
 // U869 PRIVATE GP2 HPS index2, 64x16 words, protected by GP2 game identity.
 .bk_addr(ioctl_addr[6:1]),.bk_din(ioctl_dout),.bk_we(u869_gp2_hps_we),
 .bk_q(u863_gp2_eeprom_bk_q),.int_we(1'b0),
 .int_addr(6'd0),.int_din(16'd0),
 .dirty(u863_gp2_eeprom_dirty),.dirty_clr(backup_dirty_clr),
 .backup_upload_active(nv_upload),
 .hps_upload_stale(u863_gp2_hps_upload_stale),
 .dbg_state(),.dbg_busy(),.dbg_wen(),.dbg_cmd(),.dbg_cmd_valid());
wire u863_main_ext_dtack_n=u858_main_ext_dtack_n&&u863_gp2_eeprom_dtack_n;
wire[15:0]u863_main_ext_rdata=
 !u783_oki_bank_dtack_n && u696_main_rw_n ? u783_oki_bank_read_data :
 !u1064_oki_sound_dtack_n?u1064_oki_sound_read:
  u863_gp2_eeprom_dtack_n?u763_main_complete_ext_rdata:u863_gp2_eeprom_read_data;

wire u858_init_main_dtack_n;
wire u858_main_ext_dtack_n=u783_complete_main_dtack_n&&u858_init_main_dtack_n;
wire u757_gp2_scroll_dtack_n;
wire u757_main_bus_dtack_n=u696_main_ram_dtack_n&&u757_gp2_scroll_dtack_n;
wire [15:0]u757_main_bus_rdata=u757_gp2_scroll_dtack_n?
 u696_main_ram_data:u757_gp2_scroll_rdata;
// CPU-FC7 IACK is handled through VPA, never the external GP2 scroll regs.
gp2_mame_bg8_scroll_regs u757_gp2_REAL_MAIN_SCROLL_PERIPHERALS(
 .clk48(clk_sys),.reset(u654_gp2_reset),
 .active(uni_gp_active),.game_ready(game_ready),.ioctl_download(ioctl_download),
 .main_addr(u654_gp2_main_addr),.main_cs(u696_main_cs),
 .main_as_n(u654_gp2_main_as_n),.main_rw_n(u696_main_rw_n),
 .main_uds_n(u696_main_uds_n),.main_lds_n(u696_main_lds_n),
 .main_fc(u747_main_fc),.main_wdata(u696_main_wdata),
 .main_rdata(u757_gp2_scroll_rdata),
 .main_dtack_n(u757_gp2_scroll_dtack_n),
 .scrollx0(u757_scrollx0),.scrolly0(u757_scrolly0),
 .scrollx1(u757_scrollx1),.scrolly1(u757_scrolly1));

wire [2:0]u747_main_fc,u747_sub_fc,u747_main_ipl_n,u747_sub_ipl_n;
wire u747_main_vpa_n,u747_sub_vpa_n;
wire[6:0]u747_main_irq_pending,u747_sub_irq_pending;
// Any FC=111 IACK belongs to the 68000 AUTOVECTOR controller, not SDRAM.
wire u747_main_ram_as_n=u654_gp2_main_as_n||(u747_main_fc==3'b111);
wire u747_sub_ram_as_n=u654_gp2_sub_as_n||(u747_sub_fc==3'b111);

wire u696_main_ram_dtack_n,u696_sub_ram_dtack_n;
wire u696_ram_req,u696_ram_we;
wire [SDR_AW:1] u696_ram_word_addr;
wire [15:0] u696_ram_din;
wire [1:0] u696_ram_be;
// During SDRAM autotrain, port0 belongs ONLY to training; after game_ready,
// GP2 alone owns port0 RAM while its 68k program ROM retains port9.
// R35: game identity/mode changes only across HPS ROM reload/reset.
 // Register GP2 P0 ownership at SYS48 before any 96MHz physical SDRAM
 // transaction. Previously game_id[7]~DUPLICATE -> R11/M493/B25
 // combinational -> 96MHz sdram din_p[0] missed setup by 0.174ns.
 // Do not gate physical ACK, synthetic ACK, CPU DTACK or CPU clocks.
 reg uR35_gp2_p0_mode_eligible_q=1'b0;
 always @(posedge clk_sys)begin
  if(rst_por || u654_gp2_reset || !uni_gp_active ||
     !game_ready || ioctl_download)
   uR35_gp2_p0_mode_eligible_q<=1'b0;
  else
   uR35_gp2_p0_mode_eligible_q<=1'b1;
 end
 wire u696_gp2_ram_owns_port0=uR35_gp2_p0_mode_eligible_q;
// U828 PRIVATE safe structural integration of original 0x0c NMI2 job.
// Genuine private MAME INIT6 IRQ7 plus NMI2 queue wiring are source-only;
// original FX68K game program and PCB MCU protection remain UNVERIFIED.
wire u828_mcu_req,u828_mcu_ack,u828_mcu_done,u828_mcu_busy;
wire u828_mcu_unsupported,u828_mcu_badindex;
wire [15:0]u828_mcu_addr,u828_mcu_wdata;

// U840 PRIVATE ORIGINAL-MAME CPU2 odd NMI2 bus MMIO, queue + fully ACKed
// U799 794-entry image ROM job. Unsupported queue commands fail CLOSED;
// no invented MCU register readings or ROM CPU start bypasses.

// U873 ACTUAL ORIGINAL GP2 CPU1 68000 NMI1 register, MAME 0x680001
// LOW BYTE ONLY, and MAME main RAM queue 02 SUB->MAIN / 0A MAIN->SUB.
// Unknown commands fail closed. The original unmodified physical U368 P0
// is shared by U855 4clients + this one additional NMI1 client.
wire u873_nmi1_dtack_n,u873_nmi1_trigger;
wire[7:0]u873_nmi1_trigger_data;
wire u873_q_rd,u873_q_rd_ack,u873_q_wr,u873_q_wr_ack;
wire[15:0]u873_q_rd_word,u873_q_rd_data,u873_q_wr_word,u873_q_wr_data;
wire[1:0]u873_q_wr_be;
wire u873_dmastart,u873_dmadone,u873_dmanotsupported;
wire[7:0]u873_dma_cmd,u873_jobs;
wire[15:0]u873_dma_src,u873_dma_dst,u873_dma_size;
wire u873_queue_done,u873_queue_busy,u873_queue_unsupported,u873_queue_malformed;
wire u873_r1req,u873_r1we,u873_r1ack,u873_r2req,u873_r2we,u873_r2ack;
wire[15:0]u873_r1addr,u873_r2addr;
wire[7:0]u873_r1wd,u873_r2wd,u873_r1data,u873_r2data;
wire u873_dma_busy;
// U1847: exact original CPU1 KANEKO RAM comparison retry.
wire u1847_retry_launch,u1847_retry_pending;
wire[7:0]u1847_retry_count,u1847_bad_read_count;
wire u1847_can_launch=uni_gp_active&&game_ready&&!u654_gp2_reset&&
 !ioctl_download&&!u1566_mcu_busy&&!u1566_reply_pending&&
 !u1760_nmi2_waiting&&!u840_mcu_queue_busy&&!u873_queue_busy&&
 !u873_dma_busy&&!u873_q_rd&&!u873_q_wr&&!u1566_reply_launch;
gp2_kaneko_signature_recheck_u1847 u1847_MAME_SIGNATURE_RETRY(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active&&game_ready&&!ioctl_download),
 .enable(status[61]),.main_as_n(u654_gp2_main_as_n),
 .main_dtack_n(u1845_main_ack_n),.main_rw_n(u696_main_rw_n),
 .main_fc(u747_main_fc),.main_word_addr(u654_gp2_main_addr),
 .main_rdata(u1845_main_rdata),
 .can_launch(u1847_can_launch),
 .retry_launch(u1847_retry_launch),.retry_count(u1847_retry_count),
 .mismatch_count(u1847_bad_read_count),.pending(u1847_retry_pending)
);

// U1566 PRIVATE: MAME sub-CPU NMI2 completion -> main-RAM KANEKO reply.
// NOT original Kaneko MCU firmware. Signature sent only after real CPU2
// NMI2 bit0 rising, valid completed MCU job queue and RAM-pattern scan.
// Existing P0 NMI1 queue physical port is time-shared, never split into
// an imaginary independent SDRAM memory.
wire u1566_reply_pending;
wire u1566_mcu_busy,u1566_mcu_done,u1566_mcu_skipped;
wire u1566_mcu_rd_req,u1566_mcu_wr_req;
wire[15:0]u1566_mcu_rd_word,u1566_mcu_wr_word,u1566_mcu_wr_data;
wire[1:0]u1566_mcu_wr_be;
wire u1566_p0_rd_req,u1566_p0_wr_req,u1566_p0_rd_ack,u1566_p0_wr_ack;
wire[15:0]u1566_p0_rd_word,u1566_p0_wr_word,u1566_p0_wr_data,u1566_p0_rd_data;
wire[1:0]u1566_p0_wr_be;
wire u1566_mcu_owns_client=u1566_mcu_busy||u1566_mcu_rd_req||u1566_mcu_wr_req;
// U1760 exact MAME PR16308: process_sub_queue invokes write_kaneko
// after empty, completed OR unsupported queue, not only queue_done.
wire u1566_reply_launch,u1760_nmi2_waiting,u1760_nmi2_overflow;
gp2_pisces_sub_nmi2_reply_scheduler_private u1760_real_NMI2_to_GUARDED_KANEKO(
 .clk(clk_sys),.reset(u654_gp2_reset),
 .active(uni_gp_active),.rom_loaded(game_ready),.download(ioctl_download),
 .trigger_write(u840_nmi2_trigger),.trigger_data(u840_nmi2_trigger_byte),
 .sub_queue_busy(u840_mcu_queue_busy),
 .main_queue_busy(u873_queue_busy),.main_dma_busy(u873_dma_busy),
 .main_rd_req(u873_q_rd),.main_wr_req(u873_q_wr),
 .reply_worker_busy(u1566_mcu_busy),
 .reply_launch(u1566_reply_launch),.reply_pending(u1566_reply_pending),
 .waiting_for_sub_queue(u1760_nmi2_waiting),.overflow(u1760_nmi2_overflow));
gp2_mame_cpu2_nmi2_kaneko_reply_private u1566_MAME_CPU2_NMI2_TO_MAIN_KANEKO(
 .clk(clk_sys),.rst(u654_gp2_reset),
 .active(uni_gp_active),.rom_loaded(game_ready),
 .download(ioctl_download),.run_request(u1566_reply_launch||u1847_retry_launch),
 .rd_req(u1566_mcu_rd_req),.rd_word(u1566_mcu_rd_word),
 .rd_ack(u1566_mcu_owns_client&&u1566_p0_rd_ack),
 .rd_data(u1566_p0_rd_data),
 .wr_req(u1566_mcu_wr_req),.wr_word(u1566_mcu_wr_word),
 .wr_data(u1566_mcu_wr_data),.wr_be(u1566_mcu_wr_be),
 .wr_ack(u1566_mcu_owns_client&&u1566_p0_wr_ack),
 .done(u1566_mcu_done),.skipped(u1566_mcu_skipped),
 .busy(u1566_mcu_busy));
assign u1566_p0_rd_req=u1566_mcu_owns_client?u1566_mcu_rd_req:u873_q_rd;
assign u1566_p0_rd_word=u1566_mcu_owns_client?u1566_mcu_rd_word:u873_q_rd_word;
assign u1566_p0_wr_req=u1566_mcu_owns_client?u1566_mcu_wr_req:u873_q_wr;
assign u1566_p0_wr_word=u1566_mcu_owns_client?u1566_mcu_wr_word:u873_q_wr_word;
assign u1566_p0_wr_data=u1566_mcu_owns_client?u1566_mcu_wr_data:u873_q_wr_data;
assign u1566_p0_wr_be=u1566_mcu_owns_client?u1566_mcu_wr_be:u873_q_wr_be;
assign u873_q_rd_ack=u1566_mcu_owns_client?1'b0:u1566_p0_rd_ack;
assign u873_q_rd_data=u1566_p0_rd_data;
assign u873_q_wr_ack=u1566_mcu_owns_client?1'b0:u1566_p0_wr_ack;

gp2_mame_main_nmi1_write u873_ACTUAL_CPU1_680001_NMI1(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active),
 .rom_loaded(game_ready),.ioctl_download(ioctl_download),
 .main_cs(u696_main_cs),.main_as_n(u654_gp2_main_as_n),
 .main_rw_n(u696_main_rw_n),.main_uds_n(u696_main_uds_n),
 .main_lds_n(u696_main_lds_n),.main_fc(u747_main_fc),
 .main_data_out(u696_main_wdata),.main_dtack_n(u873_nmi1_dtack_n),
 .trigger_write(u873_nmi1_trigger),.trigger_data(u873_nmi1_trigger_data));
// GP2-1632 isolated LIVE CPU NMI1/A6 -- M493 physical SUB RAM read-only.
// This is a source-only integration stage and explicitly *not* M445+M461;
// no task completed reply or shortcut is generated. CPU A6 is read directly
// from the true 68000; all seven descriptor words travel physical port 0.
wire u1632_m493_sub_ram_rd_req,u1632_m493_sub_ram_rd_ack;
wire[23:0]u1632_m493_sub_ram_byte_addr;
wire[16:0]u1632_m493_sub_ram_offset=
 (u1632_m493_sub_ram_byte_addr-24'h100000)>>1;
wire[15:0]u1632_m493_sub_ram_rd_data;
wire u1632_m493_done,u1632_m493_valid,u1632_m493_complete,u1632_m493_rejected;
wire[23:0]u1632_m493_bound_task,u1632_m493_bound_param,u1632_m493_dest;
wire[15:0]u1632_m493_width,u1632_m493_height,u1632_m493_reads;
// R10: MAME binds task A6 while SUB CPU writes decoded BG15 pixels.
 // MAIN NMI1 is earlier than that and MUST NOT start a one-shot snapshot.
 // This input observes only a real physical-P0-ACK-served original CPU write,
 // and never modifies the CPU's DTACK, write data, ROM or SDRAM address.
wire uR10_real_sub_BG15_phys_write_ack=
 uni_gp_active&&game_ready&&!u654_gp2_reset&&!ioctl_download&&
 u1864_girl_pending&&!u654_gp2_sub_as_n&&!u696_sub_rw_n&&
 !u696_sub_ram_dtack_n&&u696_sub_cs[2]&&
 (u747_sub_fc==3'b001||u747_sub_fc==3'b101)&&
 (!u696_sub_uds_n||!u696_sub_lds_n)&&
 {u654_gp2_sub_addr,1'b0}>=24'h400000&&
 {u654_gp2_sub_addr,1'b0}<24'h500000;
wire[15:0]uR10_status_polls;
 // M1874: one physical reader owns all first-bind, alias and latest-task polls.
 wire uM1874_alias_req,uM1874_alias_valid,uM1874_alias_match;
 wire [23:0]uM1874_alias_task,uM1874_alias_response_task,uM1874_matched_task;
 wire uM1874_matched_write,uM1874_reader_idle;
 wire uM1874_queue_idle,uM1874_complete_aligned;
 wire uM1881_rejected,uM1881_incoming,uM1881_relevant_partial;
 wire [23:0]uM1881_rejected_task,uM1881_partial_task;
wire uR11_complete_pulse,uR11_clear_pulse;
gp2_pisces_native_A6_BG15_rearm_poll_r10 u1632_real_BG15_CPU_A6_phys_probe(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uR35_gp2_p0_mode_eligible_q),
 .pending_girl(u1864_girl_pending),.new_picture_request(u1864_girl_pulse),
 .begin_probe(uR10_real_sub_BG15_phys_write_ack&&gp2_se_capture_allowed),
 .special_profile(gp2_special_profile||gp2_quiz_profile),.expected_param(gp2_se_expected_param),
 .alias_request(uM1874_alias_req),.alias_task(uM1874_alias_task),
 .alias_response_valid(uM1874_alias_valid),.alias_response_matches(uM1874_alias_match),
 .alias_response_task(uM1874_alias_response_task),
 .matched_write(uM1874_matched_write),.matched_task(uM1874_matched_task),
 .queue_idle(uM1874_queue_idle),.reader_idle(uM1874_reader_idle),
 .vblank_tick(u752_gp2_irq240),
 .sub_cpu_a6(u559_live_sub_a6[23:0]),
 .sub_ram_rd_req(u1632_m493_sub_ram_rd_req),
 .sub_ram_rd_byte_addr(u1632_m493_sub_ram_byte_addr),
 .sub_ram_rd_ack(u1632_m493_sub_ram_rd_ack),
 .sub_ram_rd_word(u1632_m493_sub_ram_rd_data),
 .done(u1632_m493_done),.valid_task_param(u1632_m493_valid),
 .task_complete(u1632_m493_complete),.rejected(u1632_m493_rejected),
 .bound_task(u1632_m493_bound_task),.bound_param(u1632_m493_bound_param),
 .decoded_dest(u1632_m493_dest),
 .width_minus_one(u1632_m493_width),.height_minus_one(u1632_m493_height),
 .verified_read_count(u1632_m493_reads),
 .status_poll_count(uR10_status_polls));
// U1864 source-trace of deferred PISCES girl bitmap jobs.
wire u1864_girl_pending,u1864_girl_pulse;
wire[15:0]u1864_girl_desc;
wire[7:0]u1864_girl_cmd;
gp2_mame_nmi1_queue_private u873_ACTUAL_MAME_CPU1_NMI1_QUEUE(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active),
 .girl_bitmap_complete(uR11_complete_pulse),
  .vblank_tick(u752_gp2_irq240),.girl_decoder_bound(u1632_m493_valid),
  .orphan_recoveries(),
 .ready(game_ready),.download(ioctl_download),
 .trigger_write(u873_nmi1_trigger),.trigger_data(u873_nmi1_trigger_data),
 .rd_req(u873_q_rd),.rd_word(u873_q_rd_word),
 .rd_ack(u873_q_rd_ack),.rd_data(u873_q_rd_data),
 .wr_req(u873_q_wr),.wr_word(u873_q_wr_word),
 .wr_data(u873_q_wr_data),.wr_be(u873_q_wr_be),.wr_ack(u873_q_wr_ack),
 .dma_start(u873_dmastart),.dma_cmd(u873_dma_cmd),
 .dma_src(u873_dma_src),.dma_dst(u873_dma_dst),.dma_size(u873_dma_size),
 .dma_done(u873_dmadone),.dma_unsupported(u873_dmanotsupported),
 .unsupported(u873_queue_unsupported),.malformed(u873_queue_malformed),
 .done(u873_queue_done),.busy(u873_queue_busy),.jobs_done(u873_jobs),
 .girl_request_pending(u1864_girl_pending),
 .girl_request_pulse(u1864_girl_pulse),
 .girl_request_descriptor(u1864_girl_desc),
 .girl_request_command(u1864_girl_cmd));
kaneko_galpani2_mcu_copy_dma u873_EXISTING_ORIGINAL_BYTE_COPY(
 .clk(clk_sys),.reset(u654_gp2_reset),
 .start(u873_dmastart),.command(u873_dma_cmd),
 .source_addr(u873_dma_src),.destination_addr(u873_dma_dst),
 .byte_count(u873_dma_size),
 .ram1_req(u873_r1req),.ram1_we(u873_r1we),.ram1_addr(u873_r1addr),
 .ram1_wdata(u873_r1wd),.ram1_rdata(u873_r1data),.ram1_ack(u873_r1ack),
 .ram2_req(u873_r2req),.ram2_we(u873_r2we),.ram2_addr(u873_r2addr),
 .ram2_wdata(u873_r2wd),.ram2_rdata(u873_r2data),.ram2_ack(u873_r2ack),
 .busy(u873_dma_busy),.done(u873_dmadone),
 .unsupported_command(u873_dmanotsupported));
gp2_nmi1_port0_byte_client u873_TRUE_P0_MAIN_SUB_16BIT_BYTE_DMA(
 .clk(clk_sys),.reset(u654_gp2_reset),
 .q_rd_req(u1566_p0_rd_req),.q_rd_word(u1566_p0_rd_word),
 .q_rd_ack(u1566_p0_rd_ack),.q_rd_data(u1566_p0_rd_data),
 .q_wr_req(u1566_p0_wr_req),.q_wr_word(u1566_p0_wr_word),
 .q_wr_data(u1566_p0_wr_data),.q_wr_be(u1566_p0_wr_be),
 .q_wr_ack(u1566_p0_wr_ack),
 .r1_req(u873_r1req),.r1_we(u873_r1we),.r1_addr(u873_r1addr),
 .r1_wdata(u873_r1wd),.r1_rdata(u873_r1data),.r1_ack(u873_r1ack),
 .r2_req(u873_r2req),.r2_we(u873_r2we),.r2_addr(u873_r2addr),
 .r2_wdata(u873_r2wd),.r2_rdata(u873_r2data),.r2_ack(u873_r2ack),
 .s_req(u873_n_req),.s_we(u873_n_we),.s_addr(u873_n_addr),
 .s_din(u873_n_din),.s_be(u873_n_be),
 .s_ack(u873_n_ack),.s_dout(u873_n_data));
wire u873_MAIN_EXT_DTACK_N=u863_main_ext_dtack_n&&u873_nmi1_dtack_n;


// U878 ONLY GP2 original 68000 sprite RAM 0x302000..303fff,
// registers 0x304000..30401f; 4KB WORDS independent from FAMILY VU/KC.
// GP2 original MAME sprite -43px X offset from set_offsets(0xf540,0).
// Real original KC002 parser connected; RGB priority/pixel ROM still OPEN.
// The Family/BW002/Tier shared u_kc002 pipeline remains unchanged.
wire u878_spr_dtack_n;
wire[15:0]u878_spr_rdata,u878_parser_data;
wire[15:0]u880_gp2_snapshot_live_data,u880_gp2_snapshot_render_data;
wire[11:0]u880_gp2_snapshot_live_addr;
wire u880_gp2_snapshot_busy;
wire[255:0]u878_regs_flat;
wire[11:0]u878_parser_addr;
wire u878_kc_busy,u878_kc_done,u878_kc_valid;
wire[16:0]u878_kc_code;
wire[5:0]u878_kc_colour;
wire[1:0]u878_kc_prio;
wire u878_kc_flipx,u878_kc_flipy;
wire signed[9:0]u878_kc_x,u878_kc_y;
wire u878_gp2_sprite_frame=ce_pix&&(hcnt==10'd0)&&(vcnt==10'd240);
gp2_sprite_main68000_ram_regs_snapshot_private u878_REAL_GP2_CPU1_KC002_RAM_REGS(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active),
 .rom_loaded(game_ready),.ioctl_download(ioctl_download),
 .main_addr(u654_gp2_main_addr),.main_cs(u696_main_cs),
 .main_as_n(u654_gp2_main_as_n),.main_rw_n(u696_main_rw_n),
 .main_uds_n(u696_main_uds_n),.main_lds_n(u696_main_lds_n),
 .main_fc(u747_main_fc),.main_wdata(u696_main_wdata),
 .main_rdata(u878_spr_rdata),.main_dtack_n(u878_spr_dtack_n),
 .parser_addr(u878_parser_addr),.parser_data(u878_parser_data),
 .snapshot_addr(u880_gp2_snapshot_live_addr),
 .snapshot_data(u880_gp2_snapshot_live_data),
 .regs_flat(u878_regs_flat));
// U1028 ONE frame-stable sprite copy for all mutually exclusive game modes.
 // Wire ownership stays with the one shared buffer near u_kc002 below.
assign u880_gp2_snapshot_live_addr=snap_live_addr;
assign u880_gp2_snapshot_render_data=kc_ram_data;
assign u880_gp2_snapshot_busy=snap_busy;
// GP2 existing KC002 MAME sprite 16x16x8 pixel line renderer.
// Its 4.5MiB sprite ROM is at ORIGINAL GP2 merged MRA word 0x10A0000,
// not Family's word0x280000. Physical sprite x2 port8 is game-muxed.
wire [13:0]u883_gp2_pixel;
wire[1:0]u883_gp2_priority;
wire u883_gp2_busy;
wire[15:0]u883_gp2_overrun;
// U1021 PRIVATE: one physical KC002 engine feeds GP2 or Family/Tier/BW002.
wire[11:0] u1021_shared_sprite_ram_addr;
wire[13:0] u1021_shared_sprite_pixel;
wire u1704_gp2_sprite_line_valid;
wire[1:0] u1021_shared_sprite_prio;
wire u1021_shared_sprite_busy,u1021_shared_sprite_sdr_req;
wire[SDR_AW:1] u1021_shared_sprite_sdr_addr;
wire[15:0] u1021_shared_sprite_overrun;
assign u878_parser_addr=u1021_shared_sprite_ram_addr;
assign u883_gp2_spr_req=u1021_shared_sprite_sdr_req;
assign u883_gp2_spr_addr=u1021_shared_sprite_sdr_addr;
assign u883_gp2_pixel=u1021_shared_sprite_pixel;
assign u883_gp2_priority=u1021_shared_sprite_prio;
assign u883_gp2_busy=u1021_shared_sprite_busy;
assign u883_gp2_overrun=u1021_shared_sprite_overrun;

// U886 MAME original 0x388000..38FFFF 16K xGRB555 sprite palette.
// CPU1 requests use actual U654 even word bus, and U885 existing
// exclusive register RAM (NO second old port0 owner).
wire[15:0]u886_sprite_pal_rdata;
wire u886_sprite_pal_dtack_n;
wire[23:0]u886_gp2_palette_rgb;
wire u886_gp2_palette_rgb_valid,u886_gp2_sprite_opaque;
// M1380 candidate: raw sprite palette read shares first edge with BG8/CLUT/BG15 capture.
wire [23:0] m1380_raw_sprite_rgb;
wire m1380_raw_sprite_valid,m1380_raw_de;
wire [1:0] m1380_raw_sprite_class;
gp2_m1379_early_sprite_palette u886_ORIGINAL_GP2_16K_MAME_PALETTE(
 .clk(clk_sys),.reset(u654_gp2_reset),
 .active(uni_gp_active),.rom_loaded(game_ready),
 .ioctl_download(ioctl_download),.main_addr(u654_gp2_main_addr),
 .main_cs(u696_main_cs),.main_as_n(u654_gp2_main_as_n),
 .main_rw_n(u696_main_rw_n),.main_uds_n(u696_main_uds_n),
 .main_lds_n(u696_main_lds_n),.main_fc(u747_main_fc),
 .main_wdata(u696_main_wdata),
 .main_rdata(u886_sprite_pal_rdata),
 .main_dtack_n(u886_sprite_pal_dtack_n),
 .spr_pixel(u883_gp2_pixel),.spr_valid(u1704_gp2_sprite_line_valid),
 .spr_priority(u883_gp2_priority),.video_de(de),
 .raw_rgb(m1380_raw_sprite_rgb),.raw_valid(m1380_raw_sprite_valid),
 .raw_class(m1380_raw_sprite_class),.raw_de(m1380_raw_de));
gp2_m1380_video_output_guard u1380_RGB_EPOCH_GUARD(
 .clk(clk_sys),.reset(u654_gp2_reset),
 .enabled(uni_gp_active&&game_ready&&!ioctl_download&&!u654_gp2_reset),
 .raw_de(m1380_raw_de),.raw_sprite_valid(m1380_raw_sprite_valid),
 .composite_rgb(u743_gp2_color_rgb),.composite_valid(u743_gp2_color_valid),
 .out_rgb(u886_gp2_palette_rgb),.out_valid(u886_gp2_palette_rgb_valid),
 .sprite_present(u886_gp2_sprite_opaque));
// IMPORTANT U886 only private source, GRB555/transparent RGB pipeline
// is source-connected, but original GP2 physical ROM pixel, sync-aligned
// scanlines and MAME full RGB cannot be claimed.

// U1594 B03: original main-ROM MOVE.W #0,$314000 MAME nopw.
 // ACK only the verified full 16bit zero write at FC=101.
 // No read ACK, no nonzero ACK, no protection bypass/ROM edits.
wire u1594_nopw_zero_314000 =
 uni_gp_active && game_ready && !u654_gp2_reset &&
 !u654_gp2_main_as_n && !u696_main_rw_n &&
 u747_main_fc==3'b101 &&
 !u696_main_uds_n && !u696_main_lds_n &&
 u696_main_aux_cs[3] && u696_main_wdata==16'h0000;
wire u1594_nopw_zero_dtack_n=!u1594_nopw_zero_314000;

// U1624 ORIGINAL GP2 MAIN 68000 ROM:
// PC00775C MOVE.W #0,$6C0000 and PC0073E4 MOVE.B D0,$6C0000.
// Main decoder CS22 exists in B04 but has ZERO production DTACK source.
// MAME coin/card latch is WRITE-ONLY, byte-even D15:8 (UDS).
// Capture authentic upper byte once per AS; read/low-byte writes fail closed.
// CPU FC=001 user data or 101 supervisor data, never FC111 autovector.
// Physical coin-meter output mapping is unqualified; preserved last value
// for eventual driver verification, no output force to player controls.
wire u1624_main_coin_write =
 uni_gp_active && game_ready && !u654_gp2_reset && !ioctl_download &&
 !u654_gp2_main_as_n && !u696_main_rw_n && !u696_main_uds_n &&
 (u747_main_fc==3'b101 || u747_main_fc==3'b001) &&
 u696_main_cs[22] && {u654_gp2_main_addr,1'b0}==24'h6c0000;
reg [7:0]u1624_gp2_coin_card_last=0;
reg u1624_coin_write_seen=0,u1624_coin_served=0;
always @(posedge clk_sys)begin
 if(u654_gp2_reset || !uni_gp_active || ioctl_download)begin
   u1624_coin_served<=0;u1624_coin_write_seen<=0;
   u1624_gp2_coin_card_last<=0;
 end else if(u654_gp2_main_as_n)u1624_coin_served<=0;
 else if(u1624_main_coin_write && !u1624_coin_served)begin
  u1624_gp2_coin_card_last<=u696_main_wdata[15:8];
  u1624_coin_write_seen<=1;
  u1624_coin_served<=1;
 end
end

// B04's zero-only MAME 314000 nopw was incomplete: original ROM
// PC007B18 literally MOVE.W #$0033,$314000; also variable D0 writes
// at PC0072F4 and PC007358. MAME maps 314000 as nopw, NOT zero-only.
// Keep EXACT original full word WRITE/FC/data bus qualification.
wire u1624_main_314000_any_word_write =
 uni_gp_active && game_ready && !u654_gp2_reset && !ioctl_download &&
 !u654_gp2_main_as_n && !u696_main_rw_n &&
 (u747_main_fc==3'b101 || u747_main_fc==3'b001) &&
 !u696_main_uds_n && !u696_main_lds_n &&
 u696_main_aux_cs[3] && {u654_gp2_main_addr,1'b0}==24'h314000;
reg u1624_nonzero314000_seen=0;
always @(posedge clk_sys)
 if(u654_gp2_reset)u1624_nonzero314000_seen<=0;
 else if(u1624_main_314000_any_word_write && u696_main_wdata!=16'h0000)
  u1624_nonzero314000_seen<=1;


// U1604 ORIGINAL M68000 CLR.W read-modify-write requires an initial READ
// at the WRITE8-only MCU INIT $640000, before authentic low-byte write.
// Original real 68K ROM PC$00774A and successful U1505 original-ROM bench
// both prove this narrow MAME OPEN BUS read. Do not ACK unrelated reads.
// Word data bus is supervisor FC101, both active byte strobes.
wire u1604_main_mcu_open_read =
 uni_gp_active && game_ready && !u654_gp2_reset &&
 !u654_gp2_main_as_n && u696_main_rw_n && u747_main_fc==3'b101 &&
 !u696_main_uds_n && !u696_main_lds_n &&
 u696_main_cs[14] && {u654_gp2_main_addr,1'b0}==24'h640000;
// Original SUB ROM's startup CLR.W $600000 similarly RMW reads MAME
// open bus before its benign zero nopw. Never fake 68K interrupt ACK.
wire u1604_sub_boot_open_read =
 uni_gp_active && game_ready && !u654_gp2_reset &&
 !u654_gp2_sub_as_n && u696_sub_rw_n && u747_sub_fc==3'b101 &&
 !u696_sub_uds_n && !u696_sub_lds_n &&
 {u654_gp2_sub_addr,1'b0}==24'h600000;
// U1606 precise follow-up to real ROM startup RMW probes:
// MAIN nopw $308000/$4C0000/$5C0000 and WDT $600000
// SUB nopw $640000/$680000/$6C0000 and WDT $700000.
// These addresses are from actual original game reset instructions and
// U1505 original dual-ROM JEDEC bench, not blanket MCU spoofing.
wire [23:0] u1606_main_byte_addr={u654_gp2_main_addr,1'b0};
wire [23:0] u1606_sub_byte_addr={u654_gp2_sub_addr,1'b0};
wire u1606_main_startup_addr =
  u1606_main_byte_addr==24'h308000 ||
  u1606_main_byte_addr==24'h4c0000 ||
  u1606_main_byte_addr==24'h5c0000 ||
  u1606_main_byte_addr==24'h600000;
wire u1606_sub_startup_addr =
  u1606_sub_byte_addr==24'h640000 ||
  u1606_sub_byte_addr==24'h680000 ||
  u1606_sub_byte_addr==24'h6c0000;
wire u1606_main_qualified =
  uni_gp_active && game_ready && !u654_gp2_reset &&
  !u654_gp2_main_as_n && u747_main_fc==3'b101 &&
  !u696_main_uds_n && !u696_main_lds_n &&
  u1606_main_startup_addr;
wire u1606_sub_qualified =
  uni_gp_active && game_ready && !u654_gp2_reset &&
  !u654_gp2_sub_as_n && u747_sub_fc==3'b101 &&
  !u696_sub_uds_n && !u696_sub_lds_n &&
  u1606_sub_startup_addr;
wire u1606_main_open_read = u1606_main_qualified && u696_main_rw_n;
wire u1606_sub_open_read = u1606_sub_qualified && u696_sub_rw_n;
wire u1606_main_zero_write = u1606_main_qualified &&
 !u696_main_rw_n && u696_main_wdata==16'h0000;
wire u1606_sub_zero_write = u1606_sub_qualified &&
 !u696_sub_rw_n && u696_sub_wdata==16'h0000;
// Acknowledge the original SUB CPU watchdog read, returning MAME open-bus zero.
wire u1606_sub_watchdog_read = uni_gp_active && game_ready &&
 !u654_gp2_reset && !u654_gp2_sub_as_n && u696_sub_rw_n &&
 u747_sub_fc==3'b101 && !u696_sub_uds_n && !u696_sub_lds_n &&
 u1606_sub_byte_addr==24'h700000;
wire u1606_sub_watchdog_zero = uni_gp_active && game_ready &&
 !u654_gp2_reset && !u654_gp2_sub_as_n && !u696_sub_rw_n &&
 u747_sub_fc==3'b101 && !u696_sub_uds_n && !u696_sub_lds_n &&
 u1606_sub_byte_addr==24'h700000 && u696_sub_wdata==16'h0000;

wire u1604_sub_boot_zero_write =
 uni_gp_active && game_ready && !u654_gp2_reset &&
 !u654_gp2_sub_as_n && !u696_sub_rw_n && u747_sub_fc==3'b101 &&
 !u696_sub_uds_n && !u696_sub_lds_n &&
 {u654_gp2_sub_addr,1'b0}==24'h600000 &&
 u696_sub_wdata==16'h0000;

wire gp2_30c000_nop_write = uni_gp_active && game_ready &&
 !u654_gp2_reset && !ioctl_download && !u654_gp2_main_as_n &&
 !u696_main_rw_n && (u747_main_fc==3'b101 || u747_main_fc==3'b001) &&
 (!u696_main_uds_n || !u696_main_lds_n) && u696_main_aux_cs[2];
wire gp2_clear_open_dtack_n;
gp2_palette_clear_open_write gp2_clear_open_write (
 .active(uni_gp_active), .rom_loaded(game_ready), .reset(u654_gp2_reset),
 .ioctl_download(ioctl_download), .as_n(u654_gp2_main_as_n), .rw_n(u696_main_rw_n),
 .uds_n(u696_main_uds_n), .lds_n(u696_main_lds_n), .fc(u747_main_fc),
 .addr(u654_gp2_main_addr), .dtack_n(gp2_clear_open_dtack_n));
wire u878_MAIN_EXT_DTACK_N=u873_MAIN_EXT_DTACK_N&&
 u878_spr_dtack_n&&u886_sprite_pal_dtack_n&&u1594_nopw_zero_dtack_n&&gp2_clear_open_dtack_n&&
 !u1604_main_mcu_open_read&&!u1606_main_open_read&&!u1606_main_zero_write&&
 !u1624_main_coin_write&&!u1624_main_314000_any_word_write&&
 !gp2_30c000_nop_write;
wire[15:0]u878_MAIN_EXT_RDATA=(u1604_main_mcu_open_read||u1606_main_open_read)?16'hffff:
 !u878_spr_dtack_n ?
 u878_spr_rdata:!u886_sprite_pal_dtack_n ?
 u886_sprite_pal_rdata:u863_main_ext_rdata;

wire u840_nmi2_dtack_n,u840_nmi2_trigger;
wire[7:0]u840_nmi2_trigger_byte;
wire u840_mcu_queue_read_req,u840_mcu_queue_read_ack;
wire[15:0]u840_mcu_queue_read_addr,u840_mcu_queue_read_data;
wire u840_mcu_queue_clear_req,u840_mcu_queue_clear_ack;
wire[15:0]u840_mcu_queue_clear_addr,u840_mcu_queue_clear_data;
wire[1:0]u840_mcu_queue_clear_be;
wire u840_mcu_job_start,u840_mcu_queue_busy,u840_mcu_queue_done;
wire u840_mcu_queue_unsupported,u840_mcu_queue_badptr;
wire[7:0]u840_mcu_job_command,u840_mcu_jobs_dispatched;
wire[15:0]u840_mcu_job_descriptor,u840_mcu_job_img;
gp2_mame_sub_nmi2_write u840_GP2_CPU2_MAME_780001_NMI2(
 .clk(clk_sys),.reset(u654_gp2_reset),
 .active(uni_gp_active),.rom_loaded(game_ready),
 .ioctl_download(ioctl_download),
 .sub_cs(u696_sub_cs),.sub_as_n(u654_gp2_sub_as_n),
 .sub_rw_n(u696_sub_rw_n),.sub_uds_n(u696_sub_uds_n),
 .sub_lds_n(u696_sub_lds_n),.sub_fc(u747_sub_fc),
 .sub_data_out(u696_sub_wdata),
 .sub_dtack_n(u840_nmi2_dtack_n),
 .trigger_write(u840_nmi2_trigger),
 .trigger_data(u840_nmi2_trigger_byte));
gp2_mame_nmi2_queue_dispatcher u840_GP2_REAL_MAME_0C_TASK_QUEUE(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active),
 .game_ready(game_ready),.ioctl_download(ioctl_download),
 .trigger_write(u840_nmi2_trigger),
 .trigger_data(u840_nmi2_trigger_byte),
 .read_req(u840_mcu_queue_read_req),
 .read_word_offset(u840_mcu_queue_read_addr),
 .read_ack(u840_mcu_queue_read_ack),
 .read_data(u840_mcu_queue_read_data),
 .clear_req(u840_mcu_queue_clear_req),
 .clear_word_offset(u840_mcu_queue_clear_addr),
 .clear_word_data(u840_mcu_queue_clear_data),
 .clear_byte_en(u840_mcu_queue_clear_be),
 .clear_ack(u840_mcu_queue_clear_ack),
 .job_start(u840_mcu_job_start),
 .job_command(u840_mcu_job_command),
 .job_descriptor_offset(u840_mcu_job_descriptor),
 .job_image_id(u840_mcu_job_img),
 .job_done(u828_mcu_done),
 .busy(u840_mcu_queue_busy),
 .done(u840_mcu_queue_done),
 .unsupported(u840_mcu_queue_unsupported),
 .invalid_descriptor(u840_mcu_queue_badptr),
 .jobs_dispatched(u840_mcu_jobs_dispatched));

kaneko_galpani2_mcu_nmi2_job u828_original_MAME_NMI2_0c_no_queue_yet(
 .clk(clk_sys),.reset(u654_gp2_reset),.start(u840_mcu_job_start),.special_profile(gp2_special_profile),.quiz_profile(gp2_quiz_profile),
 .command(u840_mcu_job_command),.descriptor_addr(u840_mcu_job_descriptor),.image_id(u840_mcu_job_img),
 .ram2_write_req(u828_mcu_req),.ram2_write_addr(u828_mcu_addr),
 .ram2_write_data(u828_mcu_wdata),.ram2_ack(u828_mcu_ack),
 .busy(u828_mcu_busy),.done(u828_mcu_done),
 .unsupported_command(u828_mcu_unsupported),
 .image_id_out_of_range(u828_mcu_badindex));
gp2_m1984_se_capture_epoch uM1984_SE_CAPTURE(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active&&game_ready&&!ioctl_download),
 .special(gp2_special_profile),.quiz(gp2_quiz_profile),.pending(u1864_girl_pending),.new_picture(u1864_girl_pulse),
 .lookup_start(u840_mcu_job_start),.lookup_done(u828_mcu_done),.lookup_valid(!u828_mcu_badindex&&!u828_mcu_unsupported),
 .command(u840_mcu_job_command),.image_id(u840_mcu_job_img),.descriptor(u840_mcu_job_descriptor),
 .capture_allowed(gp2_se_capture_allowed),.expected_param(gp2_se_expected_param));
// U858 PRIVATE GENUINE MAME mainCPU byte0x640001 init: MAIN RAM1 reads
// and SUB RAM2 writes arbitrated through the SAME P0 as real CPUs + NMI2.
wire u858_init_strobe,u858_init_read_req,u858_init_read_ack;
wire[15:0]u858_init_read_word,u858_init_read_data;
wire u858_init_write_req,u858_init_write_ack;
wire[15:0]u858_init_write_word,u858_init_write_data;
wire u858_init_irq7,u858_init_irq7_iack,u858_init_busy,u858_init_done;
wire[7:0]u858_init_transactions;
gp2_mame_main_mcu_init_mmio_m825 u858_mame_CPU1_INIT_640001(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active),
 .game_ready(game_ready),.ioctl_download(ioctl_download),
 .main_cs(u696_main_cs),.main_as_n(u654_gp2_main_as_n),
 .main_rw_n(u696_main_rw_n),.main_uds_n(u696_main_uds_n),
 .main_lds_n(u696_main_lds_n),.main_fc(u747_main_fc),
 .mcu_copy_done(u858_init_done),
 .main_dtack_n(u858_init_main_dtack_n),.init_strobe(u858_init_strobe));
gp2_mame_mcu_init6 u858_mame_6BYTE_CPU1_RAM1_TO_CPU2_RAM2(
 .clk48(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active),
 .rom_loaded(game_ready),.ioctl_download(ioctl_download),
 .init_write_lsb(u858_init_strobe),.sub_iack7(u858_init_irq7_iack),
 .m_read_req(u858_init_read_req),
 .m_read_word_offset(u858_init_read_word),
 .m_read_ack(u858_init_read_ack),.m_read_data(u858_init_read_data),
 .s_write_req(u858_init_write_req),
 .s_write_word_offset(u858_init_write_word),
 .s_write_data(u858_init_write_data),.s_write_ack(u858_init_write_ack),
 .sub_irq7(u858_init_irq7),.busy(u858_init_busy),
 .done_pulse(u858_init_done),.completed_transactions(u858_init_transactions));
// U884: GP2 actual KC002 SPR RAM and regs are owned by dedicated
// U878/U880 BRAM, NOT the older U855 port0 video_space mirror.
// Without masking, original 68000 sprite write produces TWO DTACK/owners:
// new BRAM responds before physical P0 request retires. Keep P0 for CPUs,
// NMI1/NMI2 MCU, bitmap/palette and AUX; SPR ROM remains x2 sprite port8.
// U886 dedicated sprite BRAM bits2/3 and xGRB555 palette BRAM bit5
// are EXCLUSIVE CPU1 68000 owners. Old U855 physical P0 gets neither.
wire[23:0]u884_owner_main_cs=u696_main_cs & ~24'h00002c;
gp2_cpu_video_mirrored_owner_b25_seven_private u696_gp2_workram(
 .clk48(clk_sys),.reset(u654_gp2_reset),
 .active(u696_gp2_ram_owns_port0),.ioctl_download(ioctl_download),
 .main_addr(u654_gp2_main_addr),.sub_addr(u654_gp2_sub_addr),
 .main_cs(u884_owner_main_cs),.main_aux_cs(u696_main_aux_cs),.sub_cs(u696_sub_cs),
 .main_as_n(u747_main_ram_as_n),.sub_as_n(u747_sub_ram_as_n),
 .main_rw_n(u696_main_rw_n),.sub_rw_n(u696_sub_rw_n),
 .main_uds_n(u696_main_uds_n),.main_lds_n(u696_main_lds_n),
 .sub_uds_n(u696_sub_uds_n),.sub_lds_n(u696_sub_lds_n),
 .main_data_out(u696_main_wdata),.sub_data_out(u696_sub_wdata),
 .main_data_in(u696_main_ram_data),.sub_data_in(u696_sub_ram_data),
 .main_dtack_n(u696_main_ram_dtack_n),.sub_dtack_n(u696_sub_ram_dtack_n),
 .mcu_write_req(u828_mcu_req),.mcu_write_addr(u828_mcu_addr),
 .mcu_write_data(u828_mcu_wdata),.mcu_write_ack(u828_mcu_ack),
 .mcu_read_req(u840_mcu_queue_read_req),
 .mcu_read_word_offset(u840_mcu_queue_read_addr),
 .mcu_read_ack(u840_mcu_queue_read_ack),
 .mcu_read_data(u840_mcu_queue_read_data),
 .mcu_clear_req(u840_mcu_queue_clear_req),
 .mcu_clear_word_offset(u840_mcu_queue_clear_addr),
 .mcu_clear_wdata(u840_mcu_queue_clear_data),
 .mcu_clear_be(u840_mcu_queue_clear_be),
 .mcu_clear_ack(u840_mcu_queue_clear_ack),
 // Separate fourth physical client, no extra production SDRAM port8:
 .init_main_read_req(u858_init_read_req),
 .init_main_read_word(u858_init_read_word),
 .init_main_read_ack(u858_init_read_ack),
 .init_main_read_data(u858_init_read_data),
 .init_sub_write_req(u858_init_write_req),
 .init_sub_write_word(u858_init_write_word),
 .init_sub_write_data(u858_init_write_data),
 .init_sub_write_ack(u858_init_write_ack),
  .pisces_read_req(u1632_m493_sub_ram_rd_req),.pisces_read_word_offset(u1632_m493_sub_ram_offset),
 .pisces_read_ack(u1632_m493_sub_ram_rd_ack),.pisces_read_data(u1632_m493_sub_ram_rd_data),
 // Original M445->true double-ACK writer16 physically owns client 6.
 .bitmap_phys_req(uR11_bitmap_phy_req),.bitmap_phys_we(uR11_bitmap_phy_we),
 .bitmap_phys_addr(uR11_bitmap_phy_addr),.bitmap_phys_data(uR11_bitmap_phy_data),
 .bitmap_phys_be(uR11_bitmap_phy_be),.bitmap_phys_ack(uR11_bitmap_phy_ack),
 // M461's two genuine MAIN descriptor writes physically own client 7.
 .reply_phys_req(uR11_reply_req),.reply_phys_we(1'b1),
 .reply_phys_addr(uR11_reply_phys_addr),.reply_phys_data(uR11_reply_data),
 .reply_phys_be(2'b11),.reply_phys_ack(uR11_reply_phy_ack),
 .reply_phys_inflight(uM1904_reply_inflight),
 .s_req(u696_ram_req),.s_we(u696_ram_we),.s_addr(u696_ram_word_addr),
 .s_din(u696_ram_din),.s_be(u696_ram_be),
 .s_ack(u873_old_ack),.s_dout(u873_old_data),
 // R31 NMI1 physical RAM write coherence: exact B13 client request,
 // physical ACK gated by B13, and its original 25bit word address.
 // No fake DTACK; invalidations are coherent with active P0 writes.
 .external_nmi_req(u873_n_req),.external_nmi_we(u873_n_we),
 .external_nmi_ack(u873_n_ack),.external_nmi_addr(u873_n_addr),
 .main_poll_hits(),.main_poll_fills(),.main_poll_invalidations(),
 .cache_hits(),.cache_fills(),.cache_invalidations(),.cache_write_throughs());
wire u654_gp2_reset=rst_por||RESET||status[12]||buttons[1]||
                    u08_mode_change||clean_hold||!game_ready;
// Source-verified MAME GP2 IRQ lines: main L6@0, L3+4@128, L5@240;
// sub L3@0, L4@128, L5@240. IACK by CPU FC=111, AS=0, VPA_n low.
gp2_mame_dual_irq u747_gp2_TWO_CPU_original_MAME_irqs(
 .clk(clk_sys),.reset(u654_gp2_reset),
 .gp2_active(uni_gp_active),.game_ready(game_ready),
 .ioctl_download(ioctl_download),
 .line_start(line_start),.line_y(vcnt[8:0]),
 .main_as_n(u654_gp2_main_as_n),.sub_as_n(u654_gp2_sub_as_n),
 .main_fc(u747_main_fc),.sub_fc(u747_sub_fc),
 .main_ack_level(u654_gp2_main_addr[3:1]),.sub_ack_level(u654_gp2_sub_addr[3:1]),
 .sub_mcu_irq7(u858_init_irq7),.sub_mcu_iack7(u858_init_irq7_iack),
 .main_ipl_n(u747_main_ipl_n),.sub_ipl_n(u747_sub_ipl_n),
 .main_vpa_n(u747_main_vpa_n),.sub_vpa_n(u747_sub_vpa_n),
 .main_pending(u747_main_irq_pending),
 .sub_pending(u747_sub_irq_pending));
// R18 GP2 boot-only CPU CE boost, fully opt-in (status bit52).
// First genuine original CPU2 NMI2 rising bit0 restores authentic
// 13.5MHz CE without changing original ROMs or spoofing any MCU reply.
reg uR18_original_sub_nmi2_seen=0;
always @(posedge clk_sys)begin
 if(u654_gp2_reset)uR18_original_sub_nmi2_seen<=0;
 else if(uni_gp_active&&u840_nmi2_trigger&&u840_nmi2_trigger_byte[0])
  uR18_original_sub_nmi2_seen<=1;
end
wire uR18_turbo_cpu_boot=uni_gp_active&&game_ready&&!ioctl_download&&
 status[52]&&!uR18_original_sub_nmi2_seen;
// M559 GP2 passive original SUB FX68K A6 trace.
wire [31:0] u559_live_sub_a6;
reg [23:0] u559_last_nmi2_a6=0;
always @(posedge clk_sys)
 if(u654_gp2_reset)u559_last_nmi2_a6<=0;
 else if(uni_gp_active && u840_nmi2_trigger && u840_nmi2_trigger_byte[0])
  u559_last_nmi2_a6<=u559_live_sub_a6[23:0];
kaneko_gp2_dual_cpu_rom_machine_48_96 u654_two_REAL_GP2_68000(
 .clk_48(clk_sys),.clk_96(clk_sdram),.reset(u654_gp2_reset),
 .gp2_active(uni_gp_active),.rom_loaded(game_ready),.pause(pause),
 .gp2_boot_turbo(uR18_turbo_cpu_boot),
 .gp2_lastcheck_delay_mode(status[58:57]),.gp2_game_id(uni_game_id),
 .ioctl_download(ioctl_download),
 .main_addr(u654_gp2_main_addr),.sub_addr(u654_gp2_sub_addr),
 .main_as_n(u654_gp2_main_as_n),.sub_as_n(u654_gp2_sub_as_n),
 .main_wdata(u696_main_wdata),.sub_wdata(u696_sub_wdata),
 .main_uds_n(u696_main_uds_n),.main_lds_n(u696_main_lds_n),.main_rw_n(u696_main_rw_n),
 .sub_uds_n(u696_sub_uds_n),.sub_lds_n(u696_sub_lds_n),.sub_rw_n(u696_sub_rw_n),
 .main_fc(u747_main_fc),.sub_fc(u747_sub_fc),
 .main_ext_rdata(u878_MAIN_EXT_RDATA),
 .sub_ext_rdata(u1606_sub_watchdog_read ? 16'h0000 : (u1604_sub_boot_open_read||u1606_sub_open_read)?16'hffff:u696_sub_ram_data),
 .main_ext_dtack_n(u878_MAIN_EXT_DTACK_N),
 .sub_ext_dtack_n(u696_sub_ram_dtack_n&&u840_nmi2_dtack_n&&
 !u1604_sub_boot_open_read&&!u1604_sub_boot_zero_write&&
 !u1606_sub_open_read&&!u1606_sub_zero_write&&!u1606_sub_watchdog_zero&&!u1606_sub_watchdog_read),
 .main_ipl_n(u747_main_ipl_n),.sub_ipl_n(u747_sub_ipl_n),
 .main_vpa_n(u747_main_vpa_n),.sub_vpa_n(u747_sub_vpa_n),
 .main_cs(u696_main_cs),.main_aux_cs(u696_main_aux_cs),.sub_cs(u696_sub_cs),
 .sdram_req(u654_gp2_native_req),
 .sdram_byte_addr_aligned(u654_gp2_native_byte_addr),
 .sdram_ack(u76_gp2_unused_ack),.sdram_raw_burst(u76_gp2_unused_data),
 .main_rom_invalid(u654_gp2_main_bad_rom),
 .sub_rom_invalid(u654_gp2_sub_bad_rom),
 .main_rom_ack(u654_gp2_main_rom_ack),
 .sub_rom_ack(u654_gp2_sub_rom_ack),.fabric_busy(u654_gp2_busy),
 .trace_main_ack_n(u1845_main_ack_n),
 .trace_sub_ack_n(u1845_sub_ack_n),
 .trace_main_rdata(u1845_main_rdata),
 .trace_sub_rdata(u1845_sub_rdata),
 .sub_cpu_a6(u559_live_sub_a6));

// U1845/M228: entirely passive MAIN/SUB accepted-bus monitor.
wire u1845_main_ack_n,u1845_sub_ack_n;
wire[15:0]u1845_main_rdata,u1845_sub_rdata;
wire[23:0]u1845_main_if,u1845_sub_if,u1845_main_da,u1845_sub_da;
wire[15:0]u1845_main_data,u1845_sub_data;
wire u1845_main_w,u1845_sub_w;
wire[15:0]u1845_main_if_count,u1845_sub_if_count,u1845_main_da_count,u1845_sub_da_count;
wire[7:0]u1845_nmi2_count,u1845_queue_done_count,u1845_mcu_done_count;
wire[7:0]u1845_nmi2_byte,u1845_sub_watchdog_count;
gp2_lastcheck_trace_probe_u1845 u1845_lastcheck_trace(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active),
 .main_as_n(u654_gp2_main_as_n),.main_ack_n(u1845_main_ack_n),
 .main_rw_n(u696_main_rw_n),.main_fc(u747_main_fc),
 .main_addr(u654_gp2_main_addr),.main_rdata(u1845_main_rdata),
 .main_wdata(u696_main_wdata),
 .sub_as_n(u654_gp2_sub_as_n),.sub_ack_n(u1845_sub_ack_n),
 .sub_rw_n(u696_sub_rw_n),.sub_fc(u747_sub_fc),
 .sub_addr(u654_gp2_sub_addr),.sub_rdata(u1845_sub_rdata),
 .sub_wdata(u696_sub_wdata),
 .nmi2_trigger(u840_nmi2_trigger),.nmi2_trigger_byte(u840_nmi2_trigger_byte),
 .sub_queue_done(u840_mcu_queue_done),.mcu_job_done(u1566_mcu_done),
 .main_fetch_addr(u1845_main_if),.sub_fetch_addr(u1845_sub_if),
 .main_data_addr(u1845_main_da),.sub_data_addr(u1845_sub_da),
 .main_data_value(u1845_main_data),.sub_data_value(u1845_sub_data),
 .main_data_write(u1845_main_w),.sub_data_write(u1845_sub_w),
 .main_fetch_count(u1845_main_if_count),.sub_fetch_count(u1845_sub_if_count),
 .main_data_count(u1845_main_da_count),.sub_data_count(u1845_sub_da_count),
 .nmi2_count(u1845_nmi2_count),.queue_done_count(u1845_queue_done_count),
 .mcu_done_count(u1845_mcu_done_count),
 .last_nmi2_byte(u1845_nmi2_byte),.sub_watchdog_count(u1845_sub_watchdog_count)
);

kaneko_port9_three_owner_u979 #(.AW(SDR_AW)) u76_one_physical_port9(
 .clk96(clk_sdram),.reset(!u1881_controller_rst_n),
 .rom_loaded(u76_loaded_96),.game_id(u76_game_id_96),
 .rom_epoch(u76_rom_epoch),
 .calc3_req(u76_calc3_96_req),.calc3_word_addr(u76_calc3_96_addr),
 .calc3_ack(u76_calc3_96_ack),.calc3_data(u76_calc3_96_burst),
 // Private GP2 ROM9 CPU+bank-data fabric: STILL NOT AUTHENTIC GAME BOOT.
 // Keep its input disabled rather than pretending it is complete.
 .gp2_req(u654_gp2_native_req),.gp2_byte_addr_aligned(u654_gp2_native_byte_addr),
 .gp2_ack(u76_gp2_unused_ack),.gp2_data(u76_gp2_unused_data),
 .family_req(u981_toy96_sreq),.family_word_addr(u981_toy96_saddr),
 .family_ack(u981_toy96_sack),.family_data(u981_toy96_sdata),
 .port9_req(toy_sreq),.port9_word_addr(toy_saddr),
 .port9_ack(toy_sack),.port9_data(toy_sdout),
 .illegal_multiple_owners(u76_dual_fault),
 .invalid_gp2_addr(u76_bad_gp2_addr),.pending(u76_pending));

// Four VIEW2 layers. MAME GTMR/Bonk sets both VIEW2 chips to dx=0x33, dy=0.
wire [15:0] c0r0=v2flat0[0+:16],c0r1=v2flat0[16+:16],c0r2=v2flat0[32+:16],c0r3=v2flat0[48+:16],c0r4=v2flat0[64+:16];
wire [15:0] c1r0=v2flat1[0+:16],c1r1=v2flat1[16+:16],c1r2=v2flat1[32+:16],c1r3=v2flat1[48+:16],c1r4=v2flat1[64+:16];
// One VIEW2 chip on Blaze On and Wing Force: mask absent chip1 layers.
wire [3:0] lay_en_live={
 (~c1r4[4] && !uni_bw_active && (!u28_tier_or_calc3 || u14_tier_twochips)),
 (~c1r4[12]&& !uni_bw_active && (!u28_tier_or_calc3 || u14_tier_twochips)),
 ~c0r4[4],~c0r4[12]};
wire [3:0] lay_ls_live={c1r4[3],c1r4[11],c0r4[3],c0r4[11]};
wire [3:0] lay_fx_live={c1r4[9],c1r4[9],c0r4[9],c0r4[9]};
wire [3:0] lay_fy_live={c1r4[8],c1r4[8],c0r4[8],c0r4[8]};
wire [63:0] lay_sx_live={c1r0,c1r2,c0r0,c0r2},lay_sy_live={c1r1,c1r3,c0r1,c0r3};
reg vb_d;reg [3:0] lay_en,lay_ls,lay_fx,lay_fy;reg [63:0] lay_sx,lay_sy;
always @(posedge clk_sys)begin vb_d<=vb;if(u11_raster_reset)begin lay_en<=0;lay_ls<=0;lay_fx<=0;lay_fy<=0;lay_sx<=0;lay_sy<=0;end else if(vb_d&&!vb)begin lay_en<=lay_en_live;lay_ls<=lay_ls_live;lay_fx<=lay_fx_live;lay_fy<=lay_fy_live;lay_sx<=lay_sx_live;lay_sy<=lay_sy_live;end end
// MAME VIEW2 set_scrolldx: layer 0 uses dx, layer 1 uses dx+2 on each chip.
wire signed [10:0] u14_dx0=u28_tier_or_calc3?u14_tier_dx:11'sh033;
wire signed [10:0] u14_dx1=u14_dx0+11'sd2;
wire signed [10:0] u14_dy=u28_tier_or_calc3?u14_tier_dy:11'sd0;
wire [43:0] lay_dx={u14_dx1,u14_dx0,u14_dx1,u14_dx0};
wire [43:0] lay_dy={4{u14_dy}};
wire line_start=ce_pix&&(hcnt==0);wire line_busy;reg [15:0] tile_overrun;always @(posedge clk_sys)begin if(rst_sys)tile_overrun<=0;else if(line_start&&line_busy)tile_overrun<=tile_overrun+1'b1;end
wire [35:0] ln_scr_addr;wire [63:0] ln_scr_data;wire [39:0] ln_vram_addr;wire [127:0] ln_vram_data;
wire [95:0] trom_addr;wire [31:0] trom_data;wire [3:0] trom_ready;wire [3:0] mix_solid;wire [11:0] mix_cat;wire [23:0] mix_colour;wire [15:0] mix_pix;
// BONK-115: 256-entry-per-layer verified Level1 cache improves shared-SDRAM
// deadline margin versus 64/128 entries. Exact native 3072-clock cadence
// Simulation A/B: 307200/307200 pixels, 0 late lines with up to 111-cycle
// modeled serialized service. Actual MiSTer SDRAM and Quartus FIT still OPEN.
// BW002 MRA: VIEW2 at byte 0x160000 (word 0x0b0000), one chip.
wire [SDR_AW*4-1:0] u14_trom_bases=uni_bw_active ?
 {25'd0,25'd0,25'h0b0000,25'h0b0000} :
 u28_tier_or_calc3 ?
 {u14_tier_rom_base1,u14_tier_rom_base1,
  u14_tier_rom_base0,u14_tier_rom_base0} :
 (game_id==3'd4) ?
 {25'h180000,25'h180000,25'h080000,25'h080000} :
 {25'h180000,25'h180000,25'h080000,25'h080000};
// U651: one BW002 bitmap fetcher owns otherwise-unused SDRAM tile port3
// while the single physical VIEW2 chip uses tile ports0/1. No 11th port.
wire u650_bg_sdr_req,u650_bg_sdr_ack,u650_bg_valid;
wire [SDR_AW:1] u650_bg_sdr_addr;
wire [23:0] u650_bg_rgb;
wire [15:0] u650_late_rows,u650_completed_rows;
wire [3:0] u650_trom_sdr_req,u650_trom_sdr_ack;
wire [3:0][SDR_AW:1] u650_trom_sdr_addr;
// U737: GP2 PRIVATE source line-cache requests on original tile ports4/5/6.
// This does NOT enable the real renderer or GPIO pixels. Actual GP2 bitmap
// palette/sprite and native GP2 video reset gate still need production wiring.
wire [2:0] u737_gp2_bg_req;
wire [2:0][SDR_AW:1] u737_gp2_bg_addr;
wire [2:0][15:0] u737_gp2_bg_words;
wire [2:0] u737_gp2_bg_valid, u737_gp2_bg_busy;
wire [2:0][15:0] u737_gp2_bg_late,u737_gp2_bg_complete;

// U800 PRIVATE GP2 ONLY: switch double-buffered BG banks one native pixel
// BEFORE visible h=0, during last blanking pixel h=389. This provides one
// 48MHz M10K pipeline interval before actual first visible pixel CE.
// The ordinary line_start for other graphics, pause and V3 is unchanged.
wire u800_gp2_early_bg_line = uni_gp_active && ce_pix && hcnt==10'd389;
wire [7:0] u800_gp2_incoming_y = (vcnt==10'd255) ? 8'd0 : (vcnt[7:0]+8'd1);
// U812: when h=389 use next Y throughout final blanking pixel.
// During visible scanout validate against current raster Y.
wire [7:0] u812_gp2_read_display_y = (hcnt==10'd389) ? u800_gp2_incoming_y : vcnt[7:0];
// Separate palette shadow each BG8 visible layer needs independent synchronous
// read. A committed 68000 0x310000..0x3101fe word updates both shadow copies.
// Pipeline RAW BG15/BG8 words one cycle so CLUT M10K read and pixels align.
// M1233 full native plane vector aligned to actual selected BG8 M10K
// palette-shadow cycle; old U743 one-layer wires remain for diagnostics.
wire uM1689_panic_cover;
reg [3:0][15:0] uM1233_bg15_pixels_d;
reg [3:0] uM1233_bg15_valid_d,uM1233_bg15_enable_d;
reg [3:0][1:0] uM1233_bg15_priority_d;
reg [3:0][7:0] uM1233_bg15_brightness_d;
reg [8:0] uM1233_screen_x_d;
reg [15:0] uM1233_p3_C06_d;
reg [2:0][15:0] u743_gp2_bg_word_d;
 reg[1:0] uR45_bg15_priority_aligned_d=0;
reg [2:0] u743_gp2_bg_valid_d;
// GIRL FADE STAGE - SOURCE ONLY. Capture original selected M291
// brightness in same clk_sys edge as native BG15 data U743.
reg[7:0]uGIRL_brightness_d=0;
 // M102 original CPU2 C06 colour and P3 selection sampled on the same
 // clk edge as old M95 BG15 word and the selected brightness.
 reg uM102_photo_P3_aligned_d=0;
 reg [15:0]uM102_real_C06_cycle_aligned_d=0;
wire[23:0]uGIRL_faded_bg_rgb;
wire uGIRL_fade_contributes;
wire [15:0]u743_clut0_grb,u743_clut1_grb;
wire [23:0]u743_gp2_color_rgb;
wire u743_gp2_color_valid;
wire [7:0]u743_gp2_palette_index;
wire [1:0]u743_gp2_chosen_bg;
always @(posedge clk_sys)begin
   uM1233_bg15_pixels_d<=u1851_bg15_pixels;
   uM1233_bg15_valid_d<=u654_gp2_reset ? 4'b0:u1851_bg15_pixel_valid;
   uM1233_bg15_enable_d<=u1851_enabled & {4{gp2_special_profile||!uM1689_panic_cover}};
   uM1233_bg15_priority_d<=u1851_priority;
   uM1233_bg15_brightness_d<=u1851_brightness;
   uM1233_screen_x_d<=sx[8:0];
   uM1233_p3_C06_d<=u1851_cycle[3];
   u743_gp2_bg_word_d<=u737_gp2_bg_words;
   uR45_bg15_priority_aligned_d<=u1851_chosen_priority;
  u743_gp2_bg_valid_d<=u737_gp2_bg_valid;
   if(u654_gp2_reset)begin
     uGIRL_brightness_d<=0;
     uM102_photo_P3_aligned_d<=0;
     uM102_real_C06_cycle_aligned_d<=0;
   end else begin
     uGIRL_brightness_d<=u1851_chosen_brightness;
     uM102_photo_P3_aligned_d<=u1851_chosen_valid &&
                                  (u1851_chosen_layer==2'd3);
     uM102_real_C06_cycle_aligned_d<=u1851_cycle[u1851_chosen_layer];
   end
end
gp2_mame_bg8_palette_shadow u743_gp2_original_MAME_palette(
 .clk(clk_sys),.reset(u654_gp2_reset),
 .special_profile(gp2_render_special_q),.frame_latch(line_start && vcnt==10'd250),.video_blank(vcnt>=10'd240),
 .gp2_active(uni_gp_active),.game_ready(game_ready),
 .ioctl_download(ioctl_download),
 .main_addr(u654_gp2_main_addr),.main_cs(u696_main_cs),
 .main_as_n(u654_gp2_main_as_n),
 .main_rw_n(u696_main_rw_n),
 .main_uds_n(u696_main_uds_n),.main_lds_n(u696_main_lds_n),
 .main_data_out(u696_main_wdata),
 .main_ext_dtack_n(u696_main_ram_dtack_n),
 .committed_write(gp2_sys_mem_ready && !gp2_sys_epoch_invalidated && gp2_palette_phys_commit),
 .committed_addr(gp2_palette_phys_addr),.committed_data(gp2_palette_phys_data),.committed_be(gp2_palette_phys_be),
 .index0(u737_gp2_bg_words[1][7:0]),
 .index1(u737_gp2_bg_words[2][7:0]),
 .palette0(u743_clut0_grb),.palette1(u743_clut1_grb));
wire uM1215_scene_ready;
gp2_m1215_photo_scene_latch uM1215_GP2_REAL_FIELD_SCENE_READY(
 .clk(clk_sys),.reset(u654_gp2_reset),
 .active(uni_gp_active&&game_ready&&!ioctl_download),
 .new_picture(u1864_girl_pulse),
 .valid80(u743_gp2_bg_valid_d[1]),
 .valid81(u743_gp2_bg_valid_d[2]),
 .bg81_word(u743_gp2_bg_word_d[2]),
 .ready(uM1215_scene_ready));
wire [7:0] m2769_flags;
gp2_m1385_asia_BG8_sprite_pipeline u743_GP2_original_MAME_layer_order(
  .clk(clk_sys),.special_profile(gp2_render_special_q),.reset(u654_gp2_reset),
 .sprite_rgb(m1380_raw_sprite_rgb),.sprite_valid(m1380_raw_sprite_valid),.sprite_class(m1380_raw_sprite_class),
 .valid15(u743_gp2_bg_valid_d[0]),
 .valid80(u743_gp2_bg_valid_d[1]),
 .valid81(u743_gp2_bg_valid_d[2]),
 .bg15_word(u743_gp2_bg_word_d[0]),
 .bg80_word(u743_gp2_bg_word_d[1]),
 .bg81_word(u743_gp2_bg_word_d[2]),
  .clut80_grb(u743_clut0_grb),.clut81_grb(u743_clut1_grb),
  // M95 original BG8.0 view + window are EXACT SAME pixel at +0x43.
  // No second SDRAM port, no invented memory words/ACK.
  .aligned_photo_brightness(uGIRL_brightness_d),
  .photo_scene_ready(uM1215_scene_ready),
  .all_bg15_word(uM1233_bg15_pixels_d),
  .all_bg15_valid(uM1233_bg15_valid_d),
  .all_bg15_enabled(uM1233_bg15_enable_d),
  .all_bg15_priority(uM1233_bg15_priority_d),
  .all_bg15_brightness(uM1233_bg15_brightness_d),
  .all_bg15_screen_x(uM1233_screen_x_d),
  .photo_from_plane3(uM102_photo_P3_aligned_d),
  .photo_cycle_word(uM1233_p3_C06_d),
  .rgb_window_raw_from_original_independent_BG80_read(
    u743_gp2_bg_valid_d[1] && (u743_gp2_bg_word_d[1]!=16'd0)),
  .photo_contributes(uGIRL_fade_contributes),
  .bg81_is_background(),.bg81_is_foreground(),
  .diag_compositor_flags(m2769_flags),
  .palette_index(u743_gp2_palette_index),
 .pixel_rgb(u743_gp2_color_rgb),
 .pixel_valid(u743_gp2_color_valid),
 .chosen_layer(u743_gp2_chosen_bg));
 // M95 U743 already blends original photo against the actual prior
 // BG8 background at aligned brightness. The previous GIRL stage would
 // fade AGAIN and corrupt arcade PCB RGB. Preserve its destination wire
 // and passive debug flag through a direct, cycle-neutral connection.
 assign uGIRL_faded_bg_rgb=u743_gp2_color_rgb;

// U1851 original MAME CPU2 four BG15 plane control banks, write-snooped
// only after actual external P0 ACK. SDRAM physical original pixel planes
// already reside at 0x1800000 + layer*0x20000 WORDS, NOT flat 320x240 mirror.
wire[3:0][15:0]u1851_sx,u1851_sy,u1851_enable_reg,u1851_prio_reg,u1851_cycle,u1851_bright_reg;
wire[15:0]u1851_reg_write_count;
gp2_four_plane_reg_snoop_m293 u1851_GP2_ACTUAL_CPU2_MAME_BG15_CTRL(
 .clk(clk_sys),.reset(u654_gp2_reset),
 .active(uni_gp_active&&game_ready&&!ioctl_download),
 .sub_word_addr(u654_gp2_sub_addr),
 .sub_as_n(u654_gp2_sub_as_n),.sub_rw_n(u696_sub_rw_n),
 .sub_uds_n(u696_sub_uds_n),.sub_lds_n(u696_sub_lds_n),
 .sub_cs_bg15(u696_sub_cs[2]),.sub_dtack_n(u696_sub_ram_dtack_n),
 .sub_data_out(u696_sub_wdata),
 .scrollx(u1851_sx),.scrolly(u1851_sy),
 .enable_reg(u1851_enable_reg),.priority_reg(u1851_prio_reg),
 .cycle_reg(u1851_cycle),.brightness_reg(u1851_bright_reg),
 .observed_reg_writes(u1851_reg_write_count));
// R11/R12 isolate-only: the authentic original SUB FX68K's ACKed BG15
// writes are buffered BEFORE seven original PISCES descriptor reads complete.
// No MCU read/write ACK is manufactured. Decode context comes only from R10
// original physical SUB RAM. All bitmap/dword/MAIN reply writes are acknowledged
// through B25 + B13/B15 + x2 + the physical SDRAM controller.
// R14 passive original sub NMI2 queue association probe. MAME only binds
// pending girl parameter after 0x0C image lookup AND raw ROM header
// classification. This module observes original job_done/descriptor+2
// and compares candidate with proven A6+8 physical param reads.
 // No feedback into real CPU, queue, M445, M461, FIFO or protection reply.
wire uR14_param_matches_0c,uR14_unmatched_with_history;
wire[23:0]uR14_latest_expected_param;
wire[15:0]uR14_observed_0c,uR14_matches,uR14_ignored;
wire uR14_history_overwritten;
gp2_pisces_sub_nmi2_lookup_param_trace_r14 uR14_SUB_CPU_0C_PARAM_CANDIDATES(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active&&game_ready&&!ioctl_download),
 .pending_girl(u1864_girl_pending),.new_girl_request(u1864_girl_pulse),
 .job_done(u828_mcu_done),.job_command(u840_mcu_job_command),
 .job_descriptor_offset(u840_mcu_job_descriptor),
 .job_image_out_of_range(u828_mcu_badindex),
 .real_A6_task_valid(u1632_m493_valid),
 .real_A6_bound_param(u1632_m493_bound_param),
 .task_matches_0c_lookup_candidate(uR14_param_matches_0c),
 .task_unmatched_with_history(uR14_unmatched_with_history),
 .latest_param_candidate(uR14_latest_expected_param),
 .total_0c_lookups(uR14_observed_0c),
 .matching_lookup_count(uR14_matches),
 .invalid_or_ignored(uR14_ignored),
 .history_overwritten(uR14_history_overwritten));

wire uR11_fifo_overflow,uR11_fifo_empty,uR11_fifo_busy;
wire[12:0]uR11_fifo_depth;
wire uR11_replay_as_n,uR11_replay_dtack_n,uR11_replay_rw_n;
wire[2:0]uR11_replay_fc;
wire[23:1]uR11_replay_addr;
wire[1:0]uR11_replay_be;
wire[15:0]uR11_replay_data,uR11_queued_total,uR11_replayed_total;
wire uR11_cov_ack,uR11_coverage_ready,uR11_coverage_scrubbing,uR11_unsafe;
wire[12:0]uR11_cov_byte_addr;
wire[7:0]uR11_cov_data;
wire uR11_cov_req,uR11_lost_event,uR11_partial_sticky,uR11_partial_event;
wire uR11_accepted_coverage;
wire[15:0]uR11_events_seen,uR11_pixels_accepted;
wire uR11_scanner_start,uR11_scanner_cancel,uR11_scanner_done;
wire uR11_scanner_busy,uR11_scanner_invalid;
wire uR11_wr_valid,uR11_wr_ack;
wire[23:0]uR11_wr_byte_addr;
wire[31:0]uR11_wr_big_endian_data;
wire[15:0]uR11_scan_words,uR11_popcount;
wire uR11_bitmap_phy_req,uR11_bitmap_phy_we,uR11_bitmap_phy_ack;
wire[25:1]uR11_bitmap_phy_addr;
wire[15:0]uR11_bitmap_phy_data;
wire[1:0]uR11_bitmap_phy_be;
wire[15:0]uR11_writer_phys_acks,uR11_writer_dwords;
wire uR11_bitmap_cancelled,uR11_bitmap_bad_address;
wire uR11_reply_req,uR11_reply_phy_ack,uM1904_reply_inflight;
wire[23:0]uR11_reply_byte_addr;
wire[25:1]uR11_reply_phys_addr=25'h1f00000+
                                  {10'd0,uR11_reply_byte_addr[15:1]};
wire[15:0]uR11_reply_data,uR11_vblank_notready,uR11_invalid_scans;
wire[1:0]uR11_plane=u1632_m493_dest[19:18];
wire[8:0]uR11_scrollx=u1851_sx[uR11_plane][8:0];
wire[7:0]uR11_scrolly=u1851_sy[uR11_plane][7:0];
// MAME kaneko_pisces.cpp generate_girl_bitmap: RAW register plus
// 0x42 horizontal and 0x0b vertical offset. Crucial: M461 handles its
// own +0x42, so do NOT feed adjusted X there (would double offset).
wire[8:0]uR13_MAME_bitmap_sx=uR11_scrollx+9'd66;
wire[7:0]uR13_MAME_bitmap_sy=uR11_scrolly+8'd11;
wire uR11_active=uR35_gp2_p0_mode_eligible_q;

// M1073 PRIVATE: replace the 65K entry FIFO + M598 replay joining with
// exact original physical-ACK UDS/LDS pair joining BEFORE 18-bit compact
// storage. This does NOT touch the original CPU, SDRAM ACK, clocks or ROM.
// A6 early-write provenance is retained until the real seven-read R10
// validates task memory. Unverified task changes and finite prebind
// overflows fail closed. This QSF is NOT a released RBF.
wire uM1073_ack_pixel,uM1073_pixel_present,uM1073_pair_bad,uM1073_pair_pending;
wire[18:0]uM1073_pixel_index,uM1073_replay_index;
wire[23:0]uM1073_pixel_a6;
wire[15:0]uM1073_pairs,uM1073_full,uM1073_invalid,uM1073_rescan_count;
wire uM1073_unsafe,uM1073_scrubbing,uM1073_valid,uM1073_done,uM1073_queue_empty;
wire[12:0]uM1073_queue_depth;
wire uM1166_exact_fifo_overflow,uM1166_task_epoch_bad;
wire[31:0]uM1073_accepted_total,uM1073_replayed_total;
wire uM1073_replay_pen;
gp2_v2_m1070_UDSLDS_real_ACK_to_pixel uM1073_REAL_PHYACK_PIXEL_MERGE(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uR11_active),
 .pending(u1864_girl_pending&&gp2_se_capture_allowed),.new_picture(u1864_girl_pulse),
 .as_n(u654_gp2_sub_as_n),.rw_n(u696_sub_rw_n),
 .dtack_n(u696_sub_ram_dtack_n),.cs_bg15(u696_sub_cs[2]),
 .fc(u747_sub_fc),.word_addr(u654_gp2_sub_addr),
 .be({!u696_sub_uds_n,!u696_sub_lds_n}),.wdata(u696_sub_wdata),
 .cpu_a6(u559_live_sub_a6[23:0]),
 .accepted_pixel(uM1073_ack_pixel),.word_index(uM1073_pixel_index),
 .pixel_present(uM1073_pixel_present),
 .pixel_task_a6(uM1073_pixel_a6),
 .pair_invalid(uM1073_pair_bad),.pending_partial(uM1073_pair_pending),.partial_task_a6(uM1881_partial_task),
 .pairs_completed(uM1073_pairs),.full_words_completed(uM1073_full),
 .invalid_pairs_count(uM1073_invalid));
gp2_v2_m1064_verified_packed_picture uM1073_18BIT_PROVEN_TASK_BUFFER(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uR11_active),
 .pending(u1864_girl_pending),.new_picture(u1864_girl_pulse),
 .physical_ack_pixel(uM1073_ack_pixel),
 .physical_word_index(uM1073_pixel_index),
 .physical_present(uM1073_pixel_present),
 .physical_cpu_a6(uM1073_pixel_a6),
 .task_valid(u1632_m493_valid),.task_complete(uM1874_complete_aligned),
 .alias_request(uM1874_alias_req),.alias_task(uM1874_alias_task),
 .alias_response_valid(uM1874_alias_valid),.alias_response_matches(uM1874_alias_match),
 .alias_response_task(uM1874_alias_response_task),
 .matched_write(uM1874_matched_write),.matched_task(uM1874_matched_task),
 .known_rejected_task(uM1881_rejected),.rejected_task_a6(uM1881_rejected_task),
 .incoming_may_match(uM1881_incoming),
 .verified_task_a6(u1632_m493_bound_task),
 .decoded_dest_byte(u1632_m493_dest),
 .consumer_ready_to_scan(uR11_coverage_ready&&!uR11_coverage_scrubbing),
 .unsafe(uM1073_unsafe),.scrubbing(uM1073_scrubbing),
 .replay_valid(uM1073_valid),.replay_word_index(uM1073_replay_index),
 .replay_present(uM1073_replay_pen),.replay_done(uM1073_done),
 .total_physical_writes(uM1073_accepted_total),
 .total_replay_emitted(uM1073_replayed_total),
 .scan_passes(uM1073_rescan_count),
 .queue_empty(uM1073_queue_empty),.queue_depth(uM1073_queue_depth),
  .prebind_fifo_overflow(uM1166_exact_fifo_overflow),
  .task_epoch_error(uM1166_task_epoch_bad));
// Start scanning only once the latest accepted matching task is complete
 // and the original hardware has selected that decoded picture half.
 assign uM1881_relevant_partial=uM1073_pair_pending&&
   !(uM1881_rejected&&uM1881_partial_task==uM1881_rejected_task);
 assign uM1874_queue_idle=uM1073_queue_empty&&!uM1881_incoming&&!uM1881_relevant_partial&&!uM1874_matched_write;
 assign uM1874_complete_aligned=u1632_m493_complete&&uM1874_reader_idle&&uM1874_queue_idle&&
    ((uR11_scrollx+9'd66+gp2_field_origin)==u1632_m493_dest[9:1]);
 assign uR11_fifo_overflow=uM1073_unsafe||uM1073_pair_bad;
assign uR11_fifo_empty=uM1073_done&&uM1073_queue_empty;
assign uR11_fifo_busy=!uR11_fifo_empty;
assign uR11_fifo_depth=uM1073_queue_depth;
assign uR11_queued_total=(|uM1073_accepted_total[31:16])?
 16'hffff:uM1073_accepted_total[15:0];
assign uR11_replayed_total=(|uM1073_replayed_total[31:16])?
 16'hffff:uM1073_replayed_total[15:0];
assign uR11_replay_as_n=!uM1073_valid;
assign uR11_replay_dtack_n=!uM1073_valid;
assign uR11_replay_rw_n=1'b0;
assign uR11_replay_fc=3'b101;
assign uR11_replay_addr={4'h4,uM1073_replay_index};
assign uR11_replay_be=2'b11;
assign uR11_replay_data=uM1073_replay_pen?16'h0002:16'h0000;
// M459 expects the same proven full-word, CPU-ACK-origin event semantics
// that the former M598 replay emitted. Its M451 bitmap input is unchanged.
wire uM598_as_n,uM598_dtack_n,uM598_rw_n,uM598_post_valid;
wire[2:0]uM598_fc;
wire[23:1]uM598_addr;
wire[1:0]uM598_be;
wire[15:0]uM598_data,uM598_post_word;
wire uM598_unsafe,uM598_pending_partial;
wire[15:0]uM598_pairs,uM598_full,uM598_invalid;
assign uM598_as_n=uR11_replay_as_n;
assign uM598_dtack_n=uR11_replay_dtack_n;
assign uM598_rw_n=uR11_replay_rw_n;
assign uM598_fc=uR11_replay_fc;
assign uM598_addr=uR11_replay_addr;
assign uM598_be=uR11_replay_be;
assign uM598_data=uR11_replay_data;
assign uM598_post_valid=uM1073_valid;
assign uM598_post_word=uR11_replay_data;
assign uM598_unsafe=uM1073_pair_bad;
assign uM598_pending_partial=uM1073_pair_pending;
assign uM598_pairs=uM1073_pairs;
assign uM598_full=uM1073_full;
assign uM598_invalid=uM1073_invalid;

gp2_pisces_cpu2_coverage_tap_m459 uR11_REAL_ACK_BG15_COVERAGE(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uR11_active),
 .request_pending(u1864_girl_pending),.task_param_match(u1632_m493_valid),
 .request_new_picture(u1864_girl_pulse),
 .decoded_dest_byte(u1632_m493_dest),
 .sub_as_n(uM598_as_n),.sub_rw_n(uM598_rw_n),
 .sub_dtack_n(uM598_dtack_n),.sub_fc(uM598_fc),
 .sub_word_addr(uM598_addr),.sub_byte_enable(uM598_be),
 .sub_wdata(uM598_data),.postmerge_word(uM598_post_word),
 .postmerge_valid(uM598_post_valid),
 .cov_req(uR11_cov_req),.cov_byte_addr(uR11_cov_byte_addr),
 .cov_ack(uR11_cov_ack),.cov_data(uR11_cov_data),
 .coverage_ready(uR11_coverage_ready),.coverage_scrubbing(uR11_coverage_scrubbing),
 .unsafe_for_reply(uR11_unsafe),.lost_event(uR11_lost_event),
 .unresolved_partial_sticky(uR11_partial_sticky),
 .partial_unresolved_event(uR11_partial_event),
 .accepted_event(uR11_accepted_coverage),.events_seen(uR11_events_seen),
 .accepted_pixels(uR11_pixels_accepted));

gp2_m1389_field_bitmap_byte_scan uR11_REAL_NATIVE_COVERAGE_SCANNER(
 .clk(clk_sys),.reset(u654_gp2_reset),
 .start(uR11_scanner_start),.cancel(uR11_scanner_cancel),
 .framebuffer_dest(u1632_m493_dest),
 .field_origin_x(gp2_field_origin),.scrollx(uR13_MAME_bitmap_sx),.scrolly(uR13_MAME_bitmap_sy),
 .cov_req(uR11_cov_req),.cov_byte_addr(uR11_cov_byte_addr),
 .cov_ack(uR11_cov_ack),.cov_data(uR11_cov_data),
 .wr_valid(uR11_wr_valid),.wr_byte_addr(uR11_wr_byte_addr),
 .wr_big_endian_data(uR11_wr_big_endian_data),.wr_ack(uR11_wr_ack),
 .busy(uR11_scanner_busy),.done(uR11_scanner_done),
 .invalid_dest(uR11_scanner_invalid),
 .popcount(uR11_popcount),.longwords_written(uR11_scan_words));

gp2_pisces_bitmap_p0_writer16_sourceonly uR11_REAL_16BIT_PHYSICAL_P0_WRITER(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uR11_active),
 .bitmap_valid(uR11_wr_valid),.bitmap_byte_addr(uR11_wr_byte_addr),
 .bitmap_big_endian_data(uR11_wr_big_endian_data),.bitmap_ack(uR11_wr_ack),
 .p_req(uR11_bitmap_phy_req),.p_we(uR11_bitmap_phy_we),
 .p_addr(uR11_bitmap_phy_addr),.p_din(uR11_bitmap_phy_data),
 .p_be(uR11_bitmap_phy_be),.p_ack(uR11_bitmap_phy_ack),
 .p0_fence_busy(u1880_p0_fence_busy),
 .physical_16bit_acks(uR11_writer_phys_acks),
 .dwords_committed(uR11_writer_dwords),
 .cancelled(uR11_bitmap_cancelled),.bad_address(uR11_bitmap_bad_address));

// Both PISCES reply words use B25 real physical port-0 data/ACK.
// The physical completion pulse now clears the original MAIN pending state.
wire [2:0] diagnostic_gate_state;
wire uR11_coverage_publish_safe=uR11_active&&u1632_m493_valid&&uM1874_complete_aligned&&
  !uR11_fifo_overflow&&uR11_fifo_empty&&!uR11_fifo_busy&&
  !uM598_unsafe&&!uM1881_relevant_partial&&
  !uR11_unsafe&&!uR11_bitmap_bad_address&&!uR11_bitmap_cancelled&&
  (uR11_events_seen!=0);
gp2_pisces_deferred_completion_gate_m461 uR11_MAME_VBLANK_PHYSICAL_REPLY(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uR11_active),
 .pending_request(u1864_girl_pending),.request_new_picture(u1864_girl_pulse),
 .coverage_safe(uR11_coverage_publish_safe),
 .pending_descriptor_offset(u1864_girl_desc),
 .vblank_tick(u752_gp2_irq240),
 .param_bound(u1632_m493_valid),.task_bound(u1632_m493_valid),
 .sub_task_complete(uM1874_complete_aligned),
 .decoded_dest_byte(u1632_m493_dest),
 .scrollx_reg(uR11_scrollx),.field_origin_x(gp2_field_origin),
 .scanner_start(uR11_scanner_start),.scanner_cancel(uR11_scanner_cancel),
 .scanner_done(uR11_scanner_done),
 .scanner_words_written(uR11_scan_words),
 .scanner_popcount(uR11_popcount),
 .reply_req(uR11_reply_req),.reply_byte_addr(uR11_reply_byte_addr),
 .reply_word_data(uR11_reply_data),.reply_ack(uR11_reply_phy_ack),
 .reply_inflight(uM1904_reply_inflight),
 .clear_pending_pulse(uR11_clear_pulse),.complete_pulse(uR11_complete_pulse),
 .not_ready_vblank_count(uR11_vblank_notready),
 .invalid_scans(uR11_invalid_scans),.diagnostic_state(diagnostic_gate_state));
wire[3:0][15:0]u1851_bg15_pixels;
wire[3:0]u1851_bg15_pixel_valid;
wire[15:0]u1851_bg15_lines_late,u1851_bg15_lines_done;
wire u1851_bg15_fetch_busy;
// Only asserted in native GP2 mode, so all other game profiles retain
// their previous deadline_boost bit exactly.
assign gp2_native_bg15_sdram_deadline = uni_gp_active && u1851_bg15_fetch_busy;
wire[3:0]u1851_enabled;
wire[3:0][1:0]u1851_priority;
wire[3:0][7:0]u1851_brightness;
genvar u1851_i;
generate for(u1851_i=0;u1851_i<4;u1851_i=u1851_i+1)begin : u1851_original_bg15_plane_enable_priority
 assign u1851_enabled[u1851_i]=u1851_enable_reg[u1851_i][0];
 assign u1851_priority[u1851_i]=u1851_prio_reg[u1851_i][1:0];
 assign u1851_brightness[u1851_i]=u1851_bright_reg[u1851_i][7:0];
end endgenerate
wire u1851_chosen_valid;
wire[1:0]u1851_chosen_layer,u1851_chosen_priority;
wire[15:0]u1851_chosen_pen;
wire[7:0]u1851_chosen_brightness;
gp2_four_plane_mame_priority_m291 u1851_GP2_ORIGINAL_MAME_FOUR_BG15_PIXEL(
 .plane_pixel(u1851_bg15_pixels),.plane_enabled(u1851_enabled & u1851_bg15_pixel_valid),
 .plane_priority(u1851_priority),.plane_brightness(u1851_brightness),
 .screen_x(sx[8:0]),.field_origin_x(gp2_field_origin),
 .selected_valid(u1851_chosen_valid),
 .selected_layer(u1851_chosen_layer),
 .selected_priority(u1851_chosen_priority),
 .selected_pixel(u1851_chosen_pen),
 .selected_brightness(u1851_chosen_brightness));

genvar gp2_bg_i;
generate for(gp2_bg_i=0;gp2_bg_i<3;gp2_bg_i=gp2_bg_i+1)begin : u737_gp2_bg
 if(gp2_bg_i==0)begin : real_four_plane_rgb
  // M401: Original MAME copybg15 skips planes unless C02 bit0 enabled.
  // Do not consume four planes of SDRAM bursts during power-on CHECK
  // while all four authentic BG15 enables are zero. No CPU/ROM/DTACK change.
  gp2_bg15_fourplane_line_dma_m295 u1851_REAL_ORIGINAL_FOUR_BG15_DMA(
   .clk(clk_sys),.reset(u654_gp2_reset),.special_profile(gp2_special_profile),
   .active(uni_gp_active&&game_ready), // M528: preserve in-flight SDRAM ACK across C02 all-off
   .frame_prime(line_start && vcnt==9'd250),
   .line_start(u800_gp2_early_bg_line && u800_gp2_incoming_y<8'd240),
   .raster_y(u812_gp2_read_display_y),.raster_x(sx[8:0]),
   .scrollx(u1851_sx),.scrolly(u1851_sy),
   .plane_enable(u1851_enabled),
   .sdr_req(u737_gp2_bg_req[0]),.sdr_addr(u737_gp2_bg_addr[0]),
   .sdr_ack(tile_ack[0]),.sdr_data(tile_dout[0]),
   .pixel_word(u1851_bg15_pixels),.pixel_valid(u1851_bg15_pixel_valid),
   .line_late(u1851_bg15_lines_late),
   .lines_completed(u1851_bg15_lines_done),
   .fetch_busy(u1851_bg15_fetch_busy));
  assign u737_gp2_bg_words[0]=u1851_chosen_pen;
  assign u737_gp2_bg_valid[0]=u1851_chosen_valid;
  assign u737_gp2_bg_late[0]=u1851_bg15_lines_late;
  assign u737_gp2_bg_complete[0]=u1851_bg15_lines_done;
  assign u737_gp2_bg_busy[0]=u1851_bg15_fetch_busy;
 end else begin : original_MAME_BG8_0_and_1
 gp2_bg_line_sdram_dma #(.LAYER(gp2_bg_i)) u_line_cache(
  .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active),
  .rom_loaded(game_ready),
  .frame_prime(line_start && vcnt==9'd250),
  .line_start(u800_gp2_early_bg_line && u800_gp2_incoming_y<8'd240),
  // Physical Port0 ACK only: handoff holds we/addr/data/be in WAIT_ACK.
  // No CPU-side speculative write, no ROM training or old-epoch ACK.
  .committed_write(uni_gp_active && game_ready && !u654_gp2_reset &&
    gp2_sys_mem_ready && !gp2_sys_epoch_invalidated && u873_p0_req && u873_p0_we && u1878_phy_ack),
  .committed_addr(u873_p0_addr),.committed_data(u873_p0_din),.committed_be(u873_p0_be),
  .raster_y(u812_gp2_read_display_y),.raster_x(sx[8:0]),
  .scrollx0(u757_scrollx0),.scrolly0(u757_scrolly0),
  .scrollx1(u757_scrollx1),.scrolly1(u757_scrolly1),
  .sdr_req(u737_gp2_bg_req[gp2_bg_i]),
  .sdr_addr(u737_gp2_bg_addr[gp2_bg_i]),
  .sdr_ack(tile_ack[gp2_bg_i]),.sdr_data(tile_dout[gp2_bg_i]),
  .pixel_word(u737_gp2_bg_words[gp2_bg_i]),
  .pixel_valid(u737_gp2_bg_valid[gp2_bg_i]),
  .line_late(u737_gp2_bg_late[gp2_bg_i]),
  .lines_completed(u737_gp2_bg_complete[gp2_bg_i]),
  .line_prefetch_busy(u737_gp2_bg_busy[gp2_bg_i]));
end
 end
endgenerate
// Port4/5/6 are old family tile slots; GP2-only reuse preserves all
// other game tile feeds and dedicated ROM9, sprite8, audio2/3, WRAM0.
assign tile_req=uni_gp_active?{1'b0,u737_gp2_bg_req}:4'd0;
assign tile_addr=uni_gp_active?{25'd0,u737_gp2_bg_addr}:100'd0;
assign u650_trom_sdr_ack=4'd0;
assign u650_bg_sdr_ack=1'b0;
// M2638 donor engine candidate; native GP2 BG8/BG15 and sprite buffer intact.
assign u650_bg_sdr_req=0;
assign u650_bg_sdr_addr='0;
assign u650_bg_rgb='0;
assign u650_bg_valid=0;
assign u650_late_rows='0;
assign u650_completed_rows='0;
assign u650_trom_sdr_req='0;
assign u650_trom_sdr_addr='0;
reg gp2_legacy_deadline_q=0;
always @(posedge clk_sys) begin
 if(u11_raster_reset||!game_ready) gp2_legacy_deadline_q<=0;
 else if(line_start&&!gp2_legacy_deadline_q) gp2_legacy_deadline_q<=1;
 else if(gp2_legacy_deadline_q&&!(|lay_en)) gp2_legacy_deadline_q<=0;
end
assign line_busy=gp2_legacy_deadline_q;
assign ln_scr_addr='0;
assign ln_vram_addr='0;
assign trom_addr='0;
assign trom_data='0;
assign trom_ready='0;
assign mix_solid='0;
assign mix_cat='0;
assign mix_colour='0;
assign mix_pix='0;
assign c0t0a=ln_vram_addr[0+:10];assign c0t1a=ln_vram_addr[10+:10];assign c1t0a=ln_vram_addr[20+:10];assign c1t1a=ln_vram_addr[30+:10];
assign ln_vram_data={c1t1q,c1t0q,c0t1q,c0t0q};
assign c0s0a={2'b00,ln_scr_addr[0+:9]};assign c0s1a={2'b00,ln_scr_addr[9+:9]};assign c1s0a={2'b00,ln_scr_addr[18+:9]};assign c1s1a={2'b00,ln_scr_addr[27+:9]};
assign ln_scr_data={c1s1q,c1s0q,c0s1q,c0s0q};
// Shared sprite snapshot just after last game-visible line: Tier1 MAME
// vblank and Family's historical native sprite-buffer boundary.
wire [9:0] u18_frame_trigger=u28_tier_or_calc3 ?
 (u11_t_vstart+u11_t_vvis) : 10'd224;
wire spr_frame_start=ce_pix&&(hcnt==10'd0)&&(vcnt==u18_frame_trigger);
wire [11:0] kc_ram_addr,snap_live_addr;wire [15:0] kc_ram_data;wire snap_busy,kc_busy;wire [15:0] kc_overrun;wire [13:0] kc_pix;wire [1:0] kc_prio;
assign vspra=snap_live_addr;
// One physical 2x4096-word snapshot RAM; Family and GP2 cannot coexecute.
 // Exact frame triggers, reset and live sprite RAM byte ordering remain mode-selected.
kaneko_bonk_spr_buffer u1028_ONE_FRAME_STABLE_KC002_RAM(
 .clk(clk_sys),
 .rst(u11_raster_reset|~game_ready|(uni_gp_active&&u654_gp2_reset)),
 .frame_start(uni_gp_active?u878_gp2_sprite_frame:spr_frame_start),
 .live_addr(snap_live_addr),
 .live_data(uni_gp_active?u880_gp2_snapshot_live_data:vsprq),
 .render_addr(kc_ram_addr),.render_data(kc_ram_data),
 .busy(snap_busy));
// One shared KC002/VU002 sprite framebuffer-free line engine; only a tiny
// extra VU sprite parser is needed. MAME VU parse forward, draw descending.
// No independent 320x256x16bit bitmap or second sprite ROM memory port.
wire [9:0] u18_spr_xmax=uni_bw_active?10'd255:u28_tier_or_calc3?(u11_t_hvis-10'd1):10'd319;
wire [9:0] u18_spr_ymin=uni_bw_active?10'd16:u28_tier_or_calc3?u11_t_vstart:10'd0;
wire [9:0] u18_spr_ymax=u28_tier_or_calc3?
 (u11_t_vstart+u11_t_vvis-10'd1):10'd239;
// U1021 ALL16 experimental single KC002 engine: physical geometry is shared,
 // but input selectors preserve original per-board sprite RAM and 0x4800 GP2 modulo.
assign kc_ram_addr=u1021_shared_sprite_ram_addr;
assign kc_pix=u1021_shared_sprite_pixel;
assign kc_prio=u1021_shared_sprite_prio;
assign kc_busy=u1021_shared_sprite_busy;
assign kc_overrun=u1021_shared_sprite_overrun;
assign spr_req=u1021_shared_sprite_sdr_req;
assign spr_addr=u1021_shared_sprite_sdr_addr;
kaneko_kc002_line_sys_all16_shared #(.SPRITES(1024),.SDR_AW(SDR_AW)) u1021_ONE_KC002(
 .clk(clk_sys),
 .rst(uni_gp_active?u654_gp2_reset:(u11_raster_reset|~game_ready)),
 .gp2_mode(uni_gp_active),
 .frame_start(uni_gp_active?u878_gp2_sprite_frame:spr_frame_start),
 .line_start(line_start),.current_y(vcnt),
 .tier_mode(!uni_gp_active&&(u28_tier_or_calc3||uni_bw_active)),
 .bw_mode(!uni_gp_active&&uni_bw_active),
 .sprite_elements(uni_gp_active?((gp2_special_profile||gp2_quiz_profile)?18'h05000:18'h04800):
  uni_bw_active?(uni_game_id == 8'h20 ? 18'h02000 : 18'h02400):
  u28_tier_or_calc3?u18_spr_elements:18'h1e000),
 .sprite_count(uni_gp_active?11'd1024:(u28_tier_or_calc3?u18_spr_count:11'd1024)),
 .sprite_xoffs(uni_gp_active?16'hf540:(u28_tier_or_calc3?u18_spr_xoffs:16'd0)),
 .sprite_yoffs(uni_gp_active?16'd0:(uni_bw_active?16'hffc0:u28_tier_or_calc3?u18_spr_yoffs:16'd0)),
 .visarea_min_y(uni_gp_active?9'd0:(uni_bw_active?9'd16:u28_tier_or_calc3?u18_spr_miny:9'd0)),
 .wide_screen(uni_gp_active?1'b1:(uni_bw_active?1'b0:u28_tier_or_calc3?u18_spr_wide:1'b1)),
 .fliptype(uni_gp_active?1'b0:(u28_tier_or_calc3?u18_spr_fliptype:1'b0)),
 .clip_x0(10'd0),.clip_x1(uni_gp_active?10'd319:u18_spr_xmax),
 .clip_y0(uni_gp_active?10'd0:u18_spr_ymin),
 .clip_y1(uni_gp_active?10'd239:u18_spr_ymax),
 .ram_addr(u1021_shared_sprite_ram_addr),
 .ram_data(uni_gp_active?u880_gp2_snapshot_render_data:kc_ram_data),
 .regs_flat(uni_gp_active?u878_regs_flat:u12_spr_flat),
 .rom_base(uni_gp_active?25'h10a0000:
           uni_bw_active?25'h020000:u28_tier_or_calc3?u18_tier_spr_base:25'h280000),
 .sdr_req(u1021_shared_sprite_sdr_req),
 .sdr_addr(u1021_shared_sprite_sdr_addr),
 .sdr_ack(spr_ack),.sdr_dout(spr_dout),
 .rd_x(sx),.spr_pix(u1021_shared_sprite_pixel),
 .gp2_line_valid(u1704_gp2_sprite_line_valid),
 .gp2_panic_cover(uM1689_panic_cover),
 .spr_prio(u1021_shared_sprite_prio),
 .busy(u1021_shared_sprite_busy),.overrun(u1021_shared_sprite_overrun));
// One mixer (not two): family KC002 15bit palette and Tier1 VU002 11bit.
 // Tier1 video sprite rendering still pending; never show Family sprite data.
wire [14:0] tile_pen;
wire u652_sprite_priority_won;
wire u652_layer_present=(|mix_solid);
// MAME kaneko_spr.cpp default VU002 sprite priority values [1,2,3,8].
// On BW002 the only VIEW2 uses tile colors 0x400.. and sprites 0x000..
assign tile_pen='0;
assign u652_sprite_priority_won=0;
assign vpala=tile_pen;
// One original B07 jt6295 + YM2149 sound path for Tier1 68000 titles,
 // reusing Family's first SDRAM audio read port in mutually exclusive modes.
// Tier1 is constant disabled in frozen B06; no T80/Z80 path in GP2.
assign u22_oki_we=1'b0;
assign u22_oki_din=8'd0;
assign u22_oki_bank=3'd0;
assign u22_ym_l=16'd0;
assign u22_ym_r=16'd0;
assign u22_z80_req=1'b0;
assign u22_z80_addr='0;
assign u22_z80_ce_total=32'd0;
assign u22_z80_ce_missed=32'd0;
// U55: move game selects out of module-port expression for Quartus17.
wire u55_selected_oki_we=(uni_game_id==8'h03) ? u22_oki_we : u20_oki_we;
wire [7:0] u55_selected_oki_din=(uni_game_id==8'h03) ? u22_oki_din : u20_oki_din;
wire [2:0] u55_selected_oki_bank=(uni_game_id==8'h03) ? u22_oki_bank : u19_oki_bank;
kaneko_unified_tier1_oki #(.SDR_AW(SDR_AW)) u_tier1_oki(
 .clk(clk_sys),.reset(u08_main_cpu_reset),
 .active(uni_tier_active),.game_id(uni_game_id),
 .rom_base(u20_oki_base),
 .oki_we(u55_selected_oki_we),
 .oki_din(u55_selected_oki_din),
 .oki_q(u20_oki_q),.oki_bank(u55_selected_oki_bank),
 .ym0_sound(u19_ym0_sound),.ym1_sound(u19_ym1_sound),
 .sdr_ack(aud_ack[0]),.sdr_dout(aud_dout[0]),
 .sdr_req(u20_tier_oki_req),.sdr_addr(u20_tier_oki_addr),
 .audio_mono(u20_tier_mono),.oki_raw(u22_oki_raw));
kaneko_bonk_audio #(.SDR_AW(SDR_AW),.BASE0(25'h1180000),.BASE1(25'h1300000)) u_audio(
 .clk(clk_sys),.rst(uni_gp_active?u654_gp2_reset:u08_main_cpu_reset),
 .wr0(uni_gp_active?u1064_gp2_wr0:(u25_calc3_candidate?u20_oki_we:oki0_we)),
 .wr1(uni_gp_active?u1064_gp2_wr1:(u25_calc3_candidate?u82_calc3_oki2_we:oki1_we)),
 .din(uni_gp_active?u696_main_wdata[7:0]:(u25_calc3_candidate?u20_oki_din:oki_din)),
 .bank0_we(b0we),.bank1_we(b1we),.bank_data(bank),
 .calc3_mode(u25_calc3_candidate),.brap_mode(uni_game_id==8'h10||uni_game_id==8'h11),
 .gp2_mode(uni_gp_active),.gp2_special_profile(gp2_special_profile),.gp2_quiz_profile(gp2_quiz_profile),.gp2_bank0(u783_oki1_bank),.gp2_bank1(u783_oki2_bank),
 .calc3_bank_we(u82_calc3_bank_we),.calc3_bank_data(u20_oki_din),
 .calc3_base0(u20_oki_base),.calc3_base1(u82_calc3_oki2_base),
 .q0(oki_q0),.q1(oki_q1),.mono(audio_mono),
 .gp2_left(u1064_gp2_pcm_left),.gp2_right(u1064_gp2_pcm_right),.sdr_req(family_aud_req),.sdr_addr(family_aud_addr),.sdr_ack(aud_ack),.sdr_dout(aud_dout));
// Magnetic Crystals/Explosive Breaker: mono jt49 + OKI, same as B07.
// Z80/YM2151 original stereo Blaze On/Wing Force is a separate workstream.
// B07 authentic Z80 YM2151 stereo+Wing Force 1MHz OKI, saturated.
wire signed [23:0] u22_ym_l24=24'sd5*$signed({{8{u22_ym_l[15]}},u22_ym_l});
wire signed [23:0] u22_ym_r24=24'sd5*$signed({{8{u22_ym_r[15]}},u22_ym_r});
wire signed [17:0] u22_ym_ls=u22_ym_l24[23:6],u22_ym_rs=u22_ym_r24[23:6];
wire signed [17:0] u22_oki_x={{4{u22_oki_raw[13]}},u22_oki_raw};
wire signed [17:0] u22_oki_m=u22_oki_x+(u22_oki_x<<<1);
wire signed [17:0] u22_oki_s=(uni_game_id==8'h03)?u22_oki_m:18'd0;
wire signed [17:0] u22_mix_l=u22_ym_ls+u22_oki_s;
wire signed [17:0] u22_mix_r=u22_ym_rs+u22_oki_s;
wire signed [15:0] u22_mix_l16=(u22_mix_l>18'sd32767)?16'sh7fff:
 (u22_mix_l< -18'sd32768)?16'sh8000:u22_mix_l[15:0];
wire signed [15:0] u22_mix_r16=(u22_mix_r>18'sd32767)?16'sh7fff:
 (u22_mix_r< -18'sd32768)?16'sh8000:u22_mix_r[15:0];
wire signed [15:0] u55_tier_audio_l=(uni_game_id<=8'h01) ? u20_tier_mono : u22_mix_l16;
wire signed [15:0] u55_tier_audio_r=(uni_game_id<=8'h01) ? u20_tier_mono : u22_mix_r16;
wire signed [15:0] uM1954_audio_l,uM1954_audio_r;
gp2_m1954_hiss_reduce uM1954_HISS(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active&&game_ready&&!ioctl_download),
 .reduce_hiss(hps_status_raw[68]),.pcm_l(u1064_gp2_pcm_left),.pcm_r(u1064_gp2_pcm_right),
 .out_l(uM1954_audio_l),.out_r(uM1954_audio_r));
assign AUDIO_L=uni_gp_active ? uM1954_audio_l : uni_tier_active ? u55_tier_audio_l : audio_mono;
assign AUDIO_R=uni_gp_active ? uM1954_audio_r : uni_tier_active ? u55_tier_audio_r : audio_mono;
reg [1:0] ce_d,de_d,hs_d,vs_d;always @(posedge clk_sys)begin if(u15_video_reset)begin ce_d<=0;de_d<=0;hs_d<=0;vs_d<=0;end else begin ce_d<={ce_d[0],ce_pix};de_d<={de_d[0],de};hs_d<={hs_d[0],hs};vs_d<={vs_d[0],vs};end end
// Fixed native raster; no MiSTer refresh configuration.
wire crt_hs_out,crt_vs_out;
kaneko_family_crt_timing u_crt_timing(.clk(clk_sys),.reset(u15_video_reset),.ce(ce_pix),.hcnt(hcnt),.vcnt(vcnt),
 // U1042 CRT position bounds must respect the ACTUAL selected board's
 // vertical total. GP2 256 (not family 260), Tier/CALC3 264, BW/Family 260.
 .vtotal(uni_gp_active?10'd256:(u28_tier_or_calc3&&!uni_bw_active?10'd264:10'd260)),
 .native_hs(hs_d[1]),.native_vs(vs_d[1]),.hpos((status[13]||uni_gp_active)?6'd0:status[35:30]),.vpos((status[13]||uni_gp_active)?4'd0:status[39:36]),
 .hwidth((status[13]||uni_gp_active)?4'd0:status[43:40]),.vwidth((status[13]||uni_gp_active)?4'd0:status[47:44]),.hs(crt_hs_out),.vs(crt_vs_out));
// Pocket presentation belongs to the platform adapter.
wire [4:0] pg=vpalq[14:10],pr=vpalq[9:5],pb=vpalq[4:0];
wire [7:0] game_r={pr,pr[4:2]},game_g={pg,pg[4:2]},game_b={pb,pb[4:2]};
// U276 optional, strictly read-only MiSTer startup diagnostics for 9
// hardware boot failures. Current ROM download, SDRAM, CPU, MCU and video
// remain unchanged when status[55]==0 (OSD default OFF).
// U1594 GP2 real CPU debug multiplexed over existing optional OSD.
 // Previous CPU RESET1/MCU READY0/BUS0000 were Bonk-only FAMILY fields!
wire u276_cpu_as_n=uni_gp_active?u654_gp2_main_as_n:u04_as_n[u04_cpu_target];
wire u1594_gp2_true_reset=u654_gp2_reset;
reg u276_last_as_n=1'b1;
reg [15:0] u276_bus_edges=0;
reg [7:0] u276_cpu_page=0;
reg [15:0] u1594_sub_bus_edges=0;
reg [7:0] u1624_gp2_sub_last_page=0;
reg u1594_sub_last_as_n=1'b1;
reg [3:0] u1594_nmi2_event_count=0;
reg u1594_prev_nmi2=0,u1594_queue_seen=0,
    u1594_reply_seen=0,u1594_init_seen=0,u1594_badptr_seen=0,
    u1594_314000_seen=0;
reg u1594_last_nopw=0;
reg u1604_main_mcu_read_seen=0,u1604_sub_open_seen=0;
always @(posedge clk_sys) begin
 if(u654_gp2_reset)begin u1604_main_mcu_read_seen<=0;u1604_sub_open_seen<=0;end
 else begin
  if(u1604_main_mcu_open_read)u1604_main_mcu_read_seen<=1;
  if(u1604_sub_boot_open_read)u1604_sub_open_seen<=1;
 end
end

always @(posedge clk_sys) begin
 u276_last_as_n<=u276_cpu_as_n;
 u1594_sub_last_as_n<=u654_gp2_sub_as_n;
 u1594_prev_nmi2<=u840_nmi2_trigger;
 u1594_last_nopw<=u1594_nopw_zero_314000;
 if(uni_gp_active?u1594_gp2_true_reset:u08_main_cpu_reset)begin
  u276_bus_edges<=0;u276_cpu_page<=0;
 end else if(!u276_cpu_as_n&&u276_last_as_n)begin
  if(u276_bus_edges!=16'hffff)u276_bus_edges<=u276_bus_edges+1'b1;
  u276_cpu_page<=uni_gp_active?u654_gp2_main_addr[23:16]:
                                 u04_cpu_eab[23:16];
 end
 if(u1594_gp2_true_reset)begin
  u1594_sub_bus_edges<=0;u1594_sub_last_as_n<=1;u1624_gp2_sub_last_page<=0;
  u1594_nmi2_event_count<=0;u1594_prev_nmi2<=0;
  u1594_queue_seen<=0;u1594_reply_seen<=0;u1594_init_seen<=0;
  u1594_badptr_seen<=0;u1594_314000_seen<=0;u1594_last_nopw<=0;
 end else begin
  if(!u654_gp2_sub_as_n && u1594_sub_last_as_n)
   u1624_gp2_sub_last_page<=u654_gp2_sub_addr[23:16];
  if(!u654_gp2_sub_as_n&&u1594_sub_last_as_n&&u1594_sub_bus_edges!=16'hffff)
   u1594_sub_bus_edges<=u1594_sub_bus_edges+1'b1;
  if(u840_nmi2_trigger&&!u1594_prev_nmi2&&u1594_nmi2_event_count!=4'hf)
   u1594_nmi2_event_count<=u1594_nmi2_event_count+1'b1;
  if(u840_mcu_queue_done)u1594_queue_seen<=1;
  if(u1566_mcu_done)u1594_reply_seen<=1;
  if(u858_init_done)u1594_init_seen<=1;
  if(u840_mcu_queue_badptr)u1594_badptr_seen<=1;
  if(u1624_main_314000_any_word_write)u1594_314000_seen<=1;
 end
end
// U1772 CHECK0 forensic only: accepted original SUB CPU work/video RAM
// data accesses, not CPU instruction prefetch, and genuine NMI2 bit1 evidence.
reg [23:0]u1772_last_acked_sub_ram_addr=0;
reg u1772_nmi2_bit1_seen=0;
always @(posedge clk_sys) begin
 if(u654_gp2_reset)begin
  u1772_last_acked_sub_ram_addr<=0;
  u1772_nmi2_bit1_seen<=0;
 end else begin
  if(uni_gp_active && !u654_gp2_sub_as_n &&
     !u696_sub_ram_dtack_n && (u696_sub_cs[1]||u696_sub_cs[2]) &&
     (u747_sub_fc==3'b101||u747_sub_fc==3'b001))
    u1772_last_acked_sub_ram_addr<={u654_gp2_sub_addr,1'b0};
  if(u840_nmi2_trigger && u840_nmi2_trigger_byte[0])
    u1772_nmi2_bit1_seen<=1;
 end
end
// Canonical BAZSET Credits V2, all 13 per-game titles, 8 global Patreons.

// U1850 passive accepted MC68000 bus transfer vs stall rate per native frame.
 // No writes or fake DTACK; merely observes selected accepted MAIN+SUB bus.
 wire[15:0]u1850_main_accepted,u1850_sub_accepted,u1850_main_wait16,u1850_sub_wait16;
 gp2_accepted_bus_frame_rate_u1850 u1850_REAL_CPU_PER_FRAME_RATE(
  .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active&&game_ready),
  .frame_start(u752_gp2_frame_start),
  .main_as_n(u654_gp2_main_as_n),.main_dtack_n(u1845_main_ack_n),
  .sub_as_n(u654_gp2_sub_as_n),.sub_dtack_n(u1845_sub_ack_n),
  .main_accepted_per_frame(u1850_main_accepted),
  .sub_accepted_per_frame(u1850_sub_accepted),
  .main_wait16_per_frame(u1850_main_wait16),
  .sub_wait16_per_frame(u1850_sub_wait16));
// Unconsumed diagnostic provenance only; no native game outputs.
 // Pass7 succeeded on original MiSTer hardware: remove all temporary capture probes.
 wire pause_on;wire [23:0] pause_rgb;
// Pocket first-boot profile: no MiSTer text overlay. Native game pause
// remains controlled by its original pause logic; preserve parent diagnostic source.
assign pause_on=1'b0;
assign pause_rgb=24'd0;

// GIRL SELECT PASSIVE DIAGNOSTIC - no gameplay/control paths driven.
// It is a private sim probe only, not mapped into user OSD or release QIP.
wire[31:0]uGIRL_diag_frames;
wire[23:0]uGIRL_diag_visible,uGIRL_diag_blocked,uGIRL_diag_invalid;
wire[23:0]uGIRL_diag_black,uGIRL_diag_nonblack,uGIRL_diag_fading;
wire[23:0]uGIRL_diag_full,uGIRL_diag_photo_black;
wire[7:0]uGIRL_diag_status;
gp2_girl_select_video_frame_observer_sourceonly uGIRL_PASSIVE_FRAME_CAUSE(
 .clk(clk_sys),.reset(u654_gp2_reset),.active(uni_gp_active),
 .frame_start(u752_gp2_frame_start),.ce_pixel(ce_pix),.video_de(de),
 .gfx_init_done(u1604_gp2_gfx_enable),
 .sprite_setup_done(u1700_gp2_original_sprite_setup_seen),
 .video_release(u1700_gp2_video_release_ready),
 .bg15_photo_valid(u1851_enabled[3]),
 .bg15_brightness(u1851_brightness[3]),
 .mixer_valid(u743_gp2_color_valid),
 .final_valid(u892_gp2_valid_d),
 .final_rgb(u892_gp2_rgb_d),
 .frame_number(uGIRL_diag_frames),
 .last_visible_samples(uGIRL_diag_visible),
 .last_release_blocked(uGIRL_diag_blocked),
 .last_final_invalid(uGIRL_diag_invalid),
 .last_final_black(uGIRL_diag_black),
 .last_final_nonblack(uGIRL_diag_nonblack),
 .last_photo_fading(uGIRL_diag_fading),
 .last_photo_full(uGIRL_diag_full),
 .last_photo_black(uGIRL_diag_photo_black),
 .last_status(uGIRL_diag_status));

// U341 verified original standalone CRT Size semantics: crop game picture
// symmetrically 0..30 pixels from each side, leaving ORIGINAL native pixel
// cadence, HS/VS, VGA_DE, aspect/orientation, overlay and host timing unchanged.
// Latch at beginning of native 384x264 frame: never move crop edges midframe.
// Source sx/sy are the same gameplay-visible coords already used by pause/OSD.
reg [3:0] u341_crt_h_crop=4'd0,u341_crt_v_crop=4'd0;
always @(posedge clk_sys)
 if(u15_video_reset) begin
  u341_crt_h_crop<=0;
  u341_crt_v_crop<=0;
 end else if(ce_pix && hcnt==0 && vcnt==0) begin
  u341_crt_h_crop<=(status[13]||uni_gp_active)?4'd0:status[3:0];
  u341_crt_v_crop<=status[13]?4'd0:status[11:8];
 end
wire [9:0] u341_hmargin={5'd0,u341_crt_h_crop,1'b0};
wire [9:0] u341_vmargin={5'd0,u341_crt_v_crop,1'b0};
wire u341_pixel_inset=
 (sx>=u341_hmargin) && (sx<(10'd320-u341_hmargin)) &&
 (sy>=u341_vmargin) && (sy<(10'd240-u341_vmargin));
wire gp2_save_feedback_pixel;
wire [23:0] gp2_save_feedback_rgb;
gp2_save_notice_overlay_m355 uM355_actual_gp2_SAVE_POPUP(
 .sx(sx),.sy(sy),.notice(score_notice),
 .visible(uni_gp_active && score_notice_timer!=0),
 .pixel_covered(gp2_save_feedback_pixel),.pixel_rgb(gp2_save_feedback_rgb));
wire [31:0] transition_live;
assign transition_live[0]=u1864_girl_pending;
assign transition_live[1]=uR11_active;
assign transition_live[2]=uR11_coverage_publish_safe;
assign transition_live[3]=u1632_m493_valid;
assign transition_live[4]=u1632_m493_complete;
assign transition_live[5]=(u1632_m493_dest>=24'h400000 && u1632_m493_dest<24'h500000);
assign transition_live[6]=((uR11_scrollx+9'd66+gp2_field_origin)==u1632_m493_dest[9:1]);
assign transition_live[7]=uR11_fifo_empty;
assign transition_live[8]=uR11_fifo_busy;
assign transition_live[9]=uR11_fifo_overflow;
assign transition_live[10]=uM598_unsafe;
assign transition_live[11]=uM598_pending_partial;
assign transition_live[12]=uR11_unsafe;
assign transition_live[13]=uR11_bitmap_bad_address;
assign transition_live[14]=uR11_bitmap_cancelled;
assign transition_live[15]=(uR11_events_seen!=0);
assign transition_live[16]=uR11_scanner_busy;
assign transition_live[17]=uR11_wr_valid;
assign transition_live[18]=uR11_wr_ack;
assign transition_live[19]=uR11_reply_req;
assign transition_live[20]=uR11_reply_phy_ack;
assign transition_live[23:21]=diagnostic_gate_state;
assign transition_live[24]=uR11_scanner_invalid;
// Focused diagnostic: 7-bit sticky game-reset counter, surviving game reset.
reg diag_game_reset_d;
reg [6:0] diag_game_reset_count;
always @(posedge clk_sys) begin
 if(rst_por) begin diag_game_reset_d<=1'b0; diag_game_reset_count<=0; end
 else begin
  diag_game_reset_d<=u654_gp2_reset;
  if(u654_gp2_reset && !diag_game_reset_d && diag_game_reset_count != 7'h7f)
   diag_game_reset_count<=diag_game_reset_count+1'b1;
 end
end
assign transition_live[31:25]=diag_game_reset_count;
// M1160 CRASH DIAGNOSTICS: passive live counters and snapshot survive
// game CPU/MCU reset, but reset only on FPGA power-on. HPS OSD remains
// accessible if game freezes while native video clock continues.
// OSD R[62] captures true source signals, R[54] resumes live display.
wire [15:0] gp2_crash_flags_live = {
 u1864_girl_pending,u1632_m493_valid,u1632_m493_complete,
 uM1073_unsafe,uM1166_exact_fifo_overflow,uR11_unsafe,
 uR11_bitmap_bad_address,uR11_bitmap_cancelled,uR11_lost_event,
 uR11_scanner_busy,uR11_scanner_done,uR11_reply_req,
 uR11_reply_phy_ack,uR11_complete_pulse,uM1073_pair_bad,
 uR11_coverage_publish_safe };
reg gp2_crash_snapshot_valid=1'b0;
reg gp2_crash_capture_prev=1'b0,gp2_crash_live_prev=1'b0;
reg [15:0] gp2_snap_flags=0,gp2_snap_fifo=0,gp2_snap_words=0,
 gp2_snap_pop=0,gp2_snap_vblank=0,gp2_snap_invalid=0;
reg [31:0] gp2_snap_physical=0,gp2_snap_replay=0;
reg [23:0] gp2_snap_a6=0,gp2_snap_dest=0;
reg [2:0] gp2_snap_gate=0;
always @(posedge clk_sys) begin
 gp2_crash_capture_prev<=status[62];
 gp2_crash_live_prev<=status[54];
 if(rst_por) begin
  gp2_crash_capture_prev<=0;gp2_crash_live_prev<=0;
  gp2_crash_snapshot_valid<=0;
 end else if(status[54]&&!gp2_crash_live_prev)begin
  gp2_crash_snapshot_valid<=0;
 end else if(status[62]&&!gp2_crash_capture_prev&&uni_gp_active)begin
  gp2_crash_snapshot_valid<=1;
  gp2_snap_flags<=gp2_crash_flags_live;
  gp2_snap_gate<=diagnostic_gate_state;
  gp2_snap_a6<=u1632_m493_bound_task;
  gp2_snap_dest<=u1632_m493_dest;
  gp2_snap_physical<=uM1073_accepted_total;
  gp2_snap_replay<=uM1073_replayed_total;
  gp2_snap_fifo<={3'd0,uM1073_queue_depth};
  gp2_snap_words<=uR11_scan_words;
  gp2_snap_pop<=uR11_popcount;
  gp2_snap_vblank<=uR11_vblank_notready;
  gp2_snap_invalid<=uR11_invalid_scans;
 end
end
wire[15:0]gp2_crash_flags=gp2_crash_snapshot_valid?gp2_snap_flags:gp2_crash_flags_live;
wire[2:0]gp2_crash_gate=gp2_crash_snapshot_valid?gp2_snap_gate:diagnostic_gate_state;
wire[23:0]gp2_crash_a6=gp2_crash_snapshot_valid?gp2_snap_a6:u1632_m493_bound_task;
wire[23:0]gp2_crash_dest=gp2_crash_snapshot_valid?gp2_snap_dest:u1632_m493_dest;
wire[31:0]gp2_crash_physical=gp2_crash_snapshot_valid?gp2_snap_physical:uM1073_accepted_total;
wire[31:0]gp2_crash_replay=gp2_crash_snapshot_valid?gp2_snap_replay:uM1073_replayed_total;
wire[15:0]gp2_crash_fifo=gp2_crash_snapshot_valid?gp2_snap_fifo:{3'd0,uM1073_queue_depth};
wire[15:0]gp2_crash_words=gp2_crash_snapshot_valid?gp2_snap_words:uR11_scan_words;
wire[15:0]gp2_crash_pop=gp2_crash_snapshot_valid?gp2_snap_pop:uR11_popcount;
wire[15:0]gp2_crash_vblank=gp2_crash_snapshot_valid?gp2_snap_vblank:uR11_vblank_notready;
wire[15:0]gp2_crash_invalid=gp2_crash_snapshot_valid?gp2_snap_invalid:uR11_invalid_scans;
// Every ~4 seconds switch the lower four panel rows between original
// transition measurements and the first/latest stalled 68000 bus snapshots.
// Always-on on CRT, no OSD or ROM changes required.
wire stall_snapshot_valid,stall_latest_valid,stall_latest_saturated;
wire [23:0] stall_first_address,stall_first_selects,stall_latest_address,stall_latest_selects;
wire [7:0] stall_first_controls,stall_latest_controls;
wire [15:0] stall_latest_age;
wire [4:0] stall_first_acks_n,stall_latest_acks_n;
wire stall_show_latest=u752_gp2_frames[7];
wire stall_panel_page=u752_gp2_frames[8];
wire [23:0] stall_view_address=stall_show_latest ? stall_latest_address : stall_first_address;
wire [23:0] stall_view_selects=stall_show_latest ? stall_latest_selects : stall_first_selects;
wire [7:0] stall_view_controls=stall_show_latest ? stall_latest_controls : stall_first_controls;
gp2_stall_history stall_history(.clk(clk_sys),.reset(u654_gp2_reset),
 .active(uni_gp_active&&game_ready),.as_n(u654_gp2_main_as_n),.dtack_n(u1845_main_ack_n),
 .rw_n(u696_main_rw_n),.uds_n(u696_main_uds_n),.lds_n(u696_main_lds_n),.fc(u747_main_fc),
 .addr(u654_gp2_main_addr),.selects(u696_main_cs),
 .first_valid(stall_snapshot_valid),.latest_valid(stall_latest_valid),
 .first_addr(stall_first_address),.latest_addr(stall_latest_address),
 .first_selects(stall_first_selects),.latest_selects(stall_latest_selects),
 .first_controls(stall_first_controls),.latest_controls(stall_latest_controls),
 .latest_age(stall_latest_age),.latest_age_saturated(stall_latest_saturated),
 .ack_sources_n({u1594_nopw_zero_dtack_n,u886_sprite_pal_dtack_n,u878_spr_dtack_n,u873_MAIN_EXT_DTACK_N,u696_main_ram_dtack_n}),
 .first_ack_sources_n(stall_first_acks_n),.latest_ack_sources_n(stall_latest_acks_n));
// M23 ORIGINAL actual CPU2 MCU 0x0C image-index reply witness.
// This only observes a REAL completed selected hardware job, never fabricates
// its request, image header, original ROM data, or any CPU/MCU status.
// A missing attract girl must be traced to this source first.
reg [15:0] m23_last_valid_image_id=16'hffff;
reg [15:0] m23_valid_image_jobs=16'h0000;
always @(posedge clk_sys) begin
 if(u654_gp2_reset || !uni_gp_active) begin
  m23_last_valid_image_id<=16'hffff;
  m23_valid_image_jobs<=16'd0;
 end else if(u828_mcu_done && u840_mcu_job_command==8'h0c &&
             !u828_mcu_badindex) begin
  m23_last_valid_image_id<=u840_mcu_job_img;
  if(m23_valid_image_jobs!=16'hffff)
   m23_valid_image_jobs<=m23_valid_image_jobs+1'b1;
 end
end
// Diagnostic bit group [31:16] now shows most recent ORIGINAL accepted
// MCU image index, replacing a duplicate late-line count; row4 continues
// to expose the native real late-line count separately. FFFF=not yet observed.
// M25 PASSIVE A6 source-native CPU2 task witness (source-only until timing proven).
// Both existing Advanced Diagnostics page toggles must be enabled to display
// actual SUB RAM2 descriptor width/height, and the most recent ORIGINAL MCU
// 0x0c image ID seen at A6 completion (only temporal, NOT proven causal link).
// This never alters CPU, physical ACK, raster, MCU or gameplay state.
// M28 ORIGINAL CPU2 scene-ID to REAL A6 parameter association witness.
 // Selection ID is temporal unless R14 matches original descriptor address.
 reg [15:0] m28_last_event_flags=16'hffff;
 reg [15:0] m28_scene_number=0;
 reg [23:0] m28_bound_param=0,m28_dest=0;
 // u752_gp2_frames[8] is the EXISTING diagnostic page timer. The two
 // alternating pages present actual 24-bit param/dest without overlays
 // unless On-Screen Diagnostics + CPU Bus Trace + Video DMA Trace are ON.
 // Detail-page select is declared AFTER m25_a6_task_page, not before it.
reg [15:0] m25_last_task_width=16'hffff,m25_last_task_height=16'hffff;
reg [15:0] m25_last_task_recent_imageid=16'hffff;
reg [7:0] m25_task_valid_count=0,m25_task_rejected_count=0;
always @(posedge clk_sys) begin
 if(u654_gp2_reset || !uni_gp_active)begin
  m28_last_event_flags<=16'hffff; m28_scene_number<=0;
  m28_bound_param<=0; m28_dest<=0;
  m25_last_task_width<=16'hffff;
  m25_last_task_height<=16'hffff;
  m25_last_task_recent_imageid<=16'hffff;
  m25_task_valid_count<=0;
  m25_task_rejected_count<=0;
 end else if(u1632_m493_done)begin
  // R67 captures descriptor dimensions even when its rigid geometry check
  // rejects a physically acknowledged descriptor. Snapshot its pulse.
  m28_bound_param<=u1632_m493_bound_param;
  m28_dest<=u1632_m493_dest;
  // Compare original 0x0c candidate against physically sampled A6 even
  // when R67 REJECTS geometry. R14's old match output gates on R67 valid
  // and would conceal the very rejected task under investigation.
  m28_last_event_flags<={(uR14_observed_0c!=0 &&
        uR14_latest_expected_param==u1632_m493_bound_param),
        (uR14_observed_0c!=0 &&
        uR14_latest_expected_param!=u1632_m493_bound_param),
        uR14_history_overwritten,
        u1632_m493_complete,u1632_m493_valid,u1632_m493_rejected,
        m23_last_valid_image_id[9:0]};
  if(m28_scene_number!=16'hffff)m28_scene_number<=m28_scene_number+1'b1;
  m25_last_task_width<=u1632_m493_width;
  m25_last_task_height<=u1632_m493_height;
  m25_last_task_recent_imageid<=m23_last_valid_image_id;
  if(u1632_m493_valid && m25_task_valid_count!=8'hff)
   m25_task_valid_count<=m25_task_valid_count+1'b1;
  if(u1632_m493_rejected && m25_task_rejected_count!=8'hff)
   m25_task_rejected_count<=m25_task_rejected_count+1'b1;
 end
end
// M22 passive 96MHz TRUE physical controller port4 BG15 ACK response timer.
// Source port proof: {toy[9],sprite[8],tile_req[7:4],
// audio[3:2],cpu_rom[1],P0[0]}; tile_req[0]==original BG15.
// Clocks share original PLL 2:1. Never affects a request, ACK or game pixel.
// Reset only the diagnostics in the same controller epoch.
reg m22_waiting=1'b0;
reg [7:0] m22_wait_clocks=8'd0,m22_max_wait=8'd0;
reg [15:0] m22_fast_ack_samples=16'd0,m22_over14_count=16'd0;
reg m22_prev_ack=1'b0;
always @(posedge clk_sdram) begin
 if(!u1881_controller_rst_n || !uni_gp_active)begin
  m22_waiting<=1'b0;
  m22_wait_clocks<=8'd0;
  m22_max_wait<=8'd0;
  m22_fast_ack_samples<=16'd0;
  m22_over14_count<=16'd0;
  m22_prev_ack<=1'b0;
 end else begin
  m22_prev_ack<=f_ack[4];
  if(!m22_waiting)begin
   if(f_req[4] && !f_ack[4])begin
    m22_waiting<=1'b1;
    m22_wait_clocks<=8'd0;
   end
  end else if(f_ack[4] && !m22_prev_ack)begin
   m22_waiting<=1'b0;
   if(m22_wait_clocks>m22_max_wait)m22_max_wait<=m22_wait_clocks;
   if(m22_fast_ack_samples!=16'hffff)
     m22_fast_ack_samples<=m22_fast_ack_samples+1'b1;
   if(m22_wait_clocks>=8'd14 && m22_over14_count!=16'hffff)
     m22_over14_count<=m22_over14_count+1'b1;
  end else if(m22_wait_clocks!=8'hff)begin
   m22_wait_clocks<=m22_wait_clocks+1'b1;
  end
 end
end
// Visibility is STILL gated by opt-in status55 and status62;
// independently sample purely observational cross-clock values for OSD.
reg [7:0] m22_max_wait_osd=0;
always @(posedge clk_sys)
 m22_max_wait_osd<=m22_max_wait;
wire [3:0] m22_max_wait_nibble=
  m22_max_wait_osd>=8'd15 ? 4'hf : m22_max_wait_osd[3:0];

// M20 photo DMA observational page, only when Advanced Diagnostics
// 'On-Screen Diagnostics' and 'GP2 Video DMA Trace Page' are explicitly ON.
// All values are real selected GP2 RTL signals; NEVER force gameplay.
wire m20_photo_page = uni_gp_active && status[62];
wire m25_a6_task_page = m20_photo_page && status[56];
wire m28_task_detail_page=m25_a6_task_page&&u752_gp2_frames[8];
wire [15:0] m20_photo_live_low = {m22_max_wait_nibble,u1851_enabled,u1851_bg15_pixel_valid,
 u1851_chosen_valid,u1851_bg15_fetch_busy,u743_gp2_color_valid,
 uGIRL_fade_contributes};
wire [31:0] m20_panel_live_flags=m20_photo_page?
 {m23_last_valid_image_id,m20_photo_live_low}:transition_live;
wire [15:0] panel_row_words=m25_a6_task_page ? (m28_task_detail_page ? m28_bound_param[15:0] : m25_last_task_width) : (m20_photo_page ? u1851_bg15_lines_done :
 (stall_panel_page ? stall_view_address[15:0] : uR11_scan_words));
wire [15:0] panel_row_population=m25_a6_task_page ? (m28_task_detail_page ? m28_dest[15:0] : m25_last_task_height) : (m20_photo_page ? u1851_bg15_lines_late :
 (stall_panel_page ? {stall_latest_age[7:0],stall_view_address[23:16]} : uR11_popcount));
wire [15:0] panel_row_notready=m25_a6_task_page ? (m28_task_detail_page ? {m28_bound_param[23:16],m28_dest[23:16]} : m28_last_event_flags) : (m20_photo_page ? uGIRL_diag_photo_black[15:0] :
 (stall_panel_page ? stall_view_selects[15:0] : uR11_vblank_notready));
wire [15:0] panel_row_invalid=m25_a6_task_page ? (m28_task_detail_page ? m28_scene_number : {m25_task_valid_count,m25_task_rejected_count}) : (m20_photo_page ? uGIRL_diag_nonblack[15:0] :
 (stall_panel_page ? {stall_view_controls,stall_view_selects[23:16]} : uR11_invalid_scans));
// Sticky yellow panel bits 10/11 expose first/latest 256-cycle bus stall.
wire [15:0] transition_events={4'b0,stall_latest_valid,stall_snapshot_valid,
 uR11_bitmap_phy_ack,uR11_wr_ack,uR11_reply_phy_ack,uR11_reply_req,
 uR11_complete_pulse,uR11_clear_pulse,uR11_scanner_cancel,
 uR11_scanner_done,uR11_scanner_start,u1864_girl_pulse};
wire transition_panel_covered;
wire [23:0] transition_panel_rgb;
gp2_transition_panel transition_panel(.clk(clk_sys),.reset(u654_gp2_reset),
 .enable(1'b0),.sx({1'b0,sx}),.sy({1'b0,sy}),.live_flags(m20_panel_live_flags),
 .event_pulses(transition_events),.words(panel_row_words),.population(panel_row_population),
 .not_ready(panel_row_notready),.invalid(panel_row_invalid),
 .covered(transition_panel_covered),.rgb(transition_panel_rgb));
// M1263 SOURCE ONLY three 48MHz edge alignment for the selected GP2
// three-stage photo+sprite mixer. 48MHz / 8 = one native dot per 8
// cycles. Delaying only RGB, while retaining original CE/HS/VS/DE,
 // would make the presenter sample the wrong pixel. Keep source
 // raster, CRT crop and save/score notices aligned; Blood Warrior
 // keeps its previous timing and output code unchanged.
 reg[2:0]m1263_ce_d,m1263_hs_d,m1263_vs_d,m1263_de_d;
 reg[2:0]m1263_crop_d,m1263_notice_d;
 reg[23:0]m1263_notice_rgb_d0,m1263_notice_rgb_d1,m1263_notice_rgb_d2;
 always @(posedge clk_sys)begin
  if(u15_video_reset)begin
   m1263_ce_d<=0;m1263_hs_d<=0;m1263_vs_d<=0;m1263_de_d<=0;
   m1263_crop_d<=0;m1263_notice_d<=0;
   m1263_notice_rgb_d0<=0;m1263_notice_rgb_d1<=0;m1263_notice_rgb_d2<=0;
  end else begin
   m1263_ce_d<={m1263_ce_d[1:0],ce_d[1]};
   m1263_hs_d<={m1263_hs_d[1:0],crt_hs_out};
   m1263_vs_d<={m1263_vs_d[1:0],crt_vs_out};
   m1263_de_d<={m1263_de_d[1:0],de_d[1]};
   m1263_crop_d<={m1263_crop_d[1:0],u341_pixel_inset};
   m1263_notice_d<={m1263_notice_d[1:0],gp2_save_feedback_pixel};
   m1263_notice_rgb_d0<=gp2_save_feedback_rgb;
   m1263_notice_rgb_d1<=m1263_notice_rgb_d0;
   m1263_notice_rgb_d2<=m1263_notice_rgb_d1;
  end
 end
 wire m1263_crop=uni_gp_active?m1263_crop_d[2]:u341_pixel_inset;
 wire m1263_notice=uni_gp_active?m1263_notice_d[2]:gp2_save_feedback_pixel;
 wire[23:0]m1263_notice_rgb=uni_gp_active?
   m1263_notice_rgb_d2:gp2_save_feedback_rgb;
 wire m1263_present_ce=uni_gp_active?m1263_ce_d[2]:ce_d[1];
 wire m1263_present_hs=uni_gp_active?m1263_hs_d[2]:crt_hs_out;
 wire m1263_present_vs=uni_gp_active?m1263_vs_d[2]:crt_vs_out;
 wire m1263_present_de=uni_gp_active?m1263_de_d[2]:de_d[1];
wire [23:0] u341_crt_sized_game_rgb=
 transition_panel_covered?transition_panel_rgb:
 (uni_gp_active&&m1263_notice)?m1263_notice_rgb:
 m1263_crop ? u15_rgb_in : 24'h000000;
// Present native framebuffer/game RGB only. Original raster, CPU/MCU/audio untouched.
// Canonical panel uses four registered cycles; delay HS/VS/DE/CE and game
// RGB by the same four clocks so the mixed pixel remains coherent.
wire [23:0] phase_rgb;
wire phase_ce,phase_hs,phase_vs,phase_de;
kaneko_family_pause_presenter u_pause_phase(
 .clk(clk_sys),.reset(u15_video_reset),
 .ce_in(m1263_present_ce),.hs_in(m1263_present_hs),.vs_in(m1263_present_vs),
 // V3: keep raster data-enable independent of the game blanking register.
 // Blood Warrior blanks BETWEEN screens; gating DE caused Main to repeatedly
 // rediscover the very same 320x240 / 15.63kHz / 60.1Hz video mode.
 // Only RGB goes black. Pause/credits overlay remains independently visible.
 .de_in(m1263_present_de),.rgb_in(u341_crt_sized_game_rgb),
 .overlay_on(u15_present_overlay),.overlay_rgb(pause_rgb),
 .ce_out(phase_ce),.hs_out(phase_hs),.vs_out(phase_vs),
 .de_out(phase_de),.rgb_out(phase_rgb));
// Native game raster is independent of display scaler/DDR/CRT geometry.
assign video_ce=phase_ce;
assign video_hs=phase_hs;
assign video_vs=phase_vs;
assign video_de=phase_de;
assign video_rgb=phase_rgb;
assign load_error=ldr_overflow|train_failed|gp2_compact_descriptor_error|uni_invalid_marker;
assign host_ready=gp2_sys_mem_ready;
// P029 read-only crash witness, all sampled locally in clk_sys.
// Existing frame-stat outputs are actual completed bus transactions / wait16.
// Address is WORD address, bottom 9 bits actual CPU bus qualifiers.
// Latch rare event witnesses while actually in active gameplay. This
// deliberately survives game/host reset; evidence only, not causal proof.
reg [6:0] gp2_diag_seen_events=0;
always @(posedge clk_sys)begin
 if(uni_gp_active&&game_ready&&!u654_gp2_reset)
  gp2_diag_seen_events<=gp2_diag_seen_events|{
   uR11_fifo_overflow,uR11_unsafe,uR11_bitmap_bad_address,
   uM1073_unsafe,uM1166_exact_fifo_overflow,uR11_lost_event,
   uR11_bitmap_cancelled};
end
assign diag_sys_payload = {
 diag_game_reset_count,train_pass_mask,train_sel,train_done,train_failed,
 u654_gp2_reset,gp2_sys_mem_ready,gp2_sys_epoch_invalidated,rom_loaded,
 game_ready,load_error,ldr_overflow,gp2_diag_seen_events,
 uR11_scanner_busy,uR11_reply_req,
 uni_gp_active,
 u752_gp2_frames,
 u654_gp2_sub_addr,u654_gp2_sub_as_n,u1845_sub_ack_n,u696_sub_rw_n,
 u696_sub_uds_n,u696_sub_lds_n,u747_sub_fc,u654_gp2_sub_rom_ack,
 u654_gp2_main_addr,u654_gp2_main_as_n,u1845_main_ack_n,u696_main_rw_n,
 u696_main_uds_n,u696_main_lds_n,u747_main_fc,u654_gp2_main_rom_ack,
 u1850_main_wait16,u1850_sub_wait16,
 u1850_main_accepted,u1850_sub_accepted
};
endmodule
`default_nettype wire
