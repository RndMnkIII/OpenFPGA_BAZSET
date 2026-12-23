// SOURCE-ONLY BOUNDARY: clocks/reset externally qualified, no vendor PLL.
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
input wire [15:0] sram_dq_in,
output wire [15:0] sram_dq_out,
output wire sram_dq_oe,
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
output  wire    [31:0]  bridge_rd_data,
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
wire qualified_sys_clk, qualified_clk24, qualified_vid_clk, qualified_vid_clk90;
wire qualified_mclk, qualified_mem_clk, qualified_dram_clk_fwd;
wire qualified_cram0_clk_fwd, qualified_cram1_clk_fwd;
wire qualified_cold_reset, qualified_pll_locked, qualified_audio_ready;
wire [2:0] clock_diag;
p015_clock_provider clocks(
 .clk_74a(clk_74a), .clk_74b(clk_74b),
 .sys_clk(qualified_sys_clk), .clk24(qualified_clk24),
 .vid_clk(qualified_vid_clk), .vid_clk90(qualified_vid_clk90),
 .mclk(qualified_mclk), .mem_clk(qualified_mem_clk),
 .dram_clk_fwd(qualified_dram_clk_fwd),
 .cram0_clk_fwd(qualified_cram0_clk_fwd), .cram1_clk_fwd(qualified_cram1_clk_fwd),
 .cold_reset(qualified_cold_reset), .qualified_lock(qualified_pll_locked), .audio_ready(qualified_audio_ready), .clock_diag(clock_diag)
);
// not using the IR port, so turn off both the LED, and
// disable the receive circuit to save power
assign port_ir_tx = 0;
assign port_ir_rx_disable = 1;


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


assign aux_sda=1'bz;
assign dbg_tx = 1'bZ;
assign user1 = 1'bZ;
assign aux_scl = 1'bZ;
assign vpll_feed = 1'bZ;

p008_pocket_qos_shell #(.ENABLE_STREAM(1),.ENABLE_LANE3_STREAM(1)) cps3(
    .sram_a(sram_a),.sram_dq_in(sram_dq_in),.sram_dq_out(sram_dq_out),.sram_dq_oe(sram_dq_oe),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
    .host_clk(clk_74a),
    .sys_clk(qualified_sys_clk),
    .clk24(qualified_clk24),
    .vid_clk(qualified_vid_clk),
    .vid_clk90(qualified_vid_clk90),
    .mclk(qualified_mclk),
    .mem_clk(qualified_mem_clk),
    .dram_clk_fwd(qualified_dram_clk_fwd),
    .cram0_clk_fwd(qualified_cram0_clk_fwd),
    .cram1_clk_fwd(qualified_cram1_clk_fwd),
    .cold_reset(qualified_cold_reset),
    .pll_locked(qualified_pll_locked), .audio_ready(qualified_audio_ready), .clock_diag(clock_diag),
    .bridge_rd(bridge_rd),
    .bridge_wr(bridge_wr),
    .bridge_addr(bridge_addr),
    .bridge_wr_data(bridge_wr_data),
    .bridge_rd_data(bridge_rd_data),
    .bridge_endian_little(bridge_endian_little),
    .cont1_key(cont1_key),
    .cont2_key(cont2_key),
    .host_online(),
    .host_setup(),
    .host_running(),
    .host_fault(),
    .game_reset(),
    .reconfigure_required(),
    .accepted_bytes(),
    .issued_bytes(),
    .retired_bytes(),
    .expected_crc(),
    .observed_crc(),
    .written_bytes(),
    .readback_bytes(),
    .video_rgb(video_rgb),
    .video_rgb_clock(video_rgb_clock),
    .video_rgb_clock_90(video_rgb_clock_90),
    .video_de(video_de),
    .video_skip(video_skip),
    .video_hs(video_hs),
    .video_vs(video_vs),
    .audio_mclk(audio_mclk),
    .audio_bclk(),
    .audio_lrck(audio_lrck),
    .audio_dac(audio_dac),
    .audio_fault(),
    .dram_a(dram_a),
    .dram_ba(dram_ba),
    .dram_dqm(dram_dqm),
    .dram_dq(dram_dq),
    .dram_clk(dram_clk),
    .dram_cke(dram_cke),
    .dram_ras_n(dram_ras_n),
    .dram_cas_n(dram_cas_n),
    .dram_we_n(dram_we_n),
    .cram0_a(cram0_a),
    .cram1_a(cram1_a),
    .cram0_dq(cram0_dq),
    .cram1_dq(cram1_dq),
    .cram0_wait(cram0_wait),
    .cram1_wait(cram1_wait),
    .cram0_clk(cram0_clk),
    .cram0_adv_n(cram0_adv_n),
    .cram0_cre(cram0_cre),
    .cram0_ce0_n(cram0_ce0_n),
    .cram0_ce1_n(cram0_ce1_n),
    .cram0_oe_n(cram0_oe_n),
    .cram0_we_n(cram0_we_n),
    .cram0_ub_n(cram0_ub_n),
    .cram0_lb_n(cram0_lb_n),
    .cram1_clk(cram1_clk),
    .cram1_adv_n(cram1_adv_n),
    .cram1_cre(cram1_cre),
    .cram1_ce0_n(cram1_ce0_n),
    .cram1_ce1_n(cram1_ce1_n),
    .cram1_oe_n(cram1_oe_n),
    .cram1_we_n(cram1_we_n),
    .cram1_ub_n(cram1_ub_n),
    .cram1_lb_n(cram1_lb_n)
);
endmodule
`default_nettype wire
