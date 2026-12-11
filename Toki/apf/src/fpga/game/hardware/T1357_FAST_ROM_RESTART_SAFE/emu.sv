// Modified 2026-12-10 by Javier (RndMnkIII): Exports video signals for the Analogizer video path. Analogizer support only; core logic unchanged. See Analogizer.md.
`default_nettype wire
// BAZSET Toki original TAD World ÃƒÆ’Ã‚Â¯Ãƒâ€šÃ‚Â¿Ãƒâ€šÃ‚Â½ T182 PRIVATE MiSTer hardware boot fixture.
// NOT A PLAYABLE GAME OR PUBLIC RELEASE. Diagnostic color only, no game RGB.
// Licensed official MiSTer-devel_Template sys/ and a provenance-retained
// GPLv3 Sorgelig SDRAM controller. No Jotego or JTFRAME HDL.
//
// Integration objective: actual 68000 executes World program-ROM through
// physical SDRAM port2 and coherent 64KiB original work RAM on port0,
// after HPS uploads all 15 original chips via port1.
// Single 60MHz clock for sys, video, and memory, native 6MHz pixel CE.
// Full original PCB timing / SDRAM electrical signoff not yet established.
module toki_pocket_game (
 `include "sys/emu_ports.vh"
 ,output wire [16:0] sram_a, inout wire [15:0] sram_dq, output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
 ,input wire [127:0] pocket_status
 ,input wire pocket_menu_pause
 ,input wire [31:0] pocket_joy1,pocket_joy2
 ,input wire pocket_download,pocket_wr
 ,input wire [26:0] pocket_addr
 ,input wire [7:0] pocket_data
 ,output wire pocket_wait,pocket_ready,pocket_error,pocket_locked,pocket_sysclk
 ,output wire pocket_vidclk,pocket_vidclk90
 ,output reg pocket_pixel_toggle=0
 ,output reg [8:0] pocket_x=0,output reg [8:0] pocket_y=0
 ,output reg [23:0] pocket_rgb=0
 ,output reg pocket_de=0
 // Analogizer export: native raster in clk_sys (pocket_sysclk), native pixel CE.
 ,output wire pocket_ana_ce,pocket_ana_hs,pocket_ana_vs,pocket_ana_hblank,pocket_ana_vblank
 ,output wire [23:0] pocket_ana_rgb
 ,input wire pocket_score_save,pocket_score_pending,pocket_score_restore_valid
 ,input wire [7:0] pocket_score_restore_byte,pocket_score_snapshot_index
 ,output wire [7:0] pocket_score_restore_index,pocket_score_snapshot_byte
 ,output wire pocket_score_snapshot_valid,pocket_score_completed,pocket_score_restored
 ,output wire pocket_score_region_known,pocket_score_japan,pocket_score_failed
 ,input wire [7:0] T895_HOST_AUDIO
 ,input wire [31:0] T896_AUDIO_OBSERVE
);

