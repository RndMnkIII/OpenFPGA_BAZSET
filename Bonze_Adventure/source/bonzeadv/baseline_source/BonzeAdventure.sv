//============================================================================
// Bonze Adventure (Taito, 1988) - MiSTer FPGA core
//============================================================================
module emu
(
	input         CLK_50M,

	input         RESET,

	inout  [45:0] HPS_BUS,

	output        CLK_VIDEO,

	output        CE_PIXEL,

	output [12:0] VIDEO_ARX,
	output [12:0] VIDEO_ARY,

`ifdef MISTER_FB
	output        FB_EN,
	output  [4:0] FB_FORMAT,
	output [11:0] FB_WIDTH,
	output [11:0] FB_HEIGHT,
	output [31:0] FB_BASE,
	output [13:0] FB_STRIDE,
	input         FB_VBL,
	input         FB_LL,
	output        FB_FORCE_BLANK,
`endif

	output  [7:0] VGA_R,
	output  [7:0] VGA_G,
	output  [7:0] VGA_B,
	output        VGA_HS,
	output        VGA_VS,
	output        VGA_DE,
	output        VGA_F1,
	output [1:0]  VGA_SL,
	output        VGA_SCALER,
	output        VGA_DISABLE,

	input  [11:0] HDMI_WIDTH,
	input  [11:0] HDMI_HEIGHT,
	output        HDMI_FREEZE,
	output        HDMI_BLACKOUT,
	output        HDMI_BOB_DEINT,

	output        LED_USER,
	output  [1:0] LED_POWER,
	output  [1:0] LED_DISK,
	output  [1:0] BUTTONS,

	input         CLK_AUDIO,
	output [15:0] AUDIO_L,
	output [15:0] AUDIO_R,
	output        AUDIO_S,
	output  [1:0] AUDIO_MIX,

	inout   [3:0] ADC_BUS,

	output        SD_SCK,
	output        SD_MOSI,
	input         SD_MISO,
	output        SD_CS,
	input         SD_CD,

	output        SDRAM_CLK,
	output        SDRAM_CKE,
	output [12:0] SDRAM_A,
	output  [1:0] SDRAM_BA,
	inout  [15:0] SDRAM_DQ,
	output        SDRAM_DQML,
	output        SDRAM_DQMH,
	output        SDRAM_nCS,
	output        SDRAM_nCAS,
	output        SDRAM_nRAS,
	output        SDRAM_nWE,

	output        DDRAM_CLK,
	input         DDRAM_BUSY,
	output  [7:0] DDRAM_BURSTCNT,
	output [28:0] DDRAM_ADDR,
	input  [63:0] DDRAM_DOUT,
	input         DDRAM_DOUT_READY,
	output        DDRAM_RD,
	output [63:0] DDRAM_DIN,
	output  [7:0] DDRAM_BE,
	output        DDRAM_WE,

	input         UART_CTS,
	output        UART_RTS,
	input         UART_RXD,
	output        UART_TXD,
	output        UART_DTR,
	input         UART_DSR,

	input   [6:0] USER_IN,
	output  [6:0] USER_OUT,

	input         OSD_STATUS
);

assign ADC_BUS  = 'Z;
assign USER_OUT = '1;
assign {UART_RTS, UART_TXD, UART_DTR} = 0;
assign {SD_SCK, SD_MOSI, SD_CS} = 'Z;

assign VGA_F1 = 0;
assign VGA_SCALER = 0;
assign VGA_DISABLE = 0;
assign HDMI_FREEZE = 0;
assign HDMI_BLACKOUT = 0;
assign HDMI_BOB_DEINT = 0;

`ifdef MISTER_FB
assign FB_FORCE_BLANK = 1'b0;
`endif

assign AUDIO_S   = 1;       // signed samples
assign AUDIO_MIX = 0;

localparam [1:0] SOUND_PROBE = 2'd0;

wire        ioctl_download;
wire        direct_video;
wire [127:0] status;

assign LED_USER  = ioctl_download;
assign LED_DISK  = 0;
assign LED_POWER = 0;
assign BUTTONS   = 0;

wire [1:0] ar = status[33:32];
// MiSTer status bits power up as 0, so 60Hz is deliberately the default.
// Setting bit 34 selects the original ~60.05Hz arcade cadence instead.
wire       refresh_60 = ~status[34];

wire vid_direct_guard = direct_video;

