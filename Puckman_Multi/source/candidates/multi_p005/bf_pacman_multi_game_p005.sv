// Pocket multi-set adapter. Config decode and input mapping follow RodimusFVC's Arcade-Pacman.sv;
// the boards, CPUs and sound chips are his pacman_dispatcher, unchanged.
// Image: 0x00000-0x23FFF regions, 0x24000 config block (64 B), 0x24040 DIP bytes (8 B).
module bf_pacman_multi_game_p005(
 input wire clk, reset,
 input wire load_we, input wire [17:0] load_addr, input wire [7:0] load_data,
 input wire [15:0] pad1, pad2,  // APF key bits
 input wire pause,
 output wire [1:0] screen_rot,  // Pocket scaler slot
 output wire [7:0] red,green,blue,
 output wire hs,vs,hblank,vblank,pixel_ce,
 output wire signed [15:0] audio
);
reg [2:0] ce_div=3'd0;
always @(posedge clk) ce_div<=ce_div+3'd1;
assign pixel_ce = ce_div==3'd0;

wire cfg_we = load_we && load_addr>=18'h24000 && load_addr<18'h24040;
wire [24:0] cfg_addr = {19'd0,load_addr[5:0]};
reg [7:0] game_var=8'd0, game_flags=8'h91;
reg [3:0] rom_dec=4'd0, gfx_dec=4'd0;
reg [1:0] tb_rev=2'd0, rot=2'd0;
reg tb_game=1'b0;
reg [7:0] dip_sw[8];
always @(posedge clk) begin
 if(load_we && load_addr[17:3]==15'(18'h24040>>3)) dip_sw[load_addr[2:0]]<=load_data;
 if(load_we && load_addr==18'h24048) rot<=load_data[1:0];
end
assign screen_rot=rot;

// MiSTer joystick order: R L D U, B1-B4, coin, start1, start2, pause, B5, B6, rack
function automatic [31:0] joy(input [15:0] p);
 joy=32'd0;
 joy[3:0]={p[0],p[1],p[2],p[3]};
 joy[4]=p[4]; joy[5]=p[7]; joy[6]=p[5]; joy[7]=p[6];
 joy[8]=p[14]; joy[9]=p[15]; joy[10]=p[9]; joy[14]=p[8];
endfunction
wire [31:0] joystick_0=joy(pad1), joystick_1=joy(pad2);
wire [12:0] kb=13'd0;
localparam int NP=6;
localparam [24:0] DIP_AT = 25'd4 + NP[24:0];   // game-ID block: idle bytes at 4, then DIP selects, input map
localparam [24:0] MAP_AT = DIP_AT + NP[24:0];
localparam [24:0] CFG_AT = MAP_AT + {NP[21:0], 3'b000};
reg [5:0] in_map[NP*8];
reg [7:0] port_idle[8] = '{8'hFF,8'hFF,8'hFF,8'hFF,8'hFF,8'h00,8'hFF,8'hFF};
reg [7:0] port_dip[8]  = '{8'h80,8'h80,8'h80,8'h80,8'h80,8'h80,8'h80,8'h80};
wire [5:0] map_idx  = cfg_addr[5:0] - MAP_AT[5:0];
wire [2:0] idle_idx = cfg_addr[2:0] - 3'd4;
wire [2:0] dip_idx  = cfg_addr[2:0] - DIP_AT[2:0];

always @(posedge clk) begin
    if (cfg_we) begin
        if (cfg_addr == 25'd0) begin game_var <= load_data; tb_game <= 1'b0; end
        if (cfg_addr >= MAP_AT && cfg_addr < CFG_AT && load_data >= 8'd24 && load_data < 8'd32) tb_game <= 1'b1;
        if (cfg_addr == 25'd1) game_flags <= load_data;
        if (cfg_addr == 25'd2) rom_dec    <= load_data[3:0];
        if (cfg_addr == 25'd3) begin gfx_dec <= load_data[3:0]; tb_rev <= load_data[5:4]; end
        if (cfg_addr >= 25'd4  && cfg_addr < DIP_AT) port_idle[idle_idx] <= load_data;
        if (cfg_addr >= DIP_AT && cfg_addr < MAP_AT) port_dip[dip_idx]   <= load_data;
        if (cfg_addr >= MAP_AT && cfg_addr < CFG_AT) in_map[map_idx]     <= load_data[5:0];
    end
end

wire [3:0] dir1_raw = {joystick_0[3] | kb[0], joystick_0[2] | kb[1], joystick_0[1] | kb[2], joystick_0[0] | kb[3]};
wire [3:0] dir2_raw = joystick_1[3:0];
wire [3:0] dir1, dir2;

ctl_joy4way u_j4w1(.clk(clk), .en(game_flags[0]), .in(dir1_raw), .out(dir1));
ctl_joy4way u_j4w2(.clk(clk), .en(game_flags[0]), .in(dir2_raw), .out(dir2));

wire m_pause = joystick_0[11] | kb[12];

wire coin1, coin2;
ctl_coin_impulse #(.FRAMES(4'd2), .PAUSE_MODE(1)) u_coin1(.clk(clk), .pause(pause), .vblank(vblank), .en(game_flags[2]),
                                          .coin_raw(joystick_0[8] | kb[8]), .coin(coin1));
ctl_coin_impulse #(.FRAMES(4'd2), .PAUSE_MODE(1)) u_coin2(.clk(clk), .pause(pause), .vblank(vblank), .en(game_flags[2]),
                                          .coin_raw(joystick_1[8] | kb[9]), .coin(coin2));

wire       ms_ev;
wire [9:0] ms_dx, ms_dy;
/* verilator lint_off UNUSED */
wire [2:0] ms_btn;
wire [1:0] tb_dir;
/* verilator lint_on UNUSED */
wire [3:0] tb_x_n, tb_y_n;
wire       tb_tick;
assign ms_ev=1'b0; assign ms_dx=10'd0; assign ms_dy=10'd0;
// Trackball (Shoot the Bull): the game reads its 4-bit counters several times a frame, so stick / D-pad motion is spread
// over 48 ticks a frame (49.152 MHz / 60.61 Hz / 48) on a counter 32x finer than the nibble. At 1.0x (owner's HW pick):
// full stick 127 >>> 3 = 15 x 48 / 32 = 22.5 counts a frame, D-pad 25 x 48 / 32 = 37.5, mouse dx / 2 per packet.
ctl_tick #(.MODE(1)) u_tbt(.clk(clk), .pause(pause), .vblank(vblank), .period(18'd16894), .tick(tb_tick));
ctl_trackball #(.CW(12), .OUT_W(4), .MOUSE_SH(4), .STICK_RSH(3), .DPAD_STEP(25), .DZ(12)) u_tb
(
	.clk(clk), .reset(1'b0), .pause(pause), .rev(tb_rev), .unit_sh(2'd0), .base_sh(4'd5),
	.speed(2'd0), .osd_sens(3'd0), .sens_fast(1'b0),     // 16-step Trackball Speed (status[33:32] = old 3-step, unused)
	.mouse_ev(ms_ev), .mouse_dx(ms_dx), .mouse_dy(ms_dy), .spinner(9'd0), .quad_ce(2'b00), .quad_dir(2'b00),
	.tick(tb_tick), .stick_en(1'b1), .stick(16'd0), .dpad(dir1_raw), .x(tb_x_n), .y(tb_y_n), .dir(tb_dir)
);

wire rack_btn = joystick_0[14] | joystick_1[14];
wire rack_tog;
ctl_toggle u_rack(.clk(clk), .clear(reset), .btn(rack_btn), .pause(pause), .q(rack_tog));

/* verilator lint_off UNUSED */
wire [35:0] ids;
/* verilator lint_on UNUSED */
ctl_ids u_ids
(
	.joy0(joystick_0), .joy1(joystick_1), .kb(kb), .dir1(dir1), .dir2(dir2),
	.coin1(coin1), .coin2(coin2), .coin3(1'b0), .ctl(ids)
);
wire [63:0] ctl =
{
	26'd0,
	rack_tog,
	rack_btn,
	ids[35:32],
	tb_y_n,
	tb_x_n,
	ids[23:0]
};


wire [NP*8-1:0]  port_idle_flat, port_sel_flat, ports;
wire [63:0]      dip_bytes_flat;
wire [NP*64-1:0] in_map_flat;
genvar gi;
generate
	for (gi = 0; gi < NP; gi = gi + 1) begin : g_port_cfg
		assign port_idle_flat[gi*8 +: 8] = port_idle[gi];
		assign port_sel_flat[gi*8 +: 8]  = port_dip[gi];
	end
	for (gi = 0; gi < 8; gi = gi + 1) begin : g_dip
		assign dip_bytes_flat[gi*8 +: 8] = dip_sw[gi];
	end
	for (gi = 0; gi < NP*8; gi = gi + 1) begin : g_map
		assign in_map_flat[gi*8 +: 8] = {2'b00, in_map[gi]};
	end
endgenerate
ctl_port_map #(.NP(NP), .IDW(6), .BASE_MODE(1)) u_ports
(
	.clk(clk), .idle(port_idle_flat), .in_map(in_map_flat), .dips(32'd0), .port_sel(port_sel_flat),
	.dip_bytes(dip_bytes_flat), .dip_bit({NP*24{1'b0}}), .ctl(ctl), .ovr_mask({NP*8{1'b0}}), .ovr_val({NP*8{1'b0}}),
	.ports(ports)
);
wire [7:0] in_port[4];
genvar pi;
generate
	for (pi = 0; pi < 4; pi = pi + 1) begin : g_port
		assign in_port[pi] = ports[pi*8 +: 8];
	end
endgenerate

pacman_dispatcher board(
 .clk(clk),.reset(reset),.ce6(pixel_ce),.pause(pause),
 .variant(game_var),.wide_hblank(game_flags[1]),.rom_dec(rom_dec),.gfx_dec(gfx_dec),
 .in0(in_port[0]),.in1(in_port[1]),.dsw1(in_port[2]),.dsw2(in_port[3]),
 .ioctl_addr({7'd0,load_addr}),.ioctl_dout(load_data),.ioctl_wr0(load_we && load_addr<18'h24000),
 .ddr_row_req(),.ddr_row_addr(),.ddr_row_q(64'd0),.ddr_row_rdy(1'b0),
 .ddr_byte_en(),.ddr_byte_addr(),.ddr_byte_q(8'd0),.ddr_byte_rdy(1'b0),
 .crt_flip(1'b0),.h_adj(4'sd0),.v_adj(4'sd0),
 .video_r(red),.video_g(green),.video_b(blue),.video_hs(hs),.video_vs(vs),
 .video_hblank(hblank),.video_vblank(vblank),.audio(audio),
 .hs_address(16'd0),.hs_data_in(8'd0),.hs_data_out(),.hs_write(1'b0)
);
endmodule
