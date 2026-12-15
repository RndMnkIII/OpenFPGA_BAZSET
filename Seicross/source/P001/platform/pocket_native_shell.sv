// Local APF donor port declarations and idle tie-offs; generic platform use only.
`default_nettype none
module pocket_native_shell #(parameter integer BYTES=64, FIFO_AW=4, parameter [15:0] SLOT_ID=16'd0, parameter [31:0] ASSET_WINDOW_BYTES=32'h01000000)(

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
output wire [31:0] bridge_rd_data,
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
    
,

// Configuration/control signals must be held in the native system-clock domain.
input wire [7:0] board_select,byte_index,
input wire [3:0] service_pressed,
input wire [7:0] axis_x,axis_y,
input wire pause,diagnostic_alt_page,
output wire platform_sys_clk,platform_config_reset,platform_clock_ok,
output wire [31:0] diagnostic_word,
output wire video_fault,address_fault
);
wire platform_sys_clk_90,platform_mclk;
wire board_pixel_ce,board_hs,board_vs,board_de;
wire [23:0] board_rgb;
wire signed [15:0] board_pcm_l,board_pcm_r;
wire board_setup_done,board_reset,board_write_enable; wire board_config_reset;
arcade_reset_release sys_por(platform_sys_clk,platform_config_reset,1'b1,board_config_reset);
wire [26:0] board_write_addr;
wire [7:0] board_write_data;
wire [15:0] board_pressed1,board_pressed2;
wire board_connected1,board_connected2;

pocket_clocked_shell #(.BYTES(BYTES),.FIFO_AW(FIFO_AW),.SLOT_ID(SLOT_ID),.ASSET_WINDOW_BYTES(ASSET_WINDOW_BYTES)) shell(
 .clk_74a(clk_74a),
 .clk_74b(clk_74b),
 .cart_tran_bank2(cart_tran_bank2),
 .cart_tran_bank2_dir(cart_tran_bank2_dir),
 .cart_tran_bank3(cart_tran_bank3),
 .cart_tran_bank3_dir(cart_tran_bank3_dir),
 .cart_tran_bank1(cart_tran_bank1),
 .cart_tran_bank1_dir(cart_tran_bank1_dir),
 .cart_tran_bank0(cart_tran_bank0),
 .cart_tran_bank0_dir(cart_tran_bank0_dir),
 .cart_tran_pin30(cart_tran_pin30),
 .cart_tran_pin30_dir(cart_tran_pin30_dir),
 .cart_pin30_pwroff_reset(cart_pin30_pwroff_reset),
 .cart_tran_pin31(cart_tran_pin31),
 .cart_tran_pin31_dir(cart_tran_pin31_dir),
 .port_ir_rx(port_ir_rx),
 .port_ir_tx(port_ir_tx),
 .port_ir_rx_disable(port_ir_rx_disable),
 .port_tran_si(port_tran_si),
 .port_tran_si_dir(port_tran_si_dir),
 .port_tran_so(port_tran_so),
 .port_tran_so_dir(port_tran_so_dir),
 .port_tran_sck(port_tran_sck),
 .port_tran_sck_dir(port_tran_sck_dir),
 .port_tran_sd(port_tran_sd),
 .port_tran_sd_dir(port_tran_sd_dir),
 .cram0_a(cram0_a),
 .cram0_dq(cram0_dq),
 .cram0_wait(cram0_wait),
 .cram0_clk(cram0_clk),
 .cram0_adv_n(cram0_adv_n),
 .cram0_cre(cram0_cre),
 .cram0_ce0_n(cram0_ce0_n),
 .cram0_ce1_n(cram0_ce1_n),
 .cram0_oe_n(cram0_oe_n),
 .cram0_we_n(cram0_we_n),
 .cram0_ub_n(cram0_ub_n),
 .cram0_lb_n(cram0_lb_n),
 .cram1_a(cram1_a),
 .cram1_dq(cram1_dq),
 .cram1_wait(cram1_wait),
 .cram1_clk(cram1_clk),
 .cram1_adv_n(cram1_adv_n),
 .cram1_cre(cram1_cre),
 .cram1_ce0_n(cram1_ce0_n),
 .cram1_ce1_n(cram1_ce1_n),
 .cram1_oe_n(cram1_oe_n),
 .cram1_we_n(cram1_we_n),
 .cram1_ub_n(cram1_ub_n),
 .cram1_lb_n(cram1_lb_n),
 .dram_a(dram_a),
 .dram_ba(dram_ba),
 .dram_dq(dram_dq),
 .dram_dqm(dram_dqm),
 .dram_clk(dram_clk),
 .dram_cke(dram_cke),
 .dram_ras_n(dram_ras_n),
 .dram_cas_n(dram_cas_n),
 .dram_we_n(dram_we_n),
 .sram_a(sram_a),
 .sram_dq(sram_dq),
 .sram_oe_n(sram_oe_n),
 .sram_we_n(sram_we_n),
 .sram_ub_n(sram_ub_n),
 .sram_lb_n(sram_lb_n),
 .vblank(vblank),
 .dbg_tx(dbg_tx),
 .dbg_rx(dbg_rx),
 .user1(user1),
 .user2(user2),
 .aux_sda(aux_sda),
 .aux_scl(aux_scl),
 .vpll_feed(vpll_feed),
 .video_rgb(video_rgb),
 .video_rgb_clock(video_rgb_clock),
 .video_rgb_clock_90(video_rgb_clock_90),
 .video_de(video_de),
 .video_skip(video_skip),
 .video_vs(video_vs),
 .video_hs(video_hs),
 .audio_mclk(audio_mclk),
 .audio_adc(audio_adc),
 .audio_dac(audio_dac),
 .audio_lrck(audio_lrck),
 .bridge_endian_little(bridge_endian_little),
 .bridge_addr(bridge_addr),
 .bridge_rd(bridge_rd),
 .bridge_rd_data(bridge_rd_data),
 .bridge_wr(bridge_wr),
 .bridge_wr_data(bridge_wr_data),
 .cont1_key(cont1_key),
 .cont2_key(cont2_key),
 .cont3_key(cont3_key),
 .cont4_key(cont4_key),
 .cont1_joy(cont1_joy),
 .cont2_joy(cont2_joy),
 .cont3_joy(cont3_joy),
 .cont4_joy(cont4_joy),
 .cont1_trig(cont1_trig),
 .cont2_trig(cont2_trig),
 .cont3_trig(cont3_trig),
 .cont4_trig(cont4_trig),
 .platform_sys_clk(platform_sys_clk),
 .platform_sys_clk_90(platform_sys_clk_90),
 .platform_mclk(platform_mclk),
 .platform_config_reset(platform_config_reset),
 .platform_clock_ok(platform_clock_ok),
 .board_pixel_ce(board_pixel_ce),
 .board_hs(board_hs),
 .board_vs(board_vs),
 .board_de(board_de),
 .board_rgb(board_rgb),
 .board_pcm_l(board_pcm_l),
 .board_pcm_r(board_pcm_r),
 .diagnostic_alt_page(diagnostic_alt_page),
 .board_setup_done(board_setup_done),
 .board_reset(board_reset),
 .board_write_enable(board_write_enable),
 .board_write_addr(board_write_addr),
 .board_write_data(board_write_data),
 .board_pressed1(board_pressed1),
 .board_pressed2(board_pressed2),
 .board_connected1(board_connected1),
 .board_connected2(board_connected2),
 .diagnostic_word(diagnostic_word),
 .video_fault(video_fault)
);
pocket_native_attachment attachment(
 .sys_clk(platform_sys_clk),.config_reset(board_config_reset),.board_reset(board_reset),
 .board_select(board_select),.byte_index(byte_index),.pressed1(board_pressed1),.pressed2(board_pressed2),
 .service_pressed(service_pressed),.axis_x(axis_x),.axis_y(axis_y),.pause(pause),
 .write_enable(board_write_enable),.write_addr(board_write_addr),.write_data(board_write_data),
 .pixel_ce(board_pixel_ce),.hs(board_hs),.vs(board_vs),.de(board_de),.rgb(board_rgb),
 .audio_l(board_pcm_l),.audio_r(board_pcm_r),.address_fault(address_fault));
endmodule
`default_nettype wire