wire [1:0] rot_sel    = vid_direct_guard ? 2'd0 : status[54:53];
wire       no_rotate  = (rot_sel == 2'd0);
wire       rotate_ccw = (rot_sel == 2'd2);
wire       vid_flip   = vid_direct_guard ? 1'b0 : status[55];

assign VIDEO_ARX = (!ar) ? (no_rotate ? 12'd4 : 12'd3) : (12'(ar) - 1'd1);
assign VIDEO_ARY = (!ar) ? (no_rotate ? 12'd3 : 12'd4) : 12'd0;

`include "build_id.v"
localparam CONF_STR = {
	"A.Taito C-Chip;;",
	"-;",
	"O[33:32],Aspect ratio,Original,Full Screen,[ARC1],[ARC2];",
	"O[34],Refresh,60Hz Refresh,60.05Hz Arcade;",
	"O[75:74],Auto Fire,Off,Fast,Medium,Slow;",
`ifdef MISTER_FB
	"H0O[54:53],Rotation,Off,CW,CCW;",
	"H0O[55],Flip (no rotation),Off,On;",
`endif
	"-;",
	"DIP;",
	"-;",
	"H1O[69:64],CRT H Position,",
		"0,+1,+2,+3,+4,+5,+6,+7,+8,+9,+10,+11,+12,+13,+14,+15,",
		"+16,+17,+18,+19,+20,+21,+22,+23,+24,+25,+26,+27,+28,+29,+30,+31,",
		"-32,-31,-30,-29,-28,-27,-26,-25,-24,-23,-22,-21,-20,-19,-18,-17,",
		"-16,-15,-14,-13,-12,-11,-10,-9,-8,-7,-6,-5,-4,-3,-2,-1;",
	"H1O[73:70],CRT V Position,",
		"0,+1,+2,+3,+4,+5,+6,+7,+8,-7,-6,-5,-4,-3,-2,-1;",
	"-;",
	"T[58],Save High Scores;",
	"-;",
	"R0,Reset;",
	"J1,Fire,Jump,Start 1P,Start 2P,Coin,Service,Pause;",
	"jn,A,B,Start,Select,R,L,X;",
	"V,v",`BUILD_DATE
};


wire clk_sys;   // 48 MHz game/system clock -- everything in the core runs
wire pll_locked;

pll pll
(
	.refclk(CLK_50M),
	.rst(1'b0),
	.outclk_0(clk_sys),    // 48.000 MHz
	.locked(pll_locked)
);

// MiSTer video boundary: use the proven game/video clock.
// Native game/raster stays on 48 MHz. External scanout is replayed at a
// fixed physical cadence so fractional CE jitter never reaches the display.
wire clk_video_stable;
wire video_pll_locked;
baz_video_pll u_baz_video_pll(
    .refclk(CLK_50M), .rst(1'b0),
    .outclk(clk_video_stable), .locked(video_pll_locked)
);
assign CLK_VIDEO = clk_video_stable;

reg [5:0] clk_div;
always @(posedge clk_sys) clk_div <= clk_div + 1'd1;

wire ce_8m  = (clk_div[2:0] == 0); // clk_sys/8  = 6 MHz  (NOT 8 MHz)
wire ce_4m  = (clk_div[3:0] == 0); // clk_sys/16 = 3 MHz  (NOT 4 MHz)

localparam [15:0] PIX_INC_NATIVE = 16'd9174;   // 60.0533 Hz with 432x259 raster
localparam [15:0] PIX_INC_60HZ   = 16'd9166;   // 60.0009 Hz compatibility mode

reg [16:0] pix_acc;
wire [15:0] pix_inc = refresh_60 ? PIX_INC_60HZ : PIX_INC_NATIVE;
always @(posedge clk_sys) pix_acc <= {1'b0, pix_acc[15:0]} + pix_inc;
wire ce_pix = pix_acc[16];



wire [31:0] joystick_0_w, joystick_1_w;
wire [21:0] gamma_bus;
wire        forced_scandoubler;

wire        ioctl_wr;
wire [26:0] ioctl_addr_w;
wire [7:0]  ioctl_dout;
wire [15:0] ioctl_index_w;
wire        ioctl_wait;

wire        ioctl_upload;
wire  [7:0] ioctl_din;
wire        ioctl_upload_req;

wire [10:0] ps2_key;

wire [127:0] status_w;
wire [1:0]   buttons;

hps_io #(.CONF_STR(CONF_STR)) hps_io
(
	.clk_sys(clk_sys),
	.HPS_BUS(HPS_BUS),

	.buttons(buttons),
	.status(status_w),
	.status_menumask({15'd0, direct_video}), // H0 hidden in Direct Video; H1 CRT controls always available

	.forced_scandoubler(forced_scandoubler),
	.gamma_bus(gamma_bus),
	.direct_video(direct_video),

	.ioctl_download(ioctl_download),
	.ioctl_wr(ioctl_wr),
	.ioctl_addr(ioctl_addr_w),
	.ioctl_dout(ioctl_dout),
	.ioctl_index(ioctl_index_w),
	.ioctl_wait(ioctl_wait),

	.ioctl_upload(ioctl_upload),
	.ioctl_upload_req(ioctl_upload_req),
	.ioctl_upload_index(8'd2),
	.ioctl_din(ioctl_din),
	.ioctl_rd(),

	.joystick_0(joystick_0_w),
	.joystick_1(joystick_1_w),

	.ps2_key(ps2_key)
);

wire [15:0] joystick_0 = joystick_0_w[15:0];
wire [15:0] joystick_1 = joystick_1_w[15:0];
wire [24:0] ioctl_addr = ioctl_addr_w[24:0];
wire [7:0]  ioctl_index = ioctl_index_w[7:0];
assign      status = status_w;   // full 128-bit status bus; declared up top

reg [7:0] sw[8];
initial begin
	sw[0] = 8'hFE;   // DSWA
	sw[1] = 8'hBF;   // DSWB
	sw[2] = 8'hFF; sw[3] = 8'hFF; sw[4] = 8'hFF;
	sw[5] = 8'hFF; sw[6] = 8'hFF; sw[7] = 8'hFF;
end
always @(posedge clk_sys) begin
	if (ioctl_wr && (ioctl_index == 8'd254) && !ioctl_addr[24:3])
		sw[ioctl_addr[2:0]] <= ioctl_dout;
end

// Keep player-start inputs separate. The previous ORed joy bus made P2's
// Start button assert both Start 1P and Start 2P at the same time.
wire [15:0] joy = joystick_0 | joystick_1;
wire m_start1  = joystick_0[6];
wire m_start2  = joystick_0[7] | joystick_1[6] | joystick_1[7];
wire m_coin1   = joy[8];
wire m_coin2   = 1'b0;      // no second coin slot mapped
wire m_service = joy[9];
wire m_pause   = joy[10];   // CONF_STR "J1,...,Service,Pause" -> bit 10



wire reset       = RESET | status[0] | buttons[1] | ~pll_locked | ioctl_download;

wire reset_video = RESET | buttons[1];

wire reset_dl    = RESET | buttons[1] | ~pll_locked;

reg pause_btn_d, paused;
always @(posedge clk_sys) begin
	pause_btn_d <= m_pause;
	if (reset || ioctl_download) paused <= 1'b0;
	else if (m_pause && !pause_btn_d) paused <= ~paused;
end


wire [7:0]  r, g, b;
wire        hs, vs, hblank, vblank;
wire [15:0] audio_l, audio_r;

wire dbg_cpu_alive;
wire dbg_ever_as, dbg_ever_dtack, dbg_unmapped;
wire dbg_pal_wr, dbg_tile_wr, dbg_spr_wr, dbg_cchip_acc;
wire dbg_gfx_dl, dbg_gfx_nz, dbg_tilemap_nz, dbg_pal_nz, dbg_pix_nz;
wire dbg_palword_nz, dbg_rgb_nz, dbg_vid_run;
wire dbg_live_idx, dbg_live_word, dbg_live_rgb, dbg_live_lbw, dbg_bg_stuck;
wire dbg_live_lbwnz, dbg_live_gfxnz;
wire dbg_live_pxnz, dbg_live_attrnz, dbg_live_codenz;
wire [15:0] dbg_v_tile, dbg_v_gfx, dbg_v_palwr, dbg_v_palrd,
            dbg_v_pixidx, dbg_v_scroll, dbg_v_cnt,
            dbg_v_cchip, dbg_v_tilewr, dbg_v_palwrc,
            dbg_v_rom0, dbg_v_rom1, dbg_v_rom2, dbg_v_rom3,
            dbg_v_cpua, dbg_v_buscnt, dbg_v_asstuck,
            dbg_dl0, dbg_dl1, dbg_dl2, dbg_dl3, dbg_dl4;
wire [7:0] dbg_unmapped_addr;
wire [8:0] dbg_vpos, dbg_hpos;
wire dbg_obj_req_event, dbg_obj_hit_event, dbg_obj_miss_event, dbg_obj_resp_event, dbg_obj_publish_event;
wire [23:1] dbg_obj_addr;
wire [63:0] dbg_obj_data;
wire dbg_obj_row_event, dbg_obj_commit_event;
wire [8:0] core_hpos, core_vpos;
wire [63:0] dbg_obj_row_words;
wire [15:0] dbg_obj_row_meta;
wire [8:0] dbg_obj_commit_x;
wire [3:0] dbg_obj_commit_pen;

// Bonze does not use Rainbow's legacy diagnostic buses. Tie them off so
// no undriven X-state can reach the copied diagnostic/CRT plumbing.
assign dbg_ever_as=1'b0; assign dbg_ever_dtack=1'b0;
assign dbg_pal_wr=1'b0; assign dbg_tile_wr=1'b0; assign dbg_spr_wr=1'b0; assign dbg_cchip_acc=1'b0;
assign dbg_gfx_dl=1'b0; assign dbg_gfx_nz=1'b0; assign dbg_tilemap_nz=1'b0; assign dbg_pal_nz=1'b0; assign dbg_pix_nz=1'b0;
assign dbg_palword_nz=1'b0; assign dbg_rgb_nz=1'b0; assign dbg_vid_run=1'b0;
assign dbg_live_idx=1'b0; assign dbg_live_word=1'b0; assign dbg_live_rgb=1'b0; assign dbg_live_lbw=1'b0; assign dbg_bg_stuck=1'b0;
assign dbg_live_lbwnz=1'b0; assign dbg_live_gfxnz=1'b0; assign dbg_live_pxnz=1'b0; assign dbg_live_attrnz=1'b0; assign dbg_live_codenz=1'b0;
assign dbg_v_tile=16'd0; assign dbg_v_gfx=16'd0; assign dbg_v_palwr=16'd0; assign dbg_v_palrd=16'd0;
assign dbg_v_pixidx=16'd0; assign dbg_v_scroll=16'd0; assign dbg_v_cnt=16'd0; assign dbg_v_cchip=16'd0;
assign dbg_v_tilewr=16'd0; assign dbg_v_palwrc=16'd0; assign dbg_v_rom0=16'd0; assign dbg_v_rom1=16'd0;
assign dbg_v_rom2=16'd0; assign dbg_v_rom3=16'd0; assign dbg_v_cpua=16'd0; assign dbg_v_buscnt=16'd0; assign dbg_v_asstuck=16'd0;
assign dbg_dl0=16'd0; assign dbg_dl1=16'd0; assign dbg_dl2=16'd0; assign dbg_dl3=16'd0; assign dbg_dl4=16'd0;
assign dbg_vpos=core_vpos; assign dbg_hpos=core_hpos;
assign dbg_obj_req_event=1'b0; assign dbg_obj_hit_event=1'b0; assign dbg_obj_miss_event=1'b0; assign dbg_obj_resp_event=1'b0; assign dbg_obj_publish_event=1'b0;
assign dbg_obj_addr='0; assign dbg_obj_data='0; assign dbg_obj_row_event=1'b0; assign dbg_obj_commit_event=1'b0;
assign dbg_obj_row_words='0; assign dbg_obj_row_meta='0; assign dbg_obj_commit_x='0; assign dbg_obj_commit_pen='0;

wire [24:1] sdram_addr0, sdram_addr1, sdram_addr2;
wire [15:0] sdram_din0, sdram_dout0, sdram_din1, sdram_dout1, sdram_din2, sdram_dout2;
wire        sdram_wrl0, sdram_wrh0, sdram_req0, sdram_ack0;
wire        sdram_wrl1, sdram_wrh1, sdram_req1, sdram_ack1;
wire        sdram_wrl2, sdram_wrh2, sdram_req2, sdram_ack2;
wire        sdram_lock2;
wire [3:0]  sdram_len2;
wire [15:0] sdram_burst_dout2;
wire        sdram_burst_valid2;

wire [23:0] bonze_unmapped_addr;
wire hs_busy_save, hs_save_done, hs_save_refused;
assign dbg_unmapped_addr = bonze_unmapped_addr[23:16];

// Flip Screen is not exposed until TC0100SCN flip is implemented completely.
// The PC0900J sprite generator already supports flip, but allowing the game to
// enter that mode while the tilemap remains unflipped would deliberately create
// a sprite/background mismatch. DSWA bit 1 is active-low, so force it OFF/high.
wire [7:0] bonze_dswa = sw[0] | 8'h02;

bonze_top core
(
	.clk_sys(clk_sys), .reset(reset), .reset_video(reset_video), .reset_dl(reset_dl),
	.joystick_0(joystick_0), .joystick_1(joystick_1),
	.coin1(m_coin1), .coin2(m_coin2), .start1(m_start1), .start2(m_start2), .service(m_service), .tilt(1'b0),
	.pause(paused), .autofire_mode(status[75:74]), .dswa(bonze_dswa), .dswb(sw[1]),
	.ioctl_download(ioctl_download), .ioctl_wr(ioctl_wr), .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout), .ioctl_index(ioctl_index),
	.hs_save_req(status[58]), .ioctl_upload(ioctl_upload), .ioctl_din(ioctl_din), .ioctl_upload_req(ioctl_upload_req), .ioctl_wait(ioctl_wait),
	.hs_busy_save(hs_busy_save), .hs_save_done(hs_save_done), .hs_save_refused(hs_save_refused),
	.sdram_addr(sdram_addr0), .sdram_din(sdram_din0), .sdram_dout(sdram_dout0), .sdram_wrl(sdram_wrl0), .sdram_wrh(sdram_wrh0), .sdram_req(sdram_req0), .sdram_ack(sdram_ack0),
	.gfx_addr(sdram_addr1), .gfx_din(sdram_din1), .gfx_dout(sdram_dout1), .gfx_wrl(sdram_wrl1), .gfx_wrh(sdram_wrh1), .gfx_req(sdram_req1), .gfx_ack(sdram_ack1),
	.obj_addr(sdram_addr2), .obj_din(sdram_din2), .obj_dout(sdram_dout2), .obj_wrl(sdram_wrl2), .obj_wrh(sdram_wrh2), .obj_req(sdram_req2), .obj_ack(sdram_ack2),
	.sdram_lock2(sdram_lock2), .sdram_len2(sdram_len2), .sdram_burst_dout2(sdram_burst_dout2), .sdram_burst_valid2(sdram_burst_valid2),
	.video_hpos(core_hpos), .video_vpos(core_vpos),
	.HBlank(hblank), .VBlank(vblank), .HSync(hs), .VSync(vs), .ce_pix(ce_pix), .R(r), .G(g), .B(b),
	.audio_l(audio_l), .audio_r(audio_r), .dbg_cpu_alive(dbg_cpu_alive), .dbg_unmapped(dbg_unmapped), .dbg_unmapped_addr(bonze_unmapped_addr)
);

reg  dbg_cpu_alive_d;
reg [23:0] cpu_stall_cnt;
reg        cpu_hung;
always @(posedge clk_sys) begin
	dbg_cpu_alive_d <= dbg_cpu_alive;
	if (reset) begin
		cpu_stall_cnt <= 0;
		cpu_hung      <= 1'b0;
	end else if (dbg_cpu_alive != dbg_cpu_alive_d) begin
		cpu_stall_cnt <= 0;                 // CPU ran a bus cycle
		cpu_hung      <= 1'b0;
	end else if (&cpu_stall_cnt) begin
		cpu_hung      <= 1'b1;              // no bus cycle for 2^24 clocks
	end else begin
		cpu_stall_cnt <= cpu_stall_cnt + 1'd1;
	end
end

reg sdram_ack_d;
reg [23:0] sdram_idle_cnt;
reg        sdram_dead;
always @(posedge clk_sys) begin
	sdram_ack_d <= sdram_ack0;
	if (reset) begin
		sdram_idle_cnt <= 0;
		sdram_dead     <= 1'b0;
	end else if (sdram_ack0 != sdram_ack_d) begin
		sdram_idle_cnt <= 0;
		sdram_dead     <= 1'b0;
	end else if (&sdram_idle_cnt) begin
		sdram_dead     <= 1'b1;
	end else begin
		sdram_idle_cnt <= sdram_idle_cnt + 1'd1;
	end
end


reg dl_done;
always @(posedge clk_sys) if (!pll_locked) dl_done <= 1'b0;
                          else if (ioctl_download) dl_done <= 1'b1;
reg dl_finished;
always @(posedge clk_sys) if (!pll_locked) dl_finished <= 1'b0;
                          else if (dl_done && !ioctl_download) dl_finished <= 1'b1;

reg ever_ack;
always @(posedge clk_sys) if (!pll_locked) ever_ack <= 1'b0;
                          else if (sdram_ack0 != sdram_ack_d) ever_ack <= 1'b1;

wire [2:0] dbg_bar = dbg_vpos[7:5];
function [3:0] dbgfont(input [3:0] d, input [2:0] r);
	case ({d, r})
		7'h00: dbgfont = 4'b1111;
		7'h01: dbgfont = 4'b1001;
		7'h02: dbgfont = 4'b1001;
		7'h03: dbgfont = 4'b1001;
		7'h04: dbgfont = 4'b1001;
		7'h05: dbgfont = 4'b1111;
		7'h08: dbgfont = 4'b0010;
		7'h09: dbgfont = 4'b0110;
		7'h0A: dbgfont = 4'b0010;
		7'h0B: dbgfont = 4'b0010;
		7'h0C: dbgfont = 4'b0010;
		7'h0D: dbgfont = 4'b0111;
		7'h10: dbgfont = 4'b1111;
		7'h11: dbgfont = 4'b0001;
		7'h12: dbgfont = 4'b1111;
		7'h13: dbgfont = 4'b1000;
		7'h14: dbgfont = 4'b1000;
		7'h15: dbgfont = 4'b1111;
		7'h18: dbgfont = 4'b1111;
		7'h19: dbgfont = 4'b0001;
		7'h1A: dbgfont = 4'b0111;
		7'h1B: dbgfont = 4'b0001;
		7'h1C: dbgfont = 4'b0001;
		7'h1D: dbgfont = 4'b1111;
		7'h20: dbgfont = 4'b1001;
		7'h21: dbgfont = 4'b1001;
		7'h22: dbgfont = 4'b1111;
		7'h23: dbgfont = 4'b0001;
		7'h24: dbgfont = 4'b0001;
		7'h25: dbgfont = 4'b0001;
		7'h28: dbgfont = 4'b1111;
		7'h29: dbgfont = 4'b1000;
		7'h2A: dbgfont = 4'b1111;
		7'h2B: dbgfont = 4'b0001;
		7'h2C: dbgfont = 4'b0001;
		7'h2D: dbgfont = 4'b1111;
		7'h30: dbgfont = 4'b1111;
		7'h31: dbgfont = 4'b1000;
		7'h32: dbgfont = 4'b1111;
		7'h33: dbgfont = 4'b1001;
		7'h34: dbgfont = 4'b1001;
		7'h35: dbgfont = 4'b1111;
		7'h38: dbgfont = 4'b1111;
		7'h39: dbgfont = 4'b0001;
		7'h3A: dbgfont = 4'b0010;
		7'h3B: dbgfont = 4'b0100;
		7'h3C: dbgfont = 4'b0100;
		7'h3D: dbgfont = 4'b0100;
		7'h40: dbgfont = 4'b1111;
		7'h41: dbgfont = 4'b1001;
		7'h42: dbgfont = 4'b1111;
		7'h43: dbgfont = 4'b1001;
		7'h44: dbgfont = 4'b1001;
		7'h45: dbgfont = 4'b1111;
		7'h48: dbgfont = 4'b1111;
		7'h49: dbgfont = 4'b1001;
		7'h4A: dbgfont = 4'b1111;
		7'h4B: dbgfont = 4'b0001;
		7'h4C: dbgfont = 4'b0001;
		7'h4D: dbgfont = 4'b1111;
		7'h50: dbgfont = 4'b0110;
		7'h51: dbgfont = 4'b1001;
		7'h52: dbgfont = 4'b1111;
		7'h53: dbgfont = 4'b1001;
		7'h54: dbgfont = 4'b1001;
		7'h55: dbgfont = 4'b1001;
		7'h58: dbgfont = 4'b1110;
		7'h59: dbgfont = 4'b1001;
		7'h5A: dbgfont = 4'b1110;
		7'h5B: dbgfont = 4'b1001;
		7'h5C: dbgfont = 4'b1001;
		7'h5D: dbgfont = 4'b1110;
		7'h60: dbgfont = 4'b1111;
		7'h61: dbgfont = 4'b1000;
		7'h62: dbgfont = 4'b1000;
		7'h63: dbgfont = 4'b1000;
		7'h64: dbgfont = 4'b1000;
		7'h65: dbgfont = 4'b1111;
		7'h68: dbgfont = 4'b1110;
		7'h69: dbgfont = 4'b1001;
		7'h6A: dbgfont = 4'b1001;
		7'h6B: dbgfont = 4'b1001;
		7'h6C: dbgfont = 4'b1001;
		7'h6D: dbgfont = 4'b1110;
		7'h70: dbgfont = 4'b1111;
		7'h71: dbgfont = 4'b1000;
		7'h72: dbgfont = 4'b1110;
		7'h73: dbgfont = 4'b1000;
		7'h74: dbgfont = 4'b1000;
		7'h75: dbgfont = 4'b1111;
		7'h78: dbgfont = 4'b1111;
		7'h79: dbgfont = 4'b1000;
		7'h7A: dbgfont = 4'b1110;
		7'h7B: dbgfont = 4'b1000;
		7'h7C: dbgfont = 4'b1000;
		7'h7D: dbgfont = 4'b1000;
		default: dbgfont = 4'b0000;
	endcase
endfunction

wire [8:0] vp = dbg_vpos;
wire [2:0] v_row = (vp <  9'd28) ? 3'd0 : (vp <  9'd56) ? 3'd1 :
                   (vp <  9'd84) ? 3'd2 : (vp < 9'd112) ? 3'd3 :
                   (vp < 9'd140) ? 3'd4 : (vp < 9'd168) ? 3'd5 :
                   (vp < 9'd196) ? 3'd6 :                 3'd7 ;
wire [8:0] v_rowtop = {6'd0,v_row} * 9'd28;
wire [4:0] v_yin    = vp - v_rowtop;
wire [8:0] v_x    = dbg_hpos - 9'd16;
wire [2:0] v_slot = v_x[8:0] / 9'd24;
wire [1:0] v_cx   = (v_x % 9'd24) / 9'd6;      // 0..3 within the glyph
wire [4:0] v_y    = v_yin;
wire [2:0] v_cy   = (v_y - 5'd4) >> 2;         // 0..5 within the glyph
wire v_inbox = (dbg_hpos >= 9'd16) && (v_slot < 3'd5) && (v_y >= 5'd2) && (v_y < 5'd26);

wire [15:0] v_status = {dbg_vid_run, dbg_live_idx, dbg_live_word, dbg_live_rgb,
                        dbg_live_lbw, dbg_live_pxnz, dbg_live_attrnz, dbg_live_codenz,
                        dbg_live_gfxnz, dbg_tilemap_nz, dbg_pal_nz, dbg_cchip_acc,
                        dbg_ever_as, dbg_ever_dtack, dbg_unmapped, dbg_bg_stuck};

wire [15:0] v_word = (v_row == 3'd0) ? dbg_v_rom0   :
                     (v_row == 3'd1) ? dbg_v_rom1   :
                     (v_row == 3'd2) ? dbg_v_rom2   :
                     (v_row == 3'd3) ? dbg_v_rom3   :
                     (v_row == 3'd4) ? dbg_v_cpua   :
                     (v_row == 3'd5) ? dbg_v_buscnt :
                     (v_row == 3'd6) ? dbg_v_asstuck:
                                       v_status     ;

wire [3:0] v_digit = (v_slot == 3'd0) ? {1'b0, v_row}   :
                     (v_slot == 3'd1) ? v_word[15:12]   :
                     (v_slot == 3'd2) ? v_word[11:8]    :
                     (v_slot == 3'd3) ? v_word[7:4]     :
                                        v_word[3:0]     ;

wire [3:0] v_fontrow = dbgfont(v_digit, v_cy);
wire       v_on      = v_inbox && v_fontrow[2'd3 - v_cx];
wire [23:0] dbg_rgb = v_on ? 24'hFFFFFF : 24'h000030;

wire sprite_diag_on;
wire [23:0] sprite_diag_rgb;
sprite_diag u_sprite_diag (
    .clk       (clk_sys),
    .reset     (reset),
    .page      (status[60:59]),
    .arm       (status[61]),
    .capture   (status[62]),
    .clear     (status[63]),
    .memcheck  (status[56]),
    .hpos      (dbg_hpos), .vpos(dbg_vpos),
    .req_event (dbg_obj_req_event), .hit_event(dbg_obj_hit_event),
    .miss_event(dbg_obj_miss_event), .resp_event(dbg_obj_resp_event),
    .publish_event(dbg_obj_publish_event),
    .event_addr(dbg_obj_addr), .event_data(dbg_obj_data),
    .row_event(dbg_obj_row_event), .row_words(dbg_obj_row_words), .row_meta(dbg_obj_row_meta),
    .commit_event(dbg_obj_commit_event), .commit_x(dbg_obj_commit_x), .commit_pen(dbg_obj_commit_pen),
    .build_id  (16'h0914),
    .overlay_on(sprite_diag_on), .overlay_rgb(sprite_diag_rgb)
);

wire pause_overlay_on;
wire [23:0] pause_overlay_rgb;
pause_overlay #(.H_VISIBLE(10'd320), .V_VISIBLE(10'd224), .V_FIRST(10'd24), .ROTATE(1'b0)) u_pause_overlay (
    .clk_sys(clk_sys), .hpos(core_hpos), .vpos(core_vpos), .pause(paused),
    .overlay_on(pause_overlay_on), .overlay_rgb(pause_overlay_rgb)
);
wire [23:0] rgb_game_raw = {r, g, b};

// High-score loading is deliberately silent. Only a user-initiated save
// gets Twin Hawk/Cadash-style feedback after the table is ready.
wire hs_message_on;
wire [23:0] hs_message_rgb;
hs_message #(
    .H_VISIBLE(10'd320), .V_VISIBLE(10'd224), .V_FIRST(10'd24),
    .ROTATE(1'b0), .HOLD_CLKS(144000000)
) u_hs_message (
    .clk_sys(clk_sys), .hpos(core_hpos), .vpos(core_vpos),
    .restored(1'b0),
    .busy_save(hs_busy_save), .save_done(hs_save_done),
    .save_refused(hs_save_refused),
    .overlay_on(hs_message_on), .overlay_rgb(hs_message_rgb)
);
wire [23:0] rgb_save_or_game = hs_message_on ? hs_message_rgb : rgb_game_raw;
// Pause panel wins if both overlays are active.
wire [23:0] rgb_game = pause_overlay_on ? pause_overlay_rgb : rgb_save_or_game;
wire [23:0] rgb_out = ioctl_download ? 24'h0000C0 : rgb_game; // blue while ROM stream loads

wire [7:0] av_r = rgb_out[23:16];
wire [7:0] av_g = rgb_out[15:8];
wire [7:0] av_b = rgb_out[7:0];


reg signed [5:0] crt_hpos_s = 6'sd0;
reg signed [4:0] crt_vpos_s = 5'sd0;
wire [3:0] crt_vraw = status[73:70];
wire signed [4:0] crt_vreq = (crt_vraw <= 4'd8) ? $signed({1'b0, crt_vraw}) : $signed({1'b1, crt_vraw});
always @(posedge clk_sys) begin
	if (ce_pix && (dbg_hpos == 9'd0) && (dbg_vpos == 9'd0)) begin
		crt_hpos_s <= $signed(status[69:64]);
		crt_vpos_s <= crt_vreq;
	end
end

wire signed [10:0] crt_h_phase_pre =
	$signed({2'b00, dbg_hpos}) - $signed({{5{crt_hpos_s[5]}}, crt_hpos_s});
wire signed [10:0] crt_v_phase_pre =
	$signed({2'b00, dbg_vpos}) - $signed({{6{crt_vpos_s[4]}}, crt_vpos_s});

// Bonze native raster from MAME / bonze_top/video.sv:
//   H: 320 visible + 24 front + 32 sync + 56 back = 432
//   V: 259 total, visible raw lines 24..247. Front porch is 248..254,
//      VSync 255..257, and the 25-line back porch wraps 258,0..23.
// Position controls move only the output sync phase; game/render cadence
// and active-video data are untouched.
wire signed [10:0] crt_h_phase = (crt_h_phase_pre < 0) ? (crt_h_phase_pre + 11'sd432) :
    (crt_h_phase_pre >= 11'sd432) ? (crt_h_phase_pre - 11'sd432) : crt_h_phase_pre;
wire signed [10:0] crt_v_phase = (crt_v_phase_pre < 0) ? (crt_v_phase_pre + 11'sd259) :
    (crt_v_phase_pre >= 11'sd259) ? (crt_v_phase_pre - 11'sd259) : crt_v_phase_pre;

wire crt_hs_shifted = (crt_h_phase >= 11'sd344) && (crt_h_phase < 11'sd376);
wire crt_vs_shifted = (crt_v_phase >= 11'sd255) && (crt_v_phase < 11'sd258);
wire crt_hs_out = (crt_hpos_s == 6'sd0) ? hs : crt_hs_shifted;
wire crt_vs_out = (crt_vpos_s == 5'sd0) ? vs : crt_vs_shifted;

// Proven Bonze/MiSTer output boundary. Keep the game renderer and normal
// scaler path on the native 48 MHz fractional CE stream. Direct Video uses
// a completed-pixel hold so RGB/sync do not change between CE strobes.
wire [23:0] held_rgb;
wire        held_hs, held_vs, held_de, held_ce;
video_pixel_hold u_video_pixel_hold (
    .clk(clk_sys), .ce_in(ce_pix), .rgb_in({av_r,av_g,av_b}),
    .hs_in(crt_hs_out), .vs_in(crt_vs_out),
    .de_in(~(hblank | vblank)),
    .rgb_out(held_rgb), .hs_out(held_hs), .vs_out(held_vs),
    .de_out(held_de), .ce_out(held_ce)
);

wire [23:0] vid_rgb = direct_video ? held_rgb : {av_r,av_g,av_b};
wire        vid_hs  = direct_video ? held_hs  : hs;
wire        vid_vs  = direct_video ? held_vs  : vs;
wire        vid_de  = direct_video ? held_de  : ~(hblank | vblank);
wire        vid_ce  = direct_video ? held_ce  : ce_pix;
wire        vga_hs  = direct_video ? held_hs : crt_hs_out;
wire        vga_vs  = direct_video ? held_vs : crt_vs_out;
wire [7:0] vid_r = vid_rgb[23:16];
wire [7:0] vid_g = vid_rgb[15:8];
wire [7:0] vid_b = vid_rgb[7:0];

// Output-only line retimer. Capture the exact post-CRT-position pixel stream,
// then replay 432 samples/line at uniform 54MHz/8 spacing. Native game timing
// and the framebuffer rotation writer remain on clk_sys.
wire [23:0] stable_rgb;
wire stable_hs, stable_vs, stable_de, stable_ce;
baz_video_line_retime #(.H_TOTAL(432), .DOT_DIV(8)) u_baz_video_retime (
    .clk_in(clk_sys), .reset_in(reset_video | ~video_pll_locked),
    .ce_in(vid_ce), .rgb_in({vid_r,vid_g,vid_b}),
    .hs_in(vga_hs), .vs_in(vga_vs), .de_in(vid_de),
    .clk_out(clk_video_stable),
    .rgb_out(stable_rgb), .hs_out(stable_hs), .vs_out(stable_vs),
    .de_out(stable_de), .ce_out(stable_ce)
);
assign VGA_R  = stable_rgb[23:16];
assign VGA_G  = stable_rgb[15:8];
assign VGA_B  = stable_rgb[7:0];
assign VGA_HS = stable_hs;
assign VGA_VS = stable_vs;
assign VGA_DE = stable_de;
assign CE_PIXEL = stable_ce;
assign VGA_SL = 2'b00;

`ifdef MISTER_FB
screen_rotate screen_rotate
(
	.CLK_VIDEO (clk_sys),
	.CE_PIXEL  (vid_ce),

	.VGA_R  (vid_r),  .VGA_G  (vid_g),  .VGA_B  (vid_b),
	.VGA_HS (vid_hs), .VGA_VS (vid_vs), .VGA_DE (vid_de),

	.rotate_ccw (rotate_ccw),
	.no_rotate  (no_rotate),
	.flip       (vid_flip),
	.video_rotated (),

	.FB_EN     (FB_EN),     .FB_FORMAT (FB_FORMAT),
	.FB_WIDTH  (FB_WIDTH),  .FB_HEIGHT (FB_HEIGHT),
	.FB_BASE   (FB_BASE),   .FB_STRIDE (FB_STRIDE),
	.FB_VBL    (FB_VBL),    .FB_LL     (FB_LL),

	.DDRAM_CLK      (DDRAM_CLK),      .DDRAM_BUSY (DDRAM_BUSY),
	.DDRAM_BURSTCNT (DDRAM_BURSTCNT), .DDRAM_ADDR (DDRAM_ADDR),
	.DDRAM_DIN      (DDRAM_DIN),      .DDRAM_BE   (DDRAM_BE),
	.DDRAM_WE       (DDRAM_WE),       .DDRAM_RD   (DDRAM_RD)
);
`else
assign DDRAM_CLK      = clk_sys;
assign DDRAM_BURSTCNT = 8'd0;
assign DDRAM_ADDR     = 29'd0;
assign DDRAM_DIN      = 64'd0;
assign DDRAM_BE       = 8'd0;
assign DDRAM_WE       = 1'b0;
assign DDRAM_RD       = 1'b0;
`endif


assign AUDIO_L = audio_l;
assign AUDIO_R = audio_r;


reg        sdram_init = 1'b1;
reg  [7:0] sdram_init_cnt = 8'd0;
always @(posedge clk_sys) begin
	if (!pll_locked) begin
		sdram_init_cnt <= 8'd0;
		sdram_init     <= 1'b1;
	end else if (sdram_init_cnt != 8'hFF) begin
		sdram_init_cnt <= sdram_init_cnt + 8'd1;
	end else begin
		sdram_init     <= 1'b0;          // falling edge, clock definitely running
	end
end


sdram #(.LINEAR_MAP(1'b1), .RT_PRIORITY(1'b1), .STARVE_LIMIT(3'd2),
	.SPRITE_RESERVE(1'b1)) sdram
(
	.SDRAM_CLK  (SDRAM_CLK),
	.SDRAM_CKE  (SDRAM_CKE),
	.SDRAM_A    (SDRAM_A),
	.SDRAM_BA   (SDRAM_BA),
	.SDRAM_DQ   (SDRAM_DQ),
	.SDRAM_DQML (SDRAM_DQML),
	.SDRAM_DQMH (SDRAM_DQMH),
	.SDRAM_nCS  (SDRAM_nCS),
	.SDRAM_nCAS (SDRAM_nCAS),
	.SDRAM_nRAS (SDRAM_nRAS),
	.SDRAM_nWE  (SDRAM_nWE),

	.init       (sdram_init),
	.clk        (clk_sys),

	.addr0 (sdram_addr0), .wrl0 (sdram_wrl0), .wrh0 (sdram_wrh0),
	.din0  (sdram_din0),  .dout0 (sdram_dout0),
	.req0  (sdram_req0),  .ack0  (sdram_ack0),

	.addr1 (sdram_addr1), .wrl1 (sdram_wrl1), .wrh1 (sdram_wrh1),
	.din1  (sdram_din1),  .dout1 (sdram_dout1),
	.req1  (sdram_req1),  .ack1  (sdram_ack1),

	.addr2 (sdram_addr2), .wrl2 (sdram_wrl2), .wrh2 (sdram_wrh2),
	.din2  (sdram_din2),  .dout2 (sdram_dout2),
	.req2  (sdram_req2),  .ack2  (sdram_ack2), .lock2 (sdram_lock2),

	.len2  (sdram_len2),
	.addr3 (24'd0), .len3 (4'd1),
	.req3  (1'b0),  .ack3 (),
	.burst_dout (sdram_burst_dout2), .burst_dout_valid (sdram_burst_valid2)
);

endmodule

