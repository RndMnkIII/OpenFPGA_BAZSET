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
// ---- BAZFRAME Pocket: Namco System 1 / System 86 ----
assign bridge_endian_little = 0;
assign user1 = 1'bZ;

wire clk_sys, clk_vid, clk_vid90, clk_aud, sys_locked, aud_locked;
wire pll_locked = sys_locked && aud_locked;
altera_pll #(
    .fractional_vco_multiplier("true"), .reference_clock_frequency("74.25 MHz"), .operation_mode("normal"),
    .number_of_clocks(3),
    .output_clock_frequency0("49.152000 MHz"), .phase_shift0("0 ps"),     .duty_cycle0(50),
    .output_clock_frequency1("6.144000 MHz"),  .phase_shift1("0 ps"),     .duty_cycle1(50),
    .output_clock_frequency2("6.144000 MHz"),  .phase_shift2("40690 ps"), .duty_cycle2(50),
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

// ---- APF commands, menu registers, NVRAM read-back ----
wire reset_n, slot_req, allcomplete, osnotify_inmenu;
wire [31:0] cmd_bridge_rd_data;
reg  [31:0] dip_x = 0;                       // XOR over the game's default DIPs
reg   [3:0] m_h = 0, m_v = 0, m_dial = 0;
reg         m_flip = 0, m_service = 0, m_reset_t = 0;
always @(posedge clk_74a) if (bridge_wr && bridge_addr[31:24] == 8'h11) case (bridge_addr[7:0])
    8'h00: dip_x[7:0]   <= bridge_wr_data[7:0];
    8'h04: dip_x[15:8]  <= bridge_wr_data[7:0];
    8'h08: dip_x[23:16] <= bridge_wr_data[7:0];
    8'h0C: dip_x[31:24] <= bridge_wr_data[7:0];
    8'h10: m_h       <= bridge_wr_data[3:0];
    8'h14: m_v       <= bridge_wr_data[3:0];
    8'h18: m_flip    <= bridge_wr_data[0];
    8'h1C: m_service <= bridge_wr_data[0];
    8'h20: m_dial    <= bridge_wr_data[3:0];
    8'h24: m_reset_t <= !m_reset_t;
    default: ;
endcase

// NVRAM: shadow copy of the 2 KB battery RAM, APF reads it at 0x2xxxxxxx when saving
wire [31:0] save_q;
reg  [10:0] sc_a = 0, sc_a_d = 0;
wire  [7:0] nv_q;
reg         sc_we = 0;
altsyncram #(.operation_mode("DUAL_PORT"), .width_a(8), .widthad_a(11), .numwords_a(2048),
             .width_b(32), .widthad_b(9), .numwords_b(512), .address_reg_b("CLOCK1"), .outdata_reg_b("UNREGISTERED"),
             .intended_device_family("Cyclone V")) save_shadow (
    .clock0(clk_sys), .wren_a(sc_we), .address_a(sc_a_d), .data_a(nv_q),
    .clock1(clk_74a), .address_b(bridge_addr[10:2]), .q_b(save_q));
wire [31:0] save_be = {save_q[7:0], save_q[15:8], save_q[23:16], save_q[31:24]};

always @* begin
    bridge_rd_data = 0;
    if (bridge_addr[31:24] == 8'hF8) bridge_rd_data = cmd_bridge_rd_data;
    else if (bridge_addr[31:28] == 4'h2) bridge_rd_data = save_be;
    else if (bridge_addr[31:24] == 8'h11) case (bridge_addr[7:0])
        8'h00: bridge_rd_data = {24'd0, dip_x[7:0]};
        8'h04: bridge_rd_data = {24'd0, dip_x[15:8]};
        8'h08: bridge_rd_data = {24'd0, dip_x[23:16]};
        8'h0C: bridge_rd_data = {24'd0, dip_x[31:24]};
        8'h10: bridge_rd_data = {28'd0, m_h};
        8'h14: bridge_rd_data = {28'd0, m_v};
        8'h18: bridge_rd_data = {31'd0, m_flip};
        8'h1C: bridge_rd_data = {31'd0, m_service};
        8'h20: bridge_rd_data = {28'd0, m_dial};
        default: bridge_rd_data = 0;
    endcase
