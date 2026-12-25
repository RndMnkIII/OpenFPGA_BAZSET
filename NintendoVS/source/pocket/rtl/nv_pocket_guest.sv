// Nintendo VS. System Pocket guest (BAZSET) on unchanged BAZFRAME services.
// 74.25 MHz bridge, 42.954545 MHz game, 10.738636 MHz video, 12.288 MHz audio. Input/config logic from RodimusFVC emu (MIT).
module nv_pocket_guest(
 input wire arst_n,bridge_clk,game_clk,vid_clk,vid_clk_90,audio_mclk,
 input wire game_pll_locked,audio_pll_locked,bridge_wr,bridge_rd,
 input wire [31:0] bridge_addr,bridge_wr_data,pad1_key,pad2_key,
 output wire [31:0] bridge_rd_data,output wire bridge_endian_little,
 output wire [23:0] vid_rgb,output wire vid_hs,vid_vs,vid_de,vid_skip,
 output wire video_rgb_clock,video_rgb_clock_90,aud_mclk,aud_dac,aud_lrck,
 output wire clocks_ready,clock_fault,game_rst_n,image_ready,
 output wire video_timing_fault,pcm_overrun
);
 assign video_rgb_clock=vid_clk;assign video_rgb_clock_90=vid_clk_90;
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
 nv_word_loader loader(.arst_n(arst_n),.bridge_clk(bridge_clk),.game_clk(game_clk),.game_run(game_run),
 .mem_valid(mem_valid),.mem_ready(mem_ready),.mem_addr(mem_addr),.mem_data(mem_data),.mem_mask(mem_mask),
 .mem_rsp_valid(mem_rsp_valid),.mem_rsp_ready(mem_rsp_ready),.mem_rsp_error(mem_rsp_error),
 .initialized(loader_ready),.load_we(load_we),.load_addr(load_addr),.load_data(load_data));
 bf_pocket_pilot #(.ADDR_W(18),.FIFO_WORDS(16),.MSB_FIRST(1),.EXPECTED_BYTES(32'h30304),
 .EXPECTED_CRC32(32'h5a5a1234),.WINDOW_BYTES(32'h00040000),.TRACE_POWER_ON_ENABLE(1),
 .LOAD_TIMEOUT_CYCLES(742500000),.BUILD_ID(32'h4e560002),.PRIMARY_SLOT(16'd16),.READY_TIMEOUT_CYCLES(74250000)) boot(
 .clk(bridge_clk),.rst(!bridge_rst_n),.memory_initialized(clocks_ready&&loader_ready),.abort_load(clock_fault),
 .bus_write(bridge_wr),.bus_addr(bridge_addr),.bus_wdata(bridge_wr_data),.bus_rdata(bridge_rd_data),
 .slot_index(5'd0),.mem_valid(mem_valid),.mem_ready(mem_ready),.mem_addr(mem_addr),.mem_data(mem_data),.mem_mask(mem_mask),
 .mem_rsp_valid(mem_rsp_valid),.mem_rsp_ready(mem_rsp_ready),.mem_rsp_error(mem_rsp_error),
 .game_rst_n(game_rst_n),.image_ready(image_ready),.frame_start(1'b0),.raster_qualified(1'b0),
 .rgb_r(8'd0),.rgb_g(8'd0),.rgb_b(8'd0),.hs(1'b0),.vs(1'b0),.hblank(1'b1),.vblank(1'b1),
 .sample_valid(1'b0),.left(16'sd0),.right(16'sd0),.mute(1'b1),.safe_boundary(1'b0),
 .p1_valid(1'b0),.p2_valid(1'b0),.p1_host(16'd0),.p2_host(16'd0),
 .pause_requested(1'b0),.cfg_valid(1'b0),.cfg_dips(32'd0));

 wire cfg_wr=load_we&&load_addr<18'd256;
 wire dip_wr=load_we&&load_addr>=18'd256&&load_addr<18'd264;
 wire rom_wr=load_we&&load_addr>=18'd512&&load_addr<18'h30300;
 wire [17:0] rom_off=load_addr-18'd512;
 wire [24:0] ioctl_addr={7'd0,load_addr};
 wire [7:0] ioctl_dout=load_data;
 wire ioctl_wr=cfg_wr;
 wire [7:0] ioctl_index=8'd1;
 wire CLK_SYS=game_clk;
 reg [7:0] dip_sw[8];
 integer di;
 initial for(di=0;di<8;di=di+1) dip_sw[di]=(di<4)?8'hFF:8'h00;
 always @(posedge game_clk) if(dip_wr) dip_sw[load_addr[2:0]]<=load_data;

 // Pocket pad to MiSTer joystick layout. Two-flop synchronizers on the raw levels.
 (* async_reg="true" *) reg [31:0] p1_meta,p1_sync,p2_meta,p2_sync;
 always @(posedge game_clk) begin p1_meta<=pad1_key;p1_sync<=p1_meta;p2_meta<=pad2_key;p2_sync<=p2_meta;end
 function automatic [15:0] joy(input [15:0] k);
  // A,B,X,Y = buttons 1-4; Select = coin; Start = 1P; R = 2P start
  joy={5'd0,k[9],k[15],k[14],k[7],k[6],k[5],k[4],k[0],k[1],k[2],k[3]};
 endfunction
 wire [15:0] joystick_0=joy(p1_sync[15:0]);
 wire [15:0] joystick_1=(p2_sync[31:28]>=1&&p2_sync[31:28]<=3)?joy(p2_sync[15:0]):16'd0;
 wire [15:0] joystick_2=16'd0,joystick_3=16'd0;
 wire [15:0] joystick_r_analog_0=16'd0,joystick_r_analog_1=16'd0,joystick_r_analog_2=16'd0,joystick_r_analog_3=16'd0;
 wire [12:0] kb=13'd0;
 wire paused=1'b0;
 wire vblank;
reg [7:0] game_var    = 8'd0;
reg [7:0] game_flags  = 8'h90;
reg [7:0] core_byte   = 8'd0;
reg [7:0] game_flags2 = 8'd0;
localparam int    NP     = 8;                  // input port slots: 6, or 8 with tools/gen_mra.py PORT_SLOTS = 8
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

wire gun_set = game_var==8'd1 && (core_byte==8'd1||core_byte==8'd9||core_byte==8'd12);
wire [3:0] dir1_raw = {joystick_0[3] | kb[0], joystick_0[2] | kb[1], joystick_0[1] | kb[2], joystick_0[0] | kb[3]};
wire [3:0] dir2_raw = joystick_1[3:0];
wire [3:0] dir1, dir2, dir3, dir4;

ctl_joy4way joy4way_1(.clk(CLK_SYS), .en(game_flags[0]), .in(dir1_raw), .out(dir1));
ctl_joy4way joy4way_2(.clk(CLK_SYS), .en(game_flags[0]), .in(dir2_raw), .out(dir2));
ctl_joy4way joy4way_3(.clk(CLK_SYS), .en(game_flags[0]), .in(joystick_2[3:0]), .out(dir3));
ctl_joy4way joy4way_4(.clk(CLK_SYS), .en(game_flags[0]), .in(joystick_3[3:0]), .out(dir4));


wire coin1, coin2, coin3, coin4;
ctl_coin_impulse #(.PAUSE_MODE(1)) coin_imp1(.clk(CLK_SYS), .pause(paused), .vblank(vblank), .en(game_flags[2]),
                           .coin_raw(joystick_0[8] | kb[8]), .coin(coin1));
ctl_coin_impulse #(.PAUSE_MODE(1)) coin_imp2(.clk(CLK_SYS), .pause(paused), .vblank(vblank), .en(game_flags[2]),
                           .coin_raw(joystick_1[8] | kb[9]), .coin(coin2));
ctl_coin_impulse #(.PAUSE_MODE(1)) coin_imp3(.clk(CLK_SYS), .pause(paused), .vblank(vblank), .en(game_flags[2]),
                           .coin_raw(joystick_2[8]), .coin(coin3));
ctl_coin_impulse #(.PAUSE_MODE(1)) coin_imp4(.clk(CLK_SYS), .pause(paused), .vblank(vblank), .en(game_flags[2]),
                           .coin_raw(joystick_3[8]), .coin(coin4));

wire rack_btn = joystick_0[14] | joystick_1[14];
wire rack_tog;
ctl_toggle rack_toggle(.clk(CLK_SYS), .clear(!game_run), .btn(rack_btn), .pause(paused), .q(rack_tog));

wire [3:0] rstick0, rstick1, rstick2, rstick3;
ctl_stick_dirs #(.MODE(0), .THRESH(7'd48)) rstick_0(.stick(joystick_r_analog_0), .dir(rstick0));
ctl_stick_dirs #(.MODE(0), .THRESH(7'd48)) rstick_1(.stick(joystick_r_analog_1), .dir(rstick1));
ctl_stick_dirs #(.MODE(0), .THRESH(7'd48)) rstick_2(.stick(joystick_r_analog_2), .dir(rstick2));
ctl_stick_dirs #(.MODE(0), .THRESH(7'd48)) rstick_3(.stick(joystick_r_analog_3), .dir(rstick3));

wire gun_tick; wire [7:0] gun_x,gun_y;
ctl_tick #(.MODE(0)) gun_ticker(.clk(CLK_SYS),.pause(paused),.vblank(vblank),.period(18'd0),.tick(gun_tick));
ctl_gun_cursor #(.XMAX(8'd255),.YMAX(8'd239),.X0(8'd128),.Y0(8'd120)) gun(
 .clk(CLK_SYS),.pause(paused),.tick(gun_tick),.flip(1'b0),.mouse_ev(1'b0),.mouse_dx(10'd0),.mouse_dy(10'd0),
 .stick(16'd0),.dpad(gun_set?dir1:4'd0),.x(gun_x),.y(gun_y));
wire [15:0] joy0_ab = gun_set ? joystick_0 : {joystick_0[15:6],joystick_0[4],joystick_0[5],joystick_0[3:0]};
wire [15:0] joy1_ab = {joystick_1[15:6],joystick_1[4],joystick_1[5],joystick_1[3:0]};
wire [35:0] ctl36;
ctl_ids ids(.joy0(joy0_ab), .joy1(joy1_ab), .kb(kb), .dir1(dir1), .dir2(dir2),
            .coin1(coin1), .coin2(coin2), .coin3(coin3), .ctl(ctl36));
wire [22:0] ctl34;
ctl_ids34 ids34(.joy2(joystick_2), .joy3(joystick_3), .dir3(dir3), .dir4(dir4), .coin4(coin4), .ctl(ctl34));
wire [7:0] ctlrs34;
ctl_rstick34 rstick34(.joy2(joystick_2), .joy3(joystick_3), .rdir3(rstick2), .rdir4(rstick3), .ctl(ctlrs34));
wire [127:0] ctl =
{
	33'd0,
	ctlrs34,
	ctl34,
	3'd0,
	8'd0,
	3'd0,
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

wire [NP*8-1:0]  port_idle_flat, port_sel_flat, in_ports;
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
	.dip_bytes(dip_bytes_flat), .dip_bit({NP*24{1'b0}}), .ctl(ctl), .ovr_mask({NP*8{1'b0}}), .ovr_val({NP*8{1'b0}}),
	.ports(in_ports)
);


 wire [7:0] red,green,blue;wire hs,vs,hblank,pixel_ce;wire signed [15:0] audio_l,audio_r;
 wire row_req,row_rdy; wire [24:0] row_addr; wire [63:0] row_q;
 nv_row_store chr(.clk(game_clk),.wr(rom_wr&&rom_off[17:16]==2'b10),.wr_addr(rom_off[15:0]),.wr_data(load_data),
  .row_req(row_req),.row_addr(row_addr),.row_q(row_q),.row_rdy(row_rdy));
 nintendovs_dispatcher #(.CFG_AT(84)) board(
  .clk(game_clk),.reset(!game_run),.pause(paused),.variant(game_var),.core_byte(core_byte),.game_flags2(game_flags2),
  .ce_pix(pixel_ce),.in_ports(in_ports),
  .ioctl_addr(cfg_wr?ioctl_addr:{7'd0,rom_off}),.ioctl_dout(load_data),.ioctl_wr0(rom_wr),.ioctl_wr1(cfg_wr),
  .ddr_row_req(row_req),.ddr_row_addr(row_addr),.ddr_row_q(row_q),.ddr_row_rdy(row_rdy),
  .ddr_byte_en(),.ddr_byte_addr(),.ddr_byte_q(8'd0),.ddr_byte_rdy(1'b0),
  .crt_flip(1'b0),.gun_x({1'b0,gun_x}),.gun_y({1'b0,gun_y}),.gun2_x(9'd0),.gun2_y(9'd0),.xhair_en(1'b1),
  .nv_sel(1'b0),.nv_addr(13'd0),.nv_din(8'd0),.nv_we(1'b0),.nv_q(),.nv_clear(!game_run),.h_adj(4'd0),.v_adj(4'd0),
  .video_r(red),.video_g(green),.video_b(blue),.video2_r(),.video2_g(),.video2_b(),
  .video_hs(hs),.video_vs(vs),.video_hblank(hblank),.video_vblank(vblank),
  .audio_l(audio_l),.audio_r(audio_r),
  .hs_address(16'd0),.hs_data_in(8'd0),.hs_data_out(),.hs_write(1'b0),
  .fb_borrow(),.fb_a_addr(),.fb_a_d(),.fb_a_we(),.fb_a_q(12'd0),.fb_b_addr(),.fb_b_d(),.fb_b_we(),.fb_b_q(12'd0));

 // APF needs HS at least 3 video clocks after VS. A pixel is 2 video clocks, so delay HS two pixels.
 reg hs_q1,hs_d,prev_vs;
 always @(posedge game_clk) begin
  if(!game_run)begin hs_q1<=0;hs_d<=0;prev_vs<=0;end
  else if(pixel_ce)begin hs_q1<=hs;hs_d<=hs_q1;prev_vs<=vs;end
 end
 wire frame_start=pixel_ce&&vs&&!prev_vs&&vblank;
 wire native_ce,native_hs,native_vs,native_de,av_active,pcm_valid;
 wire [23:0] native_rgb;wire signed [15:0] pcm_l,pcm_r;wire sample_ce;
 bf_clock_enable #(.NUM(1),.DEN(895)) pcm_rate(.clk(game_clk),.rst(!game_cold_n),.run(1'b1),.tick(sample_ce));
 bf_native_session_guard present(.clk(game_clk),.platform_rst(!game_cold_n),.game_rst_n(game_run),
  .frame_start(frame_start),.raster_qualified(game_run),.pixel_ce(pixel_ce),.r(red),.g(green),.b(blue),
  .hs(hs_d),.vs(vs),.hblank(hblank),.vblank(vblank),.sample_valid(sample_ce),.left(audio_l),.right(audio_r),.mute(!game_run),
  .safe_boundary(1'b0),.p1_valid(1'b0),.p2_valid(1'b0),.p1_host(16'd0),.p2_host(16'd0),.pause_requested(1'b0),
  .cfg_valid(1'b0),.cfg_dips(32'd0),.native_ce(native_ce),.native_rgb(native_rgb),.native_hs(native_hs),.native_vs(native_vs),
  .native_de(native_de),.pcm_valid(pcm_valid),.pcm_l(pcm_l),.pcm_r(pcm_r),.p1_core(),.p2_core(),.pause_core(),
  .desired_dips(),.active_dips(),.settings_pending(),.av_active(av_active),.waiting_frame());

 // 60 MHz -> 10 MHz (same PLL, edge aligned, timed by STA). One 5 MHz pixel = two video clocks.
 reg [26:0] hold; reg tog;
 always @(posedge game_clk) begin
  if(!game_run)begin hold<=0;tog<=0;end
  else if(native_ce)begin hold<={native_hs,native_vs,native_de,native_rgb};tog<=~tog;end
 end
 wire vid_rst_n; bf_reset_sync vr(.clk(vid_clk),.arst_n(game_run),.rst_n(vid_rst_n));
 reg [26:0] v_q; reg v_tog,v_seen,v_ce;
 always @(posedge vid_clk) begin
  v_q<=hold;v_tog<=tog;v_seen<=v_tog;v_ce<=vid_rst_n&&(v_tog!=v_seen);
 end
 reg [26:0] v_d; always @(posedge vid_clk) v_d<=v_q;
 // Thief's video chip emits an irregular raster until the CPU programs it. The emitter latches its first
 // timing fault, so pulse its reset after a fault and let it re-lock on the next vertical sync.
 reg emit_rst;
 // Vertical games select scaler mode 1 (rotated): the slot word is sent on the first blank clock after a line.
 wire [23:0] emit_rgb; reg de_last;
 always @(posedge vid_clk) de_last<=vid_de;
 assign vid_rgb=(de_last&&!vid_de&&game_flags[4])?(game_flags[7]?24'h004000:24'h002000):emit_rgb;
 always @(posedge vid_clk) emit_rst<=!vid_rst_n||(video_timing_fault&&!emit_rst);
 bf_pocket_video_emit video(.clk(vid_clk),.rst(emit_rst),.native_ce(v_ce),.native_rgb(v_d[23:0]),
  .native_hs(v_d[26]),.native_vs(v_d[25]),.native_de(v_d[24]),.vid_rgb(emit_rgb),.vid_hs(vid_hs),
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
