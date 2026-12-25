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
// ---- BAZFRAME Pocket: Sega System 16 multicore (System 16A) ----
assign bridge_endian_little = 0;
assign user1 = 1'bZ;

wire clk_sys, clk_vid, clk_vid90, clk_ram, clk_aud, sys_locked, aud_locked;
wire pll_locked = sys_locked && aud_locked;
altera_pll #(
    .fractional_vco_multiplier("true"), .reference_clock_frequency("74.25 MHz"), .operation_mode("normal"),
    .number_of_clocks(4),
    .output_clock_frequency0("50.349600 MHz"), .phase_shift0("0 ps"),     .duty_cycle0(50),
    .output_clock_frequency1("6.293700 MHz"),  .phase_shift1("0 ps"),     .duty_cycle1(50),
    .output_clock_frequency2("6.293700 MHz"),  .phase_shift2("39722 ps"), .duty_cycle2(50),
    .output_clock_frequency3("50.349600 MHz"), .phase_shift3("4965 ps"), .duty_cycle3(50),   // SDRAM clock
    .pll_type("General"), .pll_subtype("General")
) sys_pll (.rst(1'b0), .refclk(clk_74a), .outclk({clk_ram, clk_vid90, clk_vid, clk_sys}), .locked(sys_locked), .fboutclk(), .fbclk(1'b0));
altera_pll #(
    .fractional_vco_multiplier("true"), .reference_clock_frequency("74.25 MHz"), .operation_mode("normal"),
    .number_of_clocks(1), .output_clock_frequency0("12.288000 MHz"), .phase_shift0("0 ps"), .duty_cycle0(50),
    .pll_type("General"), .pll_subtype("General")
) aud_pll (.rst(1'b0), .refclk(clk_74a), .outclk(clk_aud), .locked(aud_locked), .fboutclk(), .fbclk(1'b0));

assign video_rgb_clock    = clk_vid;
assign video_rgb_clock_90 = clk_vid90;
assign audio_mclk         = clk_aud;

// ---- APF commands + menu registers ----
wire reset_n, allcomplete, osnotify_inmenu, slot_req;
wire [31:0] cmd_bridge_rd_data;
wire        sdram_ready;
reg   [2:0] s_ramrdy = 0;
always @(posedge clk_74a) s_ramrdy <= {s_ramrdy[1:0], sdram_ready};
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
    .status_boot_done(pll_locked), .status_setup_done(pll_locked && s_ramrdy[2]), .status_running(reset_n),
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
wire CLK_SYS = clk_sys;
reg [2:0] s_reset_n = 0, s_done = 0, s_menu = 0;
reg [31:0] k1a = 0, k1 = 0, k2a = 0, k2 = 0, k3a = 0, k3 = 0, k4a = 0, k4 = 0, a1a = 0, a1 = 0, a2a = 0, a2 = 0;
reg [15:0] dipa = 0, dips = 0;
reg  [8:0] crt_a = 0, crt = 0;
always @(posedge clk_sys) begin
    s_reset_n <= {s_reset_n[1:0], reset_n};
    s_done    <= {s_done[1:0], allcomplete};
    s_menu    <= {s_menu[1:0], osnotify_inmenu};
    k1a <= cont1_key; k1 <= k1a; k2a <= cont2_key; k2 <= k2a;
    k3a <= cont3_key; k3 <= k3a; k4a <= cont4_key; k4 <= k4a;
    a1a <= cont1_joy; a1 <= a1a; a2a <= cont2_joy; a2 <= a2a;
    dipa <= {dip1, dip0}; dips <= dipa;
    crt_a <= {m_flip, m_hadj, m_vadj}; crt <= crt_a;
end