end

// data table: size of the save slot (data.json slot index 2)
reg [9:0]  dt_addr = 0;
reg        dt_wren = 0;
reg [31:0] dt_data = 0;
always @(posedge clk_74a) begin dt_addr <= 10'd5; dt_data <= 32'd2048; dt_wren <= 1'b1; end

core_bridge_cmd icb (
    .clk(clk_74a), .reset_n(reset_n),
    .bridge_endian_little(bridge_endian_little), .bridge_addr(bridge_addr),
    .bridge_rd(bridge_rd), .bridge_rd_data(cmd_bridge_rd_data),
    .bridge_wr(bridge_wr), .bridge_wr_data(bridge_wr_data),
    .status_boot_done(pll_locked), .status_setup_done(pll_locked), .status_running(reset_n),
    .dataslot_requestread(), .dataslot_requestread_id(), .dataslot_requestread_ack(1'b1), .dataslot_requestread_ok(1'b1),
    .dataslot_requestwrite(slot_req), .dataslot_requestwrite_id(), .dataslot_requestwrite_size(),
    .dataslot_requestwrite_ack(slot_req), .dataslot_requestwrite_ok(1'b1), .dataslot_allcomplete(allcomplete),
    .savestate_supported(1'b0), .savestate_addr(32'd0), .savestate_size(32'd0), .savestate_maxloadsize(32'd0),
    .savestate_start_ack(1'b0), .savestate_start_busy(1'b0), .savestate_start_ok(1'b0), .savestate_start_err(1'b1),
    .savestate_load_ack(1'b0), .savestate_load_busy(1'b0), .savestate_load_ok(1'b0), .savestate_load_err(1'b1),
    .osnotify_inmenu(osnotify_inmenu),
    .target_dataslot_read(1'b0), .target_dataslot_write(1'b0), .target_dataslot_getfile(1'b0), .target_dataslot_openfile(1'b0),
    .target_dataslot_id(16'd0), .target_dataslot_slotoffset(32'd0), .target_dataslot_bridgeaddr(32'd0), .target_dataslot_length(32'd0),
    .target_buffer_param_struct(32'd0), .target_buffer_resp_struct(32'd0),
    .datatable_addr(dt_addr), .datatable_wren(dt_wren), .datatable_data(dt_data)
);

// ---- host -> clk_sys ----
reg [2:0] s_reset_n = 0, s_done = 0, s_menu = 0, s_rst_t = 0;
reg [31:0] k1a = 0, k1 = 0, k2a = 0, k2 = 0;
reg [45:0] ma = 0, ms = 0;
always @(posedge clk_sys) begin
    s_reset_n <= {s_reset_n[1:0], reset_n};
    s_done    <= {s_done[1:0], allcomplete};
    s_menu    <= {s_menu[1:0], osnotify_inmenu};
    s_rst_t   <= {s_rst_t[1:0], m_reset_t};
    k1a <= cont1_key; k1 <= k1a; k2a <= cont2_key; k2 <= k2a;
    ma <= {m_dial, m_service, m_flip, m_v, m_h, dip_x}; ms <= ma;
end
wire [31:0] dips_x  = ms[31:0];
wire  [3:0] h_adj   = ms[35:32], v_adj = ms[39:36];
wire        flip_on = ms[40], service_on = ms[41];
wire  [3:0] dial_sp = ms[45:42];

// ---- loader: bridge words -> byte stream (bit 56 = save file) ----
wire        lf_empty;
wire [56:0] lf_q;
reg         lf_rd = 0;
wire        lf_wr = bridge_wr && (bridge_addr[31:28] == 4'h0 || bridge_addr[31:28] == 4'h2);
dcfifo #(.lpm_width(57), .lpm_numwords(512), .lpm_widthu(9), .lpm_showahead("ON"), .lpm_type("dcfifo"),
         .overflow_checking("ON"), .underflow_checking("ON"), .rdsync_delaypipe(4), .wrsync_delaypipe(4),
         .use_eab("ON"), .intended_device_family("Cyclone V")) loadfifo (
    .wrclk(clk_74a), .wrreq(lf_wr), .data({bridge_addr[29], bridge_addr[23:0], bridge_wr_data}),
    .rdclk(clk_sys), .rdreq(lf_rd), .q(lf_q), .rdempty(lf_empty), .aclr(1'b0));

reg         ioctl_wr = 0, nv_wr = 0;
reg  [24:0] ioctl_addr = 0;
reg   [7:0] ioctl_dout = 0;
reg   [1:0] bn = 0;
reg   [2:0] gap = 0;
wire        rom_wait, sdram_ready;
reg   [7:0] game_var = 0, game_flags = 0, core_byte = 0, game_flags2 = 0;
reg  [63:0] port_idle = {64{1'b1}}, port_dip = {8{8'h80}};
reg [511:0] in_map = 0;
reg  [31:0] dipdef = 32'hFFFFFFFF;
wire        lf_save = lf_q[56];
wire [23:0] lf_a = lf_q[55:32] + {22'd0, bn};
wire  [7:0] lf_b = lf_q[31 - 8*bn -: 8];
always @(posedge clk_sys) begin
    ioctl_wr <= 0;
    nv_wr    <= 0;
    lf_rd    <= 0;
    if (gap != 0) gap <= gap - 3'd1;
    else if (!lf_empty && !rom_wait && sdram_ready) begin
        // ROM file = 128-byte header (0 = MRA index 1, 96 = default DIPs) then the index-0 image
        if (lf_save) begin
            nv_wr      <= lf_a < 24'd2048;
            ioctl_addr <= {1'b0, lf_a};
            ioctl_dout <= lf_b;
        end
        else if (lf_a >= 24'd128) begin
            ioctl_wr   <= 1;
            ioctl_addr <= {1'b0, lf_a - 24'd128};
            ioctl_dout <= lf_b;
        end
        else if (lf_a == 24'd0)  game_var    <= lf_b;
        else if (lf_a == 24'd1)  game_flags  <= lf_b;
        else if (lf_a == 24'd2)  core_byte   <= lf_b;
        else if (lf_a == 24'd3)  game_flags2 <= lf_b;
        else if (lf_a < 24'd12)  port_idle[(lf_a - 24'd4)  * 8 +: 8] <= lf_b;
        else if (lf_a < 24'd20)  port_dip [(lf_a - 24'd12) * 8 +: 8] <= lf_b;
        else if (lf_a < 24'd84)  in_map   [(lf_a - 24'd20) * 8 +: 8] <= {1'b0, lf_b[6:0]};
        else if (lf_a >= 24'd96 && lf_a < 24'd100) dipdef[(lf_a - 24'd96) * 8 +: 8] <= lf_b;
        bn  <= bn + 2'd1;
        gap <= 3'd3;
        if (bn == 2'd3) lf_rd <= 1;
    end
end

wire downloading = !s_done[2] || !lf_empty;
reg [15:0] boot_cnt = 0, menu_rst = 0;
always @(posedge clk_sys) begin
    if (downloading) boot_cnt <= 0; else if (!(&boot_cnt)) boot_cnt <= boot_cnt + 16'd1;
    if (s_rst_t[2] != s_rst_t[1]) menu_rst <= '1; else if (menu_rst != 0) menu_rst <= menu_rst - 16'd1;
end
reg reset = 1;
always @(posedge clk_sys) reset <= !s_reset_n[2] || downloading || !(&boot_cnt) || menu_rst != 0;

// NVRAM shadow scanner
always @(posedge clk_sys) begin
    reg [1:0] ph;
    ph <= ph + 2'd1;
    sc_we <= 0;
    if (ph == 2'd2 && !downloading) begin sc_we <= 1; sc_a_d <= sc_a; end
    if (ph == 2'd3) sc_a <= sc_a + 11'd1;
end

// ---- ROM in SDRAM (upstream ddr_rom unchanged, DDR3 replaced by sdram_bank) ----
wire        row_req, row_rdy;
wire [24:0] row_addr;
wire [63:0] row_q;
wire        g_rd, g_we, g_busy, g_dout_ready;
wire [28:0] g_addr;
wire [63:0] g_din, g_dout;
wire  [7:0] g_be;
ddr_rom #(.ROW_INFL(16)) rom (
    .clk(clk_sys), .ioctl_download(downloading), .ioctl_wr0(ioctl_wr), .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout),
    .ioctl_wait(rom_wait),
    .row_req(row_req), .row_addr(row_addr), .row_q(row_q), .row_rdy(row_rdy),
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

// ---- controls (MiSTer joystick bit order; the input map comes from the game's MRA) ----
function automatic [31:0] joy(input [31:0] k, input svc);
    joy = 32'd0;
    joy[0] = k[3]; joy[1] = k[2]; joy[2] = k[1]; joy[3] = k[0];
    joy[4] = k[4]; joy[5] = k[5]; joy[6] = k[6]; joy[7] = k[7];
    joy[8] = k[14]; joy[9] = k[15]; joy[10] = k[9];       // Coin=Select, 1P=Start, 2P=R1
    joy[12] = k[8]; joy[13] = k[10];                      // Button 5=L1, 6=L2
    joy[14] = k[11]; joy[15] = svc;                       // Rack test=R2, Service=menu
endfunction
wire [31:0] j1 = joy(k1, service_on), j2 = joy(k2, 1'b0);
function automatic [15:0] bera_pad(input [15:0] j);
    bera_pad = {j[15:14], j[7], j[13], j[11:8], j[5], j[6], j[12], j[4], j[3:0]};
endfunction
wire [15:0] j1c = game_flags2[1] ? bera_pad(j1[15:0]) : j1[15:0];
wire [15:0] j2c = game_flags2[1] ? bera_pad(j2[15:0]) : j2[15:0];

wire pause_cpu = s_menu[2];
wire coin1, coin2, bvbl;
ctl_coin_impulse #(.PAUSE_MODE(1)) ci1 (.clk(clk_sys), .pause(pause_cpu), .vblank(bvbl), .en(game_flags[2]), .coin_raw(j1[8]), .coin(coin1));
ctl_coin_impulse #(.PAUSE_MODE(1)) ci2 (.clk(clk_sys), .pause(pause_cpu), .vblank(bvbl), .en(game_flags[2]), .coin_raw(j2[8]), .coin(coin2));
wire [3:0] dir1, dir2;
ctl_joy4way jw1 (.clk(clk_sys), .en(game_flags[0]), .in(j1[3:0]), .out(dir1));
ctl_joy4way jw2 (.clk(clk_sys), .en(game_flags[0]), .in(j2[3:0]), .out(dir2));
wire rack_tog;
ctl_toggle rt (.clk(clk_sys), .clear(downloading), .btn(j1[14]), .pause(pause_cpu), .q(rack_tog));
wire [35:0] ctl36;
ctl_ids ids (.joy0(j1c), .joy1(j2c), .kb(13'd0), .dir1(dir1), .dir2(dir2), .coin1(coin1), .coin2(coin2), .coin3(1'b0), .ctl(ctl36));
wire [127:0] ctl = {
    33'd0, 8'd0, 23'd0, 12'd0,
    ctl36[21], ctl36[22] | j1[15],
    j2[5], j2[4], j1[5], j1[4],
    j2[13], j2[12], j2[7], j2[6], j1[13], j1[12], j1[7], j1[6],
    rack_tog, j1[14], ctl36 };

wire [63:0] in_ports;
ctl_port_map #(.NP(8), .IDW(7), .BASE_MODE(1)) port_map (
    .clk(clk_sys), .idle(port_idle), .in_map(in_map), .dips(32'd0), .port_sel(port_dip),
    .dip_bytes({32'd0, dipdef ^ dips_x}), .dip_bit(192'd0), .ctl(ctl), .ovr_mask(64'd0), .ovr_val(64'd0), .ports(in_ports));

wire dial_tick;
wire [7:0] dial1, dial2;
ctl_tick #(.MODE(0)) dial_tk (.clk(clk_sys), .pause(pause_cpu), .vblank(bvbl), .period(18'd0), .tick(dial_tick));
ctl_trackball #(.CW(12), .OUT_W(8)) td1 (
    .clk(clk_sys), .reset(reset), .pause(pause_cpu), .rev(2'b00), .unit_sh(2'd0), .base_sh(4'd0), .speed(2'd0),
    .osd_sens(dial_sp[2:0]), .sens_fast(dial_sp[3]),
    .mouse_ev(1'b0), .mouse_dx(10'd0), .mouse_dy(10'd0), .spinner(9'd0), .quad_ce(2'b00), .quad_dir(2'b00),
    .tick(dial_tick), .stick_en(1'b0), .stick(16'd0), .dpad({2'b00, j1[1], j1[0]}), .x(dial1), .y(), .dir());
ctl_trackball #(.CW(12), .OUT_W(8)) td2 (
    .clk(clk_sys), .reset(reset), .pause(pause_cpu), .rev(2'b00), .unit_sh(2'd0), .base_sh(4'd0), .speed(2'd0),
    .osd_sens(dial_sp[2:0]), .sens_fast(dial_sp[3]),
    .mouse_ev(1'b0), .mouse_dx(10'd0), .mouse_dy(10'd0), .spinner(9'd0), .quad_ce(2'b00), .quad_dir(2'b00),
    .tick(dial_tick), .stick_en(1'b0), .stick(16'd0), .dpad({2'b00, j2[1], j2[0]}), .x(dial2), .y(), .dir());

// ---- board ----
wire ce_pix, hs, vs, hblank;
wire [7:0] r, g, b;
wire signed [15:0] audio_l, audio_r;
namcosystem1_dispatcher board (
    .clk(clk_sys), .reset(reset), .pause(pause_cpu), .variant(game_var), .core_byte(core_byte), .game_flags2(game_flags2), .ce_pix(ce_pix),
    .in_ports(in_ports), .dial({dial2, dial1}), .dial_game(), .trig({32{1'b0}}),
    .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout), .ioctl_wr0(ioctl_wr),
    .row_req(row_req), .row_addr(row_addr), .row_q(row_q), .row_rdy(row_rdy),
    .crt_flip(flip_on), .h_adj(h_adj), .v_adj(v_adj),
    .video_r(r), .video_g(g), .video_b(b), .video_hs(hs), .video_vs(vs), .video_hblank(hblank), .video_vblank(bvbl),
    .audio_l(audio_l), .audio_r(audio_r),
    .ioctl_wr4(nv_wr), .nv_addr(sc_a), .nv_q(nv_q),
    .hs_a(23'd0), .hs_d(8'd0), .hs_we(1'b0), .hs_q(), .hs_paused()
);

// ---- video: the board's ce_pix stretches on CPU ROM waits, so lines are buffered and replayed at a steady rate ----
// end-of-line word selects the scaler mode: 0 horizontal, 1 vertical (rotate ccw), 2 vertical (cw)
wire [23:0] slotw = !game_flags[4] ? 24'd0 : game_flags[7] ? (24'd2 << 13) : (24'd1 << 13);
pocket_vout vout (.clk(clk_sys), .clk_vid(clk_vid), .ce_pix(ce_pix), .hblank(hblank), .vblank(bvbl), .vs(vs),
    .rgb({r, g, b}), .slotw(slotw), .o_rgb(video_rgb), .o_de(video_de), .o_hs(video_hs), .o_vs(video_vs));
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
