// Pocket pin-level source candidate. All platform features not used by
// Dragon Gun are held in safe inactive/Hi-Z states. No MiSTer platform.
// Q196 production top: observational recorders removed.
module dg_pocket_apf_top_resource_p006(
 input wire clk_74a,clk_74b,
 inout wire [7:0] cart_tran_bank2,cart_tran_bank3,cart_tran_bank1,
 output wire cart_tran_bank2_dir,cart_tran_bank3_dir,cart_tran_bank1_dir,
 inout wire [7:4] cart_tran_bank0,output wire cart_tran_bank0_dir,
 inout wire cart_tran_pin30,cart_tran_pin31,
 output wire cart_tran_pin30_dir,cart_tran_pin31_dir,cart_pin30_pwroff_reset,
 input wire port_ir_rx,output wire port_ir_tx,port_ir_rx_disable,
 inout wire port_tran_si,port_tran_so,port_tran_sck,port_tran_sd,
 output wire port_tran_si_dir,port_tran_so_dir,port_tran_sck_dir,port_tran_sd_dir,
 output wire [21:16] cram0_a,cram1_a,
 inout wire [15:0] cram0_dq,cram1_dq,input wire cram0_wait,cram1_wait,
 output wire cram0_clk,cram0_adv_n,cram0_cre,cram0_ce0_n,cram0_ce1_n,
 output wire cram0_oe_n,cram0_we_n,cram0_ub_n,cram0_lb_n,
 output wire cram1_clk,cram1_adv_n,cram1_cre,cram1_ce0_n,cram1_ce1_n,
 output wire cram1_oe_n,cram1_we_n,cram1_ub_n,cram1_lb_n,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,dram_dqm,
 inout wire [15:0] dram_dq,
 output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n,
 output wire [16:0] sram_a,inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 input wire vblank,dbg_rx,user2,
 output wire dbg_tx,user1,
 inout wire aux_sda,bist,output wire aux_scl,vpll_feed,
 output wire [11:0] scal_vid,
 output wire scal_clk,scal_de,scal_skip,scal_vs,scal_hs,
 output wire scal_audmclk,scal_auddac,scal_audlrck,input wire scal_audadc,
 inout wire spi_clk,inout wire [1:0] spi_dio,input wire spi_ss,
 inout wire bridge_1wire
);
 assign cart_tran_bank2=8'bz;assign cart_tran_bank3=8'bz;assign cart_tran_bank1=8'bz;
 assign cart_tran_bank0=4'bz;
 assign cart_tran_bank2_dir=0;assign cart_tran_bank3_dir=0;assign cart_tran_bank1_dir=0;
 assign cart_tran_bank0_dir=1;
 assign cart_tran_pin30=1'bz;assign cart_tran_pin31=1'bz;
 assign cart_tran_pin30_dir=0;assign cart_tran_pin31_dir=0;assign cart_pin30_pwroff_reset=0;
 assign port_ir_tx=0;assign port_ir_rx_disable=1;
 assign port_tran_si=1'bz;assign port_tran_so=1'bz;assign port_tran_sck=1'bz;assign port_tran_sd=1'bz;
 assign port_tran_si_dir=0;assign port_tran_so_dir=0;assign port_tran_sck_dir=0;assign port_tran_sd_dir=0;
 assign dbg_tx=0;assign user1=1'bz;assign aux_sda=1'bz;assign aux_scl=0;assign bist=1'bz;assign vpll_feed=1'bz;

 wire clk_cpu,clk_sys,clk_bank,clk_capture,clk_audio;
 wire hard_reset,cpu_reset,sys_reset,bank_reset,audio_reset,pad_reset;
 dg_pocket_clock_tree clocks(.*);
 wire [31:0] bridge_addr,bridge_wr_data,bridge_rd_data,main_rd_data,aux_rd_data;
 wire bridge_rd,bridge_wr,transport_fault,aux_selected;
 assign bridge_rd_data=aux_selected?aux_rd_data:main_rd_data;
 dg_pocket_apf_spi_phy spi(.clk_74a,.bus_clk(clk_sys),.hard_reset,.bus_reset(sys_reset),.*);
 wire pad_valid,pad_ready;wire [31:0] raw_key1,raw_key2,raw_joy1,raw_joy2;
 dg_pocket_apf_pad_phy pads(.clk(clk_74a),.reset_n(!pad_reset),.pad_1wire(bridge_1wire),
  .pad_valid,.pad_ready,.raw_key1,.raw_key2,.raw_joy1,.raw_joy2,.rx_timed_out(),
  .cont1_key(),.cont2_key(),.cont3_key(),.cont4_key(),.cont1_joy(),.cont2_joy(),.cont3_joy(),.cont4_joy(),
  .cont1_trig(),.cont2_trig(),.cont3_trig(),.cont4_trig(),.mouse_en(),.keyb_en(),.analog_en());

 wire game_ready,boot_ready,assets_loaded,game_reset,cpu_game_reset,load_fault,load_busy,load_request,run_enable;
 wire ingress_fault,in_menu,host_valid,host_ready,host_done,host_error,host_auth_ok;
 wire [2:0] host_op;wire [15:0] host_slot_id;wire [47:0] host_size_bytes;
 wire [31:0] host_byte_offset,host_wdata;
 wire cfg_valid,cfg_ready,cfg_test_mode,region_jp,legacy_region_unused;
 wire flash_disabled;
 wire [3:0] cfg_speed_ui;wire [15:0] cfg_dip_switch;
 wire aux_cmd_valid,aux_cmd_write,aux_cmd_done,aux_complete,aux_complete_done;
 wire [47:0] aux_cmd_size;wire [15:0] aux_cmd_result,aux_complete_result;
 wire aux_restore_hold,aux_fault;
 dg_pocket_apf_bus host(.clk(clk_sys),.reset(sys_reset),.bridge_rd_data(main_rd_data),
  .load_fault(load_fault||transport_fault),.region_jp(legacy_region_unused),.*);
 wire [3:0] p1_dirs,p2_dirs,speed_ui;
 wire [31:0] analog_xy;wire [1:0] fire,bomb,start,coin,pause;
 wire service_coin,test_mode;wire [15:0] dip_switch;
 dg_pocket_apf_controls controls(.pad_clk(clk_74a),.pad_reset,.pad_valid,.pad_ready,
  .cont1_key(raw_key1),.cont2_key(raw_key2),.cont1_joy(raw_joy1),.cont2_joy(raw_joy2),
  .cfg_clk(clk_sys),.cfg_reset(sys_reset),.cpu_clk(clk_cpu),.cpu_cold_reset(cpu_reset),
  .pad_update(),.cfg_update(),.*);

 wire session_begin,session_abort,session_commit,slot_begin,slot_end,in_valid,in_ready,slot_done,load_ready;
 wire [3:0] slot_id;wire [24:0] slot_size_bytes,in_byte_offset;wire [15:0] in_word;
 wire [8:0] loaded_slots;wire unused_auth;
 wire banks_initialized;
 (* ASYNC_REG="TRUE" *) reg [1:0] banks_init_sync;
 always @(posedge clk_sys)if(sys_reset)banks_init_sync<=0;else banks_init_sync<={banks_init_sync[0],banks_initialized};
 // Match actual fitted bridge byte order; the loader must see little-endian halfwords.
 dg_pocket_single_rom_bridge assets(
  .clk(clk_sys),.reset(sys_reset),.load_ready(load_ready&&banks_init_sync[1]),
  .asset_auth_ok(unused_auth),.*);

 wire ioctl_download,ioctl_upload,ioctl_wr,ioctl_rd,manual_save,ioctl_upload_req;
 wire [15:0] ioctl_index,ioctl_dout,ioctl_din;wire [26:0] ioctl_addr;
 wire [7:0] ioctl_upload_index;
 wire nvram_restore_busy,nvram_load_ok,nvram_save_ok,nvram_fault;
 (* ASYNC_REG="TRUE" *) reg [1:0] cpu_game_reset_sync;
 always @(posedge clk_sys)if(sys_reset)cpu_game_reset_sync<=2'b11;
 else cpu_game_reset_sync<={cpu_game_reset_sync[0],cpu_game_reset};
