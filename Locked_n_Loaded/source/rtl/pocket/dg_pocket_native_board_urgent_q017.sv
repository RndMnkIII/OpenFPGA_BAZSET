// GENERATED CANDIDATE; not selected by production QSF.
// Production candidate: related 28 MHz CPU/sound, 56 MHz sys/render, 112 MHz SDRAM.
// gfx_pre_cpu must be asserted on the sys edge immediately before the CPU edge.
// Inputs in CPU domain must be coherent. Physical PLL/CDC constraints pending.
module dg_pocket_native_board_resource_p006 #(parameter [31:0] BUILD_ID=32'h44470734)(
 input wire pause_button,refresh_req,output wire refresh_active,output wire paused,output wire pause_audio_muted,
 input wire soft_reset,input wire clk,gfx_clk,fast_clk,clk_capture,cpu_cold_reset,cold_reset,fast_reset,gfx_pre_cpu,
 input wire [1:0] profile,input wire japan,input wire [5:0] cheat_flags,
 input wire flash_disabled,output wire [1:0] player_active,
 input wire ioctl_download,ioctl_wr,input wire [15:0] ioctl_index,ioctl_dout,input wire [26:0] ioctl_addr,
 input wire load_request,session_begin,session_abort,session_commit,
 input wire slot_begin,slot_end,input wire [3:0] slot_id,input wire [24:0] slot_size_bytes,
 input wire in_valid,input wire [24:0] in_byte_offset,input wire [15:0] in_word,
 output wire load_ready,in_ready,slot_done,begin_rejected,asset_commit_ready,
 output wire [8:0] loaded_slots,auth_slots,
 output wire load_busy,load_fault,assets_loaded,boot_ready,
 input wire [15:0] port_a,port_b,port_c,input wire [31:0] in2,
 input wire [7:0] x1,x2,y1,y2,
 input wire ioctl_upload,ioctl_rd,manual_save,
 output wire [15:0] ioctl_din,output wire ioctl_upload_req,output wire [7:0] ioctl_upload_index,
 output wire nvram_restore_busy,nvram_load_ok,nvram_save_ok,nvram_fault,output wire ee_dirty,
 output wire [8:0] h,v,output wire gfx_ce,hblank,vblank,
 output wire [23:0] scan_rgb,output wire scan_strobe,scan_valid,output wire [8:0] scan_px,scan_py,
 output wire mix_valid,output wire signed [15:0] mixed_l,mixed_r,mixed_gun,
 output wire [7:0] diag_cpu_flags,output wire [31:0] diag_cpu_first_addr,diag_cpu_first_data,
 output wire diag_tile_miss,diag_sprite_miss,diag_cpu_bus,diag_cpu_wait,diag_gfx_req,diag_gfx_done,diag_sprite_fault,
 output wire [23:0] diag_gfx_addr,
 output wire game_ready,game_reset,cpu_game_reset,quiesce,cpu_quiesce,cpu_idle,gfx_idle,fault,
 output wire [3:0] phy_req,phy_write,output wire [99:0] phy_addr,
 output wire [11:0] phy_words,output wire [255:0] phy_wdata,output wire [31:0] phy_mask,
 input wire [3:0] phy_done,phy_fault,input wire [255:0] phy_rdata
);
 wire raw_reset=cpu_cold_reset||cpu_game_reset;
 wire nvram_restore_hold_cpu;
 wire reset=raw_reset||nvram_restore_hold_cpu;
 wire gfx_reset=cold_reset||game_reset;
 wire bus_quiesce,dependent_quiesce,bus_idle,cpu_system_rdy,pb_idle,dvi_idle,audio_idle;
 wire reload_bus_quiesce,reload_dependent_quiesce,arm_pause,dependent_pause,block_events,pause_ready;
 wire [31:0] addr,wdata,rdata,data_req,debug_pc;
 // MAME service test: 0x11f744 bit 2 toggles OFF->ON->OFF.
 // The ROM snapshots this into attract control during startup. Bit 0
 // of the virtual MRA DIP is reserved for that setting (default ON).
 wire [31:0] raw_rdata;
 wire [31:0] cpu_wdata;
 dg_b02_game_options options(.enabled(profile==0),.attract(port_c[0]),.cheats(cheat_flags),
 .addr(addr),.sel(sel),.raw_read(raw_rdata),.raw_write(cpu_wdata),.rdata(rdata),.wdata(wdata));


 wire [3:0] sel,mask_req;
 wire cyc,stb,we,ack,tga,req,write_req,unmapped;
 // Reticle participation only; exact US MiSTer committed-RAM snoop.
 dg_lnl_player_active activity(.clk(clk),.reset(reset),.commit(cyc&&stb&&we&&ack),
  .addr(addr),.wdata(wdata),.sel(sel),.active(player_active));
 wire [5:0] dev;
 wire [23:0] offset;
 reg done;
 reg [31:0] data_rsp;
 wire peripheral_idle=!pal_busy&&!sprite_busy&&!prot_busy&&!extra_pending&&!sprite_pending&&!row_pending&&!tile_pending&&!pb_host_pending&&upper_idle;
 deco32_client_drain_order order(.cpu_clk(clk),.cpu_reset(cpu_cold_reset),.cpu_quiesce(cpu_quiesce),
 .bus_quiesce(reload_bus_quiesce),.dependent_quiesce(reload_dependent_quiesce),.*);
 // DG1276: SYS soft reset is slow control, but CPU pause gating feeds RAM enables.
 // Register only the CPU pause input; keep the immediate supervisor soft_reset path.
 (* preserve *) reg dg1276_cpu_pause_soft_reset=1'b0;
 always @(posedge clk) begin
   if(cpu_cold_reset) dg1276_cpu_pause_soft_reset<=1'b0;
   else dg1276_cpu_pause_soft_reset<=soft_reset;
 end
 // Pause permission is local to the CPU epoch. game_reset and quiesce
 // are already synchronized by runtime_clients; raw SYS game_ready must not
 // enter the combinational CPU work-RAM admission path.
 // During reload retain any active pause until local quiesce takes ownership.
 deco32_pause_control pause_ctrl(.clk(clk),.reset(reset),.game_ready(!cpu_game_reset),
 .reload_quiesce(cpu_quiesce||dg1276_cpu_pause_soft_reset),.pause_button(pause_button),.frame_boundary(line_start&&v==248),
 .bus_idle(bus_idle),.peripheral_idle(peripheral_idle),.pb_idle(pb_idle),.dvi_idle(dvi_idle),.audio_ready(pause_ready),
 .arm_pause(arm_pause),.dependent_pause(dependent_pause),.paused(paused),.block_events(block_events),.requested());
 assign bus_quiesce=reload_bus_quiesce||arm_pause;
 assign dependent_quiesce=reload_dependent_quiesce||dependent_pause;
 wire arm_bus_access=(dev==1||dev==2);
 wire score_select=profile==0&&dev==2&&offset>=24'h01f384&&offset<=24'h01f4c0;
 wire score_reply;wire [31:0] score_data;
 wire bus_done=score_select?score_reply:arm_bus_access?arm_mem_done:done;
 wire [31:0] bus_data_rsp=score_select?score_data:arm_bus_access?(arm_mem_fault?32'hffffffff:arm_mem_data):data_rsp;
 wire rom_lookahead,lookahead_ram;
 wire [20:0] rom_lookahead_addr;
 wire [3:0] rom_lookahead_mask;
 wire rom_l0_hit,ram_l0_hit;
 deco32_bus_guarded #(.L0_AW(7),.RAM_LOOK(1),.RAM_L0_ENABLE(1),.RAM_L0_AW(6)) bus(.quiesce(bus_quiesce),.rom_fault(arm_mem_fault),.done(bus_done),.data_rsp(bus_data_rsp),.rdata(raw_rdata),.*);
 // The original ROM waits for status byte 08 after starting the PB.
 // Keep instruction pacing through this handshake and resume baseline ARM
 // throughput for gameplay. Reset rearms pacing for the next bootstrap.
 logic pb_boot_complete;
 always @(posedge clk) begin
   if (reset)
     pb_boot_complete <= 1'b0;
   else if (cyc && stb && ack && !we && sel[0] &&
            addr == 32'h01000100 && rdata[7:0] == 8'h08)
     pb_boot_complete <= 1'b1;
 end
`ifdef DG_P003_ARM_MLAB
 dg_pocket_a23_core_p005 cpu(
`else
 a23_core cpu(
`endif
.i_enable_cost_hold(!pb_boot_complete),.o_debug_pc(debug_pc),.i_clk(clk),.i_reset(reset),.i_irq(irq),.i_firq(1'b0),.i_system_rdy(cpu_system_rdy),
 .o_wb_adr(addr),.o_wb_sel(sel),.o_wb_we(we),.i_wb_dat(rdata),.o_wb_dat(cpu_wdata),
 .o_wb_cyc(cyc),.o_wb_stb(stb),.i_wb_ack(ack),.i_wb_err(1'b0),.o_wb_tga(tga));
 // Q038 CPU-domain observation. All flags retain history until cold reset.
 reg [7:0] diag_flags;
 reg [31:0] diag_addr,diag_data,diag_initial_pc;
 assign diag_cpu_flags=diag_flags;
 assign diag_cpu_first_addr=diag_addr;
 assign diag_cpu_first_data=diag_data;
 always @(posedge clk)begin
  if(cpu_cold_reset)begin diag_flags<=0;diag_addr<=0;diag_data<=0;diag_initial_pc<=0;end
  else if(!reset)begin
   diag_flags[0]<=1;
   if(!diag_flags[0])diag_initial_pc<=debug_pc;
   if(cyc&&stb)diag_flags[1]<=1;
   if(cyc&&stb&&ack)diag_flags[2]<=1;
   if(cyc&&stb&&ack&&!we&&!diag_flags[3])begin
    diag_addr<=addr;diag_data<=rdata;diag_flags[3]<=1;
   end
   if(diag_flags[0]&&debug_pc!=diag_initial_pc)diag_flags[4]<=1;
   if(pb_boot_complete)diag_flags[5]<=1;
   if(arm_mem_fault)diag_flags[6]<=1;
   if(cpu_system_rdy)diag_flags[7]<=1;
  end
 end
 // Raster keeps running during upload/reset; pixel CE remains 7MHz.
 reg [1:0] pixdiv;
 wire ce_pixel=pixdiv==3;
 always @(posedge clk)if(cpu_cold_reset)pixdiv<=0;else pixdiv<=pixdiv+1'b1;
 assign gfx_ce=ce_pixel&&gfx_pre_cpu;
 wire line_start,irq,raster_pending,vblank_pending;
 wire gfx_line_start=gfx_ce&&h==0;
 wire [9:0] render_target;
 wire render_visible,render_window,sprite_frame_marker,render_line_end,sprite_blank_predecode,sprite_kick_marker;
 deco32_timing timing(.clk(clk),.reset(cpu_cold_reset),.ce_pixel(ce_pixel),.refresh_req(refresh_req),.refresh_active(refresh_active),.h(h),.v(v),.render_target(render_target),.render_visible(render_visible),.render_window(render_window),.sprite_frame_marker(sprite_frame_marker),.render_line_end(render_line_end),.sprite_blank_predecode(sprite_blank_predecode),.sprite_kick_marker(sprite_kick_marker),.hblank(hblank),.vblank(vblank),.line_start(line_start));
 reg frame_seen,frame_parity;
 always @(posedge gfx_clk)if(gfx_reset)begin frame_seen<=0;frame_parity<=0;end else if(gfx_ce&&sprite_frame_marker&&!block_events)begin frame_seen<=1;frame_parity<=~frame_parity;end
 wire [7:0] i750_reg;
 wire [15:0] i750_wdata,i750_rdata;
 wire [31:0] i750_cpu_read;
 wire i750_rd,i750_wr,i750_supported,i750_exec,i750_irq;
 reg vblank_prev=0;
 always @(posedge clk)if(reset)vblank_prev<=0;else vblank_prev<=vblank;
 deco32_i750_host i750_bus(.access_rd(req&&!done&&dev==31&&!write_req),.access_wr(req&&!done&&dev==31&&write_req),.byte_offset(offset[9:0]),.cpu_wdata(data_req),.cpu_mask(mask_req),.host_rdata(i750_rdata),.host_reg(i750_reg),.host_rd(i750_rd),.host_wr(i750_wr),.host_wdata(i750_wdata),.cpu_rdata(i750_cpu_read));
 wire pb_host_ready,pb_host_done;
 reg pb_host_pending=0;
 wire pb_host_req=(i750_rd||i750_wr)&&!pb_host_pending;
 assign i750_exec=i750_wr&&i750_reg==8'h80&&i750_wdata[15]&&(!i750_wdata[0]||i750_wdata[1]);
 wire [31:0] db_y,db_vu,db_ptr;
 wire [15:0] db_yp,db_vup;
 wire db_shutdown;
 reg db_shutdown_prev=0;
 always @(posedge clk)if(reset)db_shutdown_prev<=0;else db_shutdown_prev<=db_shutdown;

 wire core_busy,core_stopped,core_req,core_wr,core_byte,core_done,core_fault,core_retired;
 wire [2:0] core_stop;
 wire [8:0] core_pc,core_trace_pc;
 wire [31:0] core_addr;
 wire [15:0] core_wdata,core_rdata;
 always @(posedge clk)if(reset)pb_host_pending<=0;else begin
 if(pb_host_req&&pb_host_ready)pb_host_pending<=1;
 if(pb_host_done)pb_host_pending<=0;
 end
`ifdef DG_P003_I750_COMPACT
 dg_pocket_i750_pb_step_p005 #(.GPR_MLAB(1),.HOST_VALUE_REUSE(1),.POINTER_VALUE_REUSE(1),.STAT_ROM_BYTE_REUSE(1)) pb(
`else
 deco32_i750_exec_v6_lean pb(
`endif
.clk(clk),.reset(reset),.quiesce(dependent_quiesce),.pb_idle(pb_idle),.start(1'b0),.start_pc(9'd0),
 .load_code(1'b0),.load_ram(1'b0),.load_addr(9'd0),.load_word(48'd0),
 .busy(core_busy),.stopped(core_stopped),.stop_reason(core_stop),.pc(core_pc),
 .mem_req(core_req),.mem_addr(core_addr),.mem_write(core_wr),.mem_wdata(core_wdata),.mem_byte(core_byte),
 .input1_addr(),.output1_addr(),.output2_addr(),.mem_valid(core_done),.mem_fault(core_fault),.mem_data(core_rdata),
 .retired(core_retired),.trace_pc(core_trace_pc),.trace_word(),.trace_av(),.trace_bv(),.input_addr(),.alu(),.cc(),.cnt(),.ptrs(),.micro_irq_event(),.prof_state(),
 .host_req(pb_host_req),.host_wr(i750_wr),.host_reg(i750_reg),.host_wdata(i750_wdata),.host_ready(pb_host_ready),.host_done(pb_host_done),.host_rdata(i750_rdata),
 .vblank_event(vblank&&!vblank_prev&&!block_events),.shutdown_event(db_shutdown&&!db_shutdown_prev),.irq(i750_irq),
 .db_y(db_y),.db_yodd(),.db_vu(db_vu),.db_vptr(db_ptr),.db_yp(db_yp),.db_vup(db_vup),.db_vp());

 wire arm_ram_done,arm_ram_fault,arm_rom_done,arm_rom_fault,db_busy,db_done,db_enabled,db_needs;
 wire [31:0] arm_ram_data,arm_rom_data;
 wire [23:0] db_reg_data;
 reg db_reset_prev;
 always @(posedge clk)if(reset)db_reset_prev<=1;else db_reset_prev<=dvi_reset;
 wire db_soft_reset=dvi_reset&&!db_reset_prev;
 wire db_load=!block_events&&line_start&&v==8&&!dvi_reset&&!db_busy&&!db_shutdown&&(db_needs||db_reg_data[23:12]!=12'hfff);
 wire backing_req,backing_write,backing_done,backing_fault;
 wire [21:0] backing_addr;wire [31:0] backing_wdata,backing_rdata;wire [3:0] backing_mask;
 wire raw_req,raw_ready,raw_done,raw_fault;wire [23:0] raw_offset;wire [31:0] raw_data;
 wire dvi_pb_req,dvi_pb_byte,dvi_pb_ready,dvi_pb_done,dvi_pb_fault;
 wire [31:0] dvi_pb_addr;wire [15:0] dvi_pb_data;
`ifdef DG_P003_DVI_LOCAL
 dg_pocket_dvi_subsystem #(.HOT_PAGE_CACHE(2)) dvi(
`else
 dg_pocket_dvi_subsystem dvi(
`endif
 .clk(clk),.reset(reset),.quiesce(dependent_quiesce),.dvi_idle(dvi_idle),
 .arm_ram_req(req&&!done&&dev==37),.arm_ram_write(write_req),.arm_ram_addr(offset[19:2]),.arm_ram_wdata(data_req),.arm_ram_mask(mask_req),
 .arm_ram_ready(),.arm_ram_done(arm_ram_done),.arm_ram_fault(arm_ram_fault),.arm_ram_data(arm_ram_data),
 .arm_rom_req(req&&!done&&dev==38),.arm_rom_offset(offset),.arm_rom_ready(),.arm_rom_done(arm_rom_done),.arm_rom_fault(arm_rom_fault),.arm_rom_data(arm_rom_data),
 .pb_req(core_req),.pb_write(core_wr),.pb_byte(core_byte),.pb_addr(core_addr),.pb_wdata(core_wdata),.pb_done(core_done),.pb_fault(core_fault),.pb_data(core_rdata),
 .db_reset(db_soft_reset),.db_load(db_load),.db_ptr(db_ptr),.db_busy(db_busy),.db_done(db_done),.db_enabled(db_enabled),.db_shutdown(db_shutdown),.db_needs(db_needs),
 .db_reg_index(7'h49),.db_reg_data(db_reg_data),.index_y(8'b0),.index_v(8'b0),.index_u(8'b0),.clut_y(),.clut_v(),.clut_u(),
 .stage_arm_req(raw_req),.stage_arm_offset(raw_offset),.stage_arm_ready(raw_ready),.stage_arm_done(raw_done),.stage_arm_fault(raw_fault),.stage_arm_data(raw_data),
 .stage_pb_req(dvi_pb_req),.stage_pb_byte(dvi_pb_byte),.stage_pb_addr(dvi_pb_addr),.stage_pb_ready(dvi_pb_ready),.stage_pb_done(dvi_pb_done),.stage_pb_fault(dvi_pb_fault),.stage_pb_data(dvi_pb_data),
 .mutable_req(backing_req),.mutable_write(backing_write),.mutable_addr(backing_addr),.mutable_wdata(backing_wdata),.mutable_mask(backing_mask),.mutable_done(backing_done),.mutable_fault(backing_fault),.mutable_rdata(backing_rdata));
 wire [31:0] dvi_ctrl_read;
 wire dvi_reset,dvi_reset_strobe;
 deco32_dvi_control dvi_ctrl(.clk(clk),.reset(reset),.wr(req && !done && dev==32 && write_req),.wdata(data_req),.mask(mask_req),.rdata(dvi_ctrl_read),.display_reset(dvi_reset),.display_reset_strobe(dvi_reset_strobe));

 wire [6:0] volume_ml,volume_mr,volume_gl,volume_gr;
 wire main_loud,gun_loud,main_commit,gun_commit;
 wire volume_wr=req && !done && dev==34 && write_req;
 deco32_lc7535 #(.ADDRESS(8)) main_volume(.clk(clk),.reset(reset),.wr(volume_wr),.pins(data_req[2:0]),.gain_l(volume_ml),.gain_r(volume_mr),.loudness(main_loud),.committed(main_commit));
 deco32_lc7535 #(.ADDRESS(9)) gun_volume(.clk(clk),.reset(reset),.wr(volume_wr),.pins(data_req[2:0]),.gain_l(volume_gl),.gain_r(volume_gr),.loudness(gun_loud),.committed(gun_commit));
 wire [31:0] sprite_control;
 wire oki3_to_main;
 deco32_board_control board_ctrl(.clk(clk),.reset(reset),.sprite_wr(req && !done && dev==28 && write_req && table_write_ok),.speaker_wr(req && !done && dev==35 && write_req),.data(data_req),.sprite_control(sprite_control),.oki3_to_main(oki3_to_main));
 wire [31:0] mix_value; wire dvi_enable; deco32_mixctrl mix(.clk(clk),.reset(reset),.wr(req && !done && dev==30 && write_req),.wdata(data_req),.mask(mask_req),.value(mix_value),.dvi_enable(dvi_enable));
 wire [7:0] ee_read;
 wire [5:0] ee_snapshot_addr,ee_stage_addr;
 wire [15:0] ee_snapshot_word,ee_stage_word;
 wire ee_stage_begin,ee_stage_we,ee_restore_ready;
 wire [31:0] ee_revision,ee_saved_revision;wire ee_restore_commit,ee_save_commit;
 dg_pocket_sound_eeprom_board #(.CLK_HZ(28000000)) ee(.clk(clk),.reset(reset),.cold_reset(cpu_cold_reset),.cpu_wr(req&&!done&&dev==26&&write_req),.wdata(data_req[7:0]),.rdata(ee_read),.dirty(raw_ee_dirty),
 .stage_begin(ee_stage_begin),.stage_we(ee_stage_we),.stage_addr(ee_stage_addr),.stage_data(ee_stage_word),
 .restore_commit(ee_restore_commit),.restore_ready(ee_restore_ready),.restore_accepted(),
 .snapshot_addr(ee_snapshot_addr),.snapshot_word(ee_snapshot_word),.revision(ee_revision),.save_commit(ee_save_commit),.saved_revision(ee_saved_revision));
 wire [6:0] score_restore_addr;wire [31:0] score_restore_word;wire score_restore_image_valid;
 wire [6:0] score_read_addr;wire [31:0] score_read_word;
 wire [31:0] score_revision;
 wire score_dirty,raw_ee_dirty,combined_restore,combined_clear,score_snapshot_busy,restore_has_scores;
 wire [31:0] combined_revision=ee_revision+score_revision;
 wire [31:0] combined_saved_revision;
 assign ee_dirty=raw_ee_dirty||score_dirty;
 assign ee_restore_commit=combined_restore;
 assign ee_save_commit=combined_clear&&combined_saved_revision==combined_revision;
 assign ee_saved_revision=ee_revision;
`ifdef DG_P004_HISCORE_COMPACT
 dg_pocket_hiscore_compact #(.SERIAL_RESTORE(1)) score(
`else
 dg_b02_hiscore_serial #(.SERIAL_RESTORE(1)) score(
`endif
.clk(clk),.cold_reset(cpu_cold_reset),.game_reset(reset),.vblank(vblank),.cheating(|cheat_flags),
  .req(req&&score_select),.write_req(write_req),.offset(offset),.wdata(data_req),.mask(mask_req),
  .restore_commit(combined_restore&&restore_has_scores),.restore_data(2560'b0),.restore_image_valid(score_restore_image_valid),.restore_word(score_restore_word),.restore_addr(score_restore_addr),
  .save_commit(ee_save_commit),.saved_revision(score_revision),
  .reply(score_reply),.rdata(score_data),.snapshot_addr(score_read_addr),.snapshot_word(score_read_word),.revision(score_revision),.dirty(score_dirty),.snapshot_busy(score_snapshot_busy));
`ifdef DG_P003_NVRAM_RETRY
 dg_pocket_nvram_serial_retry #(.APF_ON_DEMAND(1)) nvram(.clk(gfx_clk),.cold_reset(cold_reset),.cpu_clk(clk),.cpu_cold_reset(cpu_cold_reset),.cpu_game_reset(raw_reset),
`else
 dg_pocket_nvram_serial #(.APF_ON_DEMAND(1)) nvram(.clk(gfx_clk),.cold_reset(cold_reset),.cpu_clk(clk),.cpu_cold_reset(cpu_cold_reset),.cpu_game_reset(raw_reset),
`endif
 .ioctl_download(ioctl_download),.ioctl_upload(ioctl_upload),.ioctl_wr(ioctl_wr),.ioctl_rd(ioctl_rd),.ioctl_index(ioctl_index),.ioctl_dout(ioctl_dout),.ioctl_addr(ioctl_addr),
 .manual_save(manual_save),.ioctl_din(ioctl_din),.ioctl_upload_req(ioctl_upload_req),.ioctl_upload_index(ioctl_upload_index),
 .restore_busy(nvram_restore_busy),.load_ok(nvram_load_ok),.save_ok(nvram_save_ok),.protocol_fault(nvram_fault),
 .ee_snapshot_addr(ee_snapshot_addr),.ee_snapshot_word(ee_snapshot_word),.score_read_addr(score_read_addr),.score_read_word(score_read_word),.ee_revision(combined_revision),.ee_dirty(ee_dirty),.ee_snapshot_busy(score_snapshot_busy),.ee_restore_commit(combined_restore),.ee_restore_has_scores(restore_has_scores),.ee_stage_begin(ee_stage_begin),.ee_stage_we(ee_stage_we),.ee_stage_addr(ee_stage_addr),.ee_stage_word(ee_stage_word),.ee_restore_ready(ee_restore_ready),.cpu_restore_hold(nvram_restore_hold_cpu),.score_restore_addr(score_restore_addr),.score_restore_word(score_restore_word),.score_restore_image_valid(score_restore_image_valid),.ee_save_commit(combined_clear),.ee_saved_revision(combined_saved_revision));
 wire lnl_native=profile==2'd1;
 wire [8:0] lnl_x1,lnl_x2,shot_x1,shot_x2;
 wire [7:0] lnl_y1,lnl_y2,lnl_gun_y;
 wire lnl_gun_pending,lnl_capture_active;
 wire [1:0] beam_valid;
 lnl_pocket_factory_aim lnl_aim(.clk(clk),.reset(reset),.native_calibration(lnl_native),
  .norm_x1(x1),.norm_x2(x2),.norm_y1(y1),.norm_y2(y2),
  .x1(lnl_x1),.x2(lnl_x2),.y1(lnl_y1),.y2(lnl_y2));
 lnl_flash_gun_irq lnl_gun(.optical_mode(2'b00),.optical_sample(2'b00),.optical_valid(2'b00),.optical_present(2'b00),
  .clk(clk),.reset(reset),.enable(lnl_native),.block_events(block_events),.line_start(line_start),.v(v),
  .port_a(port_a),.x1(lnl_x1),.x2(lnl_x2),.y1(lnl_y1),.y2(lnl_y2),
  .accepted_ack(req&&!done&&dev==39&&write_req),.ack_player(addr[2]),
  .irq_setup(req&&!done&&dev==4&&write_req&&offset[3:2]==0&&!data_req[1]&&!data_req[4]),
  .ram_commit(cyc&&stb&&we&&ack),.ram_addr(addr),.ram_data(wdata),.ram_sel(sel),
  .pending(lnl_gun_pending),.armed(),.capture_active(lnl_capture_active),.valid(beam_valid),.shot_x1(shot_x1),.shot_x2(shot_x2),.latched_y(lnl_gun_y));
 wire [7:0] irq_data;
 deco32_irq irq_ctrl(.clk(clk),.reset(reset),.line_start(line_start&&!block_events),.v(v),.hblank(hblank),.vblank(vblank),.gun_pending(lnl_gun_pending),.gun_native(lnl_native),.gun_y(lnl_gun_y),.rd(req && !done && dev==4 && !write_req),.wr(req && !done && dev==4 && write_req),.reg_addr(offset[3:2]),.wdata(data_req[7:0]),.rdata(irq_data),.irq(irq),.raster_pending(raster_pending),.vblank_pending(vblank_pending));
 wire [31:0] gun_data;wire gun_selected;
 deco32_gun_io gun(.clk(clk),.reset(reset),.profile(profile),.rd(req&&!done&&dev==36&&!write_req),.wr(req&&!done&&dev==36&&write_req),.addr(addr[24:0]),.x1(lnl_x1),.x2(lnl_x2),.y1(lnl_y1),.y2(lnl_y2),.native_calibration(lnl_native),.beam_valid(beam_valid),.shot_x1(shot_x1),.shot_x2(shot_x2),.inputs_n(port_a),.selected(gun_selected),.rdata(gun_data));
 wire [15:0] control_read[0:1];
 wire [127:0] control_regs[0:1];
 genvar c;
 generate for(c=0;c<2;c=c+1)begin: ctrl
   deco32_tile_control tc(.clk(clk),.reset(reset),.wr(req && !done && dev==8+c && write_req),.addr(offset[4:2]),.wdata(data_req[15:0]),.mask(mask_req[1:0]),.rdata(control_read[c]),.registers(control_regs[c]));
 end endgenerate
 reg extra_pending=0;
 wire sprite_table_dev=(dev>=18&&dev<=22)||dev==24;
 wire table_write_ok;
 wire extra_issue=req && !done && !extra_pending&&(!sprite_table_dev||!write_req||table_write_ok);
 // Low lanes preserve original dual-rate renderer path. Upper CPU-only
 // lanes stall exactly one held board transaction until SRAM acknowledges.
 wire upper_ready,upper_idle,upper_done,upper_fault;
 wire [31:0] upper_rdata;
 wire row_tail=(dev==14||dev==16)&&offset[13];
 wire upper_dev_select=(dev>=14&&dev<=17)||sprite_table_dev;
 wire upper_admit=req&&!done&&upper_dev_select&&!row_pending&&!extra_pending&&upper_ready&&
                  (!sprite_table_dev||!write_req||table_write_ok);
 wire upper_req=req&&!done&&upper_dev_select&&(row_pending||extra_pending||upper_admit);
 wire [15:0] table_render[0:5];
 wire [15:0] table_read[0:5];
 genvar t;
 generate for(t=0;t<6;t=t+1)begin: tables
   localparam DEV=(t==5)?24:18+t;
   localparam AW=(t==0)?9:(t==1 || t==2)?10:(t==5)?8:13;
   dg_pocket_video_low16 #(.AW(AW)) st(.clk(clk),.render_clk(gfx_clk),.cpu_rd(upper_admit && dev==DEV && !write_req),.cpu_wr(upper_admit && dev==DEV && write_req),.cpu_addr(offset[AW+1:2]),.render_addr(spr_table_addr[AW-1:0]),.cpu_wdata(data_req[15:0]),.cpu_mask(mask_req[1:0]),.cpu_rdata(table_read[t]),.render_data(table_render[t]));
 end endgenerate
 wire [31:0] pal_read;
 wire [23:0] pal_rgb;
 wire pal_busy,pal_ready,flash_pen_white;
 deco32_palette_dualrate palette(.clk(clk),.render_clk(gfx_clk),.reset(reset),.cpu_rd(extra_issue && dev==5 && !write_req),.cpu_wr(extra_issue && dev==5 && write_req),.dma_start(extra_issue && dev==6),.cpu_addr(offset[12:2]),.pixel_addr(scan_pal_addr),.cpu_wdata(data_req),.cpu_mask(mask_req),.cpu_rdata(pal_read),.pixel_rgb(pal_rgb),.busy(pal_busy),.cpu_ready(pal_ready),.flash_pen_white(flash_pen_white));
 wire [15:0] prot_read;
 wire prot_done,prot_busy,prot_sound_pending;
 wire [7:0] prot_sound;

 wire sound_ack,diag_sound_write,oki_command_ready,sound_fault;
 wire [7:0] oki_status;
 wire audio_req,audio_done,audio_fault;
 wire [1:0] audio_region;wire [18:0] audio_addr;wire [7:0] audio_data;
 wire sound_rom_write;wire [14:0] sound_rom_addr;wire [15:0] sound_rom_word;
 dg_pocket_sound_board_resource_p006 sound(.clk(clk),.cold_reset(cpu_cold_reset),.game_reset(reset),.quiesce(reload_dependent_quiesce),.pause(dependent_pause),.pause_ready(pause_ready),.pause_active(pause_audio_muted),
 .host_clk(gfx_clk),.sound_rom_write(sound_rom_write),.sound_rom_addr(sound_rom_addr),.sound_rom_word(sound_rom_word),
 .latch_irq(prot_sound_pending),.latch_write(diag_sound_write),.latch_data(prot_sound),.latch_write_data(data_req[7:0]),.latch_ack(sound_ack),
 .oki3_command_valid(req&&!done&&dev==33&&write_req),.oki3_command(data_req[7:0]),.japan(japan),.oki3_command_ready(oki_command_ready),.oki3_status(oki_status),
 .gain_l(volume_ml),.gain_r(volume_mr),.gain_gun(volume_gl),.oki3_to_main(oki3_to_main),
 .fm_v(),.oki1_v(),.oki2_v(),.fm_l_pcm(),.fm_r_pcm(),.oki1_pcm(),.oki2_pcm(),
 .audio_req(audio_req),.audio_region(audio_region),.audio_addr(audio_addr),.audio_done(audio_done),.audio_fault(audio_fault),.audio_data(audio_data),
 .audio_idle(audio_idle),.sound_fault(sound_fault),.sample_valid(mix_valid),.mix_l(mixed_l),.mix_r(mixed_r),.mix_gun(mixed_gun),.diag_sound_page());
 deco146_core_compact_p005 protection(.clk(clk),.reset(reset),.start(extra_issue && dev==3),.we(write_req),.raw_addr({4'b0,offset[11:1]}),.wdata(data_req[15:0]),.mask(mask_req[1:0]),.port_a(port_a),.port_b(port_b),.port_c(port_c),.sound_read(sound_ack),.sound_data(prot_sound),.sound_pending(prot_sound_pending),.diag_sound_write(diag_sound_write),.rdata(prot_read),.done(prot_done),.busy(prot_busy));
 reg sprite_pending=0;
 wire [31:0] sprite_read,sprite_render; wire sprite_busy,sprite_ready;
 wire sprite_store_busy,sprite_dma_fire,sprite_epoch_grant,sprite_epoch_pending;
 wire descriptor_read_active;
 reg sprite_epoch_req=0,sprite_epoch_started=0;
 dg_pocket_sprite_dma_guard_resource_p006 sprite_epoch_guard(.cpu_clk(clk),.gfx_clk(gfx_clk),.reset(reset),.render_request(sprite_epoch_req),
 .dma_start(sprite_issue&&dev==25),.store_busy(sprite_store_busy),.render_grant(sprite_epoch_grant),
 .dma_fire(sprite_dma_fire),.busy(sprite_busy),.pending(sprite_epoch_pending),.table_write_ok(table_write_ok));
 wire sprite_issue=req && !done && !sprite_pending;
 deco32_sprite_store_dualrate sprites(.clk(clk),.render_clk(gfx_clk),.reset(reset),.cpu_rd(sprite_issue && dev==23 && !write_req),.cpu_wr(sprite_issue && dev==23 && write_req),.dma_start(sprite_dma_fire),.cpu_addr(offset[12:2]),.render_addr(spr_table_addr[10:0]),.cpu_wdata(data_req),.cpu_mask(mask_req),.cpu_rdata(sprite_read),.render_data(sprite_render),.busy(sprite_store_busy),.cpu_ready(sprite_ready));
 reg row_pending=0;
 wire [15:0] row_read[0:3]; wire [15:0] row_render[0:3];
 genvar r; generate for(r=0;r<4;r=r+1)begin: rows
 localparam AW=11;
 dg_pocket_video_low16 #(.AW(AW)) rs(.clk(clk),.render_clk(gfx_clk),.cpu_rd(upper_admit && dev==14+r && !row_tail && !write_req),.cpu_wr(upper_admit && dev==14+r && !row_tail && write_req),.cpu_addr(offset[AW+1:2]),.render_addr({{(AW-11){1'b0}},scan_row_addr[r*11+:11]}),.cpu_wdata(data_req[15:0]),.cpu_mask(mask_req[1:0]),.cpu_rdata(row_read[r]),.render_data(row_render[r]));
 end endgenerate
 reg tile_pending=0;
 wire [31:0] tile_read[0:3]; wire [15:0] tile_render[0:3];
 genvar g; generate for(g=0;g<4;g=g+1)begin: tiles
 deco32_tile_store_dualrate t(.clk(clk),.render_clk(gfx_clk),.cpu_rd(req && !done && !tile_pending && dev==10+g && !write_req),.cpu_wr(req && !done && !tile_pending && dev==10+g && write_req),.cpu_addr(offset[12:2]),.render_addr(scan_tile_addr[g*11+:11]),.cpu_wdata(data_req),.cpu_mask(mask_req),.cpu_rdata(tile_read[g]),.render_data(tile_render[g]));
 end endgenerate
 wire [43:0] scan_row_addr,scan_tile_addr;
 wire [63:0] scan_row_data,scan_tile_data,scan_sx,scan_sy;
 wire [31:0] scan_c0,scan_c1,scan_bank;
 wire [10:0] scan_pal_addr;
 wire [8:0] scan_spr_x,scan_spr_y;
 wire [9:0] scan_sprite;
 wire scan_visible,scan_missed;
 wire [15:0] scan_missed_lines;
 wire scan_mem_req;wire [1:0] scan_mem_region;wire [21:0] scan_mem_addr;
 wire scan_mem_done;wire [63:0] scan_mem_data;
 genvar q;
 generate
 for(q=0;q<4;q=q+1)begin:scanports
  assign scan_row_data[q*16+:16]=row_render[q];
  assign scan_tile_data[q*16+:16]=tile_render[q];
  assign scan_sx[q*16+:16]=control_regs[q/2][(1+(q%2)*2)*16+:16];
  assign scan_sy[q*16+:16]=control_regs[q/2][(2+(q%2)*2)*16+:16];
  assign scan_c0[q*8+:8]=control_regs[q/2][5*16+(q%2)*8+:8];
  assign scan_c1[q*8+:8]=control_regs[q/2][6*16+(q%2)*8+:8];
  assign scan_bank[q*8+:8]=control_regs[q/2][7*16+(q%2)*8+:8];
 end
 endgenerate
 // Same authenticated zero-range contract as the board tile cache.
 // Presentation-only flags: never alter palette writes, beam state, IRQ or ROM.
 wire solid_shot_flash,hide_shot_flash;
 lnl_shot_flash_flags shot_flags(.gfx_clk(gfx_clk),.gfx_reset(gfx_reset),.flash_disabled(flash_disabled),
  .capture_active(lnl_capture_active),.flash_pen_white(flash_pen_white),.solid_shot_flash(solid_shot_flash),.hide_shot_flash(hide_shot_flash));
 deco32_video_scan_short_drain #(.LOCAL_BLANK_BYPASS(0),.PREDECODE_LINE_END(1)) scan(.solid_shot_flash(solid_shot_flash),.hide_shot_flash(hide_shot_flash),.clk(gfx_clk),.reset(gfx_reset),.quiesce(quiesce),.scan_idle(scan_idle),.ce_pixel(gfx_ce),.h(h),.v(v),.render_target(render_target),.render_visible(render_visible),.render_window(render_window),.render_line_end(render_line_end),
 .scroll_x(scan_sx),.scroll_y(scan_sy),.ctrl0(scan_c0),.ctrl1(scan_c1),.bank(scan_bank),
 .row_addr(scan_row_addr),.tile_addr(scan_tile_addr),.row_data(scan_row_data),.tile_data(scan_tile_data),
 .mem_req(scan_mem_req),.mem_region(scan_mem_region),.mem_addr(scan_mem_addr),.mem_done(scan_mem_done),.mem_data(scan_mem_data),
 .sprite_x(scan_spr_x),.sprite_y(scan_spr_y),.sprite_valid(scan_sprite[9]),.sprite_pen(scan_sprite[8:0]),
 .palette_addr(scan_pal_addr),.palette_rgb(pal_rgb),.rgb(scan_rgb),.pixel_strobe(scan_strobe),.visible(scan_visible),.valid(scan_valid),
 .pixel_x(scan_px),.pixel_y(scan_py),.missed(scan_missed),.missed_lines(scan_missed_lines),.diag_miss_event(diag_tile_miss));
 wire spr_table_req,spr_rom_req,spr_frame_ready,spr_prepare_fault;
 wire [2:0] spr_table_sel;wire [12:0] spr_table_addr;wire [22:0] spr_rom_addr;
 reg spr_table_valid=0;wire spr_rom_valid,spr_rom_fault;
 reg [2:0] spr_saved_sel;reg spr_saved_addr_high;
 reg [15:0] spr_table_data;
 wire [63:0] spr_rom_data;
 wire [15:0] spr_missed_lines;
 wire spr_prepare_ready,spr_prepare_accept;
 reg spr_dma_prev=0,spr_scheduled=0,spr_pending=0;
 wire spr_blank_epoch=gfx_ce&&sprite_frame_marker;
 wire spr_blank=sprite_blank_predecode;
 wire spr_trigger=(spr_dma_prev&&!sprite_store_busy)||(gfx_ce&&sprite_kick_marker&&!sprite_store_busy);
 // Do not pulse until the actual receiver is ready. A busy renderer may
 // finish during blanking, so retain the request within its frame epoch.
 wire spr_want=!quiesce&&frame_seen&&!spr_scheduled&&
    spr_blank&&!spr_blank_epoch&&spr_prepare_ready&&(spr_pending||spr_trigger);
 wire spr_prepare=spr_want&&sprite_epoch_req&&sprite_epoch_grant&&!sprite_store_busy&&!sprite_epoch_started;
 // Hold grant throughout descriptor collection, including quiesce. A pending
 // CPU DMA must not prevent a granted renderer from starting and releasing.
 always @(posedge gfx_clk)begin
  if(gfx_reset)begin sprite_epoch_req<=0;sprite_epoch_started<=0;end
  else if(sprite_epoch_req)begin
   if(spr_prepare_accept)sprite_epoch_started<=1;
   else if(sprite_epoch_started)begin
    if(!descriptor_read_active)begin sprite_epoch_req<=0;sprite_epoch_started<=0;end
   end else if(!spr_blank||quiesce||spr_blank_epoch) sprite_epoch_req<=0;
  end else if(!sprite_epoch_grant&&spr_want) sprite_epoch_req<=1;
 end
 always @(posedge gfx_clk)begin
  if(gfx_reset)begin spr_dma_prev<=0;spr_scheduled<=0;spr_pending<=0;end
  else begin
   spr_dma_prev<=sprite_store_busy;
   if(spr_blank_epoch)begin spr_scheduled<=0;spr_pending<=spr_trigger&&!quiesce;end
   else if(!quiesce)begin
    if(spr_trigger&&!spr_scheduled&&spr_blank)spr_pending<=1;
    if(spr_prepare_accept)begin spr_scheduled<=1;spr_pending<=0;end
    if(!spr_blank)spr_pending<=0;
   end
  end
 end
`ifdef DG_P003_CLIP_DICT
 `ifdef DG_P003_SPRITE_32
 dg_pocket_sprite_scanline_native #(.SLOT_AW(5),.CLIP_DICT(1),.ROM_FAULT_GUARD(1),.PREDECODE_RASTER(1)) sprscan(
 `else
 dg_pocket_sprite_scanline_native #(.SLOT_AW(6),.CLIP_DICT(1),.ROM_FAULT_GUARD(1),.PREDECODE_RASTER(1)) sprscan(
 `endif
`else
 deco32_sprite_scanline_diag_drain #(.SLOT_AW(6)) sprscan(
`endif
 .clk(gfx_clk),.reset(gfx_reset),.diag_cold_reset(cold_reset),.quiesce(quiesce),.sprite_idle(sprite_idle),.diag_sprite_page(),.ce_pixel(gfx_ce),.h(h),.v(v),
`ifdef DG_P003_CLIP_DICT
 .sprite_frame_marker(sprite_frame_marker),.raster_target(render_target[8:0]),.raster_visible(render_visible),.raster_window(render_window),.raster_line_end(render_line_end),
`endif
 .frame_prepare(spr_prepare),.prepare_ready(spr_prepare_ready),.prepare_accept(spr_prepare_accept),.descriptor_read_active(descriptor_read_active),.frame_odd(~frame_parity),.sprite_ctrl(sprite_control[15:0]),.table_req(spr_table_req),.table_sel(spr_table_sel),
 .table_addr(spr_table_addr),.table_valid(spr_table_valid),.table_data(spr_table_data),.rom_req(spr_rom_req),.rom_addr(spr_rom_addr),
 .rom_valid(spr_rom_valid),.rom_data(spr_rom_data),
`ifdef DG_P003_CLIP_DICT
 .rom_fault(spr_rom_fault),
`endif
 .scan_x(scan_spr_x),.scan_y(scan_spr_y),.scan_pixel(scan_sprite),
 .missed_lines(spr_missed_lines),.diag_miss_event(diag_sprite_miss),.prepare_fault(spr_prepare_fault),.frame_ready(spr_frame_ready));
 always @* case(spr_saved_sel)
 0:spr_table_data=table_render[5][15:0];
 1:spr_table_data=sprite_render[15:0];
 2:spr_table_data=spr_saved_addr_high?16'b0:table_render[1][15:0];
 3:spr_table_data=spr_saved_addr_high?16'b0:table_render[2][15:0];
 4:spr_table_data=table_render[3][15:0];
 5:spr_table_data=table_render[4][15:0];
 6:spr_table_data=table_render[0][15:0];
 default:spr_table_data=0;
 endcase
 wire gfx_req;wire [23:0] gfx_addr;wire [2:0] gfx_words;wire gfx_extra_tile;
 wire gfx_done;wire [63:0] gfx_data;
 reg diag_cpu_bus_q,diag_cpu_wait_q;
 always @(posedge clk)if(cpu_game_reset)begin diag_cpu_bus_q<=0;diag_cpu_wait_q<=0;end else begin diag_cpu_bus_q<=cyc&&stb;diag_cpu_wait_q<=cyc&&stb&&!ack;end
 assign diag_cpu_bus=diag_cpu_bus_q;
 assign diag_cpu_wait=diag_cpu_wait_q;
 assign diag_gfx_req=gfx_req;assign diag_gfx_done=gfx_done;assign diag_gfx_addr=gfx_addr;
 assign diag_sprite_fault=spr_prepare_fault;
 wire cache_req,cache_done,cache_hit,cache_miss;
 wire [1:0] cache_region;wire [21:0] cache_addr;wire [63:0] cache_data;
 wire [6:0] cache_addr_hi,sprite_back_addr_hi;
 deco32_tile_burst_cache_split #(.WIDE_AW(8),.NARROW_AW(9),.ROT(7),.SALT(5),.BLANK_BYPASS(0),.HOT_RESIDENT(1),.NARROW_QUAD(1)) cache(.clk(gfx_clk),.reset(gfx_reset),.req(scan_mem_req),.region(scan_mem_region),.addr(scan_mem_addr),.done(scan_mem_done),.data(scan_mem_data),
 .mem_req(cache_req),.mem_region(cache_region),.mem_addr(cache_addr),.mem_addr_hi(cache_addr_hi),.mem_done(cache_done),.mem_data(cache_data),.mem_fault(gfx_fault),.hit_event(cache_hit),.miss_event(cache_miss),.flush_req(1'b0),.flush_done(),.idle(cache_idle));
 wire sprite_back_req,sprite_back_done;
 assign spr_rom_fault=sprite_back_done&&gfx_fault;
 wire [22:0] sprite_back_addr;
 wire [63:0] sprite_back_data;
 deco32_sprite_rom_cache #(.AW(10),.ROT(3),.FAULT_GUARD(1)) spritecache(.clk(gfx_clk),.reset(gfx_reset),.req(spr_rom_req),.addr(spr_rom_addr),.done(spr_rom_valid),.data(spr_rom_data),.mem_req(sprite_back_req),.mem_addr(sprite_back_addr),.mem_addr_hi(sprite_back_addr_hi),.mem_done(sprite_back_done),.mem_data(sprite_back_data),.mem_fault(gfx_fault));
 // Q152: reserve tile ROM service from h=256 until the line ends.
 // Sprite fetch keeps slots whenever tile is not requesting; no pin clock change.
 wire tile_urgent_q;
 dg_q017_raster_tile_urgent tile_urgent_decode(.clk(clk),.reset(cpu_cold_reset),
  .ce_pixel(ce_pixel),.h(h),.urgent(tile_urgent_q));
 deco32_gfx_backend_wide #(.PREDECODE(1),.HELD_REPLY_ONLY(1),.TILE_NARROW_QUAD(1)) gfxarb(.clk(gfx_clk),.reset(gfx_reset),.tile_urgent(tile_urgent_q),
 .tile_req(cache_req),.tile_region(cache_region),.tile_addr(cache_addr),.tile_addr_hi(cache_addr_hi),.tile_done(cache_done),.tile_data(cache_data),
 .sprite_req(sprite_back_req),.sprite_addr(sprite_back_addr),.sprite_addr_hi(sprite_back_addr_hi),.sprite_done(sprite_back_done),.sprite_data(sprite_back_data),
 .mem_req(gfx_req),.mem_addr(gfx_addr),.mem_words(gfx_words),.mem_extra_tile(gfx_extra_tile),.mem_done(gfx_done),.mem_data(gfx_data));

 wire scan_idle,sprite_idle,cache_idle;
 always @(posedge gfx_clk)begin
 spr_table_valid<=0;
 if(!gfx_reset&&spr_table_req&&!spr_table_valid)begin spr_saved_sel<=spr_table_sel;spr_saved_addr_high<=|spr_table_addr[12:10];spr_table_valid<=1;end
 end
 assign gfx_idle=scan_idle&&sprite_idle&&cache_idle&&!gfx_req&&!spr_table_valid&&!sprite_epoch_req&&!sprite_epoch_grant;
 wire arm_mem_done,arm_mem_fault,gfx_fault;
 wire [31:0] arm_mem_data;
 wire mem_system_fault;
 dg_pocket_native_runtime_resource_p006 memory(.start_safe(gfx_ce&&h==0&&v==0),.clk(gfx_clk),.reset(cold_reset),.cpu_clk(clk),.cpu_reset(cpu_cold_reset),
 .pb_req(dvi_pb_req),.pb_byte(dvi_pb_byte),.pb_addr(dvi_pb_addr),.pb_ready(dvi_pb_ready),.pb_done(dvi_pb_done),.pb_fault(dvi_pb_fault),.pb_data(dvi_pb_data),
  .upper_req(upper_req),.upper_write(write_req),.upper_dev(dev),.upper_offset(offset),
 .upper_wdata(data_req),.upper_mask(mask_req),.upper_ready(upper_ready),.upper_idle(upper_idle),
 .upper_done(upper_done),.upper_fault(upper_fault),.upper_rdata(upper_rdata),
 .cpu_idle(cpu_idle),.gfx_idle(gfx_idle),.cpu_quiesce(cpu_quiesce),.cpu_game_reset(cpu_game_reset),.quiesce(quiesce),.game_reset(game_reset),.game_ready(game_ready),.fault(mem_system_fault),
 .gfx_urgent(h>=128),.arm_req(rom_lookahead||(req&&!done&&!score_select&&(dev==1||dev==2))),.arm_ram(rom_lookahead?lookahead_ram:dev==2),.arm_write(rom_lookahead?we:write_req),.arm_addr(rom_lookahead?rom_lookahead_addr:offset[20:0]),.arm_wdata(rom_lookahead?wdata:data_req),.arm_mask(rom_lookahead?rom_lookahead_mask:mask_req),
 .arm_done(arm_mem_done),.arm_fault(arm_mem_fault),.arm_data(arm_mem_data),
 .dvi_req(backing_req),.dvi_write(backing_write),.dvi_addr(backing_addr),.dvi_wdata(backing_wdata),.dvi_mask(backing_mask),.dvi_done(backing_done),.dvi_fault(backing_fault),.dvi_data(backing_rdata),
 .gfx_req(gfx_req),.gfx_addr(gfx_addr),.gfx_words(gfx_words),.gfx_extra_tile(gfx_extra_tile),.gfx_done(gfx_done),.gfx_fault(gfx_fault),.gfx_data(gfx_data),
 .audio_req(audio_req),.audio_region(audio_region),.audio_addr(audio_addr),.audio_done(audio_done),.audio_fault(audio_fault),.audio_data(audio_data),
 .sound_rom_write(sound_rom_write),.sound_rom_addr(sound_rom_addr),.sound_rom_word(sound_rom_word),
 .*);
 reg board_cpu_fault,board_gfx_fault;
 always @(posedge clk)if(cpu_cold_reset)board_cpu_fault<=0;else if(!reset&&((arm_mem_done&&arm_mem_fault)||(arm_ram_done&&arm_ram_fault)||(arm_rom_done&&arm_rom_fault)||(upper_done&&upper_fault)||sound_fault||core_stopped))board_cpu_fault<=1;
 always @(posedge gfx_clk)if(cold_reset)board_gfx_fault<=0;else if(gfx_done&&gfx_fault)board_gfx_fault<=1;
 (* ASYNC_REG="TRUE" *) reg [1:0] cpu_fault_sync;
 always @(posedge gfx_clk)if(cold_reset)cpu_fault_sync<=0;else cpu_fault_sync<={cpu_fault_sync[0],board_cpu_fault};
 assign fault=mem_system_fault||board_gfx_fault||cpu_fault_sync[1];
 // Pocket production has no on-device diagnostic pages. Keep legacy board port
 // shape for testbench reuse; omitted children previously observed only.

// Q012 one-hot inverse-data bus response; no extra latency or state.
wire [15:0] q012_row_zero =
  ({16{dev==6'd14}} & ~row_read[0]) |
  ({16{dev==6'd15}} & ~row_read[1]) |
  ({16{dev==6'd16}} & ~row_read[2]) |
  ({16{dev==6'd17}} & ~row_read[3]);
wire [15:0] q012_table_zero =
  ({16{dev==6'd18}} & ~table_read[0]) |
  ({16{dev==6'd19}} & ~table_read[1]) |
  ({16{dev==6'd20}} & ~table_read[2]) |
  ({16{dev==6'd21}} & ~table_read[3]) |
  ({16{dev==6'd22}} & ~table_read[4]) |
  ({16{dev==6'd24}} & ~table_read[5]);
wire [15:0] q012_upper_zero_low = {16{!upper_fault}} & (({16{!row_tail}} & q012_row_zero) | q012_table_zero | ({16{row_tail && dev>=6'd14 && dev<=6'd17}} & ~upper_rdata[15:0]));
wire [15:0] q012_upper_zero_high = {16{!upper_fault && ((dev>=6'd14 && dev<=6'd22) || dev==6'd24)}} & ~upper_rdata[31:16];
wire [31:0] q012_response_zeros =
  ({32{(dev==6'd1 || dev==6'd2) && !arm_mem_fault}} & ~arm_mem_data) |
  ({32{dev==6'd10}} & ~tile_read[0]) |
  ({32{dev==6'd11}} & ~tile_read[1]) |
  ({32{dev==6'd12}} & ~tile_read[2]) |
  ({32{dev==6'd13}} & ~tile_read[3]) |
  {q012_upper_zero_high,q012_upper_zero_low} |
  ({32{dev==6'd23 || dev==6'd25}} & ~sprite_read) |
  ({32{dev==6'd5 || dev==6'd6}} & ~pal_read) |
  {16'b0,({16{dev==6'd3}} & ~prot_read)} |
  {24'b0,({8{dev==6'd4}} & ~irq_data)} |
  {16'b0,({16{dev==6'd8}} & ~control_read[0])} |
  {16'b0,({16{dev==6'd9}} & ~control_read[1])} |
  {24'b0,({8{dev==6'd26}} & ~ee_read)} |
  ({32{dev==6'd37 && !arm_ram_fault}} & ~arm_ram_data) |
  ({32{dev==6'd38 && !arm_rom_fault}} & ~arm_rom_data) |
  ({32{dev==6'd31 && (!write_req || i750_wr)}} & ~i750_cpu_read) |
  ({32{dev==6'd32}} & ~dvi_ctrl_read) |
  ({32{dev==6'd33}} & ~{24'b0,oki_status}) |
  ({32{dev==6'd36 && gun_selected}} & ~gun_data) |
  ({32{dev==6'd27}} & ~in2) |
  ({32{dev==6'd7}} & ~{28'b0,pal_busy,3'b0});
wire [31:0] q012_response_data = ~q012_response_zeros;
 // Real bus device response mux. Unsupported mapped device returns open bus,
 // and the physical profile must remain disabled until verified.
 always @(posedge clk)begin
 if(reset)begin done<=0;data_rsp<=32'hffffffff;extra_pending<=0;sprite_pending<=0;row_pending<=0;tile_pending<=0;end
 else begin
 done<=0;
 if(req&&!done)case(dev)
 1,2:if(arm_mem_done)begin data_rsp<=q012_response_data;done<=1;end
 10,11,12,13:if(!tile_pending)tile_pending<=1;else begin data_rsp<=q012_response_data;done<=1;tile_pending<=0;end
 14,15,16,17:if(!row_pending)begin if(upper_admit)row_pending<=1;end else if(upper_done)begin data_rsp<=q012_response_data;done<=1;row_pending<=0;end
 23,25:if(!sprite_pending)sprite_pending<=1;else if(!sprite_busy)begin data_rsp<=q012_response_data;done<=1;sprite_pending<=0;end
 18,19,20,21,22,24:if(!extra_pending)begin if(upper_admit)extra_pending<=1;end else if(upper_done)begin data_rsp<=q012_response_data;done<=1;extra_pending<=0;end
 5,6:if(!extra_pending)extra_pending<=1;else if(!pal_busy)begin data_rsp<=q012_response_data;done<=1;extra_pending<=0;end
 3:if(!extra_pending)extra_pending<=1;else if(prot_done)begin data_rsp<=q012_response_data;done<=1;extra_pending<=0;end
 4:begin data_rsp<=q012_response_data;done<=1;end
 8,9:begin data_rsp<=q012_response_data;done<=1;end
 26:begin data_rsp<=q012_response_data;done<=1;end
 37:if(arm_ram_done)begin data_rsp<=q012_response_data;done<=1;end
 38:if(arm_rom_done)begin data_rsp<=q012_response_data;done<=1;end
 31:if(write_req&&!i750_wr)begin data_rsp<=q012_response_data;done<=1;end else if(pb_host_done)begin data_rsp<=q012_response_data;done<=1;end
 32:begin data_rsp<=q012_response_data;done<=1;end
 33:if(!write_req||oki_command_ready)begin data_rsp<=q012_response_data;done<=1;end
 36:begin data_rsp<=q012_response_data;done<=1;end
 27:begin data_rsp<=q012_response_data;done<=1;end
 28:if(!write_req||table_write_ok)begin data_rsp<=q012_response_data;done<=1;end
 7:begin data_rsp<=q012_response_data;done<=1;end
 default:begin data_rsp<=q012_response_data;done<=1;end
 endcase
 end
 end
endmodule

// Isolated candidate: arbitrate a stable render epoch without another 8KB buffer.
// The render caller holds render_request through descriptor collection only.
// CPU DMA has priority until a grant is made; later DMA is retained, not dropped.
// Isolated candidate: arbitrate a stable render epoch without another 8KB buffer.
// The render caller holds render_request through descriptor collection only.
// CPU DMA has priority until a grant is made; later DMA is retained, not dropped.
module dg_pocket_sprite_dma_guard_resource_p006(
 input wire cpu_clk,gfx_clk,reset,render_request,dma_start,store_busy,
 output wire render_grant,dma_fire,busy,output reg pending=0,output wire table_write_ok
);
 (* ASYNC_REG="TRUE" *) reg [1:0] req_sync=0,grant_sync=0;
 reg grant=0;
 assign table_write_ok=!grant&&!reset;
 assign render_grant=grant_sync[1];
 assign dma_fire=!reset&&!store_busy&&!grant&&(pending||dma_start);
 assign busy=store_busy||pending||dma_start;
 always @(posedge cpu_clk)begin
  if(reset)begin req_sync<=0;grant<=0;pending<=0;end
  else begin
   req_sync<={req_sync[0],render_request};
   if(dma_fire)pending<=0;
   else if(dma_start)pending<=1;
   if(grant)begin if(!req_sync[1])grant<=0;end
   else if(req_sync[1]&&!store_busy&&!pending&&!dma_start)grant<=1;
  end
 end
 always @(posedge gfx_clk)if(reset)grant_sync<=0;else grant_sync<={grant_sync[0],grant};
endmodule




// Deliberately no extra gfx clock cycle: update on the same CPU edge as h.
module dg_q017_raster_tile_urgent(
 input wire clk,reset,ce_pixel,input wire [8:0] h,output reg urgent
);
 always @(posedge clk) begin
  if(reset) urgent<=1'b0;
  else if(ce_pixel) begin
   if(h==9'd255) urgent<=1'b1;
   else if(h==9'd441) urgent<=1'b0;
  end
 end
 `ifdef SIMULATION
 // Checks after initial synchronous reset, including any CE stall.
 always @(posedge clk) if(!reset && !$isunknown({h,urgent})) begin
  if(urgent!==(h>=9'd256)) $fatal(1,"Q017 raster urgency changed");
 end
 `endif
endmodule

module dg_lnl_player_active(input wire clk,reset,commit,input wire [31:0] addr,wdata,
 input wire [3:0] sel,output wire [1:0] active);
 // US ROM: 0x1001B9 identifies participants; 0x1001B0 is credited-play
 // mode (set at 0x24720, clear at 0x24710). Attract demo internally
 // joins both players, but mode is zero, so Auto must remain hidden.
 reg [1:0] participants;
 reg human_game;
 assign active=participants & {2{human_game}};
 always @(posedge clk) begin
  if(reset) begin participants<=2'b00;human_game<=0;end
  else if(commit) begin
   if(addr[31:2]==30'h4006e && sel[1]) participants<=wdata[9:8];
   if(addr[31:2]==30'h4006c && sel[0]) human_game<=wdata[0];
  end
 end
endmodule
