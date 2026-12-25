//
// User core top-level
//
// Instantiated by the real top-level: apf_top
//

`default_nettype none

module core_top (

//
// physical connections
//

///////////////////////////////////////////////////
// clock inputs 74.25mhz. not phase aligned, so treat these domains as asynchronous

input   wire            clk_74a, // mainclk1
input   wire            clk_74b, // mainclk1 

///////////////////////////////////////////////////
// cartridge interface
// switches between 3.3v and 5v mechanically
// output enable for multibit translators controlled by pic32

// GBA AD[15:8]
inout   wire    [7:0]   cart_tran_bank2,
output  wire            cart_tran_bank2_dir,

// GBA AD[7:0]
inout   wire    [7:0]   cart_tran_bank3,
output  wire            cart_tran_bank3_dir,

// GBA A[23:16]
inout   wire    [7:0]   cart_tran_bank1,
output  wire            cart_tran_bank1_dir,

// GBA [7] PHI#
// GBA [6] WR#
// GBA [5] RD#
// GBA [4] CS1#/CS#
//     [3:0] unwired
inout   wire    [7:4]   cart_tran_bank0,
output  wire            cart_tran_bank0_dir,

// GBA CS2#/RES#
inout   wire            cart_tran_pin30,
output  wire            cart_tran_pin30_dir,
// when GBC cart is inserted, this signal when low or weak will pull GBC /RES low with a special circuit
// the goal is that when unconfigured, the FPGA weak pullups won't interfere.
// thus, if GBC cart is inserted, FPGA must drive this high in order to let the level translators
// and general IO drive this pin.
output  wire            cart_pin30_pwroff_reset,

// GBA IRQ/DRQ
inout   wire            cart_tran_pin31,
output  wire            cart_tran_pin31_dir,

// infrared
input   wire            port_ir_rx,
output  wire            port_ir_tx,
output  wire            port_ir_rx_disable, 

// GBA link port
inout   wire            port_tran_si,
output  wire            port_tran_si_dir,
inout   wire            port_tran_so,
output  wire            port_tran_so_dir,
inout   wire            port_tran_sck,
output  wire            port_tran_sck_dir,
inout   wire            port_tran_sd,
output  wire            port_tran_sd_dir,
 
///////////////////////////////////////////////////
// cellular psram 0 and 1, two chips (64mbit x2 dual die per chip)

output  wire    [21:16] cram0_a,
inout   wire    [15:0]  cram0_dq,
input   wire            cram0_wait,
output  wire            cram0_clk,
output  wire            cram0_adv_n,
output  wire            cram0_cre,
output  wire            cram0_ce0_n,
output  wire            cram0_ce1_n,
output  wire            cram0_oe_n,
output  wire            cram0_we_n,
output  wire            cram0_ub_n,
output  wire            cram0_lb_n,

output  wire    [21:16] cram1_a,
inout   wire    [15:0]  cram1_dq,
input   wire            cram1_wait,
output  wire            cram1_clk,
output  wire            cram1_adv_n,
output  wire            cram1_cre,
output  wire            cram1_ce0_n,
output  wire            cram1_ce1_n,
output  wire            cram1_oe_n,
output  wire            cram1_we_n,
output  wire            cram1_ub_n,
output  wire            cram1_lb_n,

///////////////////////////////////////////////////
// sdram, 512mbit 16bit

output  wire    [12:0]  dram_a,
output  wire    [1:0]   dram_ba,
inout   wire    [15:0]  dram_dq,
output  wire    [1:0]   dram_dqm,
output  wire            dram_clk,
output  wire            dram_cke,
output  wire            dram_ras_n,
output  wire            dram_cas_n,
output  wire            dram_we_n,

///////////////////////////////////////////////////
// sram, 1mbit 16bit

output  wire    [16:0]  sram_a,
inout   wire    [15:0]  sram_dq,
output  wire            sram_oe_n,
output  wire            sram_we_n,
output  wire            sram_ub_n,
output  wire            sram_lb_n,

///////////////////////////////////////////////////
// vblank driven by dock for sync in a certain mode

input   wire            vblank,

///////////////////////////////////////////////////
// i/o to 6515D breakout usb uart

output  wire            dbg_tx,
input   wire            dbg_rx,

///////////////////////////////////////////////////
// i/o pads near jtag connector user can solder to

output  wire            user1,
input   wire            user2,

///////////////////////////////////////////////////
// RFU internal i2c bus 

inout   wire            aux_sda,
output  wire            aux_scl,

///////////////////////////////////////////////////
// RFU, do not use
output  wire            vpll_feed,


//
// logical connections
//

///////////////////////////////////////////////////
// video, audio output to scaler
output  wire    [23:0]  video_rgb,
output  wire            video_rgb_clock,
output  wire            video_rgb_clock_90,
output  wire            video_de,
output  wire            video_skip,
output  wire            video_vs,
output  wire            video_hs,
    
output  wire            audio_mclk,
input   wire            audio_adc,
output  wire            audio_dac,
output  wire            audio_lrck,

///////////////////////////////////////////////////
// bridge bus connection
// synchronous to clk_74a
output  wire            bridge_endian_little,
input   wire    [31:0]  bridge_addr,
input   wire            bridge_rd,
output  reg     [31:0]  bridge_rd_data,
input   wire            bridge_wr,
input   wire    [31:0]  bridge_wr_data,

///////////////////////////////////////////////////
// controller data
// 
// key bitmap:
//   [0]    dpad_up
//   [1]    dpad_down
//   [2]    dpad_left
//   [3]    dpad_right
//   [4]    face_a
//   [5]    face_b
//   [6]    face_x
//   [7]    face_y
//   [8]    trig_l1
//   [9]    trig_r1
//   [10]   trig_l2
//   [11]   trig_r2
//   [12]   trig_l3
//   [13]   trig_r3
//   [14]   face_select
//   [15]   face_start
//   [31:28] type
// joy values - unsigned
//   [ 7: 0] lstick_x
//   [15: 8] lstick_y
//   [23:16] rstick_x
//   [31:24] rstick_y
// trigger values - unsigned
//   [ 7: 0] ltrig
//   [15: 8] rtrig
//
input   wire    [31:0]  cont1_key,
input   wire    [31:0]  cont2_key,
input   wire    [31:0]  cont3_key,
input   wire    [31:0]  cont4_key,
input   wire    [31:0]  cont1_joy,
input   wire    [31:0]  cont2_joy,
input   wire    [31:0]  cont3_joy,
input   wire    [31:0]  cont4_joy,
input   wire    [15:0]  cont1_trig,
input   wire    [15:0]  cont2_trig,
input   wire    [15:0]  cont3_trig,
input   wire    [15:0]  cont4_trig
    
);

// not using the IR port, so turn off both the LED, and
// disable the receive circuit to save power
assign port_ir_tx = 0;
assign port_ir_rx_disable = 1;

// bridge endianness

// cart is unused, so set all level translators accordingly
// directions are 0:IN, 1:OUT
assign cart_tran_bank3 = 8'hzz;
assign cart_tran_bank3_dir = 1'b0;
assign cart_tran_bank2 = 8'hzz;
assign cart_tran_bank2_dir = 1'b0;
assign cart_tran_bank1 = 8'hzz;
assign cart_tran_bank1_dir = 1'b0;
assign cart_tran_bank0 = 4'hf;
assign cart_tran_bank0_dir = 1'b1;
assign cart_tran_pin30 = 1'b0;      // reset or cs2, we let the hw control it by itself
assign cart_tran_pin30_dir = 1'bz;
assign cart_pin30_pwroff_reset = 1'b0;  // hardware can control this
assign cart_tran_pin31 = 1'bz;      // input
assign cart_tran_pin31_dir = 1'b0;  // input

// link port is unused, set to input only to be safe
// each bit may be bidirectional in some applications
assign port_tran_so = 1'bz;
assign port_tran_so_dir = 1'b0;     // SO is output only
assign port_tran_si = 1'bz;
assign port_tran_si_dir = 1'b0;     // SI is input only
assign port_tran_sck = 1'bz;
assign port_tran_sck_dir = 1'b0;    // clock direction can change
assign port_tran_sd = 1'bz;
assign port_tran_sd_dir = 1'b0;     // SD is input and not used

// tie off the rest of the pins we are not using
assign cram0_a = 'h0;
assign cram0_dq = {16{1'bZ}};
assign cram0_clk = 0;
assign cram0_adv_n = 1;
assign cram0_cre = 0;
assign cram0_ce0_n = 1;
assign cram0_ce1_n = 1;
assign cram0_oe_n = 1;
assign cram0_we_n = 1;
assign cram0_ub_n = 1;
assign cram0_lb_n = 1;

assign cram1_a = 'h0;
assign cram1_dq = {16{1'bZ}};
assign cram1_clk = 0;
assign cram1_adv_n = 1;
assign cram1_cre = 0;
assign cram1_ce0_n = 1;
assign cram1_ce1_n = 1;
assign cram1_oe_n = 1;
assign cram1_we_n = 1;
assign cram1_ub_n = 1;
assign cram1_lb_n = 1;







assign dbg_tx = 1'bZ;
assign aux_scl = 1'bZ;
assign vpll_feed = 1'bZ;



// Chack uses no external RAM in this first transport-only target.
assign sram_a=0,sram_dq=16'hzzzz,sram_oe_n=1,sram_we_n=1,sram_ub_n=1,sram_lb_n=1;
assign aux_sda=1'bz;
// ---- BAZFRAME Pocket: Irem M72 multicore, V30 boards (port of RodimusFVC Arcade-IremM72) ----
assign bridge_endian_little = 0;
assign user1 = 1'bZ;

wire clk_sys, clk_vid, clk_vid90, clk_aud, sys_locked, aud_locked;
wire pll_locked = sys_locked && aud_locked;
altera_pll #(
    .fractional_vco_multiplier("true"), .reference_clock_frequency("74.25 MHz"), .operation_mode("normal"),
    .number_of_clocks(3),
    .output_clock_frequency0("48.000000 MHz"), .phase_shift0("0 ps"),     .duty_cycle0(50),
    .output_clock_frequency1("8.000000 MHz"), .phase_shift1("0 ps"),     .duty_cycle1(50),
    .output_clock_frequency2("8.000000 MHz"), .phase_shift2("31250 ps"), .duty_cycle2(50),
    .pll_type("General"), .pll_subtype("General")
) sys_pll (.rst(1'b0), .refclk(clk_74a), .outclk({clk_vid90, clk_vid, clk_sys}), .locked(sys_locked), .fboutclk(), .fbclk(1'b0));
altera_pll #(
    .fractional_vco_multiplier("true"), .reference_clock_frequency("74.25 MHz"), .operation_mode("normal"),
    .number_of_clocks(1), .output_clock_frequency0("12.288000 MHz"), .phase_shift0("0 ps"), .duty_cycle0(50),
    .pll_type("General"), .pll_subtype("General")
) aud_pll (.rst(1'b0), .refclk(clk_74a), .outclk(clk_aud), .locked(aud_locked), .fboutclk(), .fbclk(1'b0));

assign video_rgb_clock    = clk_vid;
assign video_rgb_clock_90 = clk_vid90;
assign audio_mclk         = clk_aud;

// ---- APF commands ----
wire reset_n, slot_req, allcomplete, osnotify_inmenu;
wire [31:0] cmd_bridge_rd_data;
reg  [7:0] dip0 = 8'h00, dip1 = 8'h00;    // XOR over the game's default DIPs
reg        m_flip = 0;
reg  [3:0] m_hadj = 0, m_vadj = 0;
always @(posedge clk_74a) if (bridge_wr) case (bridge_addr)
    32'h11000000: dip0   <= bridge_wr_data[7:0];
    32'h11000004: dip1   <= bridge_wr_data[7:0];
    32'h11000010: m_flip <= bridge_wr_data[0];
    32'h11000014: m_hadj <= bridge_wr_data[3:0];
    32'h11000018: m_vadj <= bridge_wr_data[3:0];
    default: ;
endcase
always @* begin
    case (bridge_addr)
        32'h11000000: bridge_rd_data = {24'd0, dip0};
        32'h11000004: bridge_rd_data = {24'd0, dip1};
        32'h11000010: bridge_rd_data = {31'd0, m_flip};
        32'h11000014: bridge_rd_data = {28'd0, m_hadj};
        32'h11000018: bridge_rd_data = {28'd0, m_vadj};
        default:      bridge_rd_data = (bridge_addr[31:24] == 8'hF8) ? cmd_bridge_rd_data : 32'd0;
    endcase
end
core_bridge_cmd icb (
    .clk(clk_74a), .reset_n(reset_n),
    .bridge_endian_little(bridge_endian_little), .bridge_addr(bridge_addr),
    .bridge_rd(bridge_rd), .bridge_rd_data(cmd_bridge_rd_data),
    .bridge_wr(bridge_wr), .bridge_wr_data(bridge_wr_data),
    .status_boot_done(pll_locked), .status_setup_done(pll_locked), .status_running(reset_n),
    .dataslot_requestread(), .dataslot_requestread_id(), .dataslot_requestread_ack(1'b1), .dataslot_requestread_ok(1'b0),
    .dataslot_requestwrite(slot_req), .dataslot_requestwrite_id(), .dataslot_requestwrite_size(),
    .dataslot_requestwrite_ack(slot_req), .dataslot_requestwrite_ok(1'b1), .dataslot_allcomplete(allcomplete),
    .savestate_supported(1'b0), .savestate_addr(32'd0), .savestate_size(32'd0), .savestate_maxloadsize(32'd0),
    .savestate_start_ack(1'b0), .savestate_start_busy(1'b0), .savestate_start_ok(1'b0), .savestate_start_err(1'b1),
    .savestate_load_ack(1'b0), .savestate_load_busy(1'b0), .savestate_load_ok(1'b0), .savestate_load_err(1'b1),
    .osnotify_inmenu(osnotify_inmenu),
    .target_dataslot_read(1'b0), .target_dataslot_write(1'b0), .target_dataslot_getfile(1'b0), .target_dataslot_openfile(1'b0),
    .target_dataslot_id(16'd0), .target_dataslot_slotoffset(32'd0), .target_dataslot_bridgeaddr(32'd0), .target_dataslot_length(32'd0),
    .target_buffer_param_struct(32'd0), .target_buffer_resp_struct(32'd0),
    .datatable_addr(10'd0), .datatable_wren(1'b0), .datatable_data(32'd0)
);

// ---- host -> clk_sys ----
reg [2:0] s_reset_n = 0, s_done = 0, s_menu = 0;
reg [31:0] k1a = 0, k1 = 0, k2a = 0, k2 = 0;
reg [15:0] dipa = 0, dips = 0;
always @(posedge clk_sys) begin
    s_reset_n <= {s_reset_n[1:0], reset_n};
    s_done    <= {s_done[1:0], allcomplete};
    s_menu    <= {s_menu[1:0], osnotify_inmenu};
    k1a <= cont1_key; k1 <= k1a; k2a <= cont2_key; k2 <= k2a;
    dipa <= {dip1, dip0}; dips <= dipa;
end

// ---- ROM loader: bridge words at 0x0xxxxxxx -> index-0 byte stream ----
wire        lf_empty;
wire [54:0] lf_q;
reg         lf_rd = 0;
dcfifo #(.lpm_width(55), .lpm_numwords(512), .lpm_widthu(9), .lpm_showahead("ON"), .lpm_type("dcfifo"),
         .overflow_checking("ON"), .underflow_checking("ON"), .rdsync_delaypipe(4), .wrsync_delaypipe(4),
         .use_eab("ON"), .intended_device_family("Cyclone V")) loadfifo (
    .wrclk(clk_74a), .wrreq(bridge_wr && bridge_addr[31:28] == 4'h0), .data({bridge_addr[22:0], bridge_wr_data}),
    .rdclk(clk_sys), .rdreq(lf_rd), .q(lf_q), .rdempty(lf_empty), .aclr(1'b0));

reg         ioctl_wr = 0;
reg  [24:0] ioctl_addr = 0;
reg   [7:0] ioctl_dout = 0;
reg   [1:0] bn = 0;
reg   [2:0] gap = 0;
wire        rom_wait, sdram_ready;
reg   [7:0] game_var = 0, game_flags = 0, core_byte = 0, game_flags2 = 0;
reg  [47:0] port_idle = {48{1'b1}}, port_dip = {6{8'h80}};
reg [383:0] in_map = 0;
reg  [63:0] dipdef = 64'h00000000FFFFFFFF;
wire [22:0] lf_a = lf_q[54:32] + {21'd0, bn};
wire  [7:0] lf_b = lf_q[31 - 8*bn -: 8];
always @(posedge clk_sys) begin
    ioctl_wr <= 0;
    lf_rd    <= 0;
    if (gap != 0) gap <= gap - 3'd1;
    else if (!lf_empty && !rom_wait && sdram_ready) begin
        // file = 128-byte header (64 = MRA index 1, 2 = default DIPs) then the index-0 image
        if (lf_a >= 23'd128) begin
            ioctl_wr   <= 1;
            ioctl_addr <= {2'd0, lf_a - 23'd128};
            ioctl_dout <= lf_b;
        end
        else if (lf_a == 23'd0)  game_var    <= lf_b;
        else if (lf_a == 23'd1)  game_flags  <= lf_b;
        else if (lf_a == 23'd2)  core_byte   <= lf_b;
        else if (lf_a == 23'd3)  game_flags2 <= lf_b;
        else if (lf_a < 23'd10)  port_idle[(lf_a - 23'd4)  * 8 +: 8] <= lf_b;
        else if (lf_a < 23'd16)  port_dip [(lf_a - 23'd10) * 8 +: 8] <= lf_b;
        else if (lf_a < 23'd64)  in_map   [(lf_a - 23'd16) * 8 +: 8] <= {1'b0, lf_b[6:0]};
        else if (lf_a < 23'd72)  dipdef   [(lf_a - 23'd64) * 8 +: 8] <= lf_b;
        bn  <= bn + 2'd1;
        gap <= 3'd3;
        if (bn == 2'd3) lf_rd <= 1;
    end
end
wire downloading = !s_done[2] || !lf_empty;
reg [15:0] boot_cnt = 0;
always @(posedge clk_sys)
    if (downloading) boot_cnt <= 0; else if (!(&boot_cnt)) boot_cnt <= boot_cnt + 16'd1;
reg reset = 1;
always @(posedge clk_sys) reset <= !s_reset_n[2] || downloading || !(&boot_cnt);

// ---- ROM in SDRAM (upstream ddr_rom unchanged, DDR3 replaced by bank-interleaved sdram_bank) ----
wire        ddr_row_req, ddr_row_rdy;
wire [24:0] ddr_row_addr;
wire [63:0] ddr_row_q;
wire        g_rd, g_we, g_busy, g_dout_ready;
wire [28:0] g_addr;
wire [63:0] g_din, g_dout;
wire  [7:0] g_be;
ddr_rom #(.ROW_INFL(8)) rom (
    .clk(clk_sys), .ioctl_download(downloading), .ioctl_wr0(ioctl_wr), .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout),
    .ioctl_wait(rom_wait),
    .row_req(ddr_row_req), .row_addr(ddr_row_addr), .row_q(ddr_row_q), .row_rdy(ddr_row_rdy),
    .byte_en(1'b0), .byte_addr(25'd0), .byte_q(), .byte_rdy(),
    .ram_we(1'b0), .ram_addr(25'd0), .ram_din(64'd0), .ram_be(8'd0), .ram_wbusy(),
    .sr_we(1'b0), .sr_addr(29'd0), .sr_din(64'd0), .sr_be(8'd0),
    .DDRAM_CLK(), .DDRAM_BUSY(g_busy), .DDRAM_BURSTCNT(), .DDRAM_ADDR(g_addr), .DDRAM_DOUT(g_dout),
    .DDRAM_DOUT_READY(g_dout_ready), .DDRAM_RD(g_rd), .DDRAM_DIN(g_din), .DDRAM_BE(g_be), .DDRAM_WE(g_we)
);
sdram_bank sdram (
    .clk(clk_sys), .init(!pll_locked), .busy(g_busy), .rd(g_rd), .we(g_we), .addr(g_addr), .din(g_din), .be(g_be),
    .dout(g_dout), .dout_ready(g_dout_ready), .ready(sdram_ready),
    .dram_a(dram_a), .dram_ba(dram_ba), .dram_dq(dram_dq), .dram_dqm(dram_dqm), .dram_cke(dram_cke),
    .dram_ras_n(dram_ras_n), .dram_cas_n(dram_cas_n), .dram_we_n(dram_we_n)
);
altddio_out #(.width(1), .intended_device_family("Cyclone V")) sdclk (
    .datain_h(1'b0), .datain_l(1'b1), .outclock(clk_sys), .dataout(dram_clk),
    .aclr(1'b0), .aset(1'b0), .oe(1'b1), .outclocken(1'b1), .sclr(1'b0), .sset(1'b0), .oe_out());

// ---- controls (MiSTer joystick bit order; per-game input map comes from the MRA config in the ROM header) ----
function automatic [31:0] joy(input [31:0] k);
    joy = 32'd0;
    joy[0] = k[3]; joy[1] = k[2]; joy[2] = k[1]; joy[3] = k[0];
    joy[4] = k[4]; joy[5] = k[5]; joy[6] = k[6]; joy[7] = k[7];   // A B X Y
    joy[8] = k[14]; joy[9] = k[15]; joy[10] = k[8];              // Coin=Select, 1P=Start, 2P / Bet=L
endfunction
wire [31:0] j1 = joy(k1), j2 = joy(k2);
// Pause: R toggles (edge), cleared by reset; the Pocket menu also pauses
reg pause_t = 0, r_q = 0;
always @(posedge clk_sys) begin
    r_q <= k1[9];
    if (reset) pause_t <= 0;
    else if (k1[9] && !r_q) pause_t <= !pause_t;
end
wire pause_cpu = s_menu[2] || pause_t;
wire coin1, coin2, bvbl;
ctl_coin_impulse #(.PAUSE_MODE(1)) ci1 (.clk(clk_sys), .pause(pause_cpu), .vblank(bvbl), .en(game_flags[2]), .coin_raw(j1[8]), .coin(coin1));
ctl_coin_impulse #(.PAUSE_MODE(1)) ci2 (.clk(clk_sys), .pause(pause_cpu), .vblank(bvbl), .en(game_flags[2]), .coin_raw(j2[8]), .coin(coin2));
wire [3:0] dir1, dir2;
ctl_joy4way jw1 (.clk(clk_sys), .en(game_flags[0]), .in(j1[3:0]), .out(dir1));
ctl_joy4way jw2 (.clk(clk_sys), .en(game_flags[0]), .in(j2[3:0]), .out(dir2));
wire [35:0] ctl36;
ctl_ids ids (.joy0(j1), .joy1(j2), .kb(13'd0), .dir1(dir1), .dir2(dir2), .coin1(coin1), .coin2(coin2), .coin3(1'b0), .ctl(ctl36));
wire [127:0] ctl = { 78'd0,
    j2[5], j2[4], j1[5], j1[4], j2[13], j2[12], j2[7], j2[6], j1[13], j1[12], j1[7], j1[6],
    2'b00, ctl36 };

wire [47:0] in_ports;
ctl_port_map #(.NP(6), .IDW(7), .BASE_MODE(1)) port_map (
    .clk(clk_sys), .idle(port_idle), .in_map(in_map), .dips(32'd0), .port_sel(port_dip),
    .dip_bytes(dipdef ^ {48'd0, dips}), .dip_bit(144'd0), .ctl(ctl), .ovr_mask(48'd0), .ovr_val(48'd0), .ports(in_ports));

// ---- menu -> clk_sys ----
reg [8:0] crt_a = 0, crt = 0;
always @(posedge clk_sys) begin crt_a <= {m_flip, m_hadj, m_vadj}; crt <= crt_a; end

// Pound for Pound trackballs: the D-pad drives the ball (upstream ctl_trackball)
wire tb_game = game_var == 8'd6;
wire frame_tick;
ctl_tick #(.MODE(0)) u_frame_tick(.clk(clk_sys), .pause(pause_cpu), .vblank(bvbl), .period(18'd0), .tick(frame_tick));
wire [11:0] tb1x, tb1y, tb2x, tb2y;
ctl_trackball #(.CW(12), .OUT_W(12), .MOUSE_SH(0), .SPIN_SH(0), .STICK_RSH(3), .DPAD_STEP(6), .DZ(12), .LIVE_ANY(0)) u_tb1 (
    .clk(clk_sys), .reset(reset), .pause(pause_cpu), .rev(2'b10), .unit_sh(2'd0), .base_sh(4'd0), .speed(2'd0), .osd_sens(3'd0), .sens_fast(1'b0),
    .mouse_ev(1'b0), .mouse_dx(10'd0), .mouse_dy(10'd0), .spinner(9'd0), .quad_ce(2'b00), .quad_dir(2'b00),
    .tick(frame_tick), .stick_en(tb_game), .stick(16'd0), .dpad(j1[3:0]), .x(tb1x), .y(tb1y), .dir());
ctl_trackball #(.CW(12), .OUT_W(12), .MOUSE_SH(0), .SPIN_SH(0), .STICK_RSH(3), .DPAD_STEP(6), .DZ(12), .LIVE_ANY(0)) u_tb2 (
    .clk(clk_sys), .reset(reset), .pause(pause_cpu), .rev(2'b01), .unit_sh(2'd0), .base_sh(4'd0), .speed(2'd0), .osd_sens(3'd0), .sens_fast(1'b0),
    .mouse_ev(1'b0), .mouse_dx(10'd0), .mouse_dy(10'd0), .spinner(9'd0), .quad_ce(2'b00), .quad_dir(2'b00),
    .tick(frame_tick), .stick_en(tb_game), .stick(16'd0), .dpad(j2[3:0]), .x(tb2x), .y(tb2y), .dir());

// ---- board ----
wire ce_pix, hs, vs, hblank;
wire [7:0] r, g, b;
wire signed [15:0] audio_l, audio_r;
iremm72_dispatcher board (
    .clk(clk_sys), .reset(reset), .pause(pause_cpu), .variant(game_var), .core_byte(core_byte), .game_flags2(game_flags2), .ce_pix(ce_pix),
    .in_ports(in_ports), .tb_pos({tb2y, tb2x, tb1y, tb1x}), .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout), .ioctl_wr0(ioctl_wr),
    .row_req(ddr_row_req), .row_addr(ddr_row_addr), .row_q(ddr_row_q), .row_rdy(ddr_row_rdy),
    .crt_flip(crt[8]), .h_adj(crt[7:4]), .v_adj(crt[3:0]),
    .video_r(r), .video_g(g), .video_b(b), .video_hs(hs), .video_vs(vs), .video_hblank(hblank), .video_vblank(bvbl),
    .audio_l(audio_l), .audio_r(audio_r),
    .hs_address(16'd0), .hs_data_in(8'd0), .hs_data_out(), .hs_write(1'b0)
);

// ---- video (clk_vid is phase-aligned with clk_sys, same PLL) ----
reg [23:0] p_rgb = 0;
reg p_de = 0, p_hs = 0, p_vs = 0, hs_q = 0, vs_q = 0;
reg [3:0] hs_dly = 0;
always @(posedge clk_sys) if (ce_pix) begin
    hs_q <= hs; vs_q <= vs;
    p_de  <= !hblank && !bvbl;
    p_rgb <= (!hblank && !bvbl) ? {r, g, b} : 24'd0;
    p_vs  <= vs && !vs_q;
    hs_dly <= {hs_dly[2:0], hs && !hs_q};
    p_hs  <= hs_dly[3];
end
reg [23:0] o_rgb; reg o_de, o_hs, o_vs;
wire [2:0]  slot  = !game_flags[4] ? 3'd0 : game_flags[7] ? 3'd2 : 3'd1;
wire [23:0] slotw = {8'd0, slot, 13'd0};   // end-of-line: set scaler slot
always @(posedge clk_vid) begin o_rgb <= (o_de && !p_de) ? slotw : p_rgb; o_de <= p_de; o_hs <= p_hs; o_vs <= p_vs; end
assign video_rgb = o_rgb;
assign video_de  = o_de;
assign video_hs  = o_hs;
assign video_vs  = o_vs;
assign video_skip = 1'b0;

// ---- audio: I2S, 48 kHz from 12.288 MHz ----
reg [15:0] al1, al2, ar1, ar2;
reg [7:0] acnt = 0;
reg [31:0] sh = 0;
always @(posedge clk_aud) begin
    al1 <= pause_cpu ? 16'd0 : audio_l; al2 <= al1;
    ar1 <= pause_cpu ? 16'd0 : audio_r; ar2 <= ar1;
    acnt <= acnt + 8'd1;                    // sclk = acnt[1], lrck = acnt[7], 32 sclk per channel
    if (acnt[1:0] == 2'd3) begin
        if (acnt[6:2] == 5'd0) sh <= {(acnt[7] ? ar2 : al2), 16'd0};
        else sh <= {sh[30:0], 1'b0};
    end
end
assign audio_lrck = acnt[7];
assign audio_dac  = sh[31];
endmodule
`default_nettype wire