// ---- ROM loader: .rom = 91 config bytes (MRA index 1), DIP defaults at 96, index-0 image at 128 ----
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
reg   [7:0] ioctl_dout = 0, ioctl_index = 0;
reg   [1:0] bn = 0;
reg   [2:0] gap = 0;
wire        ddr_wait;
wire [22:0] lf_a = lf_q[54:32] + {21'd0, bn};
wire  [7:0] lf_b = lf_q[31 - 8*bn -: 8];
always @(posedge clk_sys) begin
    ioctl_wr <= 0;
    lf_rd    <= 0;
    if (gap != 0) gap <= gap - 3'd1;
    else if (!lf_empty && !ddr_wait && sdram_ready) begin
        ioctl_dout <= lf_b;
        ioctl_wr   <= 1;
        if (lf_a >= 23'd128)     begin ioctl_index <= 8'd0;   ioctl_addr <= {2'd0, lf_a - 23'd128}; end
        else if (lf_a >= 23'd96) begin ioctl_index <= 8'd254; ioctl_addr <= {2'd0, lf_a - 23'd96};
                                       if (lf_a >= 23'd104) ioctl_wr <= 0; end
        else                     begin ioctl_index <= 8'd1;   ioctl_addr <= {2'd0, lf_a};
                                       if (lf_a >= 23'd91) ioctl_wr <= 0; end
        bn  <= bn + 2'd1;
        gap <= 3'd3;
        if (bn == 2'd3) lf_rd <= 1;
    end
end
wire ioctl_download = !s_done[2] || !lf_empty;
reg [15:0] boot_cnt = 0;
always @(posedge clk_sys)
    if (ioctl_download) boot_cnt <= 0; else if (!(&boot_cnt)) boot_cnt <= boot_cnt + 16'd1;
reg reset = 1;
always @(posedge clk_sys) reset <= !s_reset_n[2] || ioctl_download || !(&boot_cnt);

// ---- controls in MiSTer joystick bit order ----
function automatic [15:0] joy(input [31:0] k);
    joy = 16'd0;
    joy[0] = k[3]; joy[1] = k[2]; joy[2] = k[1]; joy[3] = k[0];
    joy[4] = k[4]; joy[5] = k[5]; joy[6] = k[6]; joy[7] = k[7];   // A B X Y
    joy[8] = k[14]; joy[9] = k[15]; joy[10] = k[8];               // Coin=Select, 1P=Start, 2P start=L
    joy[12] = k[10]; joy[13] = k[11];                             // L2 / R2 (dock pads)
endfunction
function automatic [15:0] stick(input [31:0] k, input [15:0] a);  // signed {y, x}; 0 without an analog pad
    stick = k[31:28] == 4'h3 ? {a[15] ^ 1'b1, a[14:8], a[7] ^ 1'b1, a[6:0]} : 16'd0;
endfunction
wire [15:0] joystick_0 = joy(k1), joystick_1 = joy(k2), joystick_2 = joy(k3), joystick_3 = joy(k4);
// registered: controller type -> stick -> board data bus was the critical path on the 16B bitstream
reg  [15:0] joystick_l_analog_0 = 0, joystick_l_analog_1 = 0, joystick_r_analog_0 = 0, joystick_r_analog_1 = 0;
always @(posedge clk_sys) begin
    joystick_l_analog_0 <= stick(k1, a1[15:0]);  joystick_l_analog_1 <= stick(k2, a2[15:0]);
    joystick_r_analog_0 <= stick(k1, a1[31:16]); joystick_r_analog_1 <= stick(k2, a2[31:16]);
end
wire [15:0] joystick_r_analog_2 = 16'd0, joystick_r_analog_3 = 16'd0;
wire [12:0] kb = 13'd0;
wire [28:0] mahjong = 29'd0;
wire  [7:0] paddle_0 = 8'd0;
wire  [8:0] spinner_0 = 9'd0;
wire [24:0] ps2_mouse = 25'd0;

// Pause: R toggles, cleared by reset; the Pocket menu also pauses
reg pause_t = 0, r_q = 0;
always @(posedge clk_sys) begin
    r_q <= k1[9];
    if (reset) pause_t <= 0;
    else if (k1[9] && !r_q) pause_t <= !pause_t;
end
wire pause_cpu = s_menu[2] || pause_t;
wire bhbl, bvbl;

// ---- from Arcade-SegaSystem16.sv, unchanged: game config ----
reg [7:0] game_var    = 8'd0;
reg [7:0] game_flags  = 8'h90;
reg [7:0] core_byte   = 8'd0;
reg [7:0] game_flags2 = 8'd0;
localparam int    NP     = 8;
localparam [24:0] DIP_AT = 25'd4 + NP[24:0];
localparam [24:0] MAP_AT = DIP_AT + NP[24:0];
localparam [24:0] CFG_AT = MAP_AT + {NP[21:0], 3'b000};
reg [6:0] in_map[NP*8];
reg [7:0] port_idle[8] = '{8'hFF,8'hFF,8'hFF,8'hFF,8'hFF,8'h00,8'hFF,8'hFF};
reg [7:0] port_dip[8]  = '{8'h80,8'h80,8'h80,8'h80,8'h80,8'h80,8'h80,8'h80};
wire [5:0] map_idx  = ioctl_addr[5:0] - MAP_AT[5:0];
wire [2:0] idle_idx = ioctl_addr[2:0] - 3'd4;
wire [2:0] dip_idx  = ioctl_addr[2:0] - DIP_AT[2:0];
reg [7:0] game_cfg[7] = '{8'h00,8'h00,8'h00,8'h00,8'h00,8'h00,8'h00};
wire [2:0] cfg_idx  = ioctl_addr[2:0] - CFG_AT[2:0];

always @(posedge CLK_SYS) begin
    if (ioctl_wr && ioctl_index == 8'd1) begin
        if (ioctl_addr == 25'd0) game_var    <= ioctl_dout;
        if (ioctl_addr == 25'd1) game_flags  <= ioctl_dout;
        if (ioctl_addr == 25'd2) core_byte   <= ioctl_dout;
        if (ioctl_addr == 25'd3) game_flags2 <= ioctl_dout;
        if (ioctl_addr >= 25'd4  && ioctl_addr < DIP_AT) port_idle[idle_idx] <= ioctl_dout;
        if (ioctl_addr >= DIP_AT && ioctl_addr < MAP_AT) port_dip[dip_idx]   <= ioctl_dout;
        if (ioctl_addr >= MAP_AT && ioctl_addr < CFG_AT) in_map[map_idx] <= ioctl_dout[6:0];
        if (ioctl_addr >= CFG_AT && ioctl_addr < CFG_AT + 25'd7) game_cfg[cfg_idx] <= ioctl_dout;
    end
end


// ---- from Arcade-SegaSystem16.sv: controls and port map ----
wire [3:0] dir1_raw = {joystick_0[3] | kb[0], joystick_0[2] | kb[1], joystick_0[1] | kb[2], joystick_0[0] | kb[3]};
wire [3:0] dir2_raw = joystick_1[3:0];
wire [3:0] dir1, dir2, dir3, dir4;

ctl_joy4way joy4way_1(.clk(CLK_SYS), .en(game_flags[0]), .in(dir1_raw), .out(dir1));
ctl_joy4way joy4way_2(.clk(CLK_SYS), .en(game_flags[0]), .in(dir2_raw), .out(dir2));
ctl_joy4way joy4way_3(.clk(CLK_SYS), .en(game_flags[0]), .in(joystick_2[3:0]), .out(dir3));
ctl_joy4way joy4way_4(.clk(CLK_SYS), .en(game_flags[0]), .in(joystick_3[3:0]), .out(dir4));

wire m_pause = joystick_0[11] | kb[12];

wire coin1, coin2, coin3, coin4;
ctl_coin_impulse #(.PAUSE_MODE(1)) coin_imp1(.clk(CLK_SYS), .pause(pause_cpu), .vblank(bvbl), .en(game_flags[2]),
                           .coin_raw(joystick_0[8] | kb[8]), .coin(coin1));
ctl_coin_impulse #(.PAUSE_MODE(1)) coin_imp2(.clk(CLK_SYS), .pause(pause_cpu), .vblank(bvbl), .en(game_flags[2]),
                           .coin_raw(joystick_1[8] | kb[9]), .coin(coin2));
ctl_coin_impulse #(.PAUSE_MODE(1)) coin_imp3(.clk(CLK_SYS), .pause(pause_cpu), .vblank(bvbl), .en(game_flags[2]),
                           .coin_raw(joystick_2[8]), .coin(coin3));
ctl_coin_impulse #(.PAUSE_MODE(1)) coin_imp4(.clk(CLK_SYS), .pause(pause_cpu), .vblank(bvbl), .en(game_flags[2]),
                           .coin_raw(joystick_3[8]), .coin(coin4));

wire rack_btn = joystick_0[14] | joystick_1[14];
wire rack_tog;
ctl_toggle rack_toggle(.clk(CLK_SYS), .clear(ioctl_download), .btn(rack_btn), .pause(pause_cpu), .q(rack_tog));

wire [3:0] rstick0, rstick1, rstick2, rstick3;
ctl_stick_dirs #(.MODE(0), .THRESH(7'd48)) rstick_0(.stick(joystick_r_analog_0), .dir(rstick0));
ctl_stick_dirs #(.MODE(0), .THRESH(7'd48)) rstick_1(.stick(joystick_r_analog_1), .dir(rstick1));
ctl_stick_dirs #(.MODE(0), .THRESH(7'd48)) rstick_2(.stick(joystick_r_analog_2), .dir(rstick2));
ctl_stick_dirs #(.MODE(0), .THRESH(7'd48)) rstick_3(.stick(joystick_r_analog_3), .dir(rstick3));

wire [7:0] io_var = game_cfg[4];
wire       is16b   = game_var == 8'd2;
wire       an_dpad = io_var == 8'd2;
wire       an_yrev = !is16b && io_var == 8'd4;
wire       an_dk   = is16b && io_var == 8'd2;
wire       an_hw   = is16b && io_var == 8'd3;
wire       an_x1r  = is16b && (io_var == 8'd2 || io_var == 8'd5);
wire       an_wf   = is16b && io_var == 8'd8;
wire       ms_ev;
wire [9:0] ms_dx, ms_dy;
/* verilator lint_off PINCONNECTEMPTY */
ctl_mouse mouse(.clk(CLK_SYS), .ps2_mouse(ps2_mouse), .ev(ms_ev), .dx(ms_dx), .dy(ms_dy), .btn());
/* verilator lint_on PINCONNECTEMPTY */
wire an_tick;
ctl_tick an_tk(.clk(CLK_SYS), .pause(pause_cpu), .vblank(bvbl), .period(18'd0), .tick(an_tick));
wire [7:0] tb_p1x, tb_p1y, tb_p2x, tb_p2y, bat_p1, bat_p2, af_steer, af_accel;
ctl_dial_mame tb1x(.clk(CLK_SYS), .reset(reset), .pause(pause_cpu), .frame(an_tick), .sens(an_wf ? 8'd32 : 8'd96),
                   .keyd(an_wf ? 8'd8 : 8'd5), .reverse(an_x1r), .osd_sens(3'd0), .wheel(1'b0),
                   .spinner(an_wf ? spinner_0 : 9'd0), .mouse_ev(ms_ev), .mouse_d(ms_dx[8:0]),
                   .stick(joystick_l_analog_0[7:0]), .paddle(8'd0), .use_paddle(1'b0), .dec((an_dpad | an_wf) & dir1[1]),
                   .inc((an_dpad | an_wf) & dir1[0]), .pos(tb_p1x));
ctl_dial_mame tb1y(.clk(CLK_SYS), .reset(reset), .pause(pause_cpu), .frame(an_tick), .sens(8'd96), .keyd(8'd5),
                   .reverse(an_yrev), .osd_sens(3'd0), .wheel(1'b0), .spinner(9'd0), .mouse_ev(ms_ev), .mouse_d(ms_dy[8:0]),
                   .stick(joystick_l_analog_0[15:8]), .paddle(8'd0), .use_paddle(1'b0), .dec(an_dpad & dir1[3]),
                   .inc(an_dpad & dir1[2]), .pos(tb_p1y));
ctl_dial_mame tb2x(.clk(CLK_SYS), .reset(reset), .pause(pause_cpu), .frame(an_tick), .sens(8'd96), .keyd(8'd5),
                   .reverse(1'b0), .osd_sens(3'd0), .wheel(1'b0), .spinner(9'd0), .mouse_ev(1'b0), .mouse_d(9'd0),
                   .stick(joystick_l_analog_1[7:0]), .paddle(8'd0), .use_paddle(1'b0), .dec(an_dpad & dir2[1]),
                   .inc(an_dpad & dir2[0]), .pos(tb_p2x));
ctl_dial_mame tb2y(.clk(CLK_SYS), .reset(reset), .pause(pause_cpu), .frame(an_tick), .sens(8'd96), .keyd(8'd5),
                   .reverse(an_yrev | an_dk), .osd_sens(3'd0), .wheel(1'b0), .spinner(9'd0), .mouse_ev(1'b0), .mouse_d(9'd0),
                   .stick(joystick_l_analog_1[15:8]), .paddle(8'd0), .use_paddle(1'b0), .dec(an_dpad & dir2[3]),
                   .inc(an_dpad & dir2[2]), .pos(tb_p2y));
ctl_ad_stick bat1(.clk(CLK_SYS), .reset(reset), .pause(pause_cpu), .tick(an_tick), .rest(an_hw ? 8'h20 : 8'h80),
                  .lo(8'h00), .hi(8'hFF), .keyd(an_hw ? 8'd32 : 8'd15),
                  .stick(an_hw ? 8'd0 - joystick_r_analog_0[15:8] : joystick_r_analog_0[15:8]),
                  .inc(an_hw & joystick_0[4]), .dec(an_hw & joystick_0[5]), .val(bat_p1));
ctl_ad_stick bat2(.clk(CLK_SYS), .reset(reset), .pause(pause_cpu), .tick(an_tick), .rest(an_hw ? 8'h20 : 8'h80),
                  .lo(8'h00), .hi(8'hFF), .keyd(an_hw ? 8'd32 : 8'd15),
                  .stick(an_hw ? 8'd0 - joystick_r_analog_1[15:8] : joystick_r_analog_1[15:8]),
                  .inc(an_hw & joystick_1[4]), .dec(an_hw & joystick_1[5]), .val(bat_p2));
ctl_paddle #(.PMIN(8'h00), .PMAX(8'hFF), .PCEN(8'h00), .PAUSE_MODE(1)) steer(.clk(CLK_SYS), .reset(reset),
                  .pause(pause_cpu), .tick(an_tick), .sensitivity(3'd0), .reverse(1'b0), .paddle(paddle_0),
                  .spinner(spinner_0), .mouse_ev(ms_ev), .mouse_dx(ms_dx), .stick_x(joystick_l_analog_0[7:0]),
                  .left(dir1[1]), .right(dir1[0]), .axis_v(1'b0), .stick_y(8'd0), .up(1'b0), .down(1'b0),
                  .mouse_dy(10'd0), .rot(2'd0), .pos(af_steer));
/* verilator lint_off PINCONNECTEMPTY */
ctl_pedal #(.FULL(8'hFF), .RAMP(8'd20), .PAUSE_MODE(1)) accel(.clk(CLK_SYS), .pause(pause_cpu), .tick(an_tick),
                  .accel_btn(dir1[3]), .brake_btn(1'b0), .analog_en(1'b1), .axis(joystick_l_analog_0[15:8]),
                  .accel(af_accel), .brake());
/* verilator lint_on PINCONNECTEMPTY */
wire [7:0] tb_p3x, tb_p3y, tb_p4x, tb_p4y;
ctl_dial_mame tb3x(.clk(CLK_SYS), .reset(reset), .pause(pause_cpu), .frame(an_tick), .sens(8'd96), .keyd(8'd5),
                   .reverse(1'b1), .osd_sens(3'd0), .wheel(1'b0), .spinner(9'd0), .mouse_ev(1'b0), .mouse_d(9'd0),
                   .stick(8'd0), .paddle(8'd0), .use_paddle(1'b0), .dec(an_dk & dir3[1]), .inc(an_dk & dir3[0]),
                   .pos(tb_p3x));
ctl_dial_mame tb3y(.clk(CLK_SYS), .reset(reset), .pause(pause_cpu), .frame(an_tick), .sens(8'd96), .keyd(8'd5),
                   .reverse(1'b0), .osd_sens(3'd0), .wheel(1'b0), .spinner(9'd0), .mouse_ev(1'b0), .mouse_d(9'd0),
                   .stick(8'd0), .paddle(8'd0), .use_paddle(1'b0), .dec(an_dk & dir3[3]), .inc(an_dk & dir3[2]),
                   .pos(tb_p3y));
ctl_dial_mame tb4x(.clk(CLK_SYS), .reset(reset), .pause(pause_cpu), .frame(an_tick), .sens(8'd96), .keyd(8'd5),
                   .reverse(1'b0), .osd_sens(3'd0), .wheel(1'b0), .spinner(9'd0), .mouse_ev(1'b0), .mouse_d(9'd0),
                   .stick(8'd0), .paddle(8'd0), .use_paddle(1'b0), .dec(an_dk & dir4[1]), .inc(an_dk & dir4[0]),
                   .pos(tb_p4x));
ctl_dial_mame tb4y(.clk(CLK_SYS), .reset(reset), .pause(pause_cpu), .frame(an_tick), .sens(8'd96), .keyd(8'd5),
                   .reverse(1'b1), .osd_sens(3'd0), .wheel(1'b0), .spinner(9'd0), .mouse_ev(1'b0), .mouse_d(9'd0),
                   .stick(8'd0), .paddle(8'd0), .use_paddle(1'b0), .dec(an_dk & dir4[3]), .inc(an_dk & dir4[2]),
                   .pos(tb_p4y));
wire [7:0] hw_mon, hw_ll, hw_rl;
ctl_ad_stick hwmon(.clk(CLK_SYS), .reset(reset), .pause(pause_cpu), .tick(an_tick), .rest(8'h80), .lo(8'h00),
                   .hi(8'hFF), .keyd(8'd32), .stick(joystick_l_analog_0[7:0]), .inc(an_hw & dir1[0]),
                   .dec(an_hw & dir1[1]), .val(hw_mon));
ctl_ad_stick hwll(.clk(CLK_SYS), .reset(reset), .pause(pause_cpu), .tick(an_tick), .rest(8'h80), .lo(8'h00),
                  .hi(8'hFF), .keyd(8'd32), .stick(joystick_l_analog_0[15:8]), .inc(an_hw & dir1[2]),
                  .dec(an_hw & dir1[3]), .val(hw_ll));
ctl_ad_stick hwrl(.clk(CLK_SYS), .reset(reset), .pause(pause_cpu), .tick(an_tick), .rest(8'h80), .lo(8'h00),
                  .hi(8'hFF), .keyd(8'd32), .stick(joystick_l_analog_1[15:8]), .inc(an_hw & dir2[2]),
                  .dec(an_hw & dir2[3]), .val(hw_rl));
wire [63:0] analog = an_dk ? {tb_p4y, tb_p4x, tb_p3y, tb_p3x, tb_p2y, tb_p2x, tb_p1y, tb_p1x} :
                     an_hw ? {af_accel, af_steer, bat_p2, bat_p1, hw_rl, tb_p2x, hw_ll, hw_mon} :
                             {af_accel, af_steer, bat_p2, bat_p1, tb_p2y, tb_p2x, tb_p1y, tb_p1x};

wire [35:0] ctl36;
ctl_ids ids(.joy0(joystick_0), .joy1(joystick_1), .kb(kb), .dir1(dir1), .dir2(dir2),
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
	14'd0,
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
	.dip_bytes(dip_bytes_flat ^ {48'd0, dips}), .dip_bit({NP*24{1'b0}}), .ctl(ctl), .ovr_mask({NP*8{1'b0}}), .ovr_val({NP*8{1'b0}}),
	.ports(in_ports)
);



// ---- ROM + 16B work RAM in SDRAM (upstream ddr_rom unchanged, DDR3 replaced by ddram_sdram) ----
wire        rom_req, rom_rdy, rom_b_en, rom_b_rdy, ram_we, ram_wbusy;
wire [24:0] rom_addr, rom_b_addr, ram_addr;
wire [63:0] rom_q, ram_din;
wire  [7:0] rom_b_q, ram_be;
wire        g_rd, g_we, g_busy, g_dout_ready;
wire [28:0] g_addr;
wire [63:0] g_din, g_dout;
wire  [7:0] g_be;
ddr_rom #(.ROW_INFL(8), .RAM_WR(1'b1)) rom (
    .clk(clk_sys), .ioctl_download(ioctl_download), .ioctl_wr0(ioctl_wr & (ioctl_index == 8'd0)), .ioctl_addr(ioctl_addr),
    .ioctl_dout(ioctl_dout), .ioctl_wait(ddr_wait),
    .row_req(rom_req), .row_addr(rom_addr), .row_q(rom_q), .row_rdy(rom_rdy),
    .byte_en(rom_b_en), .byte_addr(rom_b_addr), .byte_q(rom_b_q), .byte_rdy(rom_b_rdy),
    .ram_we(ram_we), .ram_addr(ram_addr), .ram_din(ram_din), .ram_be(ram_be), .ram_wbusy(ram_wbusy),
    .sr_we(1'b0), .sr_addr(29'd0), .sr_din(64'd0), .sr_be(8'd0),
    .DDRAM_CLK(), .DDRAM_BUSY(g_busy), .DDRAM_BURSTCNT(), .DDRAM_ADDR(g_addr), .DDRAM_DOUT(g_dout),
    .DDRAM_DOUT_READY(g_dout_ready), .DDRAM_RD(g_rd), .DDRAM_DIN(g_din), .DDRAM_BE(g_be), .DDRAM_WE(g_we)
);
ddram_sdram sdram (
    .clk(clk_sys), .init(!pll_locked), .busy(g_busy), .rd(g_rd), .we(g_we), .addr(g_addr), .din(g_din), .be(g_be),
    .dout(g_dout), .dout_ready(g_dout_ready), .ready(sdram_ready),
    .dram_a(dram_a), .dram_ba(dram_ba), .dram_dq(dram_dq), .dram_dqm(dram_dqm), .dram_cke(dram_cke),
    .dram_ras_n(dram_ras_n), .dram_cas_n(dram_cas_n), .dram_we_n(dram_we_n)
);
altddio_out #(.width(1), .intended_device_family("Cyclone V")) sdclk (
    .datain_h(1'b1), .datain_l(1'b0), .outclock(clk_ram), .dataout(dram_clk),
    .aclr(1'b0), .aset(1'b0), .oe(1'b1), .outclocken(1'b1), .sclr(1'b0), .sset(1'b0), .oe_out());

// ---- board ----
wire ce_pix, hs, vs;
wire [7:0] r, g, b;
wire signed [15:0] audio_l, audio_r;
segasystem16_dispatcher board (
    .clk(clk_sys), .reset(reset), .pause(pause_cpu), .variant(game_var), .core_byte(core_byte), .game_flags2(game_flags2),
    .game_cfg({game_cfg[6], game_cfg[5], game_cfg[4], game_cfg[3], game_cfg[2], game_cfg[1], game_cfg[0]}),
    .ce_pix(ce_pix), .in_ports(in_ports), .analog(analog), .mahjong(mahjong),
    .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout), .ioctl_wr0(ioctl_wr & (ioctl_index == 8'd0)),
    .rom_req(rom_req), .rom_addr(rom_addr), .rom_q(rom_q), .rom_rdy(rom_rdy),
    .rom_b_en(rom_b_en), .rom_b_addr(rom_b_addr), .rom_b_q(rom_b_q), .rom_b_rdy(rom_b_rdy),
    .ram_we(ram_we), .ram_addr(ram_addr), .ram_din(ram_din), .ram_be(ram_be), .ram_wbusy(ram_wbusy),
    .crt_flip(crt[8]), .h_adj(crt[7:4]), .v_adj(crt[3:0]),
    .video_r(r), .video_g(g), .video_b(b), .video_hs(hs), .video_vs(vs), .video_hblank(bhbl), .video_vblank(bvbl),
    .audio_l(audio_l), .audio_r(audio_r),
    .ioctl_wr4(1'b0), .nv_addr(14'd0), .nv_q()
);

// ---- video (clk_vid is phase-aligned with clk_sys, same PLL) ----
reg [23:0] p_rgb = 0;
reg p_de = 0, p_hs = 0, p_vs = 0, hs_q = 0, vs_q = 0;
reg [3:0] hs_dly = 0;
always @(posedge clk_sys) if (ce_pix) begin
    hs_q <= hs; vs_q <= vs;
    p_de  <= !bhbl && !bvbl;
    p_rgb <= (!bhbl && !bvbl) ? {r, g, b} : 24'd0;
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
    acnt <= acnt + 8'd1;
    if (acnt[1:0] == 2'd3) begin
        if (acnt[6:2] == 5'd0) sh <= {(acnt[7] ? ar2 : al2), 16'd0};
        else sh <= {sh[30:0], 1'b0};
    end
end
assign audio_lrck = acnt[7];
assign audio_dac  = sh[31];
endmodule
`default_nettype wire