assign ADC_BUS = 'Z;
assign USER_OUT = '1;
assign {UART_RTS,UART_TXD,UART_DTR} = 3'b000;
assign {SD_SCK,SD_MOSI,SD_CS} = 'Z;
// V3-936 isolated core DDR port, conventional MiSTer rotation buffer range.
assign DDRAM_CLK=clk_sys;
wire [15:0] t946_ddr_addr;
assign DDRAM_ADDR=29'h04800000+{13'd0,t946_ddr_addr};
// T541 use MiSTer's native VGA scandoubler scanline effect input.
// All OSD status uses are AFTER this width-correct declaration.
wire [127:0] status=pocket_status;
// T857 opt-in video probes: no change when OSD status bits default to zero.
wire [3:0] t857_diag_mode=4'd0;
// V3-34 optional diagnostic only. OFF => unchanged authentic T870 audio.
wire [2:0] t871_audio_probe=3'd0;
// T776 player-facing original game audio only; no test-tone bypass.
// Test tone independently confirms that the physical MiSTer FPGA-to-HPS
// output path, HDMI capture/audio volume, and signed PCM handoff work.
// NOT a soundtrack, and impossible to enable accidentally by normal play.
reg [15:0] t871_test_counter=0;
reg t871_tone_phase=0;
always @(posedge clk_sys) begin
 if(loader_reset) begin
  t871_test_counter<=0;
  t871_tone_phase<=0;
 end else if(t871_test_counter==16'd39999) begin
  t871_test_counter<=0;
  t871_tone_phase<=~t871_tone_phase;
 end else t871_test_counter<=t871_test_counter+16'd1;
end
wire signed [15:0] t871_test_tone=
 t871_tone_phase ? 16'sd5500 : -16'sd5500;
wire signed [15:0] t596_audio_selected =
  t871_audio_probe==3'd3 ? t871_test_tone :
  (game_reset||t1041_rollback||t1041_audio_reset||t1041_cache_reset||toki_game_paused||(t980_panel&&(t980_playback!=2'd1||t1019_context_hold))||(!t980_panel&&t933_hold_cpu)) ? 16'sd0 :
  t871_audio_probe==3'd1 ? t264_fm_pcm :
  t871_audio_probe==3'd2 ? t258_oki_pcm :
  t264_complete_mono_pcm;

assign VGA_SL=status[35:34];
assign VGA_F1=1'b0;
assign VGA_SCALER=1'b0;
assign VGA_DISABLE=1'b0;
assign HDMI_FREEZE=1'b0;
assign HDMI_BLACKOUT=1'b0;
assign HDMI_BOB_DEINT=1'b0;
assign AUDIO_S=1'b1; // signed 16b original OKI PCM
// Original mono audio unchanged whenever hardware test is Off.
wire [15:0] t932_audio_pcm;
toki_core_pcm_cdc_T932 #(.W(16)) t932_pcm_boundary(
 .src_clk(clk_sys),.dst_clk(CLK_AUDIO),
 .src_data(t596_audio_selected),.dst_data(t932_audio_pcm));
assign AUDIO_L=t932_audio_pcm;
assign AUDIO_R=t932_audio_pcm; // coherent identical signed mono
assign AUDIO_MIX=2'b00;
assign LED_POWER=2'b00;
assign LED_DISK=2'b00;
assign BUTTONS=2'b00;
// T541: standard BAZSET 4:3 or firmware Full Screen encoding.
 // Native game raster and PCB pixel clock are NOT touched.
assign VIDEO_ARX=(status[33:32]==2'd0)?((t946_full_selected||t946_active_mode!=0)?13'd3:13'd4):13'd0;
assign VIDEO_ARY=(status[33:32]==2'd0)?((t946_full_selected||t946_active_mode!=0)?13'd4:13'd3):13'd0;

// T541 BAZSET original TAD World operator menu: structure is firmware;
// no promise to alter the shared MiSTer OSD colour scheme.
// All status settings on [32..] so MRA hardware DIP [31:16] stays free.
// Only options with actual hardware connections appear as selectable.
// Standard extras still UNDER DEVELOPMENT: CRT content shift, rotation,
// per-core high-score persistence, pause, jukebox, cheats and savestates.
localparam CONF_STR = {
 "Toki (World) - BAZSET;;",
 "P1,Video Settings;",
 "P1O[33:32],Aspect Ratio,Original 4:3,Full Screen;",
 "P1O[35:34],Scandoubler Fx,None,25%,50%,75%;",
 "P1O[56],Refresh,Native PCB 59.63Hz,60.00Hz CRT Compat;",
 "P1O[102:101],CRT Rotation,Off,Clockwise,Counterclockwise,Off;",
 "P1O[113],Rotation Height,240 Lines (Native),Full Height (~50Hz);",
 "P2,CRT Adjust;",
 "P2O[37],CRT Adjust,Off,On;",
 "P2O[42:38],Horizontal Size,0,+1,+2,+3,+4,+5,+6,+7,+8,+9,+10,+11,+12,+13,+14,+15;",
 "P2O[48:43],Horizontal Position,0,+1,+2,+3,+4,+5,+6,+7,+8,+9,+10,+11,+12,+13,+14,+15,+16,+17,+18,+19,+20,+21,+22,+23,+24,+25,+26,+27,+28,+29,+30,+31,-32,-31,-30,-29,-28,-27,-26,-25,-24,-23,-22,-21,-20,-19,-18,-17,-16,-15,-14,-13,-12,-11,-10,-9,-8,-7,-6,-5,-4,-3,-2,-1;",
 "P2O[53:49],Vertical Position,0,+1,+2,+3,+4,+5,+6,+7,+8,+9,+10,+11,+12,+13,+14,+15,-16,-15,-14,-13,-12,-11,-10,-9,-8,-7,-6,-5,-4,-3,-2,-1;",
 "R[68],Save High Scores;",
 "P4,Cheats;",
 "P4O[67:65],Autofire (hold Fire),Off,5 Hz,8 Hz,10 Hz,12 Hz,15 Hz,20 Hz,30 Hz;",
 "P4O[71:69],Always Have Weapon,Off,Normal Shot,Big Balls,Whirler,Flamer,Lava,Three-Way Shot,Off;",
 "P4O[57],Infinite Lives (PCB),Off,On;",
 "P4O[95:93],Starting Level,Original (Stage 1),Stage 2,Stage 3,Stage 4,Stage 5,Stage 6,Original,Original;",
 "P4O[96],Sneakers,Off,On;",
 "P4O[97],Helmet,Off,On;",
 "P4O[76],Invincibility (No Pits),Off,On;",
 "P4O[77],Freeze Stage Timer,Off,On;",
 "P4O[78],Disable Flying Skulls,Off,On;",
 "P5,Arcade Extras;",
 "P5O[81],Early Toki,Off,On;",
 "H0P5O[79],Title Screen,Toki,JuJu Densetsu;",
 "P5O[100],Weight Artwork,Original,Unused Pink;",
 "P5O[104:103],Ice Platform,Original,Alternate A,Alternate B,Original;",
 "P5O[105],Blastums Attacks,Original,Vertical;",
 "P5O[75:72],Victory Animations,Original,Stage Specific,Default,Alternate 1,Alternate 2,Alternate 3,Alternate 4,Alternate 5,Alternate 6,Original,Original,Original,Original,Original,Original,Original;",
 "P5R[82],Open Jukebox;",
 "P5R[115],Cutting Room Floor;",
 "DIP;",
 "R[0],Reset Game;",
 "J1,Fire,Jump,Start 1P,Coin 1,Pause;",
 "jn,A,B,Start,Select,R;",
 "jp,A,B,Start,Select,R;",
 "I,Scores restored,Scores Saved,Score save busy,Score save failed,Invalid score file;",
 "V,T1357"
};

wire clk_sys,clk_sdram_fwd,clk_dq_capture_T865,pll_locked;
toki_pll60_T182 clkgen (
 .refclk(CLK_50M),.rst(1'b0),
 .outclk_0(clk_sys),.outclk_1(clk_sdram_fwd),.outclk_2(clk_dq_capture_T865),.outclk_3(pocket_vidclk),.outclk_4(pocket_vidclk90),.locked(pll_locked)
);
assign CLK_VIDEO=clk_sys;
wire [1:0] buttons;
wire [10:0] ps2_key;
wire [31:0] joystick_0,joystick_1;
wire ioctl_download,ioctl_wr,ioctl_wait;
wire hs_upload,hs_rd,hs_upload_req;wire [7:0] hs_din;
wire t942_info_req;wire [7:0] t942_info;
wire [26:0] ioctl_addr_w;
wire [15:0] ioctl_index_w;
wire [7:0] ioctl_dout;
wire forced_scandoubler;
wire direct_video;
assign buttons=0; assign ps2_key=0;
assign joystick_0=pocket_joy1; assign joystick_1=pocket_joy2;
assign ioctl_download=pocket_download; assign ioctl_wr=pocket_wr;
assign ioctl_addr_w=pocket_addr; assign ioctl_dout=pocket_data;
assign ioctl_index_w=0; wire sram_near_full; assign pocket_wait=ioctl_wait|sram_near_full;
assign hs_upload=0; assign hs_rd=0;
assign forced_scandoubler=0; assign direct_video=0;
assign pocket_sysclk=clk_sys; assign pocket_locked=pll_locked;
assign pocket_ready=rom_ready && t1218_region_known && t246_sound_ready && t258_oki_ready && t232_char_ready && !pocket_error;
assign pocket_error=rom_error || t246_sound_error || t258_oki_error || t232_char_error || (rom_ready&&!t1218_region_known);

wire [24:0] ioctl_addr=ioctl_addr_w[24:0];
wire [7:0] ioctl_index=ioctl_index_w[7:0];
wire loader_reset=RESET | ~pll_locked;
// T450 isolated original World 68000/sprite reset routing candidate:
// keep the *exact* original reset conditions, but sample only this one
// qualifier flipflop pipeline instead of distributing direct HPS
// ioctl_download/status combinational control to all game registers.
// Assert on next sysclock; release only after 3 fully clear sysclocks.
// This is NOT yet accepted by Quartus timing or real MiSTer hardware.
wire t1060_port1_active;
wire t1005_score_write_inflight=(hs_phys_req!=hs_phys_ack)&&(hs_phys_wrl||hs_phys_wrh)&&
 (hs_phys_addr>=24'h40000)&&(hs_phys_addr<=24'h47fff) ||
 (t1060_port1_active&&(t977_wrl1||t977_wrh1)&&
 (t977_addr1>=24'h40000)&&(t977_addr1<=24'h47fff));
wire t1005_score_reset_hold=game_reset&&t1005_score_write_inflight;
wire t450_raw_game_reset =
   t1006_restore_recovery_reset | t1005_score_reset_hold | loader_reset | !t246_sound_ready | !t258_oki_ready | !t232_char_ready | status[0] | buttons[1] |
   (ioctl_download && ioctl_index==8'd0) | ~rom_ready | rom_error;
(* preserve *) reg [2:0] t450_reset_release = 3'b111;
always @(posedge clk_sys) begin
 if (t450_raw_game_reset) t450_reset_release <= 3'b111;
 else t450_reset_release <= {t450_reset_release[1:0],1'b0};
end
wire game_reset=t450_reset_release[2];
// Two independent cheat toggles. Sneakers grants jump boost and shoe item.
// The original item display slot prioritizes helmet when both are enabled.
wire [1:0] t937_powerup=status[97]?2'd1:(status[96]?2'd2:2'd0);
reg t950_vertical_blastums=0;
always @(posedge clk_sys)if(game_reset)t950_vertical_blastums<=status[105];

(* preserve, dont_merge *) reg [2:0] t930_release_program=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_program <= 3'b111;
 else t930_release_program <= {t930_release_program[1:0],1'b0};
end
wire t930_reset_program=t930_release_program[2];
(* preserve, dont_merge *) reg [2:0] t930_release_cpu=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_cpu <= 3'b111;
 else t930_release_cpu <= {t930_release_cpu[1:0],1'b0};
end
wire t930_reset_cpu=t930_release_cpu[2];
(* preserve, dont_merge *) reg [2:0] t930_release_scores=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_scores <= 3'b111;
 else t930_release_scores <= {t930_release_scores[1:0],1'b0};
end
wire t930_reset_scores=t930_release_scores[2];
(* preserve, dont_merge *) reg [2:0] t930_release_score_transaction=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_score_transaction <= 3'b111;
 else t930_release_score_transaction <= {t930_release_score_transaction[1:0],1'b0};
end
wire t930_reset_score_transaction=t930_release_score_transaction[2];
(* preserve, dont_merge *) reg [2:0] t930_release_gfx_mux=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_gfx_mux <= 3'b111;
 else t930_release_gfx_mux <= {t930_release_gfx_mux[1:0],1'b0};
end
wire t930_reset_gfx_mux=t930_release_gfx_mux[2];
(* preserve, dont_merge *) reg [2:0] t930_release_gfx_fetch=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_gfx_fetch <= 3'b111;
 else t930_release_gfx_fetch <= {t930_release_gfx_fetch[1:0],1'b0};
end
wire t930_reset_gfx_fetch=t930_release_gfx_fetch[2];
(* preserve, dont_merge *) reg [2:0] t930_release_z80=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_z80 <= 3'b111;
 else t930_release_z80 <= {t930_release_z80[1:0],1'b0};
end
wire t930_reset_z80=t930_release_z80[2];
(* preserve, dont_merge *) reg [2:0] t930_release_oki=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_oki <= 3'b111;
 else t930_release_oki <= {t930_release_oki[1:0],1'b0};
end
wire t930_reset_oki=t930_release_oki[2];
(* preserve, dont_merge *) reg [2:0] t930_release_fm=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_fm <= 3'b111;
 else t930_release_fm <= {t930_release_fm[1:0],1'b0};
end
wire t930_reset_fm=t930_release_fm[2];
(* preserve, dont_merge *) reg [2:0] t930_release_sprite_control=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_sprite_control <= 3'b111;
 else t930_release_sprite_control <= {t930_release_sprite_control[1:0],1'b0};
end
wire t930_reset_sprite_control=t930_release_sprite_control[2];
(* preserve, dont_merge *) reg [2:0] t930_release_sprite_scan=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_sprite_scan <= 3'b111;
 else t930_release_sprite_scan <= {t930_release_sprite_scan[1:0],1'b0};
end
wire t930_reset_sprite_scan=t930_release_sprite_scan[2];
(* preserve, dont_merge *) reg [2:0] t930_release_sprite_list=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_sprite_list <= 3'b111;
 else t930_release_sprite_list <= {t930_release_sprite_list[1:0],1'b0};
end
wire t930_reset_sprite_list=t930_release_sprite_list[2];
(* preserve, dont_merge *) reg [2:0] t930_release_sprite_prefetch=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_sprite_prefetch <= 3'b111;
 else t930_release_sprite_prefetch <= {t930_release_sprite_prefetch[1:0],1'b0};
end
wire t930_reset_sprite_prefetch=t930_release_sprite_prefetch[2];
(* preserve, dont_merge *) reg [2:0] t930_release_sprite_cache=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_sprite_cache <= 3'b111;
 else t930_release_sprite_cache <= {t930_release_sprite_cache[1:0],1'b0};
end
wire t930_reset_sprite_cache=t930_release_sprite_cache[2];
(* preserve, dont_merge *) reg [2:0] t930_release_sprite_render=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_sprite_render <= 3'b111;
 else t930_release_sprite_render <= {t930_release_sprite_render[1:0],1'b0};
end
wire t930_reset_sprite_render=t930_release_sprite_render[2];
(* preserve, dont_merge *) reg [2:0] t930_release_video=3'b111;
always @(posedge clk_sys) begin
 if(t450_raw_game_reset) t930_release_video <= 3'b111;
 else t930_release_video <= {t930_release_video[1:0],1'b0};
end
wire t930_reset_video=t930_release_video[2];
// V3-40 MiSTer Set-2 PS/2 keys, as an independent backup to
// gamepad remapping. [10] toggles once per event; [9] is pressed;
// [8:0] is the original extended/set-2 scancode. 5=coin, 1=start,
// 2=player2 start, 9=service. Do not intercept framework OSD keys.
reg v3_40_ps2_toggle=0;
reg v3_49_up=0,v3_49_down=0,v3_49_left=0,v3_49_right=0;
reg v3_49_jump=0,v3_49_fire=0;
reg v3_40_coin_key=0,v3_40_start1_key=0;
reg v3_40_start2_key=0,v3_40_service_key=0;
always @(posedge clk_sys) begin
 if(loader_reset)begin
  v3_40_ps2_toggle<=ps2_key[10]; // discard stale pre-reset HPS event
  v3_49_up<=0;v3_49_down<=0;v3_49_left<=0;v3_49_right<=0;
  v3_49_jump<=0;v3_49_fire<=0;
  v3_40_coin_key<=0;v3_40_start1_key<=0;
  v3_40_start2_key<=0;v3_40_service_key<=0;
 end else if(ps2_key[10] != v3_40_ps2_toggle) begin
  v3_40_ps2_toggle<=ps2_key[10];
  case(ps2_key[8:0])
    9'h02e:v3_40_coin_key<=ps2_key[9]; // keyboard 5
    9'h016:v3_40_start1_key<=ps2_key[9]; // keyboard 1
    9'h01e:v3_40_start2_key<=ps2_key[9]; // keyboard 2
    9'h046:v3_40_service_key<=ps2_key[9]; // keyboard 9
    9'h175:v3_49_up<=ps2_key[9]; // E0 Up
    9'h172:v3_49_down<=ps2_key[9]; // E0 Down
    9'h16b:v3_49_left<=ps2_key[9]; // E0 Left
    9'h174:v3_49_right<=ps2_key[9]; // E0 Right
    9'h01a:v3_49_jump<=ps2_key[9]; // Z
    9'h022:v3_49_fire<=ps2_key[9]; // X
    default:;
  endcase
 end
end
wire v3_40_coin1=joystick_0[7] | v3_40_coin_key;
wire v3_40_coin2=joystick_1[7];
wire v3_40_start1=joystick_0[6] | v3_40_start1_key;
wire v3_40_start2=joystick_1[6] | v3_40_start2_key;
// Operator service credit is keyboard-only, never an ordinary controller button.
wire v3_40_service=v3_40_service_key;
wire t975_user_pause,t975_pause_toggle;
wire toki_game_paused=t975_user_pause||pocket_menu_pause;
toki_manual_pause_T975 manual_pause(.clk(clk_sys),.reset(game_reset),.allow(rom_ready&&!t933_hold_cpu&&!t933_owned),.ps2_key(ps2_key),.joy(joystick_0[8]||joystick_1[8]),.menu(1'b0),.paused(t975_user_pause),.toggle(t975_pause_toggle));

// Original MAME World active-low inputs, 8-way and two buttons.
// J1 named buttons use bits4/5, Start bit6 on this private menu.
// Coin bookkeeping is through the unfinished Seibu sound CPU.
// PCB button 1 (bit4) fires; button 2 (bit5) jumps. Keep Z Jump, X Fire.
wire t919_fire1,t919_fire2;
toki_player_autofire_T919 af1(.clk(clk_sys),.reset(game_reset),.rate(status[67:65]),.held(joystick_0[4]|v3_49_fire),.fire(t919_fire1));
toki_player_autofire_T919 af2(.clk(clk_sys),.reset(game_reset),.rate(status[67:65]),.held(joystick_1[4]),.fire(t919_fire2));
wire [5:0] p1 = {joystick_0[5]|v3_49_jump,t919_fire1,
                 joystick_0[0]|v3_49_right,joystick_0[1]|v3_49_left,
                 joystick_0[2]|v3_49_down,joystick_0[3]|v3_49_up};
wire [5:0] p2 = {joystick_1[5],t919_fire2,
                 joystick_1[0],joystick_1[1],
                 joystick_1[2],joystick_1[3]};
wire [15:0] inputs=t933_hold_cpu?16'hffff:{2'b11,~p2,2'b11,~p1};
wire [15:0] system_inputs={
 8'hff,3'b111,~(v3_40_start2&&!t933_hold_cpu),~(v3_40_start1&&!t933_hold_cpu),~(v3_40_service&&!t933_hold_cpu),2'b11};
reg [15:0] dsw=16'hffdf;
// T578 real original 1989 TAD WORLD factory operator DIP 0x0300 Lives:
// 0x0000 = "Infinite (Cheat)" per exact original MAME driver.
// Off/default = pass actual HPS original 16-bit DSW byte-for-byte.
// On = only override CPU-facing Lives[9:8]; HPS DIP storage unchanged.
// Local high scores are unrestricted, including this DIP override.
wire [15:0] t578_CPU_dsw=status[57] ?
 ((dsw & 16'hfcff)) : dsw;

always @(posedge clk_sys) begin
 if(loader_reset) dsw<=16'hffdf;
 else if(ioctl_wr && ioctl_index==8'd254) begin
   if(ioctl_addr==25'd0) dsw[7:0]<=ioctl_dout;
   if(ioctl_addr==25'd1) dsw[15:8]<=ioctl_dout;
 end
end

// The HPS stream is all original World ROMs + zero-init work RAM.
// This ROM is a PRIVATE local .bin; no copyrighted data in the FPGA.
wire rom_ready,rom_error,rom_loading;
wire [31:0] accepted_bytes,retired_words;
wire [24:1] dl_addr1;
wire [15:0] dl_din1;
wire dl_wrl1,dl_wrh1,dl_req1;
wire sdram_ack1;
// V3-628: mirror retired HPS upload words into the existing immutable audio/text BRAMs.
// This excludes the SDRAM READ path, preserves the same external write handshake,
// and does not embed any ROM data or allocate a duplicate ROM cache.
// Drain prior physical/mirror writes before resetting immutable caches.
wire t1357_rom_admit;
wire v3_628_cache_reset=loader_reset || t1357_rom_admit;
wire v3_628_upload_valid=dl_wrl1 && dl_wrh1 && (dl_req1==sdram_ack1);
// Original program region, established from retired physical upload words.
// Fail closed for unqualified ROM overlays and score files.
wire t1218_region_known,t1218_japan;
wire t1218_world=t1218_region_known&&!t1218_japan;
// Only World ROMs have the alternate title patch. Hide the no-op on Japan
// and before a ROM has been identified. Preserve saved status[79].
wire [15:0] t1296_menu_mask={15'd0,!t1218_world};
toki_region_detect_T1218 t1218_region(.clk(clk_sys),.reset(loader_reset),
 .new_rom(t1357_rom_admit),.upload_valid(v3_628_upload_valid),
 .upload_addr(dl_addr1),.upload_data(dl_din1),.known(t1218_region_known),.japan(t1218_japan));


toki_world_hps_rom_loader_T175 #(.ROM_BYTES(2949632)) loader (
 .clk(clk_sys),.reset(loader_reset),
 .ioctl_download(ioctl_download),.ioctl_wr(ioctl_wr),
 .ioctl_addr(ioctl_addr),.ioctl_dout(ioctl_dout),
 .ioctl_index(ioctl_index),.ioctl_wait(ioctl_wait),
 .ram_addr(dl_addr1),.ram_din(dl_din1),
 .ram_wrl(dl_wrl1),.ram_wrh(dl_wrh1),.ram_req(dl_req1),
 .ram_ack(sdram_ack1),.rom_ready(rom_ready),
 .rom_error(rom_error),.loading(rom_loading),
 .accepted_bytes(accepted_bytes),.retired_words(retired_words),.stream_admit(t1357_rom_admit)
);

// Original 68000 ROM fetch port2. Never read until HPS load completes.
wire ext_rom_req,ext_rom_accept,ext_rom_response_valid;
wire [19:0] ext_rom_addr;
wire [15:0] ext_rom_word;
wire [24:1] phy_addr2;
wire phy_req2,phy_ack2;
wire [15:0] phy_dout2;
wire [31:0] rom_reads_started,rom_reads_completed;
wire rom_fetch_invalid,rom_fetch_pending;
toki_world_program_sdram_port2_T179 program_rom2 (
 .clk_sys(clk_sys),.reset(t930_reset_program),.rom_ready(rom_ready),
 .ext_rom_request(ext_rom_req),.ext_rom_word_addr(ext_rom_addr),
 .ext_rom_accept(ext_rom_accept),
 .ext_rom_response_valid(ext_rom_response_valid),
 .ext_rom_response_data(ext_rom_word),
 .phy_addr2(phy_addr2),.phy_req2(phy_req2),
 .phy_ack2(phy_ack2),.phy_dout2(phy_dout2),
 .pending(rom_fetch_pending),.invalid_request(rom_fetch_invalid),
 .accepted_reads(rom_reads_started),
 .completed_reads(rom_reads_completed)
);

// Original World work RAM uses physically acknowledged SDRAM port0,
// no 64KiB internal shadow RAM, no fake early DTACK.
wire [24:1] phy_addr0,phy_addr3;
wire [15:0] phy_din0,phy_dout0;
wire phy_wrh0,phy_wrl0,phy_req0,phy_ack0;
wire [3:0] phy_len3;
wire phy_req3;
wire [31:0] real_ram_started,real_ram_completed;
wire [31:0] real_ram_reads,real_ram_writes;
wire real_ram_dtack_n;
wire [31:0] ext_rom_starts,ext_rom_completes;
wire ext_rom_dtack_n;
wire [8:0] cpu_h,cpu_v,bg_x,bg_y,fg_x,fg_y;
wire cpu_video_active;
wire [15:0] vram_dummy;
wire [18:1] rom_word_addr_unused;
wire [23:1] cpu_address;
wire [15:0] cpu_write_data;
wire cpu_write_commit,cpu_bus_active,cpu_read_cycle,cpu_halted_n;
wire [15:0] irq_vblanks,irq_acks;
wire irq_pending;
wire [7:0] sound_write_data;
wire sound_write_strobe,tile_dma_write_strobe,sprite_dma_write_strobe;
wire bg_opaque_base,flip_screen;
wire v3_15_native_vblank_irq;
toki_cpu_soc_v3_15 #(.ENABLE_VBLANK_IRQ(1)) cpu (
 .native_vblank_irq(v3_15_native_vblank_irq),
 .pause_request(hs_pause||t1006_restore_recovery_reset||t1005_score_write_inflight||t933_hold_cpu||toki_game_paused),.pause_quiesced(hs_quiesced),.cheat_weapon(t1218_region_known?status[71:69]:0),.start_level(t1218_region_known?status[95:93]:0),.victory_style(t1218_region_known?status[75:72]:0),.sneaker_jump(t1218_region_known?status[96]:0),.permanent_powerup(t1218_region_known?t937_powerup:0),.invincible(t1218_region_known?status[76]:0),.freeze_timer(t1218_region_known?status[77]:0),.no_skulls(t1218_region_known?status[78]:0),.artwork_japan(t1218_japan),.title_japan(t1218_world?status[79]:0),.early_intro(t1218_world?status[81]:0),.early_player(t1218_region_known?status[81]:0),.early_hud(t1218_region_known?status[81]:0),.pink_weights(t1218_region_known?status[100]:0),.ice_artwork(t1218_region_known?status[104:103]:0),.vertical_blastums(t1218_region_known?t950_vertical_blastums:0),
 .clk_sys(clk_sys),.reset(t930_reset_cpu),
 .rom_data(16'hffff),.rom_word_address(rom_word_addr_unused),
 .dsw(t578_CPU_dsw),.inputs(inputs),.system_inputs(system_inputs),
 .sound_read_data(t246_main_sound_data),.sound_write_data(sound_write_data),
 .sound_write_strobe(sound_write_strobe),
 .tile_dma_write_strobe(tile_dma_write_strobe),
 .sprite_dma_write_strobe(sprite_dma_write_strobe),
 .video_ram_word(15'd0),.video_ram_data(vram_dummy),
 .bg_x(bg_x),.bg_y(bg_y),.fg_x(fg_x),.fg_y(fg_y),
 .bg_opaque_base(bg_opaque_base),.flip_screen(flip_screen),
 .h_count(cpu_h),.v_count(cpu_v),.active_video(cpu_video_active),
 .cpu_address(cpu_address),.cpu_write_data(cpu_write_data),
 .cpu_write_commit(cpu_write_commit),
 .cpu_bus_active(cpu_bus_active),.cpu_read_cycle(cpu_read_cycle),
 .cpu_halted_n(cpu_halted_n),
 .irq_vblank_events(irq_vblanks),.irq_ack_events(irq_acks),
 .irq1_pending(irq_pending),
 .ext_rom_request(ext_rom_req),.ext_rom_word_addr(ext_rom_addr),
 .ext_rom_accept(ext_rom_accept),
 .ext_rom_response_valid(ext_rom_response_valid),
 .ext_rom_response_data(ext_rom_word),
 .ext_rom_starts(ext_rom_starts),.ext_rom_completes(ext_rom_completes),
 .ext_rom_dtack_n(ext_rom_dtack_n),
 .phy_addr0(phy_addr0),.phy_wrl0(phy_wrl0),.phy_wrh0(phy_wrh0),
 .phy_din0(phy_din0),.phy_req0(phy_req0),.phy_ack0(phy_ack0),
 .phy_dout0(phy_dout0),
 .phy_mem_request(1'b0),.phy_mem_write(1'b0),
 .phy_mem_address(20'd0),.phy_mem_length(5'd0),
 .phy_mem_accept(),.phy_mem_beat_valid(),
 .phy_mem_beat_data(),.phy_mem_beat_last(),
 .phy_mem_beat_ready(1'b1),
 .phy_addr3(phy_addr3),.phy_len3(phy_len3),.phy_req3(phy_req3),
 .phy_ack3(phy_ack3),
 .phy_burst_valid(burst_valid),.phy_burst_owner(burst_owner),
 .phy_burst_data(burst_dout),
 .real_ram_started(real_ram_started),
 .real_ram_completed(real_ram_completed),
 .real_ram_reads(real_ram_reads),
 .real_ram_writes(real_ram_writes),
 .real_ram_dtack_n(real_ram_dtack_n)
);

// All ports connect to ONE original MISTer physical SDRAM.
// PORT0: 68000 work RAM. PORT1: HPS all-chip ROM image download.
// PORT2: genuine 68000 program-ROM word reads.
// PORT3: reserved for upcoming original tile/OAM/Seibu sample
// burst arbitration (not attached in this first CPU bring-up).
wire [15:0] burst_dout;
wire burst_valid,burst_owner;
wire phy_ack3=1'b0;

// T977: the physical SDRAM controller is reset only by PLL loss.
// Logical CPU, program-cache and host-loader resets must not toggle
// the controller's physical request or replace any in-flight payload.
wire [24:1] t977_addr0,t977_addr1,t977_addr2;
wire [15:0] t977_din0,t977_din1,t977_dout0,t977_dout1,t977_dout2;
wire t977_wrl0,t977_wrh0,t977_wrl1,t977_wrh1;
wire t977_req0,t977_req1,t977_req2,t977_ack0,t977_ack1,t977_ack2;
wire t977_retired0,t977_retired_hi0,t977_retired_lo0;
wire [24:1] t977_retired_addr0;
wire [15:0] t977_retired_data0;
toki_sdram_toggle_epoch_T977 t977_workram_epoch(
 .clk(clk_sys),.phy_reset(~pll_locked),.logical_reset(t930_reset_cpu),
 .client_req(phy_req0),.client_addr(phy_addr0),.client_data(phy_din0),.client_hi(phy_wrh0),.client_lo(phy_wrl0),
 .client_ack(phy_ack0),.client_dout(phy_dout0),
 .phy_req(t977_req0),.phy_addr(t977_addr0),.phy_data(t977_din0),.phy_hi(t977_wrh0),.phy_lo(t977_wrl0),.phy_ack(t977_ack0),.phy_dout(t977_dout0),
 .active(),.discarded(),.retired(t977_retired0),.retired_addr(t977_retired_addr0),.retired_data(t977_retired_data0),.retired_hi(t977_retired_hi0),.retired_lo(t977_retired_lo0));
toki_sdram_toggle_epoch_T977 t977_loader_epoch(
 .clk(clk_sys),.phy_reset(~pll_locked),.logical_reset(loader_reset),
 .client_req(hs_phys_req),.client_addr(hs_phys_addr),.client_data(hs_phys_din),.client_hi(hs_phys_wrh),.client_lo(hs_phys_wrl),
 .client_ack(hs_phys_ack),.client_dout(hs_phys_dout),
 .phy_req(t977_req1),.phy_addr(t977_addr1),.phy_data(t977_din1),.phy_hi(t977_wrh1),.phy_lo(t977_wrl1),.phy_ack(t977_ack1),.phy_dout(t977_dout1),
 .active(t1060_port1_active),.discarded(),.retired(),.retired_addr(),.retired_data(),.retired_hi(),.retired_lo());
toki_sdram_toggle_epoch_T977 t977_program_epoch(
 .clk(clk_sys),.phy_reset(~pll_locked),.logical_reset(t930_reset_program),
 .client_req(phy_req2),.client_addr(phy_addr2),.client_data(16'd0),.client_hi(1'b0),.client_lo(1'b0),
 .client_ack(phy_ack2),.client_dout(phy_dout2),
 .phy_req(t977_req2),.phy_addr(t977_addr2),.phy_data(),.phy_hi(),.phy_lo(),.phy_ack(t977_ack2),.phy_dout(t977_dout2),
 .active(),.discarded(),.retired(),.retired_addr(),.retired_data(),.retired_hi(),.retired_lo());
sdram #(.LINEAR_MAP(1'b1),.CTRL_CLK_HZ(60_000_000),
        .RT_PRIORITY(1'b0),.FAIR_ARBITRATION(1'b1),
        .CALIBRATE_READS(1'b0)) dram (
 .SDRAM_DQ(SDRAM_DQ),.SDRAM_A(SDRAM_A),
 .SDRAM_DQML(SDRAM_DQML),.SDRAM_DQMH(SDRAM_DQMH),
 .SDRAM_BA(SDRAM_BA),.SDRAM_nCS(SDRAM_nCS),
 .SDRAM_nWE(SDRAM_nWE),.SDRAM_nRAS(SDRAM_nRAS),
 .SDRAM_nCAS(SDRAM_nCAS),.SDRAM_CLK(SDRAM_CLK),
 .SDRAM_CKE(SDRAM_CKE),
 .init(~pll_locked),.clk(clk_sys),.clk_fwd(clk_sdram_fwd),
  .clk_input_capture_T265(clk_dq_capture_T865),
 .addr0(t977_addr0),.din0(t977_din0),.dout0(t977_dout0),
 .wrl0(t977_wrl0),.wrh0(t977_wrh0),
 .req0(t977_req0),.ack0(t977_ack0),
 .addr1(t977_addr1),.din1(t977_din1),.dout1(t977_dout1),
 .wrl1(t977_wrl1),.wrh1(t977_wrh1),
 .req1(t977_req1),.ack1(t977_ack1),
 .addr2(t977_addr2),.din2(16'd0),.dout2(t977_dout2),
 .wrl2(1'b0),.wrh2(1'b0),.len2(4'd1),
 .req2(t977_req2),.ack2(t977_ack2),
 .addr3(t232_phy_addr3),.len3(t232_phy_len3),
 .req3(t232_phy_req3),.ack3(t232_phy_ack3),
 .burst_dout(burst_dout),.burst_dout_valid(burst_valid),
 .burst_owner(burst_owner)
);


// T920: highscore memory access shares port1, preserving loader-owned ACK.
// Guards observed passively from actual committed 68000 RAM writes.
wire hs_pause,hs_quiesced,hs_save_start,hs_restore_start;
wire hs_req,hs_write,hs_accept,hs_read_valid,hs_write_done,hs_busy,hs_done_save,hs_done_restore,hs_blocked,hs_timeout;
wire [19:0] hs_addr;wire [15:0] hs_wdata,hs_rdata;wire [1:0] hs_mask;
wire [7:0] hs_idx,hs_restore_byte,hs_upload_idx,hs_snap_byte;
wire hs_snap_valid,hs_file_valid,hs_transport_done,hs_pending,hs_issued_waiting,hs_save_authorized,hs_restore_preflight_retry;
wire t942_bad_file,t942_denied;
wire hs_admission_failure;
wire t943_delayed,t943_failure,t943_bad_notice;
wire [24:1] hs_phys_addr;
wire [15:0] hs_phys_din,hs_phys_dout;
wire hs_phys_wrl,hs_phys_wrh,hs_phys_req,hs_phys_ack;

wire hs_rom_download=ioctl_download && ioctl_index==0;
wire hs_restore_partial_failure,t1006_restore_suppressed,t1006_restore_recovery_reset;

toki_score_restore_recovery_T1006 score_restore_recovery(.clk(clk_sys),.loader_reset(loader_reset),
 .rom_download(hs_rom_download),.user_reset(status[0]||buttons[1]),.partial_failure(hs_restore_partial_failure),
 .restore_suppressed(t1006_restore_suppressed),.recovery_reset(t1006_restore_recovery_reset));
toki_world_hiscore_manager_T920 hs_manager(
 .clk(clk_sys),.reset(t930_reset_scores),.rom_ready(rom_ready&&t1218_region_known),.japan(t1218_japan),.cheat(1'b0),
 .save_button(pocket_score_save),.file_valid(hs_file_valid&&!t1006_restore_suppressed),.host_busy(ioctl_download||pocket_score_pending||t933_block_score),
 .restore_host_busy(ioctl_download||pocket_score_pending||t933_block_score),
 .cpu_ack(phy_ack0),.cpu_addr(phy_addr0),.cpu_data(phy_din0),.cpu_hi(phy_wrh0),.cpu_lo(phy_wrl0),
 .quiesced(hs_quiesced),.busy(hs_busy),.done_save(hs_done_save),.done_restore(hs_done_restore),
 .failed(hs_blocked||hs_timeout),.restore_preflight_retry(hs_restore_preflight_retry),.pause(hs_pause),.start_save(hs_save_start),.start_restore(hs_restore_start),
 .save_authorized(hs_save_authorized),.score_tainted(),.admission_failure(hs_admission_failure)
);
toki_world_hiscore_transaction_T581 #(.TIMEOUT_CLOCKS(4096)) hs_transaction(
 .clk_sys(clk_sys),.reset(t930_reset_score_transaction),.rom_ready(rom_ready&&t1218_region_known),.japan(t1218_japan),.game_at_safe_point(hs_quiesced),
 .cheat_active(1'b0),.start_save(hs_save_start),.start_restore(hs_restore_start),.abort(hs_rom_download),
 .request_valid(hs_req),.request_write(hs_write),.request_phys_word(hs_addr),
 .request_write_data(hs_wdata),.request_write_mask(hs_mask),.request_accept(hs_accept),
 .read_response_valid(hs_read_valid),.read_response_word(hs_rdata),.write_response_done(hs_write_done),
 .record_index(hs_idx),.restore_record_byte(hs_restore_byte),.restore_source_valid(hs_file_valid&&!ioctl_download),.restore_preflight_retry(hs_restore_preflight_retry),.upload_read_index(hs_upload_idx),
 .upload_read_byte(hs_snap_byte),.upload_snapshot_valid(hs_snap_valid),.busy(hs_busy),
 .done_save(hs_done_save),.done_restore(hs_done_restore),.blocked(hs_blocked),.timeout_error(hs_timeout),.restore_partial_failure(hs_restore_partial_failure),.completed_bytes()
);

assign hs_restore_byte=pocket_score_restore_byte;
assign hs_file_valid=pocket_score_restore_valid;
assign pocket_score_restore_index=hs_idx;
assign hs_upload_idx=pocket_score_snapshot_index;
assign pocket_score_snapshot_byte=hs_snap_byte;
assign pocket_score_snapshot_valid=hs_snap_valid;
assign pocket_score_completed=hs_done_save&&hs_save_authorized;
assign pocket_score_restored=hs_done_restore;
assign pocket_score_region_known=t1218_region_known;
assign pocket_score_japan=t1218_japan;
assign pocket_score_failed=hs_blocked||hs_timeout||hs_admission_failure;
assign hs_din=0;assign hs_upload_req=0;assign hs_transport_done=0;assign hs_pending=pocket_score_pending;assign hs_issued_waiting=0;
assign t942_bad_file=0;assign t942_denied=0;assign t943_delayed=0;assign t943_failure=0;assign t943_bad_notice=0;
assign t942_info_req=0;assign t942_info=0;

toki_world_port1_hiscore_arbiter_T588 hs_arbiter(
 .clk_sys(clk_sys),.reset(loader_reset),.rom_ready(rom_ready),.original_cpu_bus_quiesced(hs_quiesced),
 .ioctl_download(hs_rom_download),.cheat_active(1'b0),
 .loader_addr(dl_addr1),.loader_din(dl_din1),.loader_wrl(dl_wrl1),.loader_wrh(dl_wrh1),.loader_req(dl_req1),.loader_ack(sdram_ack1),
 .highscore_req_valid(hs_req),.highscore_req_write(hs_write),.highscore_req_word_addr(hs_addr),
 .highscore_req_write_data(hs_wdata),.highscore_req_write_mask(hs_mask),.highscore_req_accept(hs_accept),
 .highscore_read_valid(hs_read_valid),.highscore_read_data(hs_rdata),.highscore_write_done(hs_write_done),
 .phys_addr1(hs_phys_addr),.phys_din1(hs_phys_din),.phys_wrl1(hs_phys_wrl),.phys_wrh1(hs_phys_wrh),
 .phys_req1(hs_phys_req),.phys_ack1(hs_phys_ack),.phys_dout1(hs_phys_dout),
 .rom_completed(),.highscore_completed(),.highscore_denied()
);

// T232 REAL ORIGINAL MAME WORLD RGB EXPERIMENT: T182 raster ÃƒÆ’Ã‚Â¯Ãƒâ€šÃ‚Â¿Ãƒâ€šÃ‚Â½ no gameplay graphics.
// Original raster model 390x258 at 6MHz; HS/VS pulse positions
// provisional and NOT signed off against a physical TAD PCB.
reg [3:0] pixphase=0;
wire t946_full_selected,t961_refresh_commit;
wire t961_want_full=status[113]&&(status[102:101]==1||status[102:101]==2);

always @(posedge clk_sys) begin
 if(~pll_locked) pixphase<=0;
 else if(t961_refresh_commit)pixphase<=4'd1;
 else if(pixphase<4'd9) pixphase<=pixphase+4'd1;
 else pixphase<=0;
end
// T573 original PCB 1:1 refresh is the DEFAULT. This is literally the
// original modulo-ten CE bit path in that mode, with game/audio/ROM clocks
// unchanged. 6MHz/(390*258) = 59.6302921884 frames/s.
//
// OPTIONAL CRT 60.000Hz compatibility: 60MHz sys CLK_VIDEO with fractional
// 32-bit phase accumulator at 6,037,200 pixel CE pulses/second.
// 390*258*60=6,037,200. Native game VBlank will run 0.62% faster ONLY
// when selected; this deliberately sacrifices exact PCB event timing
// for CRT hold/Direct Video compatibility. No unadvertised speed change.
// 32'd432159609 = round(2^32 * 6037200 / 60000000), error <0.00001Hz.
// We use a full 33-bit adder so CE bit32 pulses 1 sysclk per 6.0372MHz tick.
// T893: port Rainbow Islands TVQA982/TVQA1040 Direct Video line lock.
// Native modulo-ten CE is already phase-stable. Only the optional
// fractional 60 Hz CE needs a line-boundary phase restart in DV.
// Preserve all other clock paths and the original 390x258 geometry.
wire [8:0] h,v;
// Native VBlank begins at v240, inside a rotated 240-line picture.
// Commit all output geometry/refresh settings at frame start when rotating.
wire t948_rotate_timing=status[102:101]==1||status[102:101]==2||t946_active_mode!=0||t946_full_selected;
wire t948_frame_boundary=h==0&&v==0;
reg t573_refresh60_latched=1'b0;
reg [32:0] t573_pix_acc=33'd0;
wire t893_dv_line_end=direct_video && t573_refresh60_latched &&
                     t573_pix_acc[32] && (h==9'd389);
always @(posedge clk_sys)begin
 if(!pll_locked) t573_pix_acc<=33'd0;
 else if(t961_refresh_commit||t893_dv_line_end) t573_pix_acc<=33'd432159609;
 else t573_pix_acc<={1'b0,t573_pix_acc[31:0]}+33'd432159609;
end
reg t573_vblank_prev=1'b0;
wire t544_native_ce=t573_refresh60_latched ? t573_pix_acc[32] : (pixphase==4'd0);
assign t961_refresh_commit=!t946_full_selected&&t544_native_ce&&h==389&&v==257&&(status[56]!=t573_refresh60_latched);
wire t961_permit_full=t961_want_full&&(status[56]==t573_refresh60_latched);

// Commit only on VBlank entrance with current active native pixel CE.
// Avoids tearing a visible source line when switching 59.63 <->60.
always @(posedge clk_sys)begin
 if(!pll_locked)begin
  t573_refresh60_latched<=1'b0;
  t573_vblank_prev<=1'b0;
 end else if(t544_native_ce)begin
  t573_vblank_prev<=vblank;
  if(t961_refresh_commit)t573_refresh60_latched<=status[56];
 end
end
reg t544_crt_on=1'b0;
wire t544_rd_ce;
// Native game output CE follows CRT content geometry only.
assign CE_PIXEL=t544_crt_on ? t544_rd_ce : t544_native_ce;
wire video_de,hblank,vblank;
toki_raster_counters diag_scan (
 .clk(clk_sys),.reset(~pll_locked),.ce_pixel(t544_native_ce),
 .h_count(h),.v_count(v),.active_video(video_de),
 .hblank(hblank),.vblank(vblank),
 .start_line(),.start_frame()
);
wire t544_native_de=video_de;
wire t544_native_hs=~(h>=9'd301 && h<9'd331);
wire t544_native_vs=~(v>=9'd247 && v<9'd250);


// T232 original 68000-owned physical videoRAM, World char, BG/FG game RGB.
// Video cache is read-only and entirely populated from real physical SDRAM;
// no fake CPU RAM shadow and NO copyrighted ROM embedded in this RBF.
wire [24:1] t232_phy_addr3,tx_char_addr,tx_vram_addr,tx_gfx_addr;
wire [3:0] t232_phy_len3,tx_char_len,tx_vram_len,tx_gfx_len;
wire t232_phy_req3,t232_phy_ack3;
wire tx_char_req,tx_char_ack,tx_char_valid,tx_char_owner;
wire tx_vram_req,tx_vram_ack,tx_vram_valid,tx_vram_owner;
wire tx_gfx_req,tx_gfx_ack,tx_gfx_valid,tx_gfx_owner;
wire [15:0] tx_char_data,tx_vram_data,tx_gfx_data;
wire [31:0] tx_char_grants,tx_vram_grants,tx_gfx_grants;
wire [31:0] tx_bus_completed,tx_foreign;
wire tx_bus_error;
wire [14:0] t232_vram_display_word;
// T973 independent original CPU tile/sprite DMA commands.
// Dedicated synchronous sprite read port eliminates the redundant OAM copy.
wire t314_rgb_vram_busy;
wire [9:0] t314_oam_read_index;
wire [15:0] t314_oam_display_word;
wire [63:0] t1097_oam_wide;
wire t314_oam_valid,t314_oam_error,t973_tile_error;
wire [31:0] t973_sprite_copies,t314_oam_acks;
wire [15:0] t314_oam_copies=t973_sprite_copies[15:0];

wire [15:0] t232_vram_display_data,t232_char_halfaddr;
wire [7:0] t232_char_lo,t232_char_hi;
wire t232_vram_frame_ready,t232_vram_busy,t232_vram_error;
wire t232_char_ready,t232_char_busy,t232_char_error;
wire [31:0] t232_frame_copies,t232_vram_words,t232_vram_foreign;
wire [31:0] t232_char_words,t232_char_bursts;
wire t232_gfx_request,t232_gfx_ready,t232_gfx_reply,t232_gfx_invalid,t232_gfx_error;
wire [2:0] t232_gfx_owner_request;
wire [19:0] t232_gfx_byte_address;
wire [15:0] t232_gfx_response_word;
wire [7:0] t232_gfx_response_byte;
wire [31:0] t232_gfx_started,t232_gfx_completed,t232_gfx_foreign;
wire [11:0] t232_game_xbgr;
wire t232_line_valid;
wire [31:0] t232_lines,t232_overruns,t232_deadline_misses,t232_rom_reads,t232_vram_reads;
// T575 true CPU/SDRAM/RGB line starts use ORIGINAL game raster CE.
 // CE_PIXEL is the post CRT-Adjust DAC read CE and changes with H-size.
 // Output-only CRT geometry must NEVER alter World game tile/VRAM
 // scanline fetch. Keeps game native exactly the same with CRT On/Off.
 wire t232_line_start=t544_native_ce && (h==9'd0);
// Publish completed snapshots late in vertical blank, before next visible row.
wire t232_frame_copy_start=t232_line_start && (v==9'd250);
// V3-745 experimental logical raster phase: CPU IRQ and snapshot freeze at logical VBL.
// Keep physical publication at line 240, after final visible row.
wire t918_logical_vblank=t232_line_start && (v==9'd238);
assign v3_15_native_vblank_irq=t918_logical_vblank;
// Observe physical retired writes even if a CPU reset discards their reply.
wire v3_13_store=t977_retired0 && (t977_retired_hi0||t977_retired_lo0) &&
 (t977_retired_addr0>=24'h046c00) && (t977_retired_addr0<=24'h047fff);
toki_world_split_dma_T973 video_dma(
 .clk_sys(clk_sys),.reset(loader_reset),.rom_ready(rom_ready),
 .tile_trigger(tile_dma_write_strobe),.sprite_trigger(sprite_dma_write_strobe),
 .publish_start(t232_frame_copy_start),
 .store_valid(v3_13_store),.store_offset(13'(t977_retired_addr0-24'h046c00)),
 .store_data(t977_retired_data0),.store_hi(t977_retired_hi0),.store_lo(t977_retired_lo0),
 .tile_word(t232_vram_display_word),.sprite_word(t314_oam_read_index),
 .tile_data(t232_vram_display_data),.sprite_data(t314_oam_display_word),.sprite_wide_data(t1097_oam_wide),
 .tile_valid(t232_vram_frame_ready),.sprite_valid(t314_oam_valid),.busy(t232_vram_busy),
 .tile_error(t973_tile_error),.sprite_error(t314_oam_error),
 .tile_copies(t232_frame_copies),.sprite_copies(t973_sprite_copies),
 .tile_words(t232_vram_words),.sprite_words(t314_oam_acks));
assign t232_vram_error=t973_tile_error||t314_oam_error;
assign t232_vram_foreign=32'd0;
// Mirror consumes retired CPU stores, not physical burst-read port.
assign tx_vram_addr=24'd0;
assign tx_vram_len=4'd8;
assign tx_vram_req=1'b0;
toki_world_char_rom_cache_T229 text_rom_cache(
 .clk_sys(clk_sys),.reset(v3_628_cache_reset),.upload_valid(v3_628_upload_valid),.upload_addr(dl_addr1),.upload_data(dl_din1),.rom_ready(rom_ready),
 .text_half_byte_addr(t232_char_halfaddr),
 .text_lower_byte(t232_char_lo),.text_upper_byte(t232_char_hi),
 .ready(t232_char_ready),.busy(t232_char_busy),
 .error(t232_char_error),
 .downloaded_words(t232_char_words),
 .completed_bursts(t232_char_bursts),
 .phy_addr3(tx_char_addr),.phy_len3(tx_char_len),
 .phy_req3(tx_char_req),.phy_ack3(tx_char_ack),
 .phy_burst_valid(tx_char_valid),.phy_burst_owner(tx_char_owner),
 .phy_burst_data(tx_char_data)
);
// T314 real original World BG+FG sprite ROM share the physical
// original HPS 15chip World SDRAM port3. No synthetic sprite ROM.
wire t314_phys_gfx_valid,t314_phys_gfx_ready,t314_phys_gfx_reply;
wire [2:0] t314_phys_gfx_owner;
wire [19:0] t314_phys_gfx_addr;
wire [15:0] t314_phys_gfx_word;
wire t314_sprite_gfx_req,t314_sprite_gfx_ready,t314_sprite_gfx_reply;
wire [19:0] t314_sprite_gfx_addr;
wire [15:0] t314_sprite_gfx_word;
wire t314_gfx_mux_error;
wire [31:0] t314_rgb_gfx_acks,t314_sprite_gfx_acks,t314_gfx_acks;
toki_world_rgb_sprite_gfx_port3_mux_T306 physical_world_gfx_clients(
 .clk_sys(clk_sys),.reset(t930_reset_gfx_mux),
 .rgb_request_valid(t232_gfx_request),
 .rgb_request_ready(t232_gfx_ready),
 .rgb_request_owner(t232_gfx_owner_request),
 .rgb_request_byte_addr(t232_gfx_byte_address),
 .rgb_response_valid(t232_gfx_reply),
 .rgb_response_word(t232_gfx_response_word),
 .sprite_request_valid(t314_sprite_gfx_req),
 .sprite_request_ready(t314_sprite_gfx_ready),
 .sprite_request_byte_addr(t314_sprite_gfx_addr),
 .sprite_response_valid(t314_sprite_gfx_reply),
 .sprite_response_word(t314_sprite_gfx_word),
 .physical_request_valid(t314_phys_gfx_valid),
 .physical_request_ready(t314_phys_gfx_ready),
 .physical_request_owner(t314_phys_gfx_owner),
 .physical_request_byte_addr(t314_phys_gfx_addr),
 .physical_response_valid(t314_phys_gfx_reply),
 .physical_response_word(t314_phys_gfx_word),
 .protocol_error(t314_gfx_mux_error),
 .rgb_accepted(t314_rgb_gfx_acks),
 .sprite_accepted(t314_sprite_gfx_acks),
 .total_responses(t314_gfx_acks)
);
toki_world_gfx_port3_fetch_T343 graphics_physical_rom(
 .clk_sys(clk_sys),.reset(t930_reset_gfx_fetch),
 .rom_ready(rom_ready),.request_valid(t314_phys_gfx_valid),
 .request_ready(t314_phys_gfx_ready),.request_owner(t314_phys_gfx_owner),
 .request_byte_address(t314_phys_gfx_addr),
 .phy_addr3(tx_gfx_addr),.phy_len3(tx_gfx_len),
 .phy_req3(tx_gfx_req),.phy_ack3(tx_gfx_ack),
 .phy_burst_dout(tx_gfx_data),.phy_burst_valid(tx_gfx_valid),
 .phy_burst_owner(tx_gfx_owner),
 .response_valid(t314_phys_gfx_reply),
 .response_word(t314_phys_gfx_word),
 .response_byte(t232_gfx_response_byte),
 .invalid_request(t232_gfx_invalid),
 .protocol_error(t232_gfx_error),
 .accepted_requests(t232_gfx_started),
 .completed_requests(t232_gfx_completed),
 .ignored_other_owner_beats(t232_gfx_foreign)
);

// T246 original World audio coin CPU / Z80 ROM source. On original
// PCB, coin inputs are read by Seibu Z80 (MAME SEIBU_COIN_INPUTS).
// The second CPU consumes immutable original encrypted 8.m3 and banked
// 7.m7 program stored in the same physical MiSTer SDRAM.
wire [24:1] t246_sound_addr;
wire [3:0] t246_sound_len;
wire t246_sound_req,t246_sound_ack,t246_sound_valid,t246_sound_owner;
wire [15:0] t246_sound_data;
wire t246_sound_ready,t246_sound_busy,t246_sound_error;
wire [31:0] t894_zcrc,t894_ocrc;
wire t894_zpass,t894_zfail,t894_opass,t894_ofail;
wire [31:0] t246_sound_words,t246_sound_bursts;
wire [12:0] t246_z80_enc_addr;
wire [15:0] t246_z80_bank_addr;
wire [7:0] t246_z80_enc_byte,t246_z80_bank_byte;
wire [7:0] t246_main_sound_data;
// T854 V2: original MAME0.289 WORLD SEIBU_COIN_INPUTS 0x4013
// IDLE 00; ONLY two active-high bits: Coin1 bit0, Coin2 bit1.
// Service is handled separately by the main-game input path.
// Top SIX sound-coin input bits are ALWAYS LOW.
wire [7:0] t246_coin_port_active_high={
 6'b000000,(v3_40_coin2&&!t975_user_pause&&!t933_hold_cpu),(v3_40_coin1&&!t975_user_pause&&!t933_hold_cpu)};
wire [15:0] t246_z80_address;
wire [7:0] t246_z80_write_data,t246_seibu_vector;
wire t246_z80_m1,t246_z80_halt_n,t246_z80_int_enabled;
wire t246_z80_irq_n,t246_z80_irq_ack,t246_sound_bank;
wire t246_ce_z80,t246_ce_ym3812,t246_ce_oki_in,t246_ce_oki_sample;
wire t246_ym_read,t246_ym_write,t246_oki_read,t246_oki_write;
wire t246_pending,t246_reply;
wire [15:0] t246_command_acks,t246_fm_acks,t246_spurious_acks;
toki_world_seibu_z80_rom_cache_T244_T985_ctx original_sound_rom(.context_capture(t1019_capture),.context_restore(t1041_restore),.context_reset(t1019_context_reset),
 .toki_step_en(t985_audio_step),
 .clk_sys(clk_sys),.reset(t1041_cache_reset),.upload_valid(v3_628_upload_valid),.upload_addr(dl_addr1),.upload_data(dl_din1),.rom_ready(rom_ready),
 .z80_encrypted_addr(t246_z80_enc_addr),
 .z80_encrypted_data(t246_z80_enc_byte),
 .z80_bank_addr(t246_z80_bank_addr),
 .z80_bank_data(t246_z80_bank_byte),
 .ready(t246_sound_ready),.busy(t246_sound_busy),
 .error(t246_sound_error),
 .words_loaded(t246_sound_words),
 .bursts_loaded(t246_sound_bursts),
 .phy_addr3(t246_sound_addr),.phy_len3(t246_sound_len),
 .phy_req3(t246_sound_req),.phy_ack3(t246_sound_ack),
 .phy_burst_valid(t246_sound_valid),.phy_burst_owner(t246_sound_owner),
 .phy_burst_data(t246_sound_data),.rom_crc_pass(t894_zpass),.rom_crc_fail(t894_zfail),.rom_crc_observed(t894_zcrc)
);

wire t933_hold_cpu,t933_owned,t933_block_score,t933_request,t933_stop;
wire museum_hold,museum_panel,museum_ready,stereo_hold,stereo_block;
wire [3:0] museum_exhibit;wire [23:0] museum_rgb;
assign t933_hold_cpu=stereo_hold||museum_hold;
assign t933_block_score=stereo_block||museum_hold;
wire t1019_context_hold;
wire t1019_capture,t1019_restore,t1019_context_busy,t1019_context_valid,t1019_context_done;
wire t1019_context_reset;
wire t1041_rollback,t1041_audio_reset,t1041_cache_reset,t1041_dirty;
wire t1041_restore=t1019_restore||t1041_rollback;
// Preserve the separately registered audio reset branches. Only the
// rollback edge is suppressed; a one-clock reset pulse is deferred.
wire t1041_deferred_game=t1041_audio_reset&&!game_reset;
wire t1041_z80_reset=(t930_reset_z80||t1041_deferred_game)&&!t1041_rollback;
wire t1041_oki_reset=(t930_reset_oki||t1041_deferred_game)&&!t1041_rollback;
wire t1041_fm_reset=(t930_reset_fm||t1041_deferred_game)&&!t1041_rollback;
toki_audio_reset_rollback_T1037 audio_reset_rollback(
 .clk(clk_sys),.game_reset(game_reset),.cache_reset(v3_628_cache_reset),
 .request(t933_request),.normal_restore(t1019_restore),
 .context_valid(t1019_context_valid),.context_busy(t1019_context_busy),
 .rollback(t1041_rollback),.audio_reset(t1041_audio_reset),.cache_reset_out(t1041_cache_reset),
 .context_reset(t1019_context_reset),.dirty(t1041_dirty));
wire t933_busy,t933_wr;wire [7:0] t933_command,t933_data;wire [2:0] t933_index;
wire t980_panel,t980_play,t980_stop,t980_muted,t980_overlay;
wire [5:0] t980_track,t980_now;
wire [2:0] t980_focus;
wire [1:0] t980_playback;
wire [7:0] t980_rom_command;
wire [23:0] t980_rgb;
wire [15:0] t980_joy=joystick_0|joystick_1;
wire [15:0] t980_ui_joy={10'd0,(t980_joy[4]|v3_49_fire),(t980_joy[5]|v3_49_jump),(t980_joy[3]|v3_49_up),(t980_joy[2]|v3_49_down),(t980_joy[1]|v3_49_left),(t980_joy[0]|v3_49_right)};
// True native sound phase hold, including Z80/OPL2/OKI and ROM read pipelines.
// Freeze quiet browsing too, but only after the main CPU is quiescent.
wire t985_pause_intent=hs_quiesced&&((t980_panel&&t980_playback!=2'd1)||t975_user_pause||t1019_context_hold||museum_hold);
wire t985_audio_step=!t1041_rollback&&(t1041_audio_reset||t1041_cache_reset||!(t985_pause_intent&&!t933_busy&&!t933_request&&!t246_pending));
// A frozen score upload awaiting HPS is independent of the audio session.
// Keep active host transactions, score CPU ownership and manual pause excluded.
wire t980_available=rom_ready&&!t933_hold_cpu&&!t975_user_pause&&!t975_pause_toggle&&!hs_pause&&!hs_busy&&!hs_upload&&!ioctl_download&&!status[68];
toki_museum_control_T1138 museum_control(.clk(clk_sys),.reset(game_reset),.open_button(status[115]),
 .available(museum_ready&&!stereo_hold&&!t980_panel&&!status[82]&&!t975_user_pause&&!t975_pause_toggle&&!hs_pause&&!hs_busy&&!hs_upload&&!ioctl_download&&!status[68]),
 .quiesced(hs_quiesced),.controls_clear(!( |t980_ui_joy)&&!v3_40_start1&&!v3_40_start2&&!v3_40_coin1&&!v3_40_coin2&&!v3_40_service),
 .joy(t980_ui_joy[5:0]),.hold(museum_hold),.panel(museum_panel),.exhibit(museum_exhibit));
bazset_toki_stereo_controller_T980 #(.NAV_COOLDOWN(1500000)) stereo_control(
 .clk(clk_sys),.reset(game_reset),.open_button(status[82]),.available(t980_available),.joy(t980_ui_joy),
 .panel_active(t980_panel),.track(t980_track),.playing_track(t980_now),.focus(t980_focus),.playback(t980_playback),
 .play_pulse(t980_play),.stop_pulse(t980_stop),.play_command(t980_rom_command),.pause_muted(t980_muted));
toki_stereo_session_T1015 stereo_session(
 .clk(clk_sys),.reset(game_reset),.panel(t980_panel),.quiesced(hs_quiesced),.busy(t933_busy),
 .play(t980_play),.stop(t980_stop),.selected(t980_rom_command),
 .controls_clear(!( |t980_ui_joy)&&!v3_40_start1&&!v3_40_start2&&!v3_40_coin1&&!v3_40_coin2&&!v3_40_service),.sound_pending(t246_pending),
 .context_busy(t1019_context_busy),.context_valid(t1019_context_valid),.context_done(t1019_context_done),
 .hold_cpu(stereo_hold),.owned(t933_owned),.block_score(stereo_block),.context_hold(t1019_context_hold),
 .request(t933_request),.stop_command(t933_stop),.command(t933_command),.capture(t1019_capture),.restore(t1019_restore));
toki_jukebox_bridge_T923 jukebox_bridge(.clk(clk_sys),.reset(game_reset),.owned(t933_owned),
 .request(t933_request),.stop(t933_stop),.command(t933_command),.game_strobe(sound_write_strobe),
 .game_index(cpu_address[3:1]),.game_data(sound_write_data),.strobe(t933_wr),.index(t933_index),.data(t933_data),.busy(t933_busy));
toki_seibu_audio_irq_soc_T985_ctx original_seibu_sound_cpu(.context_capture(t1019_capture),.context_restore(t1041_restore),.context_reset(t1019_context_reset),.context_busy(t1019_context_busy),.context_valid(t1019_context_valid),.context_done(t1019_context_done),
 .toki_step_en(t985_audio_step),
 .clk_sys(clk_sys),.reset(t1041_z80_reset),
 .main_write_strobe(t933_wr),
 .main_word_index(t933_index),
 .main_write_byte(t933_data),
 .main_read_index(cpu_address[3:1]),
 .main_read_byte(t246_main_sound_data),
 .fm_irq_level(~t264_fm_irq_n),
 .encrypted_rom_data(t246_z80_enc_byte),
 .bank_rom_data(t246_z80_bank_byte),
 .encrypted_rom_addr(t246_z80_enc_addr),
 .bank_rom_addr(t246_z80_bank_addr),
 .ym3812_status(t274_fm_mame_status),.oki_status(t258_oki_status),
 .coin_status(t246_coin_port_active_high),
 .z80_address(t246_z80_address),
 .z80_write_data(t246_z80_write_data),
 .z80_m1(t246_z80_m1),.z80_halt_n(t246_z80_halt_n),
 .z80_interrupt_enabled(t246_z80_int_enabled),
 .z80_irq_n(t246_z80_irq_n),.z80_irq_ack_active(t246_z80_irq_ack),
 .z80_im0_vector(t246_seibu_vector),
 .sound_bank_select(t246_sound_bank),
 .ce_z80(t246_ce_z80),.ce_ym3812(t246_ce_ym3812),
 .ce_oki_input(t246_ce_oki_in),.ce_oki_sample(t246_ce_oki_sample),
 .ym3812_read(t246_ym_read),.ym3812_write(t246_ym_write),
 .oki_read(t246_oki_read),.oki_write(t246_oki_write),
 .command_pending(t246_pending),.reply_pending(t246_reply),
 .command_irq_acks(t246_command_acks),
 .fm_irq_acks(t246_fm_acks),
 .spurious_irq_acks(t246_spurious_acks)
);

// Authentic World 9.m1 sample bytes from original MAME HPS SDRAM
// shared fifth physical port3 client, original 4voice OKIM6295.
// Z80 output 0x6000 write and read status connected; MiSTer audio
// signed 16bit mono. YM3812 FM deliberately still absent.
wire [24:1] t258_oki_addr;
wire [3:0] t258_oki_len;
wire t258_oki_req,t258_oki_ack,t258_oki_valid,t258_oki_owner;
wire [15:0] t258_oki_data;
wire t258_oki_ready,t258_oki_error,t258_oki_pcm_valid;
wire signed [15:0] t258_oki_pcm;
wire [7:0] t258_oki_status;
wire [3:0] t258_oki_busy,t258_oki_data_valid;
wire [31:0] t258_oki_words,t258_oki_bursts,t258_skipped_sample_ticks;
toki_world_oki_pcm_sound_T259_T985_ctx original_mame_oki_sound(.sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),.sram_near_full(sram_near_full),.context_capture(t1019_capture),.context_restore(t1041_restore),.context_reset(t1019_context_reset),
 .toki_step_en(t985_audio_step),
 .clk_sys(clk_sys),.reset(t1041_cache_reset),.upload_valid(v3_628_upload_valid),.upload_addr(dl_addr1),.upload_data(dl_din1),.rom_ready(rom_ready),
 .game_reset(t1041_oki_reset),.ce_oki_sample(t246_ce_oki_sample),
 .z80_oki_write(t246_oki_write),.z80_oki_data(t246_z80_write_data),
 .status(t258_oki_status),.pcm16(t258_oki_pcm),
 .pcm_valid(t258_oki_pcm_valid),.voice_busy(t258_oki_busy),
 .rom_cache_ready(t258_oki_ready),.rom_cache_error(t258_oki_error),
 .current_data_valid(t258_oki_data_valid),
 .rom_cache_words(t258_oki_words),.rom_cache_bursts(t258_oki_bursts),
 .phy_addr3(t258_oki_addr),.phy_len3(t258_oki_len),
 .phy_req3(t258_oki_req),.phy_ack3(t258_oki_ack),
 .phy_burst_valid(t258_oki_valid),.phy_burst_owner(t258_oki_owner),
 .phy_burst_data(t258_oki_data),
 .rom_crc_pass(t894_opass),.rom_crc_fail(t894_ofail),.rom_crc_observed(t894_ocrc),
 .skipped_unsafe_sample_ticks(t258_skipped_sample_ticks)
);


// Authentic original 1989 TAD Toki YM3812 (OPL2) FM sound path:
// Greg Taylor independent LGPL3 FPGA OPL2 from upstream pinned commit,
// NOT JTFRAME/Jotego. This matches 0x4008/0x4009 Z80 register port,
// YM3812 timer status and Seibu RST10 interrupt pending.
wire [7:0] t264_fm_status;
wire t264_fm_irq_n,t264_fm_sample_valid;
wire signed [15:0] t264_fm_pcm;
wire signed [15:0] t264_complete_mono_pcm;
wire t264_mix_peak_clip;
opl2_fpga_T985_ctx original_tad_world_YM3812(.context_capture(t1019_capture),.context_restore(t1041_restore),.context_reset(t1019_context_reset),
 .toki_step_en(t985_audio_step),
 .clk(clk_sys),.clk_host(clk_sys),.clk_dac(clk_sys),
 .ic_n(~t1041_fm_reset),
 .cs_n(~(t246_ym_read|t246_ym_write)),
 .rd_n(~t246_ym_read),.wr_n(~t246_ym_write),
 .address(t246_z80_address[0]),
 .din(t246_z80_write_data),
 .dout(t264_fm_status),
 .sample_valid(t264_fm_sample_valid),.sample(t264_fm_pcm),
 .led(),.irq_n(t264_fm_irq_n)
);
// Original MAME toki.cpp routes BOTH FM/OKI mono with 1.0 gains.
// Final FPGA analogue/OSD mix phase matching requires MAME WAV oracle.
// T274 real original MAME YM3812 status 0x06 lower fixed bits.
wire [7:0] t274_fm_mame_status;
toki_world_ym3812_status_read_T273_ctx original_YM3812_Status_MAME_Fix(.context_capture(t1019_capture),.context_restore(t1041_restore),.context_reset(t1019_context_reset),
 .independent_opl2_status(t264_fm_status),
 .mame_ym3812_status(t274_fm_mame_status)
);

toki_world_opl2_oki_mono_mixer_T264_ctx original_sound_mix(.context_capture(t1019_capture),.context_restore(t1041_restore),.context_reset(t1019_context_reset),
 .fm_pcm(t264_fm_pcm),.oki_pcm(t258_oki_pcm),
 .mixed_pcm(t264_complete_mono_pcm),.peak_clip(t264_mix_peak_clip));

toki_world_game_sound_oki_video_port3_arbiter_T256 video_sound_phy_multiplexer(
 .clk_sys(clk_sys),.reset(~pll_locked),
 .client_reset({t930_reset_gfx_fetch,loader_reset,v3_628_cache_reset,v3_628_cache_reset,v3_628_cache_reset}),
 .char_addr(tx_char_addr),.char_len(tx_char_len),
 .char_req(tx_char_req),.char_ack(tx_char_ack),
 .char_valid(tx_char_valid),.char_owner(tx_char_owner),
 .char_data(tx_char_data),
 .sound_addr(t246_sound_addr),.sound_len(t246_sound_len),
 .sound_req(t246_sound_req),.sound_ack(t246_sound_ack),
 .sound_valid(t246_sound_valid),.sound_owner(t246_sound_owner),
 .sound_data(t246_sound_data),
 .oki_addr(t258_oki_addr),.oki_len(t258_oki_len),
 .oki_req(t258_oki_req),.oki_ack(t258_oki_ack),
 .oki_valid(t258_oki_valid),.oki_owner(t258_oki_owner),
 .oki_data(t258_oki_data),
 .vram_addr(tx_vram_addr),.vram_len(tx_vram_len),
 .vram_req(tx_vram_req),.vram_ack(tx_vram_ack),
 .vram_valid(tx_vram_valid),.vram_owner(tx_vram_owner),
 .vram_data(tx_vram_data),
 .gfx_addr(tx_gfx_addr),.gfx_len(tx_gfx_len),
 .gfx_req(tx_gfx_req),.gfx_ack(tx_gfx_ack),
 .gfx_valid(tx_gfx_valid),.gfx_owner(tx_gfx_owner),
 .gfx_data(tx_gfx_data),
 .phy_addr3(t232_phy_addr3),.phy_len3(t232_phy_len3),
 .phy_req3(t232_phy_req3),.phy_ack3(t232_phy_ack3),
 .phy_burst_valid(burst_valid),.phy_burst_owner(burst_owner),
 .phy_burst_dout(burst_dout),
 .char_grants(tx_char_grants),.sound_grants(),.oki_grants(),
 .video_grants(tx_vram_grants),
 .graphics_grants(tx_gfx_grants),
 .completed_requests(tx_bus_completed),.foreign_beats(tx_foreign),
 .error(tx_bus_error)
);
// T314 authentic original MAME 1989 World sprite VBlank pipeline:
 // (1) original CPU 1024-word OAM T303, (2) T311 descending index,
 // (3) T312 physical owner3 ROM tile row, (4) MAME T294 pen layer,
 // (5) T305 original BG/FG/sprite/text native 12bit palette priority.
wire t314_sprite_scan_start,t314_sprite_prefetch_start,t314_sprite_render_start;
wire [8:0] t314_sprite_target_line,t314_scanner_line;
wire t314_scanner_valid,t314_scanner_busy,t314_scanner_done,t314_scanner_error;
wire [9:0] t314_sprite_oam_index;
// V3-86 actual whole-system Toki bug: connect the native T318
// address from the sprite-OAM scanner to the READ port of T360
// dual-bank native sprite OAM. T873 mistakenly left it floating.
// This changes NO sprite data, palette, ordering or MAME ROM.
assign t314_oam_read_index=t314_sprite_oam_index;

wire [7:0] t314_scanner_sprite_index;
wire [15:0] t314_sprite_w0,t314_sprite_w1,t314_sprite_w2,t314_sprite_w3;
wire [31:0] t314_scanner_clocks;
wire [15:0] t314_scanner_copies,t314_scanner_rejected;
wire t314_prefetch_busy,t314_prefetch_done,t314_prefetch_error;
wire [8:0] t314_prefetch_row_index,t314_render_row_index;
wire [8:0] t314_render_row_line;
wire t314_row_ready,t314_row_valid;
wire [8:0] t314_row_line,t314_row_hits,t314_row_drops,t314_row_order_errors;
wire [8:0] t314_row_count;
wire [15:0] t314_row_w0,t314_row_w1,t314_row_w2,t314_row_w3;
wire t314_cache_clear,t314_cache_fill,t314_cache_pixel_valid;
wire [7:0] t314_cache_fill_slot,t314_cache_read_slot;
wire [1:0] t314_cache_fill_select;
wire [15:0] t314_cache_fill_word;
wire [3:0] t314_cache_read_x,t314_cache_pixel;
wire [15:0] t1104_group_pens;
wire [15:0] t314_cache_fill_count,t314_cache_invalid;
wire [31:0] t314_sprite_rom_prefetched,t314_sprite_rom_cycles;
wire t314_sprite_present,t314_sprite_render_busy,t314_sprite_render_done;
wire t314_sprite_rejected;
wire [3:0] t314_sprite_pixel,t314_sprite_palette;
wire [7:0] t314_sprite_display_x;wire [8:0] t314_sprite_processed;
wire [8:0] t314_sprite_display_y;
wire [19:0] t314_sprite_rom_unused;
wire [11:0] t314_sprite_draw_clocks;
wire [12:0] t314_sprite_writes;
wire [15:0] t314_sprite_clear_drops;
wire [31:0] t314_sprite_ready_lines,t314_sprite_deadlines,
            t314_sprite_source_errors,t314_sprite_max_clocks;
wire [15:0] t314_sprite_current_clocks;
wire t314_sprite_prep_busy;
toki_world_sprite_native_line_controller_T331 original_world_sprite_line_controller(
 .clk_sys(clk_sys),.reset(t930_reset_sprite_control),
 .line_start(t232_line_start),.scan_v(v),
 .oam_frame_valid(t314_oam_valid),
 .row_scanner_done(t314_scanner_done),
 .row_scanner_error(t314_scanner_error),
 .rom_prefetch_done(t314_prefetch_done),
 .rom_prefetch_error(t314_prefetch_error || t314_gfx_mux_error),
 .sprite_render_done(t314_sprite_render_done),
 .row_scanner_start(t314_sprite_scan_start),
 .rom_prefetch_start(t314_sprite_prefetch_start),
 .sprite_render_start(t314_sprite_render_start),
 .sprite_target_line(t314_sprite_target_line),
 .prep_busy(t314_sprite_prep_busy),
 .sprite_prepared_lines(t314_sprite_ready_lines),
 .sprite_deadline_misses(t314_sprite_deadlines),
 .sprite_source_errors(t314_sprite_source_errors),
 .max_line_prep_clocks(t314_sprite_max_clocks),
 .current_line_clocks(t314_sprite_current_clocks)
);
toki_world_oam_sdram_row_scanner_T318 #(.WIDE_OAM(1)) mame_world_256_sprite_descriptors(
 .clk_sys(clk_sys),.reset(t930_reset_sprite_scan),
 .scan_start(t314_sprite_scan_start),
 .target_line(t314_sprite_target_line),
 .oam_frame_valid(t314_oam_valid),
 .oam_display_index(t314_sprite_oam_index),
 .oam_display_word(t314_oam_display_word),.oam_display_wide(t1097_oam_wide),
 .descriptor_valid(t314_scanner_valid),
 .descriptor_index(t314_scanner_sprite_index),
 .descriptor_line(t314_scanner_line),
 .descriptor_word0(t314_sprite_w0),
 .descriptor_word1(t314_sprite_w1),
 .descriptor_word2(t314_sprite_w2),
 .descriptor_word3(t314_sprite_w3),
 .busy(t314_scanner_busy),.done(t314_scanner_done),
 .scan_clocks(t314_scanner_clocks),
 .completed_scans(t314_scanner_copies),
 .rejected_scans(t314_scanner_rejected),
 .error(t314_scanner_error)
);
wire [7:0] t1151_cache_ahead;
wire [8:0] t1151_prefetch_ahead;
toki_sprite_row_list_T294 #(.MAX_SPRITES(256),.SYNC_STORAGE(1)) mame_world_sprite_row_list(
 .read_ahead_index((t314_prefetch_busy||t314_sprite_prefetch_start)?t1151_prefetch_ahead:t314_sprite_render_start?9'd0:{1'b0,t1151_cache_ahead}),
 .clk_sys(clk_sys),.reset(t930_reset_sprite_list),
 .descriptor_valid(t314_scanner_valid),
 .descriptor_index(t314_scanner_sprite_index),
 .descriptor_target_line(t314_scanner_line),
 .screen_flip(flip_screen),
 .descriptor_word0(t314_sprite_w0),
 .descriptor_word1(t314_sprite_w1),
 .descriptor_word2(t314_sprite_w2),
 .descriptor_word3(t314_sprite_w3),
 .row_ready(t314_row_ready),.row_line(t314_row_line),
 .row_count(t314_row_count),.detected_hits(t314_row_hits),
 .dropped_hits(t314_row_drops),.order_errors(t314_row_order_errors),
 .read_line(t314_prefetch_busy ? t314_sprite_target_line :
                                t314_render_row_line),
 .read_index(t314_prefetch_busy ? t314_prefetch_row_index :
                                 t314_render_row_index),
 .read_valid(t314_row_valid),
 .read_sprite_index(),
 .read_word0(t314_row_w0),.read_word1(t314_row_w1),
 .read_word2(t314_row_w2),.read_word3(t314_row_w3)
);
toki_world_sprite_rom_prefetch_T312 original_World_sprite_HPS_row_prefetch(
 .clk_sys(clk_sys),.reset(t930_reset_sprite_prefetch),
 .start(t314_sprite_prefetch_start),
 .target_line(t314_sprite_target_line),
 .screen_flip(flip_screen),.row_ready(t314_row_ready),
 .row_line(t314_row_line),.row_count(t314_row_count),
 .row_read_index(t314_prefetch_row_index),.row_ahead_index(t1151_prefetch_ahead),
 .row_read_valid(t314_row_valid),
 .row_word0(t314_row_w0),.row_word1(t314_row_w1),
 .row_word2(t314_row_w2),.row_word3(t314_row_w3),
 .clear_row_cache(t314_cache_clear),
 .cache_fill_valid(t314_cache_fill),
 .cache_fill_slot(t314_cache_fill_slot),
 .cache_fill_word_select(t314_cache_fill_select),
 .cache_fill_word(t314_cache_fill_word),
 .sprite_gfx_req_valid(t314_sprite_gfx_req),
 .sprite_gfx_req_ready(t314_sprite_gfx_ready),
 .sprite_gfx_req_byte_addr(t314_sprite_gfx_addr),
 .sprite_gfx_reply_valid(t314_sprite_gfx_reply),
 .sprite_gfx_reply_word(t314_sprite_gfx_word),
 .busy(t314_prefetch_busy),.done(t314_prefetch_done),
 .error(t314_prefetch_error),
 .total_prefetch_words(t314_sprite_rom_prefetched),
 .elapsed_clocks(t314_sprite_rom_cycles)
);
toki_sprite_row_cache_T502 #(.SYNC_BANKS(1),.SEQUENTIAL_FILL(1)) original_World_live_sprite_cache(
 .read_ahead_slot(t1151_cache_ahead),
 .clk_sys(clk_sys),.reset(t930_reset_sprite_cache),
 .begin_new_line(t314_cache_clear),
 .fill_valid(t314_cache_fill),
 .fill_slot(t314_cache_fill_slot),
 .fill_word_select(t314_cache_fill_select),
 .fill_word(t314_cache_fill_word),
 .read_slot(t314_cache_read_slot),
 .read_local_x(t314_cache_read_x),
 .pixel_valid(t314_cache_pixel_valid),
 .pixel_pen(t314_cache_pixel),
 .group_pens(t1104_group_pens),.fill_count(t314_cache_fill_count),
 .invalid_reads(t314_cache_invalid)
);
toki_sprite_scanline_render_T331 #(.USE_ROW_CACHE(1),.WIDE_DRAW(1))
 original_World_live_sprite_renderer(
 .clk_sys(clk_sys),.reset(t930_reset_sprite_render),
 .start(t314_sprite_render_start),
 .target_line(t314_sprite_target_line),
 .screen_flip(flip_screen),
 .row_ready(t314_row_ready),.row_line(t314_row_line),
 .row_count(t314_row_count),
 .row_read_index(t314_render_row_index),
 .row_read_line(t314_render_row_line),
 .row_read_valid(t314_row_valid),
 .row_word0(t314_row_w0),.row_word1(t314_row_w1),
 .row_word2(t314_row_w2),.row_word3(t314_row_w3),
 .sprite_rom_byte_addr(t314_sprite_rom_unused),
 .sprite_rom_word(16'hffff),
 .cache_slot(t314_cache_read_slot),.cache_ahead_slot(t1151_cache_ahead),
 .cache_local_x(t314_cache_read_x),
 .cache_pixel_valid(t314_cache_pixel_valid),
 .cache_pixel_pen(t314_cache_pixel),.cache_group_pens(t1104_group_pens),
 .display_line(t314_sprite_display_y),
 .display_x(t314_sprite_display_x),
 .sprite_present(t314_sprite_present),
 .sprite_pen(t314_sprite_pixel),
 .sprite_bank(t314_sprite_palette),
 .busy(t314_sprite_render_busy),
 .done(t314_sprite_render_done),
 .rejected_start(t314_sprite_rejected),
 .render_cycles(t314_sprite_draw_clocks),
 .sprites_processed(t314_sprite_processed),
 .opaque_writes(t314_sprite_writes),
 .dropped_during_clear(t314_sprite_clear_drops)
);
wire t896_draw_commit;wire [56:0] t896_draw_data;
toki_world_line_rgb_T305 #(.FRAME_PALETTE_CACHE(1)) actual_game_video(
 .clk_sys(clk_sys),.reset(t930_reset_video),
 .diagnostic_mode(t857_diag_mode),
 .memory_ready(t232_vram_frame_ready && !t232_vram_error),
 .palette_publish(t232_frame_copy_start),
 .char_ready(t232_char_ready && !t232_char_error),
 .line_start(t232_line_start),.scan_v(v),.display_x(h[7:0]),
 .bg_scroll_x(bg_x),.bg_scroll_y(bg_y),
 .fg_scroll_x(fg_x),.fg_scroll_y(fg_y),
 .bg_opaque_base(bg_opaque_base),.flip_screen(flip_screen),
 .sprite_present(t314_sprite_present),
 .sprite_pen(t314_sprite_pixel),
 .sprite_bank(t314_sprite_palette),
 .sprite_lookup_x(t314_sprite_display_x),
 .sprite_lookup_y(t314_sprite_display_y),
 .rgb_vram_busy(t314_rgb_vram_busy),
 .video_ram_word(t232_vram_display_word),
 .video_ram_data(t232_vram_display_data),
 .text_byte_addr(t232_char_halfaddr),
 .text_lower_byte(t232_char_lo),.text_upper_byte(t232_char_hi),
 .gfx_request_valid(t232_gfx_request),
 .gfx_request_ready(t232_gfx_ready),
 .gfx_request_owner(t232_gfx_owner_request),
 .gfx_request_byte_addr(t232_gfx_byte_address),
 .gfx_response_valid(t232_gfx_reply),
 .gfx_response_word(t232_gfx_response_word),
 .pixel_xbgr444(t232_game_xbgr),
 .pixel_line_valid(t232_line_valid),
 .completed_lines(t232_lines),.overrun_lines(t232_overruns),.deadline_misses(t232_deadline_misses),
 .graphics_reads(t232_rom_reads),.video_cache_reads(t232_vram_reads),
 .diag_commit(t896_draw_commit),.diag_data(t896_draw_data)
);
// T408 private safety guard: never declare video LIVE while the original
// 68000 is reset or has not made any qualified physical SDRAM progress.
// This is also an intentionally clear hardware diagnostic, not video-parity
// proof; on actual user hardware, visible fallback means HDMI sync is working.
wire cpu_progress=real_ram_completed>32'd1000 && rom_reads_completed>32'd1000;
wire t232_render_live = !game_reset && cpu_progress &&
                         rom_ready && t232_vram_frame_ready &&
                         t232_char_ready && t232_line_valid &&
                         !t232_vram_error && !t232_char_error &&
                         !tx_bus_error && !t232_gfx_error;
// PCB-faithful NORMAL VIDEO: no debug status strip across gameplay.
 // When no game RGB is ready, retain visible fault decoder on the DAC;
 // advanced OSD opt-in can expose these diagnostics even while running.
// T613 hardware capture fix: core-generated health bar must be
// EXPLICIT OSD OPT IN only. T581 Boot Status / Graphics diagnostics
// are independently selectable and do not require auto-injecting a
// green/red status strip into original TAD gameplay pixels.
// Player build: no diagnostic status bars, colour grids, or boot test pages.
// Exact native RGB444 original-game output; black if a required game line
// is invalid, never replace artwork with diagnostics.
wire t596_game_pixel_valid=t232_line_valid;
wire [7:0] t544_native_r=video_de && t596_game_pixel_valid ?
    {2{t232_game_xbgr[3:0]}} : 8'h00;
wire [7:0] t544_native_g=video_de && t596_game_pixel_valid ?
    {2{t232_game_xbgr[7:4]}} : 8'h00;
wire [7:0] t544_native_b=video_de && t596_game_pixel_valid ?
    {2{t232_game_xbgr[11:8]}} : 8'h00;
// T857: final-output bypass proves RGB/sync path without requiring SDRAM or
// rendered lines. Health markers are 8 colored 32-pixel cells at native top.
reg [23:0] t857_bar_rgb;
always @* case(h[7:5])
 3'd0:t857_bar_rgb=24'hffffff;
 3'd1:t857_bar_rgb=24'hffff00;
 3'd2:t857_bar_rgb=24'h00ffff;
 3'd3:t857_bar_rgb=24'h00ff00;
 3'd4:t857_bar_rgb=24'hff00ff;
 3'd5:t857_bar_rgb=24'hff0000;
 3'd6:t857_bar_rgb=24'h0000ff;
 default:t857_bar_rgb=24'h000000;
endcase
wire [7:0] t857_health = {
 !game_reset, rom_ready, cpu_progress, t232_vram_frame_ready,
 t232_char_ready, t232_line_valid, !t232_gfx_error,
 (t232_deadline_misses==0 && t314_sprite_deadlines==0)
};
wire t857_health_active=(t857_diag_mode==4'd8 && video_de &&
                          v>=9'd16 && v<9'd24);
wire t857_health_pass=t857_health[7-h[7:5]];
// T861 owner-video first divergence: T857 derived bars/health but CRT-off
// VGA used t544_native_{r,g,b}, bypassing all output probes. Fix default
// path to use the already fully computed t581_out_{r,g,b}.
// Additional opt-in sprite evidence: 8 live cumulative/progress cells.
// An individual red flag is a triage hint, NOT a complete sprite diagnosis.
reg t861_sprite_seen_since_reset=1'b0;
always @(posedge clk_sys) begin
 if(game_reset) t861_sprite_seen_since_reset<=1'b0;
 else if(t314_sprite_present) t861_sprite_seen_since_reset<=1'b1;
end
wire [7:0] t861_sprite_status={
 t314_oam_valid, t314_scanner_copies!=0,
 t314_row_hits!=0, t314_sprite_rom_prefetched!=0,
 t314_sprite_ready_lines!=0, t314_sprite_writes!=0,
 t861_sprite_seen_since_reset,
 !(t314_sprite_source_errors!=0 || t314_gfx_mux_error || t314_oam_error)
};
wire t861_sprite_health_active=(t857_diag_mode==4'd9 && video_de &&
                               v>=9'd16 && v<9'd24);
// Eight latching activity signals; green=observed/ready, red=missing.
// From left to right: Seibu ROM ready, OKI ROM ready, main->sound
// command IRQ acknowledgments, sound FM timer IRQ acknowledgments,
// YM3812 register writes, OKI command writes, FM nonzero PCM,
// OKI nonzero PCM. Never infer "audio fixed" solely from this strip.
reg t871_seen_ym=0,t871_seen_oki=0;
reg t871_seen_fm_pcm=0,t871_seen_oki_pcm=0;
always @(posedge clk_sys)begin
 if(game_reset)begin
  t871_seen_ym<=0;t871_seen_oki<=0;
  t871_seen_fm_pcm<=0;t871_seen_oki_pcm<=0;
 end else begin
  if(t246_ym_write)t871_seen_ym<=1;
  if(t246_oki_write)t871_seen_oki<=1;
  if(t264_fm_pcm!=0)t871_seen_fm_pcm<=1;
  if(t258_oki_pcm!=0)t871_seen_oki_pcm<=1;
 end
end
wire [7:0] t871_audio_health={
 t246_sound_ready,t258_oki_ready,
 (t246_command_acks!=0),(t246_fm_acks!=0),
 t871_seen_ym,t871_seen_oki,
 t871_seen_fm_pcm,t871_seen_oki_pcm
};
wire t871_audio_health_active=(t857_diag_mode==4'd10 && video_de &&
                                v>=9'd16 && v<9'd24);
wire t871_audio_health_pass=t871_audio_health[7-h[7:5]];

wire t861_sprite_health_pass=t861_sprite_status[7-h[7:5]];
// T894 diagnostic only: left half Z80, right half OKI.
wire t894_crc_active=(t857_diag_mode==4'd11 && video_de && v>=9'd16 && v<9'd24);
wire t894_crc_pass=h[7]?t894_opass:t894_zpass;
wire t894_crc_fail=h[7]?t894_ofail:t894_zfail;
wire t857_bars=(t857_diag_mode==4'd1 && video_de);
// Live diagnostic counters are passive and use the native raster frame boundary.
wire t895_frame_tick=t544_native_ce && h==0 && v==240;
reg [31:0] t895_frames=0,t895_ym=0,t895_oki=0,t895_clips=0;
reg t895_have_base=0;
reg [15:0] t895_fm_peak=0,t895_oki_peak=0,t895_mix_peak=0,t895_out_peak=0;
function automatic [15:0] t895_abs(input [15:0] a);
 begin t895_abs=a[15] ? (~a+16'd1):a;end
endfunction
always @(posedge clk_sys)begin
 if(game_reset)begin
  t895_frames<=0;t895_ym<=0;t895_oki<=0;t895_clips<=0;
  t895_have_base<=0;
  t895_fm_peak<=0;t895_oki_peak<=0;t895_mix_peak<=0;t895_out_peak<=0;
 end else begin
  if(t895_frame_tick)begin
   t895_frames<=t895_frames+1'b1;
   if(!t895_have_base && t232_vram_frame_ready && t232_char_ready)begin
    t895_have_base<=1;
   end
  end
  if(t985_audio_step&&t246_ym_write)t895_ym<=t895_ym+1'b1;
  if(t985_audio_step&&t246_oki_write)t895_oki<=t895_oki+1'b1;
  if(t985_audio_step&&t264_fm_sample_valid && t264_mix_peak_clip)t895_clips<=t895_clips+1'b1;
  if(t895_abs(t264_fm_pcm)>t895_fm_peak)t895_fm_peak<=t895_abs(t264_fm_pcm);
  if(t895_abs(t258_oki_pcm)>t895_oki_peak)t895_oki_peak<=t895_abs(t258_oki_pcm);
  if(t895_abs(t264_complete_mono_pcm)>t895_mix_peak)t895_mix_peak<=t895_abs(t264_complete_mono_pcm);
  if(t895_abs(t596_audio_selected)>t895_out_peak)t895_out_peak<=t895_abs(t596_audio_selected);
 end
end
wire [31:0] t895_flags={16'd0,t857_health,t871_audio_health};
wire [31:0] t895_gfx_errors={24'd0,t314_scanner_error,t314_prefetch_error,t314_gfx_mux_error,t314_oam_error,tx_bus_error,t232_gfx_error,t232_char_error,t232_vram_error};
wire [31:0] t895_rom_errors={28'd0,t258_oki_error,t246_sound_error,rom_fetch_invalid,rom_error};
wire [31:0] t895_mode={24'd0,1'b0,t871_audio_probe,direct_video,t544_crt_on,t573_refresh60_latched,t895_have_base};
wire [959:0] t895_live={
 t314_sprite_ready_lines,t314_scanner_copies,
 t258_oki_words,t246_sound_words,
 t895_clips,t258_skipped_sample_ticks,
 t895_mode,{24'd0,T895_HOST_AUDIO},
 {16'd0,t895_out_peak},{16'd0,t895_mix_peak},
 {16'd0,t895_oki_peak},{16'd0,t895_fm_peak},
 {16'd0,t246_fm_acks},{16'd0,t246_command_acks},
 t895_oki,t895_ym,
 rom_reads_completed,t232_rom_reads,
 {23'd0,t314_row_drops},t314_sprite_max_clocks,
 t314_sprite_source_errors,t314_sprite_deadlines,
 t232_deadline_misses,t232_overruns,
 t895_rom_errors,t895_gfx_errors,
 t894_ocrc,t894_zcrc,
 t895_flags,t895_frames
};
// Auto Capture: 128-frame normal, status, trace windows. No game reset.
wire [1:0] t896_auto_page=t895_frames[8:7];
wire t896_auto=(t857_diag_mode==4'd14);
wire t896_status=(t857_diag_mode==4'd12)||(t896_auto&&t896_auto_page==1);
wire t896_trace=(t857_diag_mode==4'd13)||(t896_auto&&t896_auto_page==2);
wire [511:0] t896_values;
toki_trace_T896 trace_monitor(.clk(clk_sys),.reset(game_reset),.frame_tick(t895_frame_tick),
 .pixel_ce(t544_native_ce),.active_pixel(video_de),.pixel_valid(t232_line_valid),.x(h),.y(v),
 .rgb({t544_native_b[7:4],t544_native_g[7:4],t544_native_r[7:4]}),
 .commit(t896_draw_commit),.draw(t896_draw_data),
 .gfx_accept(t314_phys_gfx_valid&&t314_phys_gfx_ready),.gfx_owner(t314_phys_gfx_owner),.gfx_addr(t314_phys_gfx_addr),
 .gfx_reply(t314_phys_gfx_reply),.gfx_word(t314_phys_gfx_word),
 .oam_accept(t314_scanner_valid),.oam_word(t314_sprite_w0),.values(t896_values));
reg [22:0] t896_last_addr=0;reg [15:0] t896_last_word=0;
always @(posedge clk_sys)begin
 if(game_reset)begin t896_last_addr<=0;t896_last_word<=0;end
 else begin
  if(t314_phys_gfx_valid&&t314_phys_gfx_ready)t896_last_addr<={t314_phys_gfx_owner,t314_phys_gfx_addr};
  if(t314_phys_gfx_reply)t896_last_word<=t314_phys_gfx_word;
 end
end
wire [47:0] t900_seen;wire [2:0] t900_pass,t900_fail;wire t900_protocol;
toki_gfx_sentinel_T900 graphics_rom_sentinel(
 .clk(clk_sys),.reset(game_reset),.accept(t314_phys_gfx_valid&&t314_phys_gfx_ready),
 .reply(t314_phys_gfx_reply),.owner(t314_phys_gfx_owner),.addr(t314_phys_gfx_addr),
 .word_in(t314_phys_gfx_word),.seen(t900_seen),.passed(t900_pass),.failed(t900_fail),
 .protocol_error(t900_protocol));
wire [1087:0] t896_trace_live={
 {25'd0,t900_protocol,t900_fail,t900_pass},
 {16'd0,t900_seen[47:32]},{16'd0,t900_seen[31:16]},{16'd0,t900_seen[15:0]},
 {16'd0,t896_last_word},{9'd0,t896_last_addr},
 {16'd0,T896_AUDIO_OBSERVE[15:0]},{16'd0,T896_AUDIO_OBSERVE[31:16]},
 {16'd0,t314_oam_copies},t314_oam_acks,
 {23'd0,fg_y},{23'd0,fg_x},{23'd0,bg_y},{23'd0,bg_x},
 t314_rgb_gfx_acks,t314_sprite_gfx_acks,t232_gfx_completed,t232_gfx_started,t896_values};
wire t896_trace_overlay;wire [23:0] t896_trace_rgb;
toki_trace_page_T896 trace_dashboard(.clk(clk_sys),.reset(loader_reset),.frame_tick(t895_frame_tick),
 .enable(t896_trace&&video_de),.x(h),.y(v),.live(t896_trace_live),.active(t896_trace_overlay),.rgb(t896_trace_rgb));
wire t895_overlay;wire [23:0] t895_rgb;
toki_live_diag_T895 live_dashboard(.clk(clk_sys),.reset(loader_reset),.frame_tick(t895_frame_tick),
 .enable(t896_status && video_de),.x(h),.y(v),.live(t895_live),.active(t895_overlay),.rgb(t895_rgb));
wire [7:0] t581_out_r=t896_trace_overlay ? t896_trace_rgb[23:16] : t895_overlay ? t895_rgb[23:16] : t857_bars ? t857_bar_rgb[23:16] :
 t857_health_active ? (t857_health_pass ? 8'h00:8'hff) :
 t861_sprite_health_active ? (t861_sprite_health_pass ? 8'h00:8'hff) :
 t871_audio_health_active ? (t871_audio_health_pass ? 8'h00:8'hff) :
 t894_crc_active ? (t894_crc_fail ? 8'hff:8'h00) : t544_native_r;
wire [7:0] t581_out_g=t896_trace_overlay ? t896_trace_rgb[15:8] : t895_overlay ? t895_rgb[15:8] : t857_bars ? t857_bar_rgb[15:8] :
 t857_health_active ? (t857_health_pass ? 8'hff:8'h00) :
 t861_sprite_health_active ? (t861_sprite_health_pass ? 8'hff:8'h00) :
 t871_audio_health_active ? (t871_audio_health_pass ? 8'hff:8'h00) :
 t894_crc_active ? (t894_crc_pass ? 8'hff:8'h00) : t544_native_g;
wire [7:0] t581_out_b=t896_trace_overlay ? t896_trace_rgb[7:0] : t895_overlay ? t895_rgb[7:0] : t857_bars ? t857_bar_rgb[7:0] :
 (t857_health_active || t861_sprite_health_active ||
  t871_audio_health_active || t894_crc_active) ? 8'h00 : t544_native_b;


// V3-936 output-only native-timing rotation. The exact native 8-bit RGB
// route remains selected until a valid rotated frame is available.
// The source/game scan counters, IRQ, audio and SDRAM are not modified.
wire [11:0] t946_rot_rgb;
wire t946_rot_de,t946_rotating;
wire t946_output_hs,t946_output_vs,t946_shifted_vs;
wire [8:0] t946_output_h,t946_output_v;
wire signed [5:0] t961_effective_vshift;
wire t946_visible_rotated=t946_full_selected||t946_rotating;

wire [1:0] t946_active_mode;
wire t946_content_ready=rom_ready&&!loader_reset&&!rom_error&&!rom_loading;

assign t946_rot_rgb=0;assign t946_rot_de=video_de;assign t946_rotating=0;assign t946_active_mode=0;
assign t946_full_selected=0;assign t946_output_h=h;assign t946_output_v=v;
assign t946_output_hs=0;assign t946_output_vs=0;assign t946_shifted_vs=0;assign t961_effective_vshift=0;
assign t946_ddr_addr=0;assign DDRAM_BURSTCNT=0;assign DDRAM_BE=0;assign DDRAM_DIN=0;assign DDRAM_RD=0;assign DDRAM_WE=0;

wire [8:0] t980_x=t946_visible_rotated?t946_output_h-9'd16:h-9'd16;
wire [8:0] t980_y=t946_full_selected?t946_output_v-9'd40:t946_rotating?v-9'd14:v-9'd16;
toki_museum_screen_T1138 museum_screen(.clk(clk_sys),.cache_reset(v3_628_cache_reset),.upload_valid(v3_628_upload_valid),
 .upload_addr(dl_addr1),.upload_data(dl_din1),.rom_ready(rom_ready),.exhibit(museum_exhibit),.hpos(t980_x),.vpos(t980_y),.ready(museum_ready),.rgb(museum_rgb));
bazset_toki_stereo_overlay_T980 stereo_screen(.clk(clk_sys),.reset(game_reset),.hpos(t980_x),.vpos(t980_y),
 .active(t980_panel),.track(t980_track),.now_playing_track(t980_now),.focus(t980_focus),.playback(t980_playback),
 .overlay_on(t980_overlay),.overlay_rgb(t980_rgb));
wire [7:0] t946_video_r=museum_panel?museum_rgb[23:16]:t980_panel?(t980_overlay?t980_rgb[23:16]:8'h11):t946_visible_rotated?{2{t946_rot_rgb[11:8]}}:t581_out_r;
wire [7:0] t946_video_g=museum_panel?museum_rgb[15:8]:t980_panel?(t980_overlay?t980_rgb[15:8]:8'h17):t946_visible_rotated?{2{t946_rot_rgb[7:4]}}:t581_out_g;
wire [7:0] t946_video_b=museum_panel?museum_rgb[7:0]:t980_panel?(t980_overlay?t980_rgb[7:0]:8'h26):t946_visible_rotated?{2{t946_rot_rgb[3:0]}}:t581_out_b;
wire t946_hblank=t946_visible_rotated?(t946_output_h<16||t946_output_h>=240):hblank;
wire t946_vblank=t946_full_selected?(t946_output_v<24||t946_output_v>=280):t946_rotating?(v<6||v>=246):vblank;

// OSD overlays feed CRT geometry if enabled; default RGB stays native.

// T544 REAL BAZSET CRT CONTENT POSITION + SIZE, author
// rmonic79 / Umberto Parisi GPLv3 2026, provenance retained in
// rtl/crt_adjust.sv. The owner-accepted BAZSET Rainbow Islands
// CRT-adjust engine is reused; NO JTFRAME or Jotego sources.
// Off/default == EXACT original game native RGB/sync/DE/CE.
// Menu values latch only at true native vblank boundary.
reg t544_vblank_q=1'b0;
reg signed [4:0] t544_hsize=5'sd0;
reg signed [8:0] t544_hposition=9'sd0;
reg signed [5:0] t544_vshift=6'sd0;
always @(posedge clk_sys)begin
 if(!pll_locked) begin
  t544_vblank_q<=0;
  t544_crt_on<=0;t544_hsize<=0;t544_hposition<=0;t544_vshift<=0;
 end else if(t544_native_ce)begin
  t544_vblank_q<=vblank;
  if(t946_full_selected?(t946_output_h==0&&t946_output_v==0):t948_rotate_timing?t948_frame_boundary:(vblank && !t544_vblank_q))begin
   t544_crt_on<=status[37];
   t544_hsize<=status[42] ? 5'sd0 : $signed(status[42:38]);
   t544_hposition<=$signed({{3{status[48]}},status[48:43]});
   t544_vshift<=$signed({status[53],status[53:49]});
  end
 end
end
// User H-size options are 0..+15 (negative values inaccessible/clamped).
// Native 60MHz/6MHz CE means 10 sys clocks per pixel, so 24bit
// fractional accumulator rate=2^24/10. Positive Hsize reduces read
// frequency ~1.5 percent per step while preserving source chip cadence.
// The module read-counter shares hs_ref_out edge with the accumulator.
wire t544_hs_ref;
reg t544_hs_ref_d=0;
always @(posedge clk_sys) t544_hs_ref_d<=t544_hs_ref;
wire t544_hs_ref_rise=t544_hs_ref && !t544_hs_ref_d;
// T575 base CE depends on selected Native 59.6303 or CRT60.000Hz
// source. If compatibility is selected, use 2^24 *6037200/60MHz,
// not hard-coded native 6MHz: otherwise CRT H-size silently drags
// the 60Hz picture back toward native and adds video shimmer.
wire [23:0] t575_base_inc=t573_refresh60_latched ?
 24'd1688123 : 24'd1677722;
wire [23:0] t575_size_step=t573_refresh60_latched ?
 24'd25322 : 24'd25166;
wire [23:0] t544_inc=t575_base_inc-
 ({19'd0,t544_hsize}*t575_size_step);
reg [24:0] t544_read_acc=0;
always @(posedge clk_sys)begin
 if(!pll_locked || t544_hs_ref_rise) t544_read_acc<=0;
 else t544_read_acc<={1'b0,t544_read_acc[23:0]}+{1'b0,t544_inc};
end
assign t544_rd_ce=(!t544_crt_on || t544_hsize==5'd0) ?
 t544_native_ce : t544_read_acc[24];
wire [7:0] t544_crt_r,t544_crt_g,t544_crt_b;
wire t544_crt_hs,t544_crt_vs,t544_crt_hblank,t544_crt_vblank;
crt_adjust #(.VTOTAL(258),.HTOTAL(390),.HPOS_MODE(1))
  t544_world_real_CRT_content_geometry(
 .clk(clk_sys),.pxl_cen(t544_native_ce),.pxl2_cen(t544_rd_ce),
 .active(t544_crt_on),
 .hsize(t544_hsize),.hoffset(t544_hposition),.voffset(6'sd0),
 .r_in(t946_video_r),.g_in(t946_video_g),.b_in(t946_video_b),
 .hs_in(t946_output_hs),.vs_in(t946_output_vs),
 .hb_in(t946_hblank),.vb_in(t946_vblank),
 .r_out(t544_crt_r),.g_out(t544_crt_g),.b_out(t544_crt_b),
 .hs_out(t544_crt_hs),.vs_out(t544_crt_vs),
 .hb_out(t544_crt_hblank),.vb_out(t544_crt_vblank),
 .hs_ref_out(t544_hs_ref)
);
// OUTPUT PATH ONLY: default is literally original native FPGA signal.
// No timing shifts to game CPU, video cache, YM/OKI or SDRAM bus.
// T776 plain arcade video DAC: game native/CRT geometry only.
assign VGA_R=t544_crt_on ? t544_crt_r : t946_video_r;
assign VGA_G=t544_crt_on ? t544_crt_g : t946_video_g;
assign VGA_B=t544_crt_on ? t544_crt_b : t946_video_b;
assign VGA_HS=t544_crt_on ? t544_crt_hs : t946_output_hs;
// Output-side vertical positioning is phase-qualified and slews by one line/frame.
assign VGA_VS=t946_shifted_vs;
assign VGA_DE=t544_crt_on ? !(t544_crt_hblank||t544_crt_vblank) : t946_rot_de;

// Analogizer export only: the same native CE/RGB the Pocket path samples
// below, with toki_raster_counters' blanks and the native T544 syncs.
assign pocket_ana_ce=t544_native_ce;
assign pocket_ana_hs=t544_native_hs;
assign pocket_ana_vs=t544_native_vs;
assign pocket_ana_hblank=hblank;
assign pocket_ana_vblank=vblank;
assign pocket_ana_rgb=video_de?{t581_out_r,t581_out_g,t581_out_b}:24'd0;

assign LED_USER=rom_ready && cpu_progress && !rom_error && !rom_fetch_invalid;

always @(posedge clk_sys) begin
 if (!pll_locked) begin
  pocket_pixel_toggle<=0; pocket_x<=0; pocket_y<=0; pocket_rgb<=0; pocket_de<=0;
 end else if(t544_native_ce) begin
  pocket_pixel_toggle<=~pocket_pixel_toggle;
  pocket_x<=h; pocket_y<=v; pocket_de<=video_de;
  pocket_rgb<=video_de?{t581_out_r,t581_out_g,t581_out_b}:24'd0;
 end
end

endmodule


// Hold-to-fire only; no pulses during attract with no button pressed.
// Exact rates at existing 60MHz sys; Off is combinational original button.
module toki_player_autofire_T919 #(parameter integer CLOCK_HZ=60000000)(
 input wire clk,reset,input wire [2:0] rate,input wire held,output wire fire);
 reg [22:0] count=0;reg phase=1;reg [2:0] prev_rate=0;
 reg [22:0] half_ticks;
 always @* case(rate)
  1:half_ticks=CLOCK_HZ/10;2:half_ticks=CLOCK_HZ/16;
  3:half_ticks=CLOCK_HZ/20;4:half_ticks=CLOCK_HZ/24;
  5:half_ticks=CLOCK_HZ/30;6:half_ticks=CLOCK_HZ/40;
  7:half_ticks=CLOCK_HZ/60;default:half_ticks=1;
 endcase
 assign fire=held && (rate==0 || phase);
 always @(posedge clk)begin
  prev_rate<=rate;
  if(reset || !held || rate==0 || rate!=prev_rate)begin count<=0;phase<=1;end
  else if(count>=half_ticks-1)begin count<=0;phase<=~phase;end
  else count<=count+1'b1;
 end
endmodule


module toki_world_hiscore_manager_T920 #(parameter integer QUIESCE_CLOCKS=1048576)(
 input wire clk,reset,rom_ready,japan,cheat,save_button,file_valid,host_busy,restore_host_busy,
 input wire cpu_ack,input wire [24:1] cpu_addr,input wire [15:0] cpu_data,input wire cpu_hi,cpu_lo,
 input wire quiesced,busy,done_save,done_restore,failed,restore_preflight_retry,
 output reg pause,start_save,start_restore,admission_failure,output wire save_authorized,score_tainted);
 reg [4:0] guards=0;reg previous_ack=0,old_button=0,initialized=0,loaded=0,queued=0,restoring=0;
 reg [2:0] state=0;
 reg [$clog2(QUIESCE_CLOCKS+1)-1:0] watchdog=0;
 assign save_authorized=!restoring;
 assign score_tainted=1'b0; // Legacy output, unrestricted scores.
 always @(posedge clk)begin
  previous_ack<=cpu_ack;old_button<=save_button;start_save<=0;start_restore<=0;admission_failure<=0;
  if(reset)begin guards<=0;initialized<=0;loaded<=0;queued<=0;restoring<=0;state<=0;pause<=0;watchdog<=0;end
  else begin
   if(cpu_ack!=previous_ack)begin
    if(cpu_addr==(japan?24'h435b3:24'h435af) && cpu_hi)guards[0]<=cpu_data[15:8]==8'h00;
    if(cpu_addr==(japan?24'h4360c:24'h43608) && cpu_lo)guards[1]<=cpu_data[7:0]==8'h03;
    if(cpu_addr==24'h40004 && cpu_hi)guards[2]<=cpu_data[15:8]==8'h00;
    if(cpu_addr==24'h40005 && cpu_lo)guards[3]<=cpu_data[7:0]==8'h00;
    if(cpu_addr==24'h40005 && cpu_hi)guards[4]<=cpu_data[15:8]==8'h20;
   end
   if((&guards[3:0])&&(japan||guards[4]))initialized<=1;
   if(save_button&&!old_button&&!host_busy)queued<=1;
   case(state)
   0:begin
    pause<=0;watchdog<=0;
    if(initialized&&rom_ready&&((file_valid&&!loaded&&!restore_host_busy)||(queued&&!host_busy&&!(file_valid&&!loaded))))begin
     restoring<=file_valid&&!loaded;pause<=1;state<=1;
    end
   end
   1:begin
    watchdog<=watchdog+1'b1;
    // A host transfer racing a queued save is temporary: release CPU
      // and retry the admitted operation after the host becomes idle.
      if(restoring?(restore_host_busy||!file_valid):host_busy)begin pause<=0;state<=0;restoring<=0;end
      else if(!rom_ready||watchdog==QUIESCE_CLOCKS-1)begin
       pause<=0;state<=0;restoring<=0;queued<=0;admission_failure<=1;
       // Do not repeatedly pause the game for a failed automatic restore.
       if(restoring)loaded<=1;
      end
    else if(quiesced)begin
     if(restoring)start_restore<=1;else begin start_save<=1;queued<=0;end
     state<=2;
    end
   end
   2:begin
    // Wait one clock for transaction engine to consume request.
    state<=3;
   end
   3:begin
    if(done_restore||done_save||failed||!busy)begin
     if((restoring&&!restore_preflight_retry)||done_save)loaded<=1; // snapshot originated from this game epoch; do not auto-restore it here
     pause<=0;state<=0;
    end
   end
   default:begin pause<=0;state<=0;end
   endcase
  end
 end
endmodule

// Continuous coherent snapshot, source holds data until destination acknowledges.
// Both clocks must run; power-on initialization, no independent reset epochs.
module toki_core_pcm_cdc_T932 #(parameter W=32)(input wire src_clk,dst_clk,input wire [W-1:0] src_data,output reg [W-1:0] dst_data=0);
reg [W-1:0] held=0;
reg req=0,ack=0;
(* async_reg="true", preserve *) reg [1:0] ack_sync=0,req_sync=0;
reg settle=0;
always @(posedge src_clk) begin
 ack_sync <= {ack_sync[0],ack};
 if(req==ack_sync[1] && held!=src_data) begin held<=src_data; req<=~req; end
end
always @(posedge dst_clk) begin
 req_sync <= {req_sync[0],req};
 if(req_sync[1]!=ack) begin
  if(settle) begin dst_data<=held; ack<=req_sync[1]; settle<=0; end
  else settle<=1;
 end else settle<=0;
end
endmodule


module toki_jukebox_session_T933(input clk,reset,available,quiesced,busy,play,stop,leave,
 input [3:0] selection,input effect_play,input [2:0] effect_selection,input extra_play,input [5:0] extra_selection,output wire hold_cpu,owned,block_score,output reg request=0,output reg stop_command=0,
 output reg [7:0] command=0,output reg reset_game=0);
reg [1:0] state=0;
reg old_play=0,old_effect=0,old_extra=0,old_stop=0,old_leave=0,pending=0,pending_stop=0;
reg [7:0] selected=0;
wire effect_edge=effect_play&&!old_effect;
wire extra_edge=extra_play&&!old_extra;
wire stop_edge=stop&&!old_stop;
wire exit_edge=leave&&!old_leave;
// If Enter/Play and Exit arrive together while idle, cancel admission.
wire start=((play&&!old_play)||effect_edge||extra_edge)&&available&&!reset&&!exit_edge;
assign hold_cpu=state!=0;
assign owned=state==2&&quiesced;
assign block_score=hold_cpu||start;
function [7:0] track(input [3:0] n);
 case(n)
 0:track=8'h10;1:track=8'h17;2:track=8'h14;3:track=8'h19;
 4:track=8'h18;5:track=8'h12;6:track=8'h13;7:track=8'h15;
 8:track=8'h16;9:track=8'h1a;10:track=8'h1b;
 default:track=8'h10;
 endcase
endfunction
function [7:0] effect(input [2:0] n);
 case(n)
 0:effect=8'h04;1:effect=8'h32;2:effect=8'h34;3:effect=8'h35;
 4:effect=8'h38;5:effect=8'h39;default:effect=8'h04;
 endcase
endfunction
function [7:0] extra(input [5:0] n);
 case(n)
 0:extra=8'h01;
 1:extra=8'h02;
 2:extra=8'h05;
 3:extra=8'h36;
 4:extra=8'h37;
 5:extra=8'h3a;
 6:extra=8'h3b;
 7:extra=8'h3c;
 8:extra=8'h46;
 9:extra=8'h47;
 10:extra=8'h48;
 11:extra=8'h49;
 12:extra=8'h4a;
 13:extra=8'h4d;
 14:extra=8'h4e;
 15:extra=8'h4f;
 16:extra=8'h50;
 17:extra=8'h51;
 18:extra=8'h52;
 19:extra=8'h54;
 20:extra=8'h55;
 21:extra=8'h58;
 22:extra=8'h59;
 23:extra=8'h5a;
 24:extra=8'h5c;
 25:extra=8'h5d;
 26:extra=8'h5e;
 27:extra=8'h5f;
 28:extra=8'h60;
 29:extra=8'h62;
 30:extra=8'h63;
 31:extra=8'h64;
 32:extra=8'h65;
 33:extra=8'h67;
 34:extra=8'h69;
 35:extra=8'h6a;
 36:extra=8'h4b;
 37:extra=8'h4c;
 38:extra=8'h56;
 39:extra=8'h61;
 40:extra=8'h53;
 41:extra=8'h5b;
 42:extra=8'h33;
 default:extra=8'h01;
 endcase
endfunction
always @(posedge clk)begin
 old_effect<=effect_play;old_extra<=extra_play;
 old_play<=play;old_stop<=stop;old_leave<=leave;
 request<=0;reset_game<=0;
 if(reset)begin state<=0;pending<=0;pending_stop<=0;end
 else case(state)
 0:if(start)begin state<=1;selected<=extra_edge?extra(extra_selection):effect_edge?effect(effect_selection):track(selection);pending<=1;pending_stop<=stop_edge;end
 1:if(exit_edge)begin state<=3;reset_game<=1;pending<=0;end
   else begin
     if(stop_edge || effect_edge || extra_edge || (play&&!old_play))begin
       pending<=1;pending_stop<=stop_edge;selected<=extra_edge?extra(extra_selection):effect_edge?effect(effect_selection):track(selection);
     end
     if(quiesced)state<=2;
   end
 2:if(exit_edge)begin state<=3;reset_game<=1;pending<=0;end
   else if(stop_edge || effect_edge || extra_edge || (play&&!old_play))begin
     pending<=1;pending_stop<=stop_edge;selected<=extra_edge?extra(extra_selection):effect_edge?effect(effect_selection):track(selection);
   end else if(pending&&!busy&&!request&&quiesced)begin
     request<=1;stop_command<=pending_stop;command<=selected;pending<=0;
   end
 3:begin end // keep CPU paused until normal game reset acknowledges
 endcase
end
endmodule


// Isolated candidate: original 4-register Seibu sound command handshake.
// Admission requires external CPU pause ownership. Not wired into game yet.
// Off preserves every original main bus write, including its timing.
module toki_jukebox_bridge_T923 #(parameter integer GAP=96,FRAME_CLOCKS=1006200)(
 input wire clk,reset,owned,request,input wire stop,input wire [7:0] command,
 input wire game_strobe,input wire [2:0] game_index,input wire [7:0] game_data,
 output wire strobe,output wire [2:0] index,output wire [7:0] data,output wire busy);
 reg active=0;reg [2:0] step=0;// Both reload constants are bounded by FRAME_CLOCKS for valid timing.
   localparam integer DELAY_W=(FRAME_CLOCKS<=1)?1:$clog2(FRAME_CLOCKS);
   reg [DELAY_W-1:0] delay_count=0;
 reg [7:0] code=0,control=0;
 assign busy=active;
 assign strobe=owned ? (active && delay_count==0) : game_strobe;
 assign index=owned ? (step[1:0]==0?3'd0:step[1:0]==1?3'd1:step[1:0]==2?3'd6:3'd4):game_index;
 assign data=owned ? (step[2]?8'd0:step[1:0]==0?code:control):game_data;
 always @(posedge clk)begin
  if(reset || !owned)begin active<=0;step<=0;delay_count<=0;end
  else if(!active)begin
   if(request)begin active<=1;step<=0;delay_count<=0;code<=stop?8'hff:command;control<=stop?8'h82:8'h80;end
  end else if(delay_count!=0)delay_count<=delay_count-1'b1;
  else if(step==7)active<=0;
  else begin
   step<=step+1'b1;
   delay_count<=step==3?DELAY_W'(FRAME_CLOCKS-3*GAP-1):DELAY_W'(GAP-1);
  end
 end
endmodule


// HPS info is a single-entry mailbox (no delivery ACK).
// Rate-limit and coalesce notices, with error priority. Never claim disk flush.
module toki_score_notices_T942 #(parameter integer GAP=15000000)(
 input wire clk,reset,restore_done,transport_done,save_button,save_unavailable,failure,bad_file,transport_failure,delayed,
 input wire hps_enable,hps_strobe,input wire [15:0] hps_word,
 output reg info_req=0,output reg [7:0] info=0);
// Observe exactly the pinned hps_io command boundary, not payload words.
 // The mailbox itself has no reset. Preserve its occupancy across game/loader reset.
 reg hps_in_command=0,mailbox_pending=0,retry_pending=0;
 wire poll_now=hps_enable && hps_strobe && !hps_in_command && hps_word==16'h0036;
 always @(posedge clk)begin
  if(!hps_enable)hps_in_command<=0;
  else if(hps_strobe)hps_in_command<=1;
  if(poll_now)mailbox_pending<=0;
  if(info_req)begin
   // Pinned hps_io clears a just-arriving notification on a simultaneous poll.
   mailbox_pending<=!poll_now;
   retry_pending<=poll_now;
  end
  if(reset)retry_pending<=0;
 end
 reg [5:0] prior=0,pending=0;
wire [5:0] levels={1'b0,bad_file,failure,save_button,transport_done,restore_done};
wire [5:0] rising=levels&~prior;
wire [5:0] events={rising[5:4],rising[3]||transport_failure,rising[2]&&save_unavailable,rising[1:0]};
reg [$clog2(GAP+1)-1:0] cooldown=0;
reg [5:0] next_pending;
always @* begin
 next_pending=pending|events;
 // Failure takes precedence over a simultaneous success or blocked request.
 if(events[3])begin next_pending[1:0]=0;next_pending[5]=0;end
 if(events[1])next_pending[5]=0;
 if(events[4])next_pending[0]=0;
end
always @(posedge clk)begin
 prior<=levels;info_req<=0;
 if(reset)begin pending<=0;cooldown<=0;info<=0;end
 else begin
  pending<=next_pending;
  if(retry_pending && !info_req)begin info_req<=1;cooldown<=GAP;end
  else if(cooldown!=0)cooldown<=cooldown-1'b1;
  else if(next_pending!=0 && !mailbox_pending && !retry_pending && !info_req)begin
   info_req<=1;cooldown<=GAP;
   if(next_pending[3])begin info<=4;pending[3]<=0;end
   else if(next_pending[4])begin info<=5;pending[4]<=0;end
   else if(next_pending[2])begin info<=3;pending[2]<=0;end
   else if(next_pending[5])begin info<=6;pending[5]<=0;end
   else if(next_pending[0])begin info<=1;pending[0]<=0;end
   else begin info<=2;pending[1]<=0;end
  end
 end
end
endmodule

// V3-926: simple Avalon-style single outstanding read-burst adapter.
// All signals synchronous to the DDRAM clock. Read burst gets priority;
// no writes until all returned beats arrive. The caller owns frame banks.
module toki_rotate_ddr_arb_V3_928_ddr_arb(
 input wire clk,reset,bus_reset,
 input wire wr_valid,input wire [15:0] wr_addr,input wire [63:0] wr_data,output wire wr_ready,
 input wire rd_valid,input wire [15:0] rd_addr,input wire [7:0] rd_count,output wire rd_ready,
 input wire busy,input wire dout_ready,input wire [63:0] dout,
 output wire [15:0] addr,output wire [7:0] burstcount,output wire [63:0] din,
 output wire [7:0] be,output wire rd,we,
 output wire data_valid,output wire [63:0] data,
 output reg protocol_error=0);

 reg [7:0] remaining=0;
 // Register the physical response before any core-side counter or consumer.
 // Local epoch reset is admitted only after the reader and writer drain;
 // only physical bus reset may discard the registered response.
 reg response_valid=0;
 reg [63:0] response_data=0;
 always @(posedge clk) begin
  if(bus_reset)response_valid<=0;
  else begin
   response_valid<=dout_ready;
   if(dout_ready)response_data<=dout;
  end
 end
 // A complete command is registered before driving the physical DDR port.
 // Producer advances only on actual external acceptance, not queue entry.
 reg queued=0,queued_read=0;
 reg [15:0] queued_addr=0;
 reg [7:0] queued_count=0;
 reg [63:0] queued_data=0;
 assign rd=!bus_reset&&queued&&queued_read;
 assign we=!bus_reset&&queued&&!queued_read;
 assign addr=queued_addr;
 assign burstcount=queued_count;
 assign din=queued_data;
 assign be=8'hff;
 assign rd_ready=rd&&!busy;
 assign wr_ready=we&&!busy;
 assign data_valid=response_valid&&(remaining!=0||rd_ready);
 assign data=response_data;
 always @(posedge clk)begin
  if(reset)begin remaining<=0;queued<=0;queued_read<=0;protocol_error<=0;end
  else begin
   if(!queued&&remaining==0&&(rd_valid||wr_valid))begin
    queued<=1;queued_read<=rd_valid;
    queued_addr<=rd_valid?rd_addr:wr_addr;
    queued_count<=rd_valid?rd_count:8'd1;
    queued_data<=wr_data;
   end else if(rd_ready||wr_ready)queued<=0;
   if(rd_ready)begin
    if(queued_count==0)protocol_error<=1;
    remaining<=queued_count-(response_valid?8'd1:8'd0);
   end else if(response_valid)begin
    if(remaining==0)protocol_error<=1;
    else remaining<=remaining-1'b1;
   end
  end
 end
endmodule

// Experimental native-timing rotated CRT geometry. No production connection.
// A 224x256 rotated image is fitted into a 224x240 output area using
// nearest-center vertical sampling; original 390x258 sync is unchanged.
// Does NOT claim pixel-exact rotation (16 source rows are skipped).
module toki_rotate_fit240_V3_929(
 input wire [8:0] h,v,
 output wire de,hs,vs,
 output wire [7:0] pixel_x,source_line,
 output wire line_begin,line_end);
 wire [8:0] yy=v-9'd6;
 wire [8:0] mapped=yy+((yy+9'd8)/9'd15);
 assign de=h>=16&&h<240&&v>=6&&v<246;
 assign hs=~(h>=301&&h<331);
 assign vs=~(v>=247&&v<250);
 // VS starts immediately after active video, ending at line 249.
 // The native nonrotated path remains completely unmodified.
 assign pixel_x=h-9'd16;
 assign source_line=mapped[7:0];
 assign line_begin=h==16&&v>=6&&v<246;
 assign line_end=h==239&&v>=6&&v<246;
endmodule

// Isolated packed transpose line reader. One contiguous 56-beat burst per
// output line, two line stores. Request/response adapter must be provided.
module toki_rotate_line_T1144(
 input wire clk,reset,flush,ce,
 input wire fetch,input wire [1:0] frame_bank,input wire ccw,input wire [7:0] fetch_y,
 output wire fetch_ready,
 output wire cmd_valid,input wire cmd_ready,
 output wire [15:0] cmd_addr,output wire [7:0] cmd_count,
 input wire data_valid,input wire [63:0] data,
 input wire consume,input wire [7:0] pixel_x,pixel_y,
 input wire [1:0] pixel_bank,input wire pixel_ccw,
 output wire pixel_valid,output wire [11:0] pixel,
 output reg protocol_error=0,output wire idle);
 reg [1:0] full=0;
 reg [7:0] line0=0,line1=0;
 reg [1:0] b0=0,b1=0;reg c0=0,c1=0;
 reg loading=0,requesting=0,target=0;
 reg [5:0] count=0;
 reg [15:0] addr=0;
 wire [47:0] store0_q,store1_q;
 wire match0=full[0]&&line0==pixel_y&&b0==pixel_bank&&c0==pixel_ccw;
 wire match1=full[1]&&line1==pixel_y&&b1==pixel_bank&&c1==pixel_ccw;
 wire [7:0] sy=pixel_ccw?pixel_x:8'd223-pixel_x;
 // The production raster increments h on each native CE. At h=15
 // pixel_x is 255, so the look-ahead wraps to visible pixel zero.
 wire [7:0] next_x=pixel_x+{7'd0,ce};
 wire [7:0] next_sy=pixel_ccw?next_x:8'd223-next_x;
 wire write_ok=!reset&&data_valid&&loading&&(!requesting||cmd_ready);
 wire [47:0] packed_data={data[59:48],data[43:32],data[27:16],data[11:0]};
 toki_rotate_store_T1144 bank0(clk,next_sy[7:2],store0_q,write_ok&&!target,count,packed_data);
 toki_rotate_store_T1144 bank1(clk,next_sy[7:2],store1_q,write_ok&&target,count,packed_data);
 wire [47:0] selected=match0?store0_q:store1_q;
 assign pixel_valid=(match0||match1)&&pixel_x<224;
 assign pixel=pixel_valid?selected[sy[1:0]*12+:12]:12'h000;
 assign idle=!loading&&!requesting;
 assign fetch_ready=!flush&&!loading&&(!full[0]||!full[1]);
 assign cmd_valid=requesting;
 assign cmd_addr=addr;assign cmd_count=56;
 wire [7:0] source_x=ccw?8'd255-fetch_y:fetch_y;
 always @(posedge clk)begin
  if(reset)begin full<=0;loading<=0;requesting<=0;count<=0;protocol_error<=0;end
  else begin
   if(flush&&idle)full<=0;
   if(fetch&&fetch_ready)begin
    target<=full[0];loading<=1;requesting<=1;count<=0;
    addr<={frame_bank,14'b0}+({7'b0,source_x}*16'd56);
    if(full[0])begin line1<=fetch_y;b1<=frame_bank;c1<=ccw;end
    else begin line0<=fetch_y;b0<=frame_bank;c0<=ccw;end
   end
   if(requesting&&cmd_ready)requesting<=0;
   if(data_valid)begin
    if(!loading||(requesting&&!cmd_ready))protocol_error<=1;
    else begin

     if(count==55)begin full[target]<=1;loading<=0;count<=0;end
     else count<=count+1'b1;
    end
   end
   if(consume)begin
    if(match0)full[0]<=0;
    else if(match1)full[1]<=0;
    else protocol_error<=1;
   end
  end
 end
endmodule
module toki_rotate_store_T1144(input wire clk,input wire [5:0] rd_addr,output wire [47:0] rd_data,
 input wire wr_en,input wire [5:0] wr_addr,input wire [47:0] wr_data);
 (* ramstyle="M10K" *) reg [47:0] mem[0:55];
 reg [47:0] raw_q,bypass_q;reg bypass_valid;
 always @(posedge clk)raw_q<=mem[rd_addr];
 always @(posedge clk)if(wr_en)mem[wr_addr]<=wr_data;
 always @(posedge clk)begin
  bypass_valid<=wr_en&&wr_addr==rd_addr;
  if(wr_en&&wr_addr==rd_addr)bypass_q<=wr_data;
 end
 assign rd_data=bypass_valid?bypass_q:raw_q;
endmodule


// V3-927 triple-buffer ownership controller. All events synchronous.
// Display switch is legal ONLY at caller-provided safe raster boundary,
// after the line reader has drained outstanding transactions.
module toki_rotate_ownership_V3_927(
 input wire clk,reset,
 input wire source_start,source_complete,source_failed,
 input wire display_boundary,reader_idle,
 output reg capture_active=0,output reg display_valid=0,
 output reg [1:0] capture_bank=0,output reg [1:0] display_bank=0,
 output reg dropped_source=0,output reg protocol_error=0);
 localparam FREE=0,CAPTURE=1,READY=2,DISPLAY=3;
 reg [1:0] states[0:2];
 reg [1:0] ns[0:2];
 reg ca,dv,drop,err;
 reg [1:0] cb,db;
 integer i,j,slot;
 always @* begin
  for(i=0;i<3;i=i+1)ns[i]=states[i];
  ca=capture_active;dv=display_valid;cb=capture_bank;db=display_bank;
  drop=0;err=protocol_error;slot=-1;
  // Release the old display only when no reads can still reference it.
  if(display_boundary&&reader_idle)begin
   for(i=0;i<3;i=i+1)if(ns[i]==READY)slot=i;
   if(slot>=0)begin
    if(dv)ns[db]=FREE;
    db=slot[1:0];dv=1;ns[slot]=DISPLAY;
   end
  end
  // If a newer frame is completed, keep only the newest pending frame.
  // A failed capture is never offered to display.
  if(source_complete||source_failed)begin
   if(!ca||ns[cb]!=CAPTURE)err=1;
   else begin
    if(source_failed)ns[cb]=FREE;
    else begin
     for(i=0;i<3;i=i+1)if(ns[i]==READY)ns[i]=FREE;
     ns[cb]=READY;
    end
    ca=0;
   end
  end
  if(source_start)begin
   slot=-1;
   for(i=2;i>=0;i=i-1)if(ns[i]==FREE)slot=i;
   if(!ca&&slot>=0)begin cb=slot[1:0];ca=1;ns[slot]=CAPTURE;end
   else drop=1;
  end
 end
 always @(posedge clk)begin
  if(reset)begin
   for(j=0;j<3;j=j+1)states[j]<=FREE;
   capture_active<=0;display_valid<=0;capture_bank<=0;display_bank<=0;
   dropped_source<=0;protocol_error<=0;
  end else begin
   for(j=0;j<3;j=j+1)states[j]<=ns[j];
   capture_active<=ca;display_valid<=dv;capture_bank<=cb;display_bank<=db;
   dropped_source<=drop;protocol_error<=err;
  end
 end
endmodule

// Isolated Toki DDR transpose experiment. Not connected to the DAC or framework.
// Four source rows form one 64-bit word per X column; consecutive words in
// each column form a rotated output scanline. 12-bit RGB, padded to 16.
module toki_rotate_pack_V3_928_pack(
 input wire clk,reset,pixel_valid,
 input wire [11:0] pixel,
 input wire [1:0] frame_bank,
 input wire ready,
 output wire valid,
 output wire [15:0] word_addr,
 output wire [63:0] word_data,
 output reg frame_done=0,output reg frame_bad=0,output wire idle);
 reg [7:0] x=0,y=0;
 reg capture_bank=0;reg [1:0] active_frame_bank=0;
 reg [1:0] full=0;
 reg [5:0] group0=0,group1=0;
 reg [1:0] fb0=0,fb1=0;
 reg draining=0,drain_bank=0;
 reg [7:0] column=0;
 reg [11:0] p00[0:255],p01[0:255],p02[0:255],p03[0:255];
 reg [11:0] p10[0:255],p11[0:255],p12[0:255],p13[0:255];
 wire [5:0] group=drain_bank?group1:group0;
 wire [1:0] fb=drain_bank?fb1:fb0;
 assign valid=draining;
 assign idle=!draining&&full==0;
 assign word_addr={fb,14'b0}+({7'b0,column}*16'd56)+{9'b0,group};
 assign word_data=drain_bank?{4'b0,p13[column],4'b0,p12[column],4'b0,p11[column],4'b0,p10[column]}:
                              {4'b0,p03[column],4'b0,p02[column],4'b0,p01[column],4'b0,p00[column]};
 always @(posedge clk)begin
  frame_done<=0;
  if(reset)begin x<=0;y<=0;capture_bank<=0;active_frame_bank<=0;full<=0;draining<=0;column<=0;frame_bad<=0;end
  else begin
   if(!draining)begin
    if(full[0]||full[1])begin draining<=1;drain_bank<=!full[0];column<=0;end
   end else if(ready)begin
    if(column==255)begin
     full[drain_bank]<=0;draining<=0;
     if(group==55&&!frame_bad)frame_done<=1;
    end else column<=column+1'b1;
   end
   if(pixel_valid)begin
    if(x==0&&y==0)active_frame_bank<=frame_bank;
    // Once overflow occurs, no frame can be published until reset.
    if(full[capture_bank])frame_bad<=1;
    else begin
     if(capture_bank)case(y[1:0])
      0:p10[x]<=pixel;1:p11[x]<=pixel;2:p12[x]<=pixel;3:p13[x]<=pixel;
     endcase
     else case(y[1:0])
      0:p00[x]<=pixel;1:p01[x]<=pixel;2:p02[x]<=pixel;3:p03[x]<=pixel;
     endcase
     if(x==255&&y[1:0]==3)begin
      full[capture_bank]<=1;
      if(capture_bank)begin group1<=y[7:2];fb1<=active_frame_bank;end
      else begin group0<=y[7:2];fb0<=active_frame_bank;end
     end
    end
    if(x==255)begin
     x<=0;
     if(y[1:0]==3)capture_bank<=~capture_bank;
     if(y==223)y<=0;else y<=y+1'b1;
    end else x<=x+1'b1;
   end
  end
 end
endmodule
module toki_rotate_address_V3_928_pack(
 input wire [1:0] bank,input wire ccw,input wire [7:0] out_x,out_y,
 output wire [15:0] word_addr,output wire [1:0] lane,output wire active);
 wire [7:0] sx=ccw?8'd255-out_y:out_y;
 wire [7:0] sy=ccw?out_x:8'd223-out_x;
 assign active=out_x<224;
 assign word_addr={bank,14'b0}+({7'b0,sx}*16'd56)+{9'b0,sy[7:2]};
 assign lane=sy[1:0];
endmodule

// V3-930 rotation line scheduler. Original raster counts and CE remain unchanged.
// Fetch one output line ahead. First request occurs in vertical blank.
// If a request stalls beyond a line, or a visible pixel is missing, report a
// sticky frame fault. Production integration must keep normal output as fallback.
module toki_rotate_sched_V3_930(
 input wire clk,reset,ce,enable,
 input wire [8:0] h,v,
 input wire fetch_ready,pixel_valid,
 output reg fetch=0,output reg [7:0] fetch_y=0,
 output wire consume,output wire [7:0] pixel_x,pixel_y,
 output wire rotated_de,output reg frame_fault=0);
 wire de,hs,vs,lb,le;
 toki_rotate_fit240_V3_929 geo(h,v,de,hs,vs,pixel_x,pixel_y,lb,le);
 wire [8:0] next_row=v-9'd5;
 wire [8:0] next_source=next_row+((next_row+9'd8)/9'd15);
 assign rotated_de=enable&&de;
 assign consume=enable&&ce&&le&&pixel_valid;
 always @(posedge clk)begin
  if(reset)begin fetch<=0;fetch_y<=0;frame_fault<=0;end
  else begin
   if(fetch&&fetch_ready)fetch<=0;
   if(!enable)begin fetch<=0;frame_fault<=0;end
   else if(ce)begin
    if(h==0&&v==0)frame_fault<=0;
    if(h==0&&v>=5&&v<=244)begin
     if(fetch&&!fetch_ready)frame_fault<=1;
     else begin fetch<=1;fetch_y<=next_source[7:0];end
    end
    if(de&&!pixel_valid)frame_fault<=1;
   end
  end
 end
endmodule

// V3-931: integrated rotation transport with frame-boundary native fallback.
// No change to source/game raster. Both output modes retain original HS/VS.
// Reset is power-on / bus-quiescent only; ordinary OSD changes never reset DDR.


// V3-931: integrated rotation transport with frame-boundary native fallback.
// No change to source/game raster. Both output modes retain original HS/VS.
// Reset is power-on / bus-quiescent only; ordinary OSD changes never reset DDR.
module toki_full50_pipeline_V3_954(
 input wire clk,reset,ce,compat,
 input wire [8:0] h,v,
 input wire [1:0] requested_mode,input wire content_ready,request_full,permit_full,
 input wire signed [5:0] requested_shift,
 output wire signed [5:0] effective_shift,
 input wire [11:0] native_rgb,input wire native_de,input wire source_pixel_good,
 input wire busy,dout_ready,input wire [63:0] dout,
 output wire [15:0] addr,output wire [7:0] burstcount,be,
 output wire [63:0] din,output wire rd,we,
 output wire [11:0] rgb,output wire de,
 output reg [1:0] active_mode=0,
 output wire capture_active,display_valid,
 output wire [1:0] capture_bank,display_bank,
 output wire capture_bad,frame_fault,protocol_error,rotating,full_selected,output wire out_ce,out_hs,out_vs,shifted_vs,output wire [8:0] oh,ov);
 wire source_boundary=ce&&h==0&&v==0;
 wire boundary=out_ce&&oh==0&&ov==0;
 wire geo_de;wire [7:0] geo_x=oh-9'd16,geo_y=ov-9'd24;
 wire [8:0] full_v;
 wire fallback_valid,fallback_bank,fallback_capturing,fallback_capture_bank;
 reg fit_enabled=0;
 wire fit_requested=!request_full&&(requested_mode==1||requested_mode==2);
 wire fit_shift_safe=$signed(effective_shift)>=6'sd0&&$signed(effective_shift)<=6'sd12;
 always @(posedge clk)begin
  if(reset||full_selected)fit_enabled<=0;
  else if(boundary)fit_enabled<=fit_requested&&fit_shift_safe;
 end
 wire rotation_enabled=full_selected||fit_enabled;
 reg epoch_lost=0;
 always @(posedge clk)begin
  if(reset||!full_selected)epoch_lost<=0;
  else if(!content_ready)epoch_lost<=1;
 end
 wire cache_ready=content_ready&&!epoch_lost;
 assign out_ce=ce;
 toki_shift_aware_handover raster(.clk(clk),.reset(reset),.request_full(permit_full&&(requested_mode==1||requested_mode==2)),
 .cache_valid(fallback_valid),.content_ready(cache_ready),.compat(compat),.ce(ce),.nh(h),.nv(v),
 .requested_shift(requested_shift),.fit_required(fit_enabled||fit_requested),.fit_active(fit_enabled),.shift(effective_shift),.full_selected(full_selected),.oh(oh),.ov(ov),
 .hs(out_hs),.vs(out_vs),.shifted_vs(shifted_vs),.de(geo_de),.full_v(full_v));
 reg invalid_epoch=1;
 wire want=(requested_mode==1||requested_mode==2)&&cache_ready&&!invalid_epoch;
 wire clear_epoch=boundary&&invalid_epoch&&!capture_active&&writer_idle&&reader_idle;
 always @(posedge clk)begin
  if(reset||!cache_ready)invalid_epoch<=1;
  else if(clear_epoch)invalid_epoch<=0;
 end
 wire wvalid,wready,writer_idle,writer_done,writer_bad;
 wire [15:0] waddr;wire [63:0] wdata;
 wire reader_idle,owner_error,reader_error,arb_error;
 reg capture_ended=0,capture_quality_bad=0;
 reg [15:0] capture_count=0;
 wire [7:0] source_y=v-9'd16;
 reg fresh_frame=0;reg [1:0] frame_age=3;
 wire capture_pixels=ce&&native_de&&capture_active&&!capture_ended;
 wire last_pixel=capture_pixels&&h==255&&v==239;
 wire source_failed=capture_active&&capture_ended&&writer_idle&&(writer_bad||capture_quality_bad||invalid_epoch||!content_ready);
 wire source_complete=capture_active&&capture_ended&&writer_idle&&writer_done&&!writer_bad&&!capture_quality_bad&&!invalid_epoch&&content_ready;
 wire source_start=source_boundary&&want&&!capture_active&&writer_idle&&!writer_bad;
 wire dropped;
 assign capture_bad=writer_bad;
 assign protocol_error=owner_error||reader_error||arb_error;
 always @(posedge clk)begin
  if(reset||clear_epoch)begin capture_ended<=0;capture_quality_bad<=0;capture_count<=0;end
  else begin
   if(source_start||source_complete||source_failed)begin capture_ended<=0;capture_quality_bad<=0;capture_count<=0;end
   else begin
    if(last_pixel)begin capture_ended<=1;if(capture_count!=57343)capture_quality_bad<=1;end
    if(source_boundary&&capture_active&&!capture_ended)begin capture_ended<=1;capture_quality_bad<=1;end
    if(capture_pixels)begin
     capture_count<=capture_count+1'b1;
     if(!source_pixel_good||{source_y,h[7:0]}!=capture_count)capture_quality_bad<=1;
    end
   end
  end
 end
 toki_rotate_ownership_V3_927 owner(clk,reset||clear_epoch,source_start,source_complete,source_failed,
  boundary&&want,reader_idle,capture_active,display_valid,capture_bank,display_bank,dropped,owner_error);
 toki_rotate_pack_V3_928_pack pack(clk,reset||source_failed||clear_epoch,capture_pixels,native_rgb,capture_bank,
  wready,wvalid,waddr,wdata,writer_done,writer_bad,writer_idle);
 // Stop accepting new line requests after a fault; let issued read finish.
 // Mode switches and stale line-buffer flush occur at the next frame boundary.
 wire fetch,fetch_ready,consume,rotated_de,pixel_valid;
 wire [7:0] fy,px,py;
 wire [11:0] rotated_rgb;
 wire rv,rr,dv;wire [15:0] ra;wire [7:0] rc;wire [63:0] data;
 wire flush=boundary&&reader_idle;
 // Permit at most two repeated output frames without a newly captured frame.
 always @(posedge clk)begin
  if(reset||clear_epoch)begin fresh_frame<=0;frame_age<=3;end
  else begin
   if(boundary)begin
    if(fresh_frame||source_complete)frame_age<=0;
    else if(frame_age!=3)frame_age<=frame_age+1'b1;
    fresh_frame<=0;
   end else if(source_complete)fresh_frame<=1;
  end
 end
 always @(posedge clk)begin
  if(reset)active_mode<=0;
  else if(boundary)begin
   if((full_selected||!request_full)&&want&&display_valid&&reader_idle&&!frame_fault&&!protocol_error&&(fresh_frame||frame_age<2))
    active_mode<=requested_mode;
   else active_mode<=0;
  end
 end
 toki_full50_sched_V3_954 sched(clk,reset,out_ce,rotation_enabled&&active_mode!=0,full_selected,oh,ov,
  fetch_ready&&!frame_fault&&content_ready&&!invalid_epoch,pixel_valid,fetch,fy,consume,px,py,rotated_de,frame_fault);
 toki_rotate_line_T1144 reader(clk,reset||clear_epoch,flush,out_ce,fetch&&!frame_fault&&rotation_enabled&&active_mode!=0&&cache_ready&&!invalid_epoch,display_bank,
  active_mode==2,fy,fetch_ready,rv,rr,ra,rc,dv,data,consume,px,py,display_bank,
  active_mode==2,pixel_valid,rotated_rgb,reader_error,reader_idle);
 toki_rotate_ddr_arb_V3_928_ddr_arb arb(clk,reset||clear_epoch,reset,wvalid,waddr,wdata,wready,
  rv,ra,rc,rr,busy,dout_ready,dout,addr,burstcount,din,be,rd,we,dv,data,arb_error);
 // A missing visible pixel immediately selects native RGB/DE. The sticky
 // scheduler fault retains native output for the rest of the frame.
 // Sync/CE never change; a geometry discontinuity is preferable to a black frame.
 wire native_failsafe=invalid_epoch||!content_ready||frame_fault||(rotated_de&&!pixel_valid);
 wire show_rotated=rotation_enabled&&active_mode!=0&&!native_failsafe;
 wire [11:0] fallback_rgb;
 reg fallback_ccw=0;
 always @(posedge clk)if(boundary&&(requested_mode==1||requested_mode==2))fallback_ccw<=requested_mode==2;
 toki_full50_emergency_cache fallback(clk,reset,cache_ready&&((request_full&&(requested_mode==1||requested_mode==2))||full_selected),full_selected,
 source_boundary,ce,native_de,source_pixel_good,h[7:0],v-9'd16,native_rgb,
 boundary,fallback_ccw,geo_x,geo_y,fallback_valid,fallback_bank,fallback_capturing,fallback_capture_bank,fallback_rgb);
 assign rotating=show_rotated;
 assign de=full_selected?(geo_de&&(show_rotated&&rotated_de||(!show_rotated&&fallback_valid))):show_rotated?rotated_de:native_de;
 assign rgb=de?(full_selected?(show_rotated?rotated_rgb:fallback_rgb):show_rotated?rotated_rgb:native_rgb):12'h000;
endmodule

module toki_full50_sched_V3_954(
 input wire clk,reset,ce,enable,full_geometry,input wire [8:0] h,v,
 input wire fetch_ready,pixel_valid,output reg fetch=0,output reg [7:0] fetch_y=0,
 output wire consume,output wire [7:0] pixel_x,pixel_y,
 output wire rotated_de,output reg frame_fault=0);
 wire de=h>=16&&h<240&&(full_geometry?(v>=24&&v<280):(v>=6&&v<246));
 wire [8:0] fit_y=v-9'd6;
 wire [8:0] fit_next=v-9'd5;
 wire [8:0] fit_source=fit_y+((fit_y+9'd8)/9'd15);
 wire [8:0] fit_next_source=fit_next+((fit_next+9'd8)/9'd15);
 assign pixel_x=h-9'd16;assign pixel_y=full_geometry?v-9'd24:fit_source[7:0];
 assign rotated_de=enable&&de;
 assign consume=enable&&ce&&h==239&&de&&pixel_valid;
 always @(posedge clk)begin
  if(reset||!enable)begin fetch<=0;fetch_y<=0;frame_fault<=0;end
  else begin
   if(fetch&&fetch_ready)fetch<=0;
   if(ce)begin
    if(h==0&&v==0)frame_fault<=0;
    if(h==0&&(full_geometry?(v>=23&&v<=278):(v>=5&&v<=244)))begin
     if(fetch&&!fetch_ready)frame_fault<=1;
     else begin fetch<=1;fetch_y<=full_geometry?v-9'd23:fit_next_source[7:0];end
    end
    if(de&&!pixel_valid)frame_fault<=1;
   end
  end
 end
endmodule


module toki_full50_emergency_cache(
 input wire clk,reset,content_ready,hold_display,
 input wire src_start,src_ce,src_de,src_good,
 input wire [7:0] sx,sy,input wire [11:0] srgb,
 input wire out_boundary,ccw,input wire [7:0] ox,oy,
 output reg display_valid=0,display_bank=0,
 output reg capture_active=0,capture_bank=0,
 output reg [11:0] rgb=0
);
 reg [11:0] mem[0:28671];
 reg ready=0,ready_bank=0,bad=0;
 reg [14:0] samples=0;
 reg [15:0] pixels=0;
 wire pixel=capture_active&&src_ce&&src_de;
 wire sample=pixel&&!sx[0]&&!sy[0];
 wire last=pixel&&sx==255&&sy==223;
 wire [7:0] rx=ccw?8'd255-oy:oy;
 wire [7:0] ry=ccw?ox:8'd223-ox;
 always @(posedge clk)begin
  if(sample)mem[(capture_bank?15'd14336:15'd0)+{1'b0,sy[7:1],sx[7:1]}]<=srgb;
  rgb<=mem[(display_bank?15'd14336:15'd0)+{1'b0,ry[7:1],rx[7:1]}];
 end
 always @(posedge clk)begin
  if(reset||!content_ready)begin
   if(reset||!hold_display)begin display_valid<=0;display_bank<=0;end
   capture_active<=0;capture_bank<=0;
   ready<=0;ready_bank<=0;bad<=0;samples<=0;pixels<=0;
  end else begin
   if(out_boundary&&ready)begin
    display_valid<=1;display_bank<=ready_bank;ready<=0;
   end
   if(src_start&&!ready)begin
    capture_active<=1;capture_bank<=display_valid?~display_bank:1'b0;
    samples<=0;pixels<=0;bad<=0;
   end
   if(pixel)begin
    pixels<=pixels+1'b1;
    if(!src_good||{sy,sx}!=pixels)bad<=1;
   end
   if(sample)samples<=samples+1'b1;
   if(last)begin
    capture_active<=0;
    if(!bad&&src_good&&samples==14336&&pixels==57343)begin ready<=1;ready_bank<=capture_bank;end
   end
  end
 end
endmodule


module toki_shift_aware_handover(
 input wire clk,reset,request_full,cache_valid,content_ready,compat,
 input wire ce,input wire [8:0] nh,nv,
 input wire signed [5:0] requested_shift,
 input wire fit_required,fit_active,
 output reg signed [5:0] shift=0,
 output reg full_selected=0,output wire [8:0] oh,ov,
 output wire hs,vs,shifted_vs,de,
 output reg [8:0] full_v=0
);
 reg full_compat=0;
 wire [8:0] full_total=full_compat?310:308;
 wire [8:0] full_start=full_compat?288:286;
 wire [8:0] new_total=compat?310:308;
 wire [8:0] new_start=compat?288:286;
 function automatic [8:0] shifted(input [8:0] total,start,input signed [5:0] offset);
  reg signed [10:0] t;
  begin t=$signed({2'b00,start})+$signed({{5{offset[5]}},offset});
  if(t<0)t=t+$signed({2'b00,total});
  if(t>=$signed({2'b00,total}))t=t-$signed({2'b00,total});
  shifted=t[8:0];end
 endfunction
 function automatic [9:0] distance(input [8:0] line,start,total);
  distance=start>line?{1'b0,start}-{1'b0,line}:{1'b0,total}+{1'b0,start}-{1'b0,line};
 endfunction
 function automatic pulse(input [8:0] line,start,total);
  reg [9:0] delta;
  begin delta=line>=start?line-start:total+line-start;pulse=delta<3;end
 endfunction
 wire [8:0] native_shift=shifted(258,247,shift);
 wire [8:0] full_shift=shifted(full_total,full_start,shift);
 wire [8:0] new_shift=shifted(new_total,new_start,shift);
 wire [8:0] nnext=nv==257?0:nv+1'b1;
 wire [8:0] fnext=full_v==full_total-1?0:full_v+1'b1;
 wire [8:0] cur_start=full_selected?full_start:9'd247;
 wire [8:0] cur_shift=full_selected?full_shift:native_shift;
 wire [8:0] cur_total=full_selected?full_total:9'd258;
 assign oh=nh;assign ov=full_selected?full_v:nv;
 assign hs=!(nh>=301&&nh<331);
 assign vs=!pulse(ov,cur_start,cur_total);
 assign shifted_vs=!pulse(ov,cur_shift,cur_total);
 assign de=full_selected?(nh>=16&&nh<240&&full_v>=24&&full_v<280):(nh<256&&nv>=16&&nv<240);
 reg raw_seen=0,shift_seen=0;
 reg [9:0] raw_age=0,shift_age=0;
 wire [10:0] entry_raw_gap=raw_age+distance(nnext,new_start,new_total)+1;
 wire [10:0] entry_shift_gap=shift_age+distance(nnext,new_shift,new_total)+1;
 wire [10:0] exit_raw_gap=raw_age+distance(nv,247,258);
 wire [10:0] exit_shift_gap=shift_age+distance(nv,native_shift,258);
 wire entry_blank=(nv==257||nv<15)&&nnext<16;
 wire exit_blank=(full_v<24||full_v>=280)&&(nv<16||nv>=240)&&(nnext<16||nnext>=240);
 wire safe_entry=raw_seen&&shift_seen&&entry_blank&&!fit_active&&$signed(shift)>=-6'sd5&&vs&&shifted_vs
  &&!pulse(nnext,new_start,new_total)&&!pulse(nnext,new_shift,new_total)
  &&entry_raw_gap>=258&&entry_raw_gap<=new_total&&entry_shift_gap>=258&&entry_shift_gap<=new_total;
 wire safe_exit=raw_seen&&shift_seen&&exit_blank&&vs&&shifted_vs
  &&!pulse(nnext,247,258)&&!pulse(nnext,native_shift,258)
  &&exit_raw_gap>=258&&exit_raw_gap<=full_total&&exit_shift_gap>=258&&exit_shift_gap<=full_total;
 wire want=request_full&&cache_valid&&content_ready;
 // Move the sync by at most one line per completed raster. Commit only
 // after a complete pulse, while geometry is stable; never truncate it.
 // Keep VS in the real blanking interval, including the CRT line buffer.
 // Fit mode has the narrowest safe envelope. Defer fit admission until
 // the existing output has slewed inside it; native/full retain more range.
 wire signed [5:0] min_shift=full_selected?-6'sd5:fit_required?6'sd0:want?-6'sd5:-6'sd6;
 wire signed [5:0] max_shift=(!full_selected&&fit_required)?6'sd12:6'sd15;
 wire signed [5:0] safe_shift=requested_shift<min_shift?min_shift:requested_shift>max_shift?max_shift:requested_shift;
 wire signed [5:0] step_shift=shift<safe_shift?shift+6'sd1:shift-6'sd1;
 wire [8:0] step_start=shifted(cur_total,cur_start,step_shift);
 wire [10:0] step_gap=shift_age+distance(ov,step_start,cur_total);
 wire [10:0] step_expected=shift<safe_shift?cur_total+11'd1:cur_total-11'd1;
 wire step_ok=shift!=safe_shift&&shift_seen&&shift_age==3&&shifted_vs
    &&!(want&&!full_selected&&safe_entry)&&!(!want&&full_selected&&safe_exit)&&step_gap==step_expected;
 always @(posedge clk)begin
  if(reset)begin full_selected<=0;full_v<=0;full_compat<=0;raw_seen<=0;shift_seen<=0;raw_age<=0;shift_age<=0;shift<=0;end
  else if(ce&&nh==389)begin
   if(step_ok)shift<=step_shift;
   if(ov==cur_start)begin raw_age<=1;raw_seen<=1;end else if(raw_age<1023)raw_age<=raw_age+1'b1;
   if(ov==cur_shift)begin shift_age<=1;shift_seen<=1;end else if(shift_age<1023)shift_age<=shift_age+1'b1;
   if(!full_selected)begin
    full_v<=0;
    if(want&&safe_entry)begin full_selected<=1;full_v<=nnext;full_compat<=compat;end
   end else begin
    full_v<=fnext;
    if(!want&&safe_exit)begin full_selected<=0;full_v<=0;end
   end
  end
 end
endmodule


// Manual player pause. Only the main CPU stops at its existing safe boundary.
// Raster, memory service, OSD and native sound-chip clocks keep running.
// Audio output is muted while paused; no reset or splash is inserted.
// Requests while jukebox owns the CPU are ignored. Holding a control or
// keyboard typematic repeat cannot repeatedly toggle the pause state.
module toki_manual_pause_T975(
 input wire clk,reset,allow,
 input wire [10:0] ps2_key,
 input wire joy,menu,
 output reg paused=0,
 output wire toggle
);
 reg last_ps2=0,key_down=0,last_joy=0,last_menu=0;
 wire event_ps2=ps2_key[10]!=last_ps2;
 wire p_key=ps2_key[8:0]==9'h04d;
 assign toggle=!reset&&allow&&((event_ps2&&p_key&&ps2_key[9]&&!key_down)||(joy&&!last_joy)||(menu&&!last_menu));
 always @(posedge clk)begin
  last_ps2<=ps2_key[10];last_joy<=joy;last_menu<=menu;
  if(event_ps2&&p_key)key_down<=ps2_key[9];
  if(reset||!allow)paused<=0;
  else if(toggle)paused<=!paused;
 end
endmodule


// Independent logical reset and physical SDRAM toggle epoch.
// Never change an issued physical command until its matching ACK.
// CPU/cache reset discards the client reply but drains the physical command.
// No reset-induced token transition is forwarded to the controller.
module toki_sdram_toggle_epoch_T977(
 input wire clk,phy_reset,logical_reset,
 input wire client_req,input wire [23:0] client_addr,input wire [15:0] client_data,
 input wire client_hi,client_lo,
 output reg client_ack=0,output reg [15:0] client_dout=0,
 output reg phy_req=0,output reg [23:0] phy_addr=0,output reg [15:0] phy_data=0,
 output reg phy_hi=0,output reg phy_lo=0,
 input wire phy_ack,input wire [15:0] phy_dout,
 output reg active=0,output reg discarded=0,
 output reg retired=0,output reg [23:0] retired_addr=0,output reg [15:0] retired_data=0,
 output reg retired_hi=0,output reg retired_lo=0
);
 reg token=0,drop_reply=0;
 always @(posedge clk)begin
  retired<=0;discarded<=0;
  if(phy_reset)begin
   client_ack<=0;client_dout<=0;phy_req<=0;phy_addr<=0;phy_data<=0;phy_hi<=0;phy_lo<=0;
   active<=0;token<=0;drop_reply<=0;retired_addr<=0;retired_data<=0;retired_hi<=0;retired_lo<=0;
  end else begin
   if(logical_reset)begin client_ack<=0;client_dout<=0;if(active)drop_reply<=1;end
   if(active)begin
    if(phy_ack==phy_req)begin
     active<=0;retired<=1;retired_addr<=phy_addr;retired_data<=phy_data;retired_hi<=phy_hi;retired_lo<=phy_lo;
     if(!logical_reset&&!drop_reply)begin client_ack<=token;client_dout<=phy_dout;end
     else discarded<=1;
     drop_reply<=0;phy_hi<=0;phy_lo<=0;
    end
   end else if(!logical_reset&&client_req!=client_ack&&phy_req==phy_ack)begin
    token<=client_req;phy_addr<=client_addr;phy_data<=client_data;phy_hi<=client_hi;phy_lo<=client_lo;
    phy_req<=~phy_req;active<=1;drop_reply<=0;
   end
  end
 end
endmodule

// TV2247, original Rainbow Islands ROM MUSIC ONLY stereo-window controls.
// Menu has ONE launch action. LEFT/RIGHT focus six stereo transport buttons;
// UP/DOWN browse title without interrupting sound; A operates focused button;
// Fire/B is Exit. PREV/NEXT skip and PLAY immediately.
// All 17 slots are authenticated ROM COMMANDS; some ending titles unverified. No SFX commands or anonymous numeric 00..FF in this player.
// Source-only: Pause is a non-destructive output MUTE, not falsely marketed
// a mute/restart. Resume releases original sound timing from the exact phase.
// Controller never edits original Z80, 68000 CPU/ROM or NVRAM.
// Tested in native Icarus before selecting as active Quartus source.
module bazset_toki_stereo_controller_T980 #(
  parameter integer CLK_HZ=48000000,
  parameter integer NAV_COOLDOWN=1200000
)(
 input wire clk,reset,
 input wire open_button,available,
 input wire [15:0] joy,
 output reg panel_active=1'b0,
 output reg [5:0] track=6'd0, // browsing selection
 output reg [5:0] playing_track=6'd0, // last original ROM PLAY command, never browse
 output reg [2:0] focus=3'd1,
 output reg [1:0] playback=2'd0,  // STOPPED/PLAYING/PAUSE-MUTED
 output reg play_pulse=1'b0,
 output reg stop_pulse=1'b0,
 output reg [7:0] play_command=8'h10,
 output wire pause_muted
);
 localparam STOPPED=2'd0, PLAYING=2'd1, MUTED=2'd2;
 localparam PREV=3'd0,PLAY=3'd1,PAUSE=3'd2,STOP=3'd3,
            NEXT=3'd4,CLOSE=3'd5;
 reg open_d=1'b0,ok_d=1'b0,back_d=1'b0;
 reg [3:0] joy_d=0;
 localparam integer CW=$clog2(NAV_COOLDOWN+1);
 reg [CW-1:0] nav_counter=0;
 wire nav_ok=nav_counter==0;
 wire up_pulse=joy[3] && !joy_d[3] && nav_ok;
 wire down_pulse=joy[2] && !joy_d[2] && nav_ok;
 wire left_pulse=joy[1] && !joy_d[1] && nav_ok;
 wire right_pulse=joy[0] && !joy_d[0] && nav_ok;
 wire ok_pulse=joy[4] && !ok_d;
 wire back_pulse=joy[5] && !back_d;
 assign pause_muted=panel_active && playback==MUTED;
 function automatic [7:0] rom_music(input [5:0] n);
  begin
   case(n)
    6'd0:rom_music=8'h10;
    6'd1:rom_music=8'h17;
    6'd2:rom_music=8'h14;
    6'd3:rom_music=8'h19;
    6'd4:rom_music=8'h18;
    6'd5:rom_music=8'h12;
    6'd6:rom_music=8'h13;
    6'd7:rom_music=8'h15;
    6'd8:rom_music=8'h16;
    6'd9:rom_music=8'h1a;
    6'd10:rom_music=8'h1b;
    6'd11:rom_music=8'h04;
    6'd12:rom_music=8'h32;
    6'd13:rom_music=8'h34;
    6'd14:rom_music=8'h35;
    6'd15:rom_music=8'h38;
    6'd16:rom_music=8'h39;
    6'd17:rom_music=8'h01;
    6'd18:rom_music=8'h02;
    6'd19:rom_music=8'h05;
    6'd20:rom_music=8'h36;
    6'd21:rom_music=8'h37;
    6'd22:rom_music=8'h3a;
    6'd23:rom_music=8'h3b;
    6'd24:rom_music=8'h3c;
    6'd25:rom_music=8'h46;
    6'd26:rom_music=8'h47;
    6'd27:rom_music=8'h48;
    6'd28:rom_music=8'h49;
    6'd29:rom_music=8'h4a;
    6'd30:rom_music=8'h4d;
    6'd31:rom_music=8'h4e;
    6'd32:rom_music=8'h4f;
    6'd33:rom_music=8'h50;
    6'd34:rom_music=8'h51;
    6'd35:rom_music=8'h52;
    6'd36:rom_music=8'h54;
    6'd37:rom_music=8'h55;
    6'd38:rom_music=8'h58;
    6'd39:rom_music=8'h59;
    6'd40:rom_music=8'h5a;
    6'd41:rom_music=8'h5c;
    6'd42:rom_music=8'h5d;
    6'd43:rom_music=8'h5e;
    6'd44:rom_music=8'h5f;
    6'd45:rom_music=8'h60;
    6'd46:rom_music=8'h62;
    6'd47:rom_music=8'h63;
    6'd48:rom_music=8'h64;
    6'd49:rom_music=8'h65;
    6'd50:rom_music=8'h67;
    6'd51:rom_music=8'h69;
    6'd52:rom_music=8'h6a;
    6'd53:rom_music=8'h4b;
    6'd54:rom_music=8'h4c;
    6'd55:rom_music=8'h56;
    6'd56:rom_music=8'h61;
    6'd57:rom_music=8'h53;
    6'd58:rom_music=8'h5b;
    6'd59:rom_music=8'h33;
    default:rom_music=8'h10;
   endcase
  end
 endfunction
 always @(posedge clk) begin
  open_d<=open_button;
  ok_d<=joy[4];back_d<=joy[5];joy_d<=joy[3:0];
  play_pulse<=0;stop_pulse<=0;
  if(nav_counter!=0)nav_counter<=nav_counter-1'b1;
  if(reset)begin
   // Sample held controls during reset; require a fresh edge afterward.
   panel_active<=0;track<=0;playing_track<=0;focus<=PLAY;playback<=STOPPED;
   play_command<=8'h10;nav_counter<=0;play_pulse<=0;stop_pulse<=0;
  end else if(open_button && !open_d)begin
   if(panel_active)begin
    panel_active<=0;
    stop_pulse<=playback!=STOPPED;
    playback<=STOPPED;
   end else if(available) begin
    panel_active<=1;
    focus<=PLAY;nav_counter<=0;
   end
  end else if(panel_active)begin
   if(back_pulse) begin
    // B/Fire exits; session drains and restarts the active game music.
    panel_active<=0;
    stop_pulse<=playback!=STOPPED;
    playback<=STOPPED;
   end else if(left_pulse)begin
    // Select the actual stereo button, not the track.
    focus<=focus==PREV?CLOSE:focus-1'b1;
    nav_counter<=NAV_COOLDOWN;
   end else if(right_pulse)begin
    focus<=focus==CLOSE?PREV:focus+1'b1;
    nav_counter<=NAV_COOLDOWN;
   end else if(up_pulse)begin
    // Browse a song title without cutting the currently audible cue.
    track<=track==0?6'd59:track-1'b1;
    nav_counter<=NAV_COOLDOWN;
   end else if(down_pulse)begin
    track<=track==59?6'd0:track+1'b1;
    nav_counter<=NAV_COOLDOWN;
   end else if(ok_pulse)begin
    case(focus)
     PREV:begin
       // A on '<' is TRUE skip: play adjacent ORIGINAL ROM song.
       track<=track==0?6'd59:track-1'b1;
       play_command<=rom_music(track==0?6'd59:track-1'b1);
       playing_track<=track==0?6'd59:track-1'b1;
       play_pulse<=1'b1;
       playback<=PLAYING;
     end
     PLAY:begin
       // If paused, PLAY resumes native chip state and waveform phase.
       if(playback==MUTED)playback<=PLAYING;
       else begin
         play_command<=rom_music(track);
         playing_track<=track;
         play_pulse<=1'b1;
         playback<=PLAYING;
       end
     end
     PAUSE:begin
       // Hold native chip state at a drained command boundary.
       if(playback==PLAYING)playback<=MUTED;
       else if(playback==MUTED)playback<=PLAYING;
     end
     STOP:begin
       stop_pulse<=playback!=STOPPED;
       playback<=STOPPED;
     end
     NEXT:begin
       track<=track==59?6'd0:track+1'b1;
       play_command<=rom_music(track==59?6'd0:track+1'b1);
       playing_track<=track==59?6'd0:track+1'b1;
       play_pulse<=1'b1;
       playback<=PLAYING;
     end
     CLOSE:begin
       panel_active<=0;
       stop_pulse<=playback!=STOPPED;
       playback<=STOPPED;
     end
    endcase
   end
  end
 end
endmodule

// TV2694 true Quartus17 TV2692 native worst40 all jukebox char path; no divided x.
// TV2666 honest ORIGINAL MAME 1987 Round28 missing seven-diamond ending label.
// TV2652 narrower 7x8 original stereo jukebox, native < > glyphs, grounded ending scene names.
// TV2501: genuine 320x224 FPGA RGB stereo panel, 6 distinct transport buttons.
// Controller navigation (not a Windows/HTML widget): LEFT/RIGHT highlight button;
// UP/DOWN select track, Jump/A clicks, Fire/B exits. Skip immediately plays ROM.
// Original 17 exact command codes, truthful provisional ending titles and original
// MiSTer font are preserved. Video overlay never controls 54B NVRAM save/load.
module bazset_toki_stereo_overlay_T980(
 input wire clk,reset,
 input wire [8:0] hpos,vpos,
 input wire active,
 input wire [5:0] track, // selected via UP/DOWN
 input wire [5:0] now_playing_track, // original Z80 command last PLAYed
 input wire [2:0] focus,
 input wire [1:0] playback,
 output wire overlay_on,
 output wire [23:0] overlay_rgb
);
 wire [9:0] ux={1'b0,hpos},uy={1'b0,vpos};
 wire panel=active && ux<=10'd223 &&
                    uy>=10'd20 && uy<=10'd218;
 wire border=panel && (ux<=10'd3 || ux>=10'd220 ||
                       uy<=10'd24 || uy>=10'd214);
 wire lcd=panel && ux>=10'd5 && ux<=10'd218 &&
                    uy>=10'd66 && uy<=10'd121;
 wire title_panel=panel && uy>=10'd30 && uy<=10'd52;
 wire transport=panel && ux>=10'd5 && ux<=10'd218 &&
                          uy>=10'd135 && uy<=10'd160;
 // TV2652 7-pixel cell width, original 8-row MiSTer font retained.
 // Six 40-pixel buttons receive five 7px chars with a 2px left inset.
  // TV2694 replacement for previous generic x/7 and x%7 logic.
  // 30 fixed original-MiSTer 7px cells, balanced comparisons
  // synthesized to about five levels; no variable division hardware.
  function automatic [8:0] tv2694_fixed7_col_and_x(input [9:0] x);
   reg [2:0] rem;
   begin
    rem=3'd0;tv2694_fixed7_col_and_x={6'd30,3'd0};
    if(x<10'd210) begin
        if(x<10'd105) begin
          if(x<10'd49) begin
            if(x<10'd21) begin
              if(x<10'd7) begin
                begin
                 rem=x-10'd0;
                 tv2694_fixed7_col_and_x={6'd0,rem};
                end
              end else begin
                if(x<10'd14) begin
                  begin
                   rem=x-10'd7;
                   tv2694_fixed7_col_and_x={6'd1,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd14;
                   tv2694_fixed7_col_and_x={6'd2,rem};
                  end
                end
              end
            end else begin
              if(x<10'd35) begin
                if(x<10'd28) begin
                  begin
                   rem=x-10'd21;
                   tv2694_fixed7_col_and_x={6'd3,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd28;
                   tv2694_fixed7_col_and_x={6'd4,rem};
                  end
                end
              end else begin
                if(x<10'd42) begin
                  begin
                   rem=x-10'd35;
                   tv2694_fixed7_col_and_x={6'd5,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd42;
                   tv2694_fixed7_col_and_x={6'd6,rem};
                  end
                end
              end
            end
          end else begin
            if(x<10'd77) begin
              if(x<10'd63) begin
                if(x<10'd56) begin
                  begin
                   rem=x-10'd49;
                   tv2694_fixed7_col_and_x={6'd7,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd56;
                   tv2694_fixed7_col_and_x={6'd8,rem};
                  end
                end
              end else begin
                if(x<10'd70) begin
                  begin
                   rem=x-10'd63;
                   tv2694_fixed7_col_and_x={6'd9,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd70;
                   tv2694_fixed7_col_and_x={6'd10,rem};
                  end
                end
              end
            end else begin
              if(x<10'd91) begin
                if(x<10'd84) begin
                  begin
                   rem=x-10'd77;
                   tv2694_fixed7_col_and_x={6'd11,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd84;
                   tv2694_fixed7_col_and_x={6'd12,rem};
                  end
                end
              end else begin
                if(x<10'd98) begin
                  begin
                   rem=x-10'd91;
                   tv2694_fixed7_col_and_x={6'd13,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd98;
                   tv2694_fixed7_col_and_x={6'd14,rem};
                  end
                end
              end
            end
          end
        end else begin
          if(x<10'd154) begin
            if(x<10'd126) begin
              if(x<10'd112) begin
                begin
                 rem=x-10'd105;
                 tv2694_fixed7_col_and_x={6'd15,rem};
                end
              end else begin
                if(x<10'd119) begin
                  begin
                   rem=x-10'd112;
                   tv2694_fixed7_col_and_x={6'd16,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd119;
                   tv2694_fixed7_col_and_x={6'd17,rem};
                  end
                end
              end
            end else begin
              if(x<10'd140) begin
                if(x<10'd133) begin
                  begin
                   rem=x-10'd126;
                   tv2694_fixed7_col_and_x={6'd18,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd133;
                   tv2694_fixed7_col_and_x={6'd19,rem};
                  end
                end
              end else begin
                if(x<10'd147) begin
                  begin
                   rem=x-10'd140;
                   tv2694_fixed7_col_and_x={6'd20,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd147;
                   tv2694_fixed7_col_and_x={6'd21,rem};
                  end
                end
              end
            end
          end else begin
            if(x<10'd182) begin
              if(x<10'd168) begin
                if(x<10'd161) begin
                  begin
                   rem=x-10'd154;
                   tv2694_fixed7_col_and_x={6'd22,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd161;
                   tv2694_fixed7_col_and_x={6'd23,rem};
                  end
                end
              end else begin
                if(x<10'd175) begin
                  begin
                   rem=x-10'd168;
                   tv2694_fixed7_col_and_x={6'd24,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd175;
                   tv2694_fixed7_col_and_x={6'd25,rem};
                  end
                end
              end
            end else begin
              if(x<10'd196) begin
                if(x<10'd189) begin
                  begin
                   rem=x-10'd182;
                   tv2694_fixed7_col_and_x={6'd26,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd189;
                   tv2694_fixed7_col_and_x={6'd27,rem};
                  end
                end
              end else begin
                if(x<10'd203) begin
                  begin
                   rem=x-10'd196;
                   tv2694_fixed7_col_and_x={6'd28,rem};
                  end
                end else begin
                  begin
                   rem=x-10'd203;
                   tv2694_fixed7_col_and_x={6'd29,rem};
                  end
                end
              end
            end
          end
        end
    end
   end
  endfunction
  wire [9:0] txtdx=ux-10'd7;
  // Six 35-pixel slots are exactly five 7-pixel cells each.
  // Within the visible text region (7 <= x < 217), the global
  // character and remainder are identical to slot-local arithmetic.
  wire [8:0] plain_coord=tv2694_fixed7_col_and_x(txtdx);
  wire [5:0] col=plain_coord[8:3];
  wire [2:0] small_cx=plain_coord[2:0];
  wire small_font_inside=txtdx<10'd210;
 wire [2:0] gy=uy-10'd35;
 wire [2:0] slot=
    (ux<10'd42)?3'd0:
    (ux<10'd77)?3'd1:
    (ux<10'd112)?3'd2:
    (ux<10'd147)?3'd3:
    (ux<10'd182)?3'd4:3'd5;
 wire inside_slots=transport && ux>=10'd7 && ux<10'd217;
 wire chosen=inside_slots && slot==focus;
 wire slot_separator=inside_slots &&
    (ux==10'd7 || ux==10'd41 || ux==10'd42 || ux==10'd76 ||
     ux==10'd77 || ux==10'd111 || ux==10'd112 || ux==10'd146 ||
     ux==10'd147 || ux==10'd181 || ux==10'd182 || ux==10'd216 ||
     uy==10'd135 || uy==10'd160);
 wire [5:0] text_col=col;
 wire [2:0] cx=small_cx;
 reg [2:0] row=0,cy=0;
 reg on_row=0;
 always @*begin
   row=0;cy=0;on_row=0;
   if(active && ux>=10'd7 && ux<10'd217)begin
     if(uy>=10'd35 && uy<=10'd42)begin row=0;cy=uy-10'd35;on_row=1;end
     else if(uy>=10'd77 && uy<=10'd84)begin row=1;cy=uy-10'd77;on_row=1;end
     else if(uy>=10'd100 && uy<=10'd107)begin row=2;cy=uy-10'd100;on_row=1;end
     else if(uy>=10'd143 && uy<=10'd150)begin row=3;cy=uy-10'd143;on_row=1;end
     else if(uy>=10'd171 && uy<=10'd178)begin row=4;cy=uy-10'd171;on_row=1;end
     else if(uy>=10'd191 && uy<=10'd198)begin row=5;cy=uy-10'd191;on_row=1;end
     else if(uy>=10'd205 && uy<=10'd212)begin row=6;cy=uy-10'd205;on_row=1;end
   end
 end
 function automatic [239:0] track_text(input [5:0] t);
  begin
   case(t)
      6'd0:track_text="  STAGES 1 AND 3-6            ";
      6'd1:track_text="  STAGE 2                     ";
      6'd2:track_text="  BOSS BATTLE                 ";
      6'd3:track_text="  HIGH SCORE / INTRO          ";
      6'd4:track_text="  STAGE INTRO                 ";
      6'd5:track_text="  STAGE CLEAR                 ";
      6'd6:track_text="  GAME OVER                   ";
      6'd7:track_text="  FINAL BOSS                  ";
      6'd8:track_text="  CART RIDE                   ";
      6'd9:track_text="  NAME ENTRY                  ";
      6'd10:track_text="  FINAL STAGE CLEAR           ";
      6'd11:track_text="  OBJECT BREAK                ";
      6'd12:track_text="  ENEMY DEFEAT                ";
      6'd13:track_text="  LANDING / BOUNCE            ";
      6'd14:track_text="  OBJECT LAUNCH               ";
      6'd15:track_text="  PLAYER HITS ENEMY           ";
      6'd16:track_text="  JUMP                        ";
      6'd17:track_text="  ROM 01 (FM)                 ";
      6'd18:track_text="  CONTINUE TICK               ";
      6'd19:track_text="  EXTRA LIFE                  ";
      6'd20:track_text="  ENEMY PROJECTILE            ";
      6'd21:track_text="  CANNON FIRE                 ";
      6'd22:track_text="  BOOSTED JUMP                ";
      6'd23:track_text="  Ice Platform Reform         ";
      6'd24:track_text="  GOLD PICKUP                 ";
      6'd25:track_text="  LINKED OBJECT DEFEAT        ";
      6'd26:track_text="  NORMAL SHOT                 ";
      6'd27:track_text="  BIG BALLS                   ";
      6'd28:track_text="  WHIRLER                     ";
      6'd29:track_text="  THREE-WAY SHOT              ";
      6'd30:track_text="  FLAMER                      ";
      6'd31:track_text="  Ice Platform Break          ";
      6'd32:track_text="  SHOT HITS ENEMY             ";
      6'd33:track_text="  FALLING OBJECT BREAK        ";
      6'd34:track_text="  PALETTE FLASH               ";
      6'd35:track_text="  TERRAIN IMPACT              ";
      6'd36:track_text="  OBJECT SPAWN / BREAKUP      ";
      6'd37:track_text="  WEIGHT LAUNCH               ";
      6'd38:track_text="  OBJECT ANIMATION / LANDING  ";
      6'd39:track_text="  ENEMY DEFEAT B              ";
      6'd40:track_text="  ENEMY DEFEAT C              ";
      6'd41:track_text="  DEFEAT ANIMATION PULSE      ";
      6'd42:track_text="  SHOT DEFLECTION             ";
      6'd43:track_text="  MOTION / IMPACT             ";
      6'd44:track_text="  OBJECT DESTRUCTION          ";
      6'd45:track_text="  STAGE 3 BOSS ANIMATION      ";
      6'd46:track_text="  ENEMY CHARGE / PROJECTILE   ";
      6'd47:track_text="  ENEMY WIND-UP               ";
      6'd48:track_text="  BOSS MOTION / BREAKUP       ";
      6'd49:track_text="  CONTINUE HELP               ";
      6'd50:track_text="  PLAYER DEATH                ";
      6'd51:track_text="  STAGE 1 SUB-BOSS RETREAT    ";
      6'd52:track_text="  STAGE 3 BOSS BREAKUP        ";
      6'd53:track_text="  LAVA 4B                     ";
      6'd54:track_text="  LAVA 4C                     ";
      6'd55:track_text="  DEBRIS SCATTER              ";
      6'd56:track_text="  BOSS BREAKUP                ";
      6'd57:track_text="  ENEMY DEFEAT A              ";
      6'd58:track_text="  ENEMY DEFEAT D              ";
      6'd59:track_text="  ROM 33 (FM)                 ";
    default:track_text="  UNKNOWN TRACK               ";
   endcase
  end
 endfunction
 // Six 40-pixel physical button slots each hold exactly five characters.
 // They are drawn as real individually highlighted keys, not one menu line.
 localparam [239:0] TRANSPORT_LABELS =
   {"  <  ","PLAY ","PAUSE","STOP ","  >  ","EXIT "};
 localparam [239:0] BANNER="         TOKI STEREO          ";
 localparam [239:0] LCD_TITLE="          NOW PLAYING         ";
 localparam [239:0] HELP=" UP/DOWN SONG  LEFT/RIGHT KEY  ";
 localparam [239:0] NONE="       NO TRACK PLAYING       ";
 localparam [239:0] FOOTER="    JUMP SELECT  FIRE EXIT    ";
 localparam [239:0] PLAYING="     PLAYING - ORIGINAL ROM   ";
 localparam [239:0] PAUSED="    PAUSED - SOUND HELD      ";
 localparam [239:0] STOPPED="     STOPPED / READY         ";
 wire [239:0] selected_title=track_text(track);
 reg [239:0] line;
 always @*begin
   case(row)
   3'd0:line=BANNER;
   3'd1:line=LCD_TITLE;
   3'd2:line=(playback==2'd0)?NONE:track_text(now_playing_track);
   3'd3:line=TRANSPORT_LABELS;
   3'd4:line={"SEL:",selected_title[239:32]};
   3'd5:line=(playback==2'd1)?PLAYING:
              (playback==2'd2)?PAUSED:STOPPED;
   3'd6:line=FOOTER;
   default:line=30'h0;
   endcase
 end
 // The font ships INSIDE the original core bitstream (rtl/bazset_stereo_font.hex).
 reg [7:0] char_q=8'h20;
 reg [2:0] cx_q=0,cy_q=0,row_q=0;
 reg active_q=0,pan_q=0,border_q=0,lcd_q=0,title_q=0;
 reg trans_q=0,choice_q=0,sep_q=0,validtext_q=0;
 wire valid_col=text_col<6'd30;
 always @(posedge clk)begin
   char_q<=valid_col?line[239-({text_col,3'b000}) -: 8]:8'h20;
   cx_q<=cx;cy_q<=cy;row_q<=row;
   active_q<=active;pan_q<=panel;border_q<=border;lcd_q<=lcd;
   title_q<=title_panel;trans_q<=transport;
   choice_q<=chosen;sep_q<=slot_separator;
   validtext_q<=on_row && valid_col && small_font_inside;
 end
 (* ramstyle="M10K" *) reg [7:0] font_rom[0:767];
 initial $readmemh("rtl/bazset_stereo_font.hex",font_rom);
 wire [6:0] idx=(char_q>=8'h20 && char_q<=8'h7F)?
                char_q[6:0]-7'h20:7'd0;
 wire [9:0] addr={idx,cy_q};
   // Original MiSTer 8x8 source font has BOTH ASCII '<' (3C) and '>' (3E)
  // glyph rows all ZERO. Supply ONLY these two pixel glyphs locally.
  // This never rewrites rtl/bazset_stereo_font.hex, and all normal text is original.
  function automatic [7:0] tv2652_arrow_glyph(input [7:0] ascii, input [2:0] y);
   begin
    case (y)
     3'd0:tv2652_arrow_glyph=8'b00000000;
     3'd1:tv2652_arrow_glyph=(ascii==8'h3C)?8'b00001000:8'b00100000;
     3'd2:tv2652_arrow_glyph=(ascii==8'h3C)?8'b00010000:8'b00010000;
     3'd3:tv2652_arrow_glyph=(ascii==8'h3C)?8'b00100000:8'b00001000;
     3'd4:tv2652_arrow_glyph=(ascii==8'h3C)?8'b00010000:8'b00010000;
     3'd5:tv2652_arrow_glyph=(ascii==8'h3C)?8'b00001000:8'b00100000;
     default:tv2652_arrow_glyph=8'b00000000;
    endcase
   end
  endfunction
  reg [7:0] font_row=0;
 reg [2:0] cx_d=0,row_d=0;
 reg pan_d=0,border_d=0,lcd_d=0,title_d=0,trans_d=0;
 reg choice_d=0,sep_d=0,text_d=0;
 always @(posedge clk)begin
   font_row<=((char_q==8'h3C) || (char_q==8'h3E)) ?
       tv2652_arrow_glyph(char_q,cy_q) : font_rom[addr];
   cx_d<=cx_q;row_d<=row_q;
   pan_d<=pan_q;border_d<=border_q;lcd_d<=lcd_q;
   title_d<=title_q;trans_d<=trans_q;
   choice_d<=choice_q;sep_d<=sep_q;text_d<=validtext_q;
 end
 wire ink=text_d && font_row[3'd7-cx_d];
 reg [23:0] color;
 always @*begin
   color=24'h111726;
   if(title_d) color=24'h1B324C;
   if(lcd_d)color=24'h020F15;
   if(trans_d)color=24'h25354B;
   if(choice_d)color=24'hF3BA59;
   if(sep_d)color=choice_d?24'hFFF0CC:24'h789CB1;
   if(border_d)color=24'hEAA347;
   if(ink)begin
     if(row_d==3'd2)color=24'h96FFC4;
     else if(row_d==3'd3 && choice_d)color=24'h0A1421;
     else if(row_d==3'd5)color=24'hF3D69A;
     else color=24'hEAF5FF;
   end
 end
 assign overlay_on=pan_d;
 assign overlay_rgb=color;
endmodule



// Drain each native sound command, including its idle handshake, before
// issuing the next. On exit stop the panel cue, then restart the most
// recent still-active game music. No game reset or work RAM mutation.
// This preserves gameplay, not the exact phase of the pre-entry song.
module toki_stereo_session_T980(
 input wire clk,reset,panel,quiesced,busy,play,stop,
 input wire [7:0] selected,
 input wire music_valid,input wire [7:0] music_cue,
 input wire controls_clear,sound_pending,
 output wire hold_cpu,owned,block_score,
 output reg request=0,stop_command=0,output reg [7:0] command=0,output wire reset_game,release_hold);
 localparam IDLE=3'd0,OPEN=3'd1,STOPPING=3'd2,REPLAY=3'd3,DRAIN=3'd4,RELEASE=3'd5;
 reg [2:0] state=IDLE;
 reg pending=0,pending_stop=0,dirty=0;
 reg [7:0] saved=0;
 // Wait for the bridge and native command latch to finish; no synthetic
 // ACK or timeout-based cancellation. A physical reset always releases.
 wire ready=owned&&!busy&&!request&&!sound_pending;
 assign hold_cpu=panel||state!=IDLE;
 assign owned=hold_cpu&&quiesced;
 assign block_score=hold_cpu;
 assign reset_game=1'b0;
 // Clean exit must not run the muted sound while waiting for controls.
 // Dirty exit runs STOP/REPLAY/drain; hold only when release is safe.
 assign release_hold=(state==RELEASE)||((state==OPEN)&&!panel&&!dirty);
 always @(posedge clk)begin
  request<=0;
  if(reset)begin state<=IDLE;pending<=0;dirty<=0;stop_command<=0;command<=0;end
  else case(state)
   IDLE:if(panel)begin state<=OPEN;dirty<=0;pending<=0;end
   OPEN:begin
    if(!panel)begin pending<=0;state<=dirty?STOPPING:RELEASE;end
    else if(play||stop)begin pending<=1;pending_stop<=stop;saved<=selected;end
    else if(pending&&ready)begin
     request<=1;stop_command<=pending_stop;command<=saved;pending<=0;dirty<=1;
    end
   end
   STOPPING:if(ready)begin request<=1;stop_command<=1;command<=8'hff;state<=REPLAY;end
   REPLAY:if(ready)begin
    if(music_valid)begin request<=1;stop_command<=0;command<=music_cue;end
    state<=DRAIN;
   end
   DRAIN:if(ready)state<=RELEASE;
   RELEASE:if(controls_clear)begin state<=IDLE;dirty<=0;end
   default:state<=IDLE;
  endcase
 end
endmodule

module toki_game_music_tracker_T984(
 input wire clk,reset,frame_tick,held,game_strobe,
 input wire [2:0] game_index,input wire [7:0] game_data,
 output reg valid=0,output reg [7:0] cue=0);
 reg [7:0] code=0,control=0;
 reg [11:0] remaining=0;
 reg finite=0;
 always @(posedge clk)begin
  if(reset)begin code<=0;control<=0;valid<=0;cue<=0;remaining<=0;finite<=0;end
  else begin
   if(frame_tick&&!held&&valid&&finite)begin
    if(remaining<=1)begin valid<=0;remaining<=0;end
    else remaining<=remaining-1'b1;
   end
   if(game_strobe)case(game_index)
    3'd0:code<=game_data;
    3'd1:control<=game_data;
    3'd4:begin
     if(code==8'hff&&control==8'h82)begin valid<=0;remaining<=0;finite<=0;end
     else if(control==8'h80)case(code)
      8'h10,8'h14,8'h15,8'h16,8'h17,8'h18,8'h1b:begin valid<=1;cue<=code;finite<=0;remaining<=0;end
      8'h12:begin valid<=1;cue<=code;finite<=1;remaining<=12'd283;end
      8'h13:begin valid<=1;cue<=code;finite<=1;remaining<=12'd307;end
      8'h19:begin valid<=1;cue<=code;finite<=1;remaining<=12'd1278;end
      8'h1a:begin valid<=1;cue<=code;finite<=1;remaining<=12'd1189;end
      default:;
     endcase
    end
    default:;
   endcase
  end
 end
endmodule


module toki_score_restore_recovery_T1006(
 input wire clk,loader_reset,rom_download,user_reset,partial_failure,
 output reg restore_suppressed=0,output wire recovery_reset);
 assign recovery_reset=partial_failure&&!loader_reset&&!rom_download;
 always @(posedge clk)begin
  if(loader_reset||rom_download||user_reset)restore_suppressed<=0;
  else if(partial_failure)restore_suppressed<=1;
 end
endmodule

module toki_stereo_session_T1015(
 input wire clk,reset,panel,quiesced,busy,play,stop,
 input wire [7:0] selected,
 input wire controls_clear,sound_pending,context_busy,context_valid,context_done,
 output wire hold_cpu,owned,block_score,context_hold,
 output reg request=0,output reg stop_command=0,output reg [7:0] command=0,
 output reg capture=0,output reg restore=0);
 localparam IDLE=3'd0,OPEN=3'd1,CAPTURE_WAIT=3'd2,
 AUDITION=3'd3,CLOSE_DRAIN=3'd4,RESTORE_WAIT=3'd5,RELEASE=3'd6;
 reg [2:0] state=IDLE;
 reg pending=0,pending_stop=0,dirty=0;
 reg [7:0] saved=0;
 assign hold_cpu=panel||state!=IDLE;
 assign owned=hold_cpu&&quiesced;
 assign block_score=hold_cpu;
 wire ready=owned&&!busy&&!request&&!sound_pending&&!context_busy;
 // Combine with the existing drained-command pause condition.
 // First play changes UI playback immediately, but may not unfreeze
 // the original song before the context has been captured.
 assign context_hold=hold_cpu&&(state!=AUDITION||!panel||!dirty);
 always @(posedge clk)begin
  request<=0;capture<=0;restore<=0;
  if(reset)begin
   state<=IDLE;pending<=0;dirty<=0;pending_stop<=0;saved<=0;
   stop_command<=0;command<=0;
  end else begin
   if(panel&&state!=CLOSE_DRAIN&&state!=RESTORE_WAIT&&state!=RELEASE&&(play||stop))begin
    pending<=1;pending_stop<=stop;saved<=selected;
   end
   case(state)
    IDLE:if(panel)begin state<=OPEN;dirty<=0;end
    OPEN:if(!panel)begin state<=RELEASE;pending<=0;end
         else if(pending&&ready)begin capture<=1;state<=CAPTURE_WAIT;end
    CAPTURE_WAIT:begin
     if(!panel)pending<=0;
     if(context_done&&context_valid&&!context_busy)begin
      state<=panel?AUDITION:RELEASE;
     end
    end
    AUDITION:if(!panel)begin state<=dirty?CLOSE_DRAIN:RELEASE;pending<=0;end
     else if(pending&&ready&&context_valid&&!(play||stop))begin
      request<=1;stop_command<=pending_stop;command<=saved;pending<=0;dirty<=1;
     end
    CLOSE_DRAIN:if(ready&&context_valid)begin restore<=1;state<=RESTORE_WAIT;end
    RESTORE_WAIT:if(context_done&&context_valid&&!context_busy)begin
     state<=RELEASE;dirty<=0;
    end
    RELEASE:if(controls_clear&&!panel)begin state<=IDLE;pending<=0;dirty<=0;end
    default:state<=IDLE;
   endcase
  end
 end
endmodule



module toki_audio_reset_rollback_T1037(
 input wire clk,game_reset,cache_reset,request,normal_restore,context_valid,context_busy,
 output wire rollback,audio_reset,cache_reset_out,context_reset,
 output reg dirty=0);
 reg deferred_game=0,deferred_cache=0;
 assign rollback=(game_reset||cache_reset)&&dirty&&context_valid&&!context_busy;
 assign audio_reset=(game_reset||deferred_game)&&!rollback;
 assign cache_reset_out=(cache_reset||deferred_cache)&&!rollback;
 assign context_reset=audio_reset||cache_reset_out;
 always @(posedge clk)begin
  deferred_game<=rollback&&game_reset;
  deferred_cache<=rollback&&cache_reset;
  if(game_reset||cache_reset||normal_restore)dirty<=0;
  else if(request)dirty<=1;
 end
endmodule



module toki_museum_control_T1138(input clk,reset,open_button,available,quiesced,controls_clear,
 input [5:0] joy, output wire hold, output wire panel, output reg [3:0] exhibit=0);
 reg [1:0] state=0;reg old_open=0;reg [5:0] old_joy=0;
 wire admit=open_button&&!old_open&&available&&!reset;
 assign hold=state!=0||admit;
 assign panel=state==2;
 always @(posedge clk)begin
  old_open<=open_button;old_joy<=joy;
  if(reset)begin state<=0;exhibit<=0;end
  else case(state)
   0:if(admit)begin state<=1;exhibit<=0;end
   1:if(quiesced&&controls_clear)state<=2;
   2:if(joy[5]&&!old_joy[5])state<=3;
     else if(joy[0]&&!old_joy[0]&&!joy[1])exhibit<=exhibit==4'd8 ? 4'd0 : exhibit+1'b1;
     else if(joy[1]&&!old_joy[1]&&!joy[0])exhibit<=exhibit==0 ? 4'd8 : exhibit-1'b1;
   3:if(controls_clear)state<=0;
  endcase
 end
endmodule

module toki_museum_screen_T1138(input clk,cache_reset,upload_valid,input [23:0] upload_addr,
 input [15:0] upload_data,input rom_ready,input [3:0] exhibit,input [8:0] hpos,vpos,
 output wire ready,output wire [23:0] rgb);
 localparam integer WORDS=2304;
 (* ramstyle="M10K" *) reg [15:0] art[0:WORDS-1];
 reg [12:0] count=0;reg error=0;reg sel;reg [5:0] slot;
 always @* begin sel=1;slot=0;case(upload_addr[23:6])
 18'h03906:slot=6'd0;
 18'h03907:slot=6'd1;
 18'h03908:slot=6'd2;
 18'h03909:slot=6'd3;
 18'h0390a:slot=6'd4;
 18'h0392b:slot=6'd5;
 18'h0392c:slot=6'd6;
 18'h0392d:slot=6'd7;
 18'h0392e:slot=6'd8;
 18'h03a93:slot=6'd9;
 18'h03a94:slot=6'd10;
 18'h03a95:slot=6'd11;
 18'h03a96:slot=6'd12;
 18'h03bbc:slot=6'd13;
 18'h03bbd:slot=6'd14;
 18'h03bbe:slot=6'd15;
 18'h03c36:slot=6'd16;
 18'h03c37:slot=6'd17;
 18'h03c56:slot=6'd18;
 18'h03c57:slot=6'd19;
 18'h03c58:slot=6'd20;
 18'h03c59:slot=6'd21;
 18'h03c66:slot=6'd22;
 18'h03c67:slot=6'd23;
 18'h03c68:slot=6'd24;
 18'h03c69:slot=6'd25;
 18'h042a5:slot=6'd26;
 18'h042a6:slot=6'd27;
 18'h042a7:slot=6'd28;
 18'h042a8:slot=6'd29;
 18'h042a9:slot=6'd30;
 18'h042aa:slot=6'd31;
 18'h051c6:slot=6'd32;
 18'h051c7:slot=6'd33;
 18'h051c8:slot=6'd34;
 18'h051c9:slot=6'd35;
 default:sel=0;
 endcase end
 wire [11:0] wa={slot,upload_addr[5:0]};
 always @(posedge clk)begin
  if(!cache_reset&&upload_valid&&sel)art[wa]<={upload_data[7:0],upload_data[15:8]};
  if(cache_reset)begin count<=0;error<=0;end
  else if(upload_valid&&sel)begin
   if(count!=13'(wa)||count>=WORDS)error<=1;
   else count<=count+1'b1;
  end
 end
 assign ready=rom_ready&&count==WORDS&&!error;
 // Shared geometry for native 2x art. Origins and extents are
 // data, not nine independent coordinate subtractors and hit trees.
 reg [8:0] x0,y0;
 reg [1:0] cols,rows;
 reg [5:0] base;
 reg [3:0] bank;
 always_comb begin
  x0=80;y0=72;cols=2;rows=2;base=0;bank=0;
  case(exhibit)
   0:begin base=9;bank=10;end
   1:begin x0=64;cols=3;base=0;bank=7;end
   2:begin base=5;bank=9;end
   3:begin y0=56;rows=3;base=26;bank=14;end
   4:begin base=32;bank=1;end
   5:begin x0=64;y0=88;cols=3;rows=1;base=13;bank=3;end
   6:begin x0=96;cols=1;base=16;bank=5;end
   7:begin base=18;bank=5;end
   8:begin base=22;bank=3;end
   default:begin cols=0;rows=0;end
  endcase
 end
 wire [8:0] xrel=hpos-x0,yrel=vpos-y0;
 wire [7:0] dx=xrel[8:1],dy=yrel[8:1];
 wire [1:0] txi=dx[5:4],tyi=dy[5:4];
 wire inside_rect=hpos>=x0&&vpos>=y0&&xrel<{2'b0,cols,5'b0}&&yrel<{2'b0,rows,5'b0};
 // All original exhibits are column-major. Alligator has one
 // absent tile in its top-right corner; compact slot4 is below it.
 wire hole=exhibit==1&&txi==2&&tyi==0;
 wire hit=inside_rect&&!hole;
 wire flip=1'b0;
 wire [3:0] col_offset=rows==3 ? ({2'b0,txi}+{1'b0,txi,1'b0}) :
                         rows==2 ? {1'b0,txi,1'b0}:{2'b0,txi};
 wire [5:0] rs=exhibit==1&&txi==2?6'd4:base+{2'b0,col_offset}+{4'b0,tyi};
 wire [3:0] sx=flip?~dx[3:0]:dx[3:0];
 wire [5:0] wi={sx[3],dy[3:0],sx[2]};
 reg [15:0] word_q;reg [1:0] bit_q;reg hit_q;reg [3:0] bank_q;
 always @(posedge clk)begin
  word_q<=art[{rs,wi}];bit_q<=sx[1:0];hit_q<=hit&&ready;bank_q<=bank;
 end
 wire [3:0] pen={word_q[{2'b11,bit_q}],word_q[{2'b10,bit_q}],word_q[{2'b01,bit_q}],word_q[{2'b00,bit_q}]};
 reg [11:0] pal;
 always @* begin pal=0;case({bank_q,pen})
 8'ha0:pal=12'h88f;
 8'ha1:pal=12'h55f;
 8'ha2:pal=12'h30c;
 8'ha3:pal=12'h30a;
 8'ha4:pal=12'h208;
 8'ha5:pal=12'h206;
 8'ha6:pal=12'h1ff;
 8'ha7:pal=12'h0df;
 8'ha8:pal=12'h0af;
 8'ha9:pal=12'h05b;
 8'haa:pal=12'hf26;
 8'hab:pal=12'hb15;
 8'hac:pal=12'hfff;
 8'had:pal=12'hbbb;
 8'hae:pal=12'h999;
 8'haf:pal=12'h000;
 8'h70:pal=12'h131;
 8'h71:pal=12'h142;
 8'h72:pal=12'h153;
 8'h73:pal=12'h164;
 8'h74:pal=12'h175;
 8'h75:pal=12'h186;
 8'h76:pal=12'h197;
 8'h77:pal=12'h077;
 8'h78:pal=12'h099;
 8'h79:pal=12'h0dd;
 8'h7a:pal=12'h008;
 8'h7b:pal=12'h111;
 8'h7c:pal=12'hbbb;
 8'h7d:pal=12'h999;
 8'h7e:pal=12'h777;
 8'h7f:pal=12'h000;
 8'h90:pal=12'h2f7;
 8'h91:pal=12'h1c6;
 8'h92:pal=12'h1a5;
 8'h93:pal=12'h183;
 8'h94:pal=12'h262;
 8'h95:pal=12'h252;
 8'h96:pal=12'h27f;
 8'h97:pal=12'h05f;
 8'h98:pal=12'h03d;
 8'h99:pal=12'h01a;
 8'h9a:pal=12'h027;
 8'h9b:pal=12'h000;
 8'h9c:pal=12'hfff;
 8'h9d:pal=12'hbbb;
 8'h9e:pal=12'h888;
 8'h9f:pal=12'h000;
 8'he0:pal=12'hccc;
 8'he1:pal=12'h999;
 8'he2:pal=12'h777;
 8'he3:pal=12'h555;
 8'he4:pal=12'h444;
 8'he5:pal=12'h333;
 8'he6:pal=12'h16a;
 8'he7:pal=12'h159;
 8'he8:pal=12'h148;
 8'he9:pal=12'h026;
 8'hea:pal=12'h013;
 8'heb:pal=12'h5af;
 8'hec:pal=12'h38f;
 8'hed:pal=12'h279;
 8'hee:pal=12'h257;
 8'hef:pal=12'h000;
 8'h10:pal=12'heee;
 8'h11:pal=12'hfca;
 8'h12:pal=12'hfa8;
 8'h13:pal=12'he96;
 8'h14:pal=12'he65;
 8'h15:pal=12'hb33;
 8'h16:pal=12'h801;
 8'h17:pal=12'h006;
 8'h18:pal=12'h028;
 8'h19:pal=12'h039;
 8'h1a:pal=12'h05b;
 8'h1b:pal=12'h07d;
 8'h1c:pal=12'h08f;
 8'h1d:pal=12'h1af;
 8'h1e:pal=12'h8ef;
 8'h1f:pal=12'h000;
 8'h30:pal=12'hbea;
 8'h31:pal=12'hbd9;
 8'h32:pal=12'hbc8;
 8'h33:pal=12'hbb7;
 8'h34:pal=12'hba6;
 8'h35:pal=12'hb95;
 8'h36:pal=12'hb74;
 8'h37:pal=12'hb63;
 8'h38:pal=12'hb53;
 8'h39:pal=12'hb43;
 8'h3a:pal=12'hb22;
 8'h3b:pal=12'ha00;
 8'h3c:pal=12'h900;
 8'h3d:pal=12'h800;
 8'h3e:pal=12'h700;
 8'h3f:pal=12'h000;
 8'h50:pal=12'h9ef;
 8'h51:pal=12'h19f;
 8'h52:pal=12'h079;
 8'h53:pal=12'h057;
 8'h54:pal=12'h046;
 8'h55:pal=12'h000;
 8'h56:pal=12'hccc;
 8'h57:pal=12'haaa;
 8'h58:pal=12'h999;
 8'h59:pal=12'h888;
 8'h5a:pal=12'h777;
 8'h5b:pal=12'h666;
 8'h5c:pal=12'h333;
 8'h5d:pal=12'h444;
 8'h5e:pal=12'h555;
 8'h5f:pal=12'h000;
 default:;endcase end
 // Same native 8x8 font as the existing jukebox. 26 characters max.
 reg [207:0] line;reg text_on;reg [2:0] ty;
 always @* begin
  line=0;text_on=0;ty=vpos[2:0];
  case(vpos[8:3])
 9'd3:begin line="CUTTING ROOM FLOOR        ";text_on=1;end
 9'd5:begin text_on=1;case(exhibit)
 4'd0:line="1/9 PINK WEIGHT           ";
 4'd1:line="2/9 ALLIGATOR             ";
 4'd2:line="3/9 GREEN SNAKE           ";
 4'd3:line="4/9 VERTICAL BLASTUMS     ";
 4'd4:line="5/9 MAGIC LAMP            ";
 4'd5:line="6/9 ICE PLATFORM          ";
 4'd6:line="7/9 MOVING CHAIN          ";
 4'd7:line="8/9 BOULDER               ";
 4'd8:line="9/9 FIREBALL              ";
 default:;endcase end
 9'd20:begin text_on=1;case(exhibit)
 4'd0:line="Alternate weight art.     ";
 4'd1:line="Surviving enemy artwork.  ";
 4'd2:line="Surviving snake artwork.  ";
 4'd3:line="Alternate attack artwork. ";
 4'd4:line="Item art in the ROM.      ";
 4'd5:line="Alternate platform art.   ";
 4'd6:line="Animation code survives.  ";
 4'd7:line="Surviving scenery art.    ";
 4'd8:line="Surviving scenery art.    ";
 default:;endcase end
 9'd22:begin text_on=1;case(exhibit)
 4'd0:line="Restored as an extra.     ";
 4'd1:line="Original use unconfirmed. ";
 4'd2:line="Original use unconfirmed. ";
 4'd3:line="Restored as an extra.     ";
 4'd4:line="Original use unconfirmed. ";
 4'd5:line="Restored as an extra.     ";
 4'd6:line="Placement unconfirmed.    ";
 4'd7:line="Original use unconfirmed. ";
 4'd8:line="Original use unconfirmed. ";
 default:;endcase end
 9'd24:begin line="Research: TCRF.NET        ";text_on=1;end
 9'd26:begin line="LEFT RIGHT  FIRE: EXIT    ";text_on=1;end
 default:;endcase end
 wire [8:0] tx=hpos-9'd8;
 wire [7:0] ch=line[207-8*tx[7:3]-:8];
 wire [6:0] ci=(ch>=32&&ch<=127)?ch[6:0]-7'd32:7'd0;
 (* ramstyle="M10K" *) reg [7:0] font[0:767];
 initial $readmemh("rtl/bazset_stereo_font.hex",font);
 reg [7:0] glyph;reg [2:0] gx;reg text_q;
 always @(posedge clk)begin
  glyph<=font[{ci,ty}];gx<=tx[2:0];
  text_q<=text_on&&hpos>=8&&hpos<216;
 end
 assign rgb=(text_q&&glyph[7-gx])?24'hffffff:
   (hit_q&&pen!=15)?{{2{pal[3:0]}},{2{pal[7:4]}},{2{pal[11:8]}}}:24'h101018;
endmodule

module toki_region_detect_T1218(input wire clk,reset,new_rom,upload_valid,input wire [24:1] upload_addr,input wire [15:0] upload_data,output wire known,japan);
reg [2:0] world_seen=0,japan_seen=0;
always @(posedge clk)begin
 if(reset||new_rom)begin world_seen<=0;japan_seen<=0;end
 else if(upload_valid)case(upload_addr)
  24'h0002f4:begin world_seen[0]<=upload_data==16'h0462;japan_seen[0]<=upload_data==16'h04c6;end
  24'h0002f9:begin world_seen[1]<=upload_data==16'h002a;japan_seen[1]<=upload_data==16'h0032;end
  24'h00030a:begin world_seen[2]<=upload_data==16'h0860;japan_seen[2]<=upload_data==16'h0868;end
  default:;
 endcase
end
assign known=(&world_seen)||(&japan_seen);
assign japan=(&japan_seen);
endmodule