`ifdef DG_P003_NVRAM_RETRY
 dg_pocket_apf_nvram_retry #(.BRIDGE_LITTLE_ENDIAN(0)) nvram(
`else
 dg_pocket_apf_nvram #(.BRIDGE_LITTLE_ENDIAN(0)) nvram(
`endif
  .clk(clk_sys),.reset(sys_reset),.restore_admit(game_reset&&cpu_game_reset_sync[1]),
  .save_admit(boot_ready),.restore_hold(aux_restore_hold),.fault(aux_fault),.*);

 wire native_game_fault;
 wire [3:0] phy_req,phy_write,phy_done,phy_fault,bank_req,bank_write,bank_done,bank_fault,bank_valid;
 wire [99:0] phy_addr,bank_addr;wire [11:0] phy_words,bank_words;
 wire [255:0] phy_wdata,phy_rdata,bank_wdata,bank_rdata;wire [31:0] phy_mask,bank_mask;
 wire video_ce,video_hs,video_vs,video_de,mix_valid;
 wire [23:0] video_rgb,diag_scan_rgb;
 wire diag_scan_strobe,diag_scan_valid,diag_raster_fault,diag_phase_fault;
 wire diag_tile_miss,diag_sprite_miss,diag_cpu_bus,diag_cpu_wait,diag_gfx_req,diag_gfx_done,diag_sprite_fault;
 wire [23:0] diag_gfx_addr;wire [8:0] diag_v;
 wire [7:0] diag_cpu_flags;wire [31:0] diag_cpu_first_addr,diag_cpu_first_data;
 wire signed [15:0] audio_l,audio_r;
 dg_pocket_native_game_top_resource_p006 game(
  .refresh_req(1'b0),.refresh_active(),.paused(),.pause_audio_muted(),
  .soft_reset(!run_enable),.clk(clk_cpu),.gfx_clk(clk_sys),.fast_clk(clk_bank),.clk_capture,
  .cpu_cold_reset(cpu_reset),.cold_reset(sys_reset),.fast_reset(bank_reset),.gfx_pre_cpu(!clk_cpu),
  .profile(2'd1),.japan(1'b0),.cheat_flags(6'd0),.flash_disabled(flash_disabled),.player_active(),
  .begin_rejected(),.asset_commit_ready(),.auth_slots(),
  .ee_dirty(),.h(),.v(diag_v),.gfx_ce(),.hblank(),.vblank(),
  .scan_rgb(diag_scan_rgb),.scan_strobe(diag_scan_strobe),.scan_valid(diag_scan_valid),.scan_px(),.scan_py(),
  .mixed_l(),.mixed_r(),.mixed_gun(),.quiesce(),.cpu_quiesce(),.cpu_idle(),.gfx_idle(),.fault(native_game_fault),
  .video_hb(),.video_vb(),.video_raster_fault(diag_raster_fault),.*);
 dg_pocket_bank_cdc bank_cross(.stage_clk(clk_sys),.stage_reset(sys_reset),
  .bank_clk(clk_bank),.bank_reset,.*);
 dg_pocket_native_banks #(.NARROW_READ_PS0_SRAM(1)) banks(
  .clk(clk_bank),.clk_capture,.pll_locked(!bank_reset),.cold_reset(bank_reset),
  .sdram_rd_lat_sel(2'b10),.initialized(banks_initialized),
  .phy_req(bank_req),.phy_write(bank_write),.phy_valid(bank_valid),.phy_addr(bank_addr),.phy_words(bank_words),
  .phy_wdata(bank_wdata),.phy_mask(bank_mask),.phy_done(bank_done),.phy_fault(bank_fault),.phy_rdata(bank_rdata),.*);
 dg_pocket_apf_video video(.gfx_clk(clk_sys),.cold_reset(sys_reset),.pixel_ce(video_ce),.phase_fault(diag_phase_fault),.*);
 dg_pocket_apf_audio audio(.cpu_clk(clk_cpu),.cpu_cold_reset(cpu_reset),.mclk(clk_audio),
  .audio_cold_reset(audio_reset),.overflow(),.underrun(),.*);
endmodule
