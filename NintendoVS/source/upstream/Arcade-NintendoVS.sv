//============================================================================
//
//  NintendoVS: arcade hardware for MiSTer
//  Copyright (C) 2026 Rodimus
//
//  Top level from the RodimusCoresMaster template (Konami82 / Pac-Man lineage, MikeJ / Sorgelig)
//
//  Permission is hereby granted, free of charge, to any person obtaining a
//  copy of this software and associated documentation files (the "Software"),
//  to deal in the Software without restriction, including without limitation
//  the rights to use, copy, modify, merge, publish, distribute, sublicense,
//  and/or sell copies of the Software, and to permit persons to whom the
//  Software is furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
//  FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
//  DEALINGS IN THE SOFTWARE.
//
//============================================================================

module emu
(
    `include "sys/emu_ports.vh"
);

wire        CLK_SYS;
wire        locked;
wire [127:0] status;
wire  [1:0] buttons;
wire        forced_scandoubler;
wire [10:0] ps2_key;
wire        ioctl_download;
wire        ioctl_upload;
wire        ioctl_upload_req;
wire  [7:0] ioctl_din;
wire        ioctl_wr;
wire  [7:0] ioctl_index;
wire [26:0] ioctl_addr27;
wire [24:0] ioctl_addr = ioctl_addr27[24:0];
wire  [7:0] ioctl_dout;
wire [15:0] joystick_0, joystick_1, joystick_2, joystick_3;
wire [15:0] joystick_r_analog_0, joystick_r_analog_1, joystick_r_analog_2, joystick_r_analog_3;
wire [15:0] joystick_l_analog_0, joystick_l_analog_2;     // left sticks: gun 1 (pad 1), gun 2 (pad 3, twin gun sets)
wire [24:0] ps2_mouse;
wire [21:0] gamma_bus;
wire        direct_video;
wire        video_rotated;
wire        pause_cpu;
wire        dim_video;
wire        hblank, vblank;

assign ADC_BUS  = 'Z;
assign USER_OUT = '1;
assign {UART_RTS, UART_TXD, UART_DTR} = 0;
assign {SD_SCK, SD_MOSI, SD_CS} = 'Z;
assign {SDRAM_DQ, SDRAM_A, SDRAM_BA, SDRAM_CLK, SDRAM_CKE, SDRAM_DQML, SDRAM_DQMH, SDRAM_nWE, SDRAM_nCAS, SDRAM_nRAS, SDRAM_nCS} = 'Z;

assign VGA_F1 = 0;
assign VGA_SCALER = 0;
assign VGA_DISABLE = 0;
assign FB_FORCE_BLANK = 0;
assign HDMI_FREEZE = 0;
assign HDMI_BLACKOUT = 0;
assign HDMI_BOB_DEINT = 0;

wire signed [15:0] audio_l, audio_r;
assign AUDIO_L = pause_cpu ? 16'd0 : audio_l;
assign AUDIO_R = pause_cpu ? 16'd0 : audio_r;
assign AUDIO_S = 1;
assign AUDIO_MIX = 0;

assign LED_DISK  = 0;
assign LED_POWER = 0;
assign LED_USER  = ioctl_download;
assign BUTTONS = 0;

reg [7:0] game_var    = 8'd0;
reg [7:0] game_flags  = 8'h90;
reg [7:0] core_byte   = 8'd0;
reg [7:0] game_flags2 = 8'd0;
localparam int    NP     = 8;                 // input port slots: 6, or 8 with tools/gen_mra.py PORT_SLOTS = 8
localparam [24:0] DIP_AT = 25'd4 + NP[24:0];   // game-ID block: idle bytes at 4, then DIP selects, input map, core bytes
localparam [24:0] MAP_AT = DIP_AT + NP[24:0];
localparam [24:0] CFG_AT = MAP_AT + {NP[21:0], 3'b000};
reg [6:0] in_map[NP*8];
reg [7:0] port_idle[8] = '{8'hFF,8'hFF,8'hFF,8'hFF,8'hFF,8'h00,8'hFF,8'hFF};
reg [7:0] port_dip[8]  = '{8'h80,8'h80,8'h80,8'h80,8'h80,8'h80,8'h80,8'h80};
wire [5:0] map_idx  = ioctl_addr[5:0] - MAP_AT[5:0];
wire [2:0] idle_idx = ioctl_addr[2:0] - 3'd4;
wire [2:0] dip_idx  = ioctl_addr[2:0] - DIP_AT[2:0];

always @(posedge CLK_SYS) begin
    if (ioctl_wr && ioctl_index == 8'd1) begin
        if (ioctl_addr == 25'd0) game_var    <= ioctl_dout;
        if (ioctl_addr == 25'd1) game_flags  <= ioctl_dout;
        if (ioctl_addr == 25'd2) core_byte   <= ioctl_dout;
        if (ioctl_addr == 25'd3) game_flags2 <= ioctl_dout;
        if (ioctl_addr >= 25'd4  && ioctl_addr < DIP_AT) port_idle[idle_idx] <= ioctl_dout;
        if (ioctl_addr >= DIP_AT && ioctl_addr < MAP_AT) port_dip[dip_idx]   <= ioctl_dout;
        if (ioctl_addr >= MAP_AT && ioctl_addr < CFG_AT) in_map[map_idx] <= ioctl_dout[6:0];
    end
end

wire game_vert = game_flags[4];
wire        twin_gun = game_var == 8'd2 && game_flags2[5];                  // DualSystem twin gun set (hogalleyi): a gun per half
wire        gun_set = (game_var == 8'd1 && (core_byte == 8'd1 || core_byte == 8'd9 || core_byte == 8'd12)) || twin_gun;  // zapper sets
wire        nv_set  = game_flags2[4];                                       // the set saves board NVRAM (index 4)
wire        two_scr = game_var == 8'd2;                                     // Vs. DualSystem: two screens, one raster
wire        nv_dl   = ioctl_download && ioctl_index == 8'd4;
// save file (index 4): NVRAM sets = the 2 KB battery RAM + the hiscore.dat ranges outside it (NamcoSystem1 pattern); SMB bootleg = hiscore only
localparam [24:0] NV_BYTES = 25'd2048;
wire        sv_split = nv_set && ioctl_index == 8'd4;
wire [24:0] hs_ioaddr = sv_split ? ioctl_addr - NV_BYTES : ioctl_addr;
// hs_dl rises only with the first real score byte: a 2 KB file from before the scores never arms a restore
reg         hs_got = 1'b0;
always @(posedge CLK_SYS) begin
	if (!ioctl_download) hs_got <= 1'b0;
	else if (ioctl_wr && sv_split && ioctl_addr >= NV_BYTES) hs_got <= 1'b1;
end
wire        hs_dl = ioctl_download && (!sv_split || hs_got || (ioctl_wr && ioctl_addr >= NV_BYTES));
// hiscore.v never forgets a config / dump across MRA loads (one rbf): both flags restart at each index-0 download
reg         hs_cfg_now = 1'b0, hs_dump_now = 1'b0;
always @(posedge CLK_SYS) begin
	if (ioctl_download && ioctl_index == 8'd0) begin hs_cfg_now <= 1'b0; hs_dump_now <= 1'b0; end
	if (ioctl_download && ioctl_index == 8'd3) hs_cfg_now <= 1'b1;
	if (hs_dl && ioctl_index == 8'd4) hs_dump_now <= 1'b1;
end
wire        hs_live = hs_cfg_now;
wire [10:0] nv_address;
wire  [7:0] nv_q, nv_din_hps, hs_din_hps;
wire        nv_upload_req, hs_upload_req, nv_pause;
wire [15:0] hs_address;
wire  [7:0] hs_data_in;
wire  [7:0] hs_data_out;
wire        hs_write_enable;
wire        hs_access_read;
wire        hs_access_write;
wire        hs_pause;
wire        hs_configured;
wire turned    = game_vert ^ status[12];

wire [1:0] ar = status[9:8];

wire        rom_wait;
wire        lay_fb_en;
wire [11:0] lay_ar_x, lay_ar_y;
assign VIDEO_ARX = (!ar) ? (lay_fb_en ? lay_ar_x : turned ? 12'd3 : 12'd4) : (ar - 1'd1);
assign VIDEO_ARY = (!ar) ? (lay_fb_en ? lay_ar_y : turned ? 12'd4 : 12'd3) : 12'd0;

`include "build_id.v"
localparam CONF_STR = {
	"NINTENDOVS;;",
	"P1,Video Options;",
	"P1O89,Aspect Ratio,Original,Full screen,[ARC1],[ARC2];",
	"H4P1OC,Orientation,Vert,Horz;",
	"H5P1OC,Orientation,Horz,Vert;",
	"P1OM,Flip Screen,Off,On;",
	"H6P1ON,Crosshair (Light Gun),On,Off;",
	"H7P1O[47:45],Screen Layout,Vert. Top/Bottom,Horz. Top|Bottom,Horz. Bottom|Top,Vert. Bottom/Top,Single Top,Single Bottom,Split Top>HDMI,Split Top>CRT;",
	"P1O[40:37],H Position (CRT),0,+1,+2,+3,+4,+5,+6,+7,-8,-7,-6,-5,-4,-3,-2,-1;",
	"P1O[44:41],V Position (CRT),0,+1,+2,+3,+4,+5,+6,+7,-8,-7,-6,-5,-4,-3,-2,-1;",
	"P1OGI,Scandoubler Fx,None,HQ2x,CRT 25%,CRT 50%,CRT 75%;",
	"-;",
	"H1P2,Game Options;",
	"H1-;",
	"P3,Pause Options;",
	"P3OJ,Pause when OSD is open,On,Off;",
	"P3OK,Dim video after 10s,On,Off;",
	"-;",
	"P4,Save Options;",
	"H3P4OL,Autosave NVRAM,Off,On;",
	"H2P4OL,Autosave Hiscores,Off,On;",
	"-;",
	"DIP;",
	"-;",
	"R0,Reset;",
	"J1,Button 1,Button 2,Button 3,Button 4,Coin,Start 1P,Start 2P,Pause,Button 5,Button 6,Rack Test;",
	"jn,A,B,X,Y,Select,Start,R,L;",
	"V,v",`BUILD_DATE
};

hps_io #(.CONF_STR(CONF_STR)) hps_io
(
	.clk_sys(CLK_SYS),
	.HPS_BUS(HPS_BUS),
	.EXT_BUS(),
	.gamma_bus(gamma_bus),
	.direct_video(direct_video),
	.video_rotated(video_rotated),

	.forced_scandoubler(forced_scandoubler),

	.buttons(buttons),
	.status(status),
	.status_menumask({~two_scr, ~gun_set, game_vert, ~game_vert, ~nv_set, nv_set, 1'b1, direct_video}),   // H2 = NVRAM set (Autosave NVRAM), H3 = no NVRAM (Autosave Hiscores)

	.ioctl_download(ioctl_download),
	.ioctl_upload(ioctl_upload),
	.ioctl_upload_req(ioctl_upload_req),
	.ioctl_wr(ioctl_wr),
	.ioctl_addr(ioctl_addr27),
	.ioctl_dout(ioctl_dout),
	.ioctl_din(ioctl_din),
	.ioctl_index(ioctl_index),
	.ioctl_wait(rom_wait),

	.joystick_0(joystick_0),
	.joystick_1(joystick_1),
	.joystick_2(joystick_2),
	.joystick_3(joystick_3),
	.joystick_r_analog_0(joystick_r_analog_0),
	.joystick_r_analog_1(joystick_r_analog_1),
	.joystick_r_analog_2(joystick_r_analog_2),
	.joystick_r_analog_3(joystick_r_analog_3),
	.joystick_l_analog_0(joystick_l_analog_0),
	.joystick_l_analog_2(joystick_l_analog_2),
	.ps2_mouse(ps2_mouse),
	.ps2_key(ps2_key)
);

pll pll
(
	.refclk(CLK_50M),
	.rst(0),
	.outclk_0(CLK_SYS),
	.locked(locked)
);

wire reset = RESET | status[0] | buttons[1] | ioctl_download | ~locked;

wire [12:0] kb;
/* verilator lint_off PINCONNECTEMPTY */
ctl_keyboard keyboard(.clk(CLK_SYS), .ps2_key(ps2_key), .pause(pause_cpu), .kb(kb), .kbx());
/* verilator lint_on PINCONNECTEMPTY */

wire [3:0] dir1_raw = {joystick_0[3] | kb[0], joystick_0[2] | kb[1], joystick_0[1] | kb[2], joystick_0[0] | kb[3]};
wire [3:0] dir2_raw = joystick_1[3:0];
wire [3:0] dir1, dir2, dir3, dir4;

ctl_joy4way joy4way_1(.clk(CLK_SYS), .en(game_flags[0]), .in(dir1_raw), .out(dir1));
ctl_joy4way joy4way_2(.clk(CLK_SYS), .en(game_flags[0]), .in(dir2_raw), .out(dir2));
ctl_joy4way joy4way_3(.clk(CLK_SYS), .en(game_flags[0]), .in(joystick_2[3:0]), .out(dir3));
ctl_joy4way joy4way_4(.clk(CLK_SYS), .en(game_flags[0]), .in(joystick_3[3:0]), .out(dir4));

wire m_pause = joystick_0[11] | kb[12];

wire coin1, coin2, coin3, coin4;
ctl_coin_impulse #(.PAUSE_MODE(1)) coin_imp1(.clk(CLK_SYS), .pause(pause_cpu), .vblank(vblank), .en(game_flags[2]),
                           .coin_raw(joystick_0[8] | kb[8]), .coin(coin1));
ctl_coin_impulse #(.PAUSE_MODE(1)) coin_imp2(.clk(CLK_SYS), .pause(pause_cpu), .vblank(vblank), .en(game_flags[2]),
                           .coin_raw(joystick_1[8] | kb[9]), .coin(coin2));
ctl_coin_impulse #(.PAUSE_MODE(1)) coin_imp3(.clk(CLK_SYS), .pause(pause_cpu), .vblank(vblank), .en(game_flags[2]),
                           .coin_raw(joystick_2[8]), .coin(coin3));
ctl_coin_impulse #(.PAUSE_MODE(1)) coin_imp4(.clk(CLK_SYS), .pause(pause_cpu), .vblank(vblank), .en(game_flags[2]),
                           .coin_raw(joystick_3[8]), .coin(coin4));

wire rack_btn = joystick_0[14] | joystick_1[14];
wire rack_tog;
ctl_toggle rack_toggle(.clk(CLK_SYS), .clear(ioctl_download), .btn(rack_btn), .pause(pause_cpu), .q(rack_tog));

wire [3:0] rstick0, rstick1, rstick2, rstick3;
ctl_stick_dirs #(.MODE(0), .THRESH(7'd48)) rstick_0(.stick(joystick_r_analog_0), .dir(rstick0));
ctl_stick_dirs #(.MODE(0), .THRESH(7'd48)) rstick_1(.stick(joystick_r_analog_1), .dir(rstick1));
ctl_stick_dirs #(.MODE(0), .THRESH(7'd48)) rstick_2(.stick(joystick_r_analog_2), .dir(rstick2));
ctl_stick_dirs #(.MODE(0), .THRESH(7'd48)) rstick_3(.stick(joystick_r_analog_3), .dir(rstick3));

// light gun (core byte 1 / 9 / 12): mouse, left stick or D-pad aim; pad A or left mouse button = trigger; Flip Screen turns the controls
wire       mev, gun_tick;
wire [9:0] mdx, mdy;
wire [7:0] gun_x, gun_y;
ctl_mouse mouse(.clk(CLK_SYS), .ps2_mouse(ps2_mouse), .ev(mev), .dx(mdx), .dy(mdy), .btn());
ctl_tick #(.MODE(0)) gun_ticker(.clk(CLK_SYS), .pause(pause_cpu), .vblank(vblank), .period(18'd0), .tick(gun_tick));
ctl_gun_cursor #(.XMAX(8'd255), .YMAX(8'd239), .X0(8'd128), .Y0(8'd120)) gun
(
	.clk(CLK_SYS), .pause(pause_cpu), .tick(gun_tick), .flip(status[22]), .mouse_ev(mev & gun_set), .mouse_dx(mdx),
	.mouse_dy(mdy), .stick(gun_set ? joystick_l_analog_0 : 16'd0), .dpad(gun_set ? dir1 : 4'd0), .x(gun_x), .y(gun_y)
);
// Twin gun sets: gun 2 (screen 2) moves with pad 3's left stick or D-pad, its trigger is pad 3's A (IN2 bit 7 below)
wire [7:0] gun2_x, gun2_y;
ctl_gun_cursor #(.XMAX(8'd255), .YMAX(8'd239), .X0(8'd128), .Y0(8'd120)) gun2
(
	.clk(CLK_SYS), .pause(pause_cpu), .tick(gun_tick), .flip(status[22]), .mouse_ev(1'b0), .mouse_dx(10'd0),
	.mouse_dy(10'd0), .stick(twin_gun ? joystick_l_analog_2 : 16'd0), .dpad(twin_gun ? dir3 : 4'd0), .x(gun2_x), .y(gun2_y)
);

// pad A / B swapped onto buttons 2 / 1 (gun sets: no swap, pad A / left mouse = trigger)
wire [35:0] ctl36;
wire [15:0] joy0_ab = gun_set ? {joystick_0[15:5], joystick_0[4] | ps2_mouse[0], joystick_0[3:0]}
                              : {joystick_0[15:6], joystick_0[4], joystick_0[5], joystick_0[3:0]};
wire [15:0] joy1_ab = {joystick_1[15:6], joystick_1[4], joystick_1[5], joystick_1[3:0]};
wire [15:0] joy2_ab = twin_gun ? joystick_2 : {joystick_2[15:6], joystick_2[4], joystick_2[5], joystick_2[3:0]};
wire [15:0] joy3_ab = {joystick_3[15:6], joystick_3[4], joystick_3[5], joystick_3[3:0]};
ctl_ids ids(.joy0(joy0_ab), .joy1(joy1_ab), .kb(kb), .dir1(dir1), .dir2(dir2),
            .coin1(coin1), .coin2(coin2), .coin3(coin3), .ctl(ctl36));
wire [22:0] ctl34;
ctl_ids34 ids34(.joy2(joy2_ab), .joy3(joy3_ab), .dir3(dir3), .dir4(dir4), .coin4(coin4), .ctl(ctl34));
wire [7:0] ctlrs34;
ctl_rstick34 rstick34(.joy2(joystick_2), .joy3(joystick_3), .rdir3(rstick2), .rdir4(rstick3), .ctl(ctlrs34));
// DualSystem selects: side 1's Select 1 / 2 on pads 1 / 2 Start, Select 3 / 4 on pads 1 / 2 R; side 2 (START5-8) the same on pads 3 / 4
wire  [7:0] dsel = {joystick_3[10], joystick_2[10], joystick_3[9], joystick_2[9],
                    joystick_1[10], joystick_0[10], joystick_1[9], joystick_0[9]};            // START8 .. START1
wire [127:0] ctl =
{
	33'd0,
	ctlrs34,
	ctl34,
	3'd0,
	dsel,                                     // 60-53 DualSystem selects 8-1 (the MRA START8-1)
	3'd0,                                     // 52-50 unused
	joystick_1[5]  | rstick1[1],
	joystick_1[4]  | rstick1[0],
	joystick_0[5]  | rstick0[1],
	joystick_0[4]  | rstick0[0],
	joystick_1[13] | rstick1[3],
	joystick_1[12] | rstick1[2],
	joystick_1[7]  | rstick1[1],
	joystick_1[6]  | rstick1[0],
	joystick_0[13] | rstick0[3],
	joystick_0[12] | rstick0[2],
	joystick_0[7]  | rstick0[1],
	joystick_0[6]  | rstick0[0],
	rack_tog,
	rack_btn,
	ctl36
};

reg [7:0] dip_sw[8] = '{8'hFF,8'hFF,8'hFF,8'hFF,8'h00,8'h00,8'h00,8'h00};
always @(posedge CLK_SYS) begin
	if (ioctl_wr && (ioctl_index == 8'd254) && !ioctl_addr[24:3])
		dip_sw[ioctl_addr[2:0]] <= ioctl_dout;
end

wire [NP*8-1:0]  port_idle_flat, port_sel_flat, in_ports;
// twin gun: the sub half's trigger (IN2 bit 7) = pad 3's A, its coins (COINS2 bits 5 / 6) = coins 3 / 4
wire [NP*8-1:0]  twin_ovr_mask = twin_gun ? (64'h0000_6000_0080_0000 & {NP*8{1'b1}}) : {NP*8{1'b0}};
wire [NP*8-1:0]  twin_ovr_val  = {16'd0, 1'b0, coin4, coin3, 5'd0, 16'd0, joystick_2[4], 7'd0, 16'd0};
wire [63:0]      dip_bytes_flat;
wire [NP*64-1:0] in_map_flat;
genvar gi;
generate
	for (gi = 0; gi < NP; gi = gi + 1) begin : g_port
		assign port_idle_flat[gi*8 +: 8] = port_idle[gi];
		assign port_sel_flat[gi*8 +: 8]  = port_dip[gi];
	end
	for (gi = 0; gi < 8; gi = gi + 1) begin : g_dip
		assign dip_bytes_flat[gi*8 +: 8] = dip_sw[gi];
	end
	for (gi = 0; gi < NP*8; gi = gi + 1) begin : g_map
		assign in_map_flat[gi*8 +: 8] = {1'b0, in_map[gi]};
	end
endgenerate
ctl_port_map #(.NP(NP), .IDW(7), .BASE_MODE(1)) port_map
(
	.clk(CLK_SYS), .idle(port_idle_flat), .in_map(in_map_flat), .dips(32'd0), .port_sel(port_sel_flat),
	.dip_bytes(dip_bytes_flat), .dip_bit({NP*24{1'b0}}), .ctl(ctl), .ovr_mask(twin_ovr_mask), .ovr_val(twin_ovr_val),
	.ports(in_ports)
);

wire [23:0] rgb_out;
pause #(8,8,8,43) pause
(
	.*,
	.clk_sys(CLK_SYS),
	.user_button(m_pause),
	.pause_request((hs_live & hs_pause) | (nv_set & nv_pause)),
	.options(~status[20:19])
);

wire hs, vs;
wire [7:0] r, g, b;
wire ce_pix;
wire        bd_ce, bd_hs, bd_vs, bd_hbl, bd_vbl;
wire  [7:0] bd_r, bd_g, bd_b, bd_r2, bd_g2, bd_b2;

// Pause / Flip Screen via ddr_frame_store: a raster board can neither redraw nor mirror a frame; it pauses at vblank and the store repeats the last frame
logic bd_vbl_q = 1'b1, pause_v = 1'b0;
always_ff @(posedge CLK_SYS) begin
	bd_vbl_q <= bd_vbl;
	if (bd_vbl && !bd_vbl_q) pause_v <= pause_cpu;
end
// S = 2: both DualSystem screens are frozen / flipped together (one-screen boards leave screen 2 black)
wire        fs_rd, fs_we, fs_busy, fs_dout_ready;
wire  [7:0] fs_burstcnt, fs_be;
wire [28:0] fs_addr;
wire [63:0] fs_din, fs_dout;
wire [23:0] fs_rgb, fs_rgb2;
wire        fs_hbl, fs_vbl, fs_hs, fs_vs;
ddr_frame_store #(.W(256), .H(240), .FB_BASE(32'h3A000000), .S(2)) frame_store
(
	.clk(CLK_SYS), .reset(reset), .ce_pix(bd_ce), .freeze(pause_cpu), .flip(status[22]),
	.din({bd_r, bd_g, bd_b}), .din2({bd_r2, bd_g2, bd_b2}), .hbl_in(bd_hbl), .vbl_in(bd_vbl), .hs_in(bd_hs), .vs_in(bd_vs),
	.dout(fs_rgb), .dout2(fs_rgb2), .hbl_out(fs_hbl), .vbl_out(fs_vbl), .hs_out(fs_hs), .vs_out(fs_vs),
	.a_rd(fs_rd), .a_we(fs_we), .a_burstcnt(fs_burstcnt), .a_addr(fs_addr), .a_din(fs_din), .a_be(fs_be),
	.a_busy(fs_busy), .a_dout(fs_dout), .a_dout_ready(fs_dout_ready)
);

// two-screen layout (DualSystem); one-screen boards: layout 4 = pass-through with the framebuffer off
wire [23:0] nat_rgb;
wire        nat_ce, nat_hs, nat_vs, nat_hb, nat_vb, nat31;
wire [11:0] lay_fb_w, lay_fb_h;
wire [31:0] lay_fb_base;
wire  [7:0] lay_burstcnt, lay_be;
wire [28:0] lay_addr;
wire [63:0] lay_din;
wire        lay_we, lay_busy;
/* verilator lint_off PINCONNECTEMPTY */
// SMB bootleg sprite frame buffers: the dispatcher borrows the layout's line store (one-screen game)
wire        fb_borrow, fb_a_we, fb_b_we;
wire [15:0] fb_a_addr, fb_b_addr;
wire [11:0] fb_a_d, fb_b_d, fb_a_q, fb_b_q;
dual_screen_layout #(.W(256), .H(240), .LINE_CLK(2728), .LINES(262), .LC_VIS0(24), .BL_VIS0(8), .HS_W(200),
                     .VS_OFF(1), .VS_H(3), .HS_LC0(2300), .VS_BL0(250), .NS(248), .FB_BASE(32'h33000000),
                     .AR_X(4), .AR_Y(3), .TWO_CLOCKS(0)) layout
(
	.clk(CLK_SYS), .layout(two_scr ? status[47:45] : 3'd4), .direct_video(direct_video), .dim(dim_video),
	.ce_pix(bd_ce), .hs_in(fs_hs), .vs_in(fs_vs), .hblank_in(fs_hbl), .vblank_in(fs_vbl),
	.top_rgb(fs_rgb), .bot_rgb(fs_rgb2),
	.ce_pix_b(1'b0), .hs_in_b(1'b0), .vs_in_b(1'b0), .hblank_in_b(1'b1), .vblank_in_b(1'b1),
	.ce_out(nat_ce), .hs_out(nat_hs), .vs_out(nat_vs), .hblank_out(nat_hb), .vblank_out(nat_vb), .rgb_out(nat_rgb),
	.nat31(nat31),
	.fb_en(lay_fb_en), .fb_w(lay_fb_w), .fb_h(lay_fb_h), .ar_x(lay_ar_x), .ar_y(lay_ar_y), .fb_base(lay_fb_base),
	.fb_vbl(FB_VBL),
	.DDRAM_CLK(), .DDRAM_BUSY(lay_busy), .DDRAM_BURSTCNT(lay_burstcnt), .DDRAM_ADDR(lay_addr),
	.DDRAM_RD(), .DDRAM_DIN(lay_din), .DDRAM_BE(lay_be), .DDRAM_WE(lay_we),
	.borrow(fb_borrow),
	.bw_a_addr(fb_a_addr), .bw_a_d(fb_a_d), .bw_a_we(fb_a_we),
	.bw_b_addr(fb_b_addr), .bw_b_d(fb_b_d), .bw_b_we(fb_b_we),
	.bw_a_q(fb_a_q), .bw_b_q(fb_b_q)
);
/* verilator lint_on PINCONNECTEMPTY */
assign ce_pix    = nat_ce;
assign {r, g, b} = nat_rgb;
assign hblank    = nat_hb;
assign vblank    = nat_vb;
assign hs        = nat_hs;
assign vs        = nat_vs;

// DDR3 client A: the frame store (reads + writes) and the layout's framebuffer writes, one burst each in turn
wire        a_rd, a_we, a_busy, a_dout_ready;
wire  [7:0] a_burstcnt, a_be;
wire [28:0] a_addr;
wire [63:0] a_din, a_dout;
ddr_burst_mux a_mux
(
	.clk(CLK_SYS), .reset(reset),
	.c0_rd(fs_rd), .c0_we(fs_we), .c0_burstcnt(fs_burstcnt), .c0_addr(fs_addr), .c0_din(fs_din), .c0_be(fs_be),
	.c0_busy(fs_busy), .c0_dout(fs_dout), .c0_dout_ready(fs_dout_ready),
	.c1_we(lay_we), .c1_burstcnt(lay_burstcnt), .c1_addr(lay_addr), .c1_din(lay_din), .c1_be(lay_be), .c1_busy(lay_busy),
	.m_rd(a_rd), .m_we(a_we), .m_burstcnt(a_burstcnt), .m_addr(a_addr), .m_din(a_din), .m_be(a_be),
	.m_busy(a_busy), .m_dout(a_dout), .m_dout_ready(a_dout_ready)
);

wire rotate_ccw = ~game_flags[7];
wire no_rotate  = ~turned | direct_video;
wire flip       = 1'b0;
wire        sr_fb_en, sr_clk, sr_rd, sr_we;
wire  [4:0] sr_fb_format;
wire [11:0] sr_fb_w, sr_fb_h;
wire [31:0] sr_fb_base;
wire [13:0] sr_fb_stride;
wire  [7:0] sr_burstcnt, sr_be;
wire [28:0] sr_addr;
wire [63:0] sr_din;
screen_rotate screen_rotate
(
	.*,
	.FB_EN(sr_fb_en), .FB_FORMAT(sr_fb_format), .FB_WIDTH(sr_fb_w), .FB_HEIGHT(sr_fb_h),
	.FB_BASE(sr_fb_base), .FB_STRIDE(sr_fb_stride),
	.DDRAM_CLK(sr_clk), .DDRAM_BURSTCNT(sr_burstcnt), .DDRAM_ADDR(sr_addr), .DDRAM_DIN(sr_din),
	.DDRAM_BE(sr_be), .DDRAM_WE(sr_we), .DDRAM_RD(sr_rd)
);

assign FB_EN     = lay_fb_en | sr_fb_en;
assign FB_FORMAT = lay_fb_en ? 5'b00110 : sr_fb_format;
assign FB_WIDTH  = lay_fb_en ? lay_fb_w : sr_fb_w;
assign FB_HEIGHT = lay_fb_en ? lay_fb_h : sr_fb_h;
assign FB_BASE   = lay_fb_en ? lay_fb_base : sr_fb_base;
assign FB_STRIDE = lay_fb_en ? 14'd2048 : sr_fb_stride;
// ROM_DDR: ddr_rom mirrors every index-0 byte into DDR3; ddr_arb shares the port between screen_rotate (S) and ddr_rom (G)
localparam bit ROM_DDR  = 1'b1;   // CHR / palettes from the DDR3 mirror (gen_mra ROM_OFFCHIP ddr)
localparam int ROW_INFL = 4;
wire        ddr_row_req, ddr_row_rdy, ddr_byte_en, ddr_byte_rdy;
wire [24:0] ddr_row_addr, ddr_byte_addr;
wire [63:0] ddr_row_q;
wire  [7:0] ddr_byte_q;
assign DDRAM_CLK = CLK_SYS;
generate if (ROM_DDR) begin : g_rom_ddr
	wire        g_rd, g_we, g_busy, g_dout_ready;
	wire [28:0] g_addr;
	wire [63:0] g_din, g_dout;
	wire  [7:0] g_be;
	ddr_rom #(.ROW_INFL(ROW_INFL)) ddr_rom
	(
		.clk(CLK_SYS),
		.ioctl_download(ioctl_download),
		.ioctl_wr0(ioctl_wr & (ioctl_index == 8'd0)),
		.ioctl_addr(ioctl_addr),
		.ioctl_dout(ioctl_dout),
		.ioctl_wait(rom_wait),
		.row_req(ddr_row_req), .row_addr(ddr_row_addr), .row_q(ddr_row_q), .row_rdy(ddr_row_rdy),
		.byte_en(ddr_byte_en), .byte_addr(ddr_byte_addr), .byte_q(ddr_byte_q), .byte_rdy(ddr_byte_rdy),
		.ram_we(1'b0), .ram_addr(25'd0), .ram_din(64'd0), .ram_be(8'd0), .ram_wbusy(),
		.sr_we(1'b0), .sr_addr(29'd0), .sr_din(64'd0), .sr_be(8'd0),
		.DDRAM_CLK(), .DDRAM_BUSY(g_busy), .DDRAM_BURSTCNT(), .DDRAM_ADDR(g_addr), .DDRAM_DOUT(g_dout),
		.DDRAM_DOUT_READY(g_dout_ready), .DDRAM_RD(g_rd), .DDRAM_DIN(g_din), .DDRAM_BE(g_be), .DDRAM_WE(g_we)
	);
	// CHR rows (G) first: the frame store (A) keeps at most one 8-beat chunk in flight, so a row never waits behind more than 8 beats
	ddr_arb #(.SAME_CLK(1'b1), .G_INFL(ROW_INFL), .CHUNK(8), .RWIN_G(8)) ddr_arb
	(
		.clk(CLK_SYS),
		.clk_sys(CLK_SYS),
		.sr_we(sr_we), .sr_addr(sr_addr), .sr_din(sr_din), .sr_be(sr_be),
		.g_rd(g_rd), .g_we(g_we), .g_addr(g_addr), .g_din(g_din), .g_be(g_be),
		.g_busy(g_busy), .g_dout(g_dout), .g_dout_ready(g_dout_ready),
		.a_rd(a_rd), .a_we(a_we), .a_burstcnt(a_burstcnt), .a_addr(a_addr), .a_din(a_din), .a_be(a_be),
		.a_busy(a_busy), .a_dout(a_dout), .a_dout_ready(a_dout_ready),
		.DDRAM_CLK(), .DDRAM_BUSY(DDRAM_BUSY), .DDRAM_BURSTCNT(DDRAM_BURSTCNT), .DDRAM_ADDR(DDRAM_ADDR),
		.DDRAM_DOUT(DDRAM_DOUT), .DDRAM_DOUT_READY(DDRAM_DOUT_READY), .DDRAM_RD(DDRAM_RD), .DDRAM_DIN(DDRAM_DIN),
		.DDRAM_BE(DDRAM_BE), .DDRAM_WE(DDRAM_WE)
	);
end else begin : g_no_rom_ddr
	assign a_busy         = 1'b1;
	assign a_dout         = 64'd0;
	assign a_dout_ready   = 1'b0;
	assign rom_wait       = 1'b0;
	assign ddr_row_q      = 64'd0;
	assign ddr_row_rdy    = 1'b0;
	assign ddr_byte_q     = 8'd0;
	assign ddr_byte_rdy   = 1'b0;
	assign DDRAM_BURSTCNT = sr_burstcnt;
	assign DDRAM_ADDR     = sr_addr;
	assign DDRAM_DIN      = sr_din;
	assign DDRAM_BE       = sr_be;
	assign DDRAM_WE       = sr_we;
	assign DDRAM_RD       = sr_rd;
end endgenerate

arcade_video #(512,24) arcade_video
(
	.*,

	.clk_video(CLK_SYS),

	.RGB_in(rgb_out),
	.HBlank(hblank),
	.VBlank(vblank),
	.HSync(hs),
	.VSync(vs),

	.fx(nat31 ? 3'd0 : status[18:16]),
	.forced_scandoubler(forced_scandoubler & ~nat31)
);

nintendovs_dispatcher #(.CFG_AT(84)) board
(
	.clk(CLK_SYS),
	.reset(reset),
	.pause(pause_v),
	.variant(game_var),
	.core_byte(core_byte),
	.game_flags2(game_flags2),
	.ce_pix(bd_ce),

	.in_ports(in_ports),

	.ioctl_addr(ioctl_addr),
	.ioctl_dout(ioctl_dout),
	.ioctl_wr0(ioctl_wr & (ioctl_index == 8'd0)),
	.ioctl_wr1(ioctl_wr & (ioctl_index == 8'd1)),

	.ddr_row_req(ddr_row_req), .ddr_row_addr(ddr_row_addr), .ddr_row_q(ddr_row_q), .ddr_row_rdy(ddr_row_rdy),
	.ddr_byte_en(ddr_byte_en), .ddr_byte_addr(ddr_byte_addr), .ddr_byte_q(ddr_byte_q), .ddr_byte_rdy(ddr_byte_rdy),

	.crt_flip(1'b0),          // Flip Screen: ddr_frame_store mirrors the board picture
	.gun_x({1'b0, gun_x}),
	.gun_y({1'b0, gun_y}),
	.gun2_x({1'b0, gun2_x}),
	.gun2_y({1'b0, gun2_y}),
	.xhair_en(~status[23]),
	.nv_sel(nv_dl | nv_pause),
	.nv_addr(nv_dl ? ioctl_addr[12:0] : {2'b00, nv_address}),
	.nv_din(ioctl_dout),
	.nv_we(nv_dl & ioctl_wr & nv_set & (ioctl_addr < NV_BYTES)),
	.nv_q(nv_q),
	.nv_clear(ioctl_download && ioctl_index == 8'd0),
	.h_adj(status[40:37]),
	.v_adj(status[44:41]),

	.video_r(bd_r),
	.video_g(bd_g),
	.video_b(bd_b),
	.video2_r(bd_r2),
	.video2_g(bd_g2),
	.video2_b(bd_b2),
	.video_hs(bd_hs),
	.video_vs(bd_vs),
	.video_hblank(bd_hbl),
	.video_vblank(bd_vbl),

	.audio_l(audio_l),
	.audio_r(audio_r),

	.hs_address(hs_address),
	.hs_data_in(hs_data_in),
	.hs_data_out(hs_data_out),
	.hs_write(hs_write_enable & hs_live),

	.fb_borrow(fb_borrow),
	.fb_a_addr(fb_a_addr), .fb_a_d(fb_a_d), .fb_a_we(fb_a_we), .fb_a_q(fb_a_q),
	.fb_b_addr(fb_b_addr), .fb_b_d(fb_b_d), .fb_b_we(fb_b_we), .fb_b_q(fb_b_q)
);

// board NVRAM (flags2[4]): index-4 bytes 0-2047 go straight into the battery RAM (board in reset); nvram.v saves it while the board is paused
// PAUSEPAD covers one frame: the board stops at its next vblank (pause_v).
nvram #(.DUMPWIDTH(11), .DUMPINDEX(4), .PAUSEPAD(800000)) nv
(
	.clk(CLK_SYS), .paused(pause_cpu), .reset(reset), .autosave(status[21]),
	.ioctl_upload(ioctl_upload & nv_set), .ioctl_upload_req(nv_upload_req), .ioctl_download(ioctl_download & nv_set),
	.ioctl_wr(ioctl_wr & nv_set & (!sv_split || ioctl_addr < NV_BYTES)),
	.ioctl_addr(ioctl_addr), .ioctl_index(ioctl_index), .ioctl_din(nv_din_hps), .ioctl_dout(ioctl_dout),
	.OSD_STATUS(OSD_STATUS & nv_set), .nvram_address(nv_address), .nvram_data_out(nv_q), .pause_cpu(nv_pause)
);
// the upload sends the whole file: NVRAM bytes below NV_BYTES, the scores from NV_BYTES on (either save request)
assign ioctl_din        = (sv_split && ioctl_addr < NV_BYTES) ? nv_din_hps : hs_din_hps;
assign ioctl_upload_req = (hs_live & hs_upload_req) | (nv_set & nv_upload_req);

hiscore #(
	.HS_ADDRESSWIDTH(16),
	.HS_SCOREWIDTH(9),                        // up to 512 score bytes (excitebk: 335)
	.CFG_ADDRESSWIDTH(4),
	.CFG_LENGTHWIDTH(2)
) hi (
	.*,
	.clk(CLK_SYS),
	.paused(pause_cpu),
	.reset(reset | ~hs_dump_now),
	.autosave(status[21]),
	.ioctl_upload(ioctl_upload & hs_live),
	.ioctl_download(hs_dl),
	.ioctl_wr(ioctl_wr & (!sv_split || ioctl_addr >= NV_BYTES)),
	.ioctl_addr(hs_ioaddr),
	.OSD_STATUS(OSD_STATUS & hs_live),
	.ram_address(hs_address),
	.data_from_ram(hs_data_out),
	.data_to_ram(hs_data_in),
	.data_from_hps(ioctl_dout),
	.data_to_hps(hs_din_hps),
	.ioctl_upload_req(hs_upload_req),
	.ram_write(hs_write_enable),
	.ram_intent_read(hs_access_read),
	.ram_intent_write(hs_access_write),
	.pause_cpu(hs_pause),
	.configured(hs_configured)
);

endmodule
