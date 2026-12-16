// GENERATED CANDIDATE; not selected by production QSF.
module dg_pocket_native_game_top_resource_p006 #(parameter [31:0] BUILD_ID=32'h44470734)(
 input wire refresh_req,output wire refresh_active,output wire paused,output wire pause_audio_muted,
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
 input wire [3:0] p1_dirs,p2_dirs,speed_ui,
 input wire [31:0] analog_xy,input wire [1:0] fire,bomb,start,coin,pause,
 input wire service_coin,test_mode,input wire [15:0] dip_switch,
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
,
 output wire video_ce,video_hs,video_vs,video_hb,video_vb,video_de,video_raster_fault,
 output wire [23:0] video_rgb,output wire signed [15:0] audio_l,audio_r
);
// Host-neutral game top: use this instead of MiSTer emu when integrating APF.
// All control tuples must be coherent in CPU domain; APF CDC pending.
 wire [7:0] x1,x2,y1,y2;wire [15:0] port_a,port_b,port_c;wire [31:0] in2;wire pause_button;
 dg_pocket_controls pad(.reset(cpu_cold_reset||cpu_game_reset),.*);
 dg_pocket_native_board_adapter_resource_p006 #(.BUILD_ID(BUILD_ID)) game(.*);
endmodule
