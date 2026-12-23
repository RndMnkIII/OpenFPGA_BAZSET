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
assign bridge_endian_little = 0;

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
assign user1 = 1'bZ;
assign aux_scl = 1'bZ;
assign vpll_feed = 1'bZ;



// Optional B02 sound SRAM: 64KiB immutable program region, base word 0.
wire [15:0] sound_sram_dq_out;
wire sound_sram_dq_oe,sound_sram_load_busy,sound_sram_image_complete,sound_sram_fault;
assign sram_dq=sound_sram_dq_oe ? sound_sram_dq_out : 16'hzzzz;
assign aux_sda=1'bz;

// B02 Oct6 source-only physical core_top candidate. Real APF parent
// and pin/electrical constraints remain the exact donor skeleton.
wire clk_sys,clk_fwd,video_clk,video_clk90,audio_clk,clock_ready;
chase_pocket_board_clocks_b02 clocks(
 .clk_74a(clk_74a),.clk_74b(clk_74b),.clk_sys(clk_sys),.clk_fwd(clk_fwd),
 .video_clk(video_clk),.video_clk90(video_clk90),.audio_mclk(audio_clk),.clock_ready(clock_ready));
wire cold_async=!clock_ready;
(* async_reg="true" *) reg [1:0] host_reset=2'b11,sys_reset=2'b11;
always @(posedge clk_74a or posedge cold_async)
 if(cold_async)host_reset<=2'b11;else host_reset<={host_reset[0],1'b0};
always @(posedge clk_sys or posedge cold_async)
 if(cold_async)sys_reset<=2'b11;else sys_reset<={sys_reset[0],1'b0};
wire cold_reset_host=host_reset[1],cold_reset_sys=sys_reset[1];
wire [31:0] platform_rd_data,ui_rd_data;
// Dedicated read-only host diagnostic outside option and score apertures.
reg sram_busy_src=0,sram_complete_src=0,sram_fault_src=0;
always @(posedge clk_sys)begin
 sram_busy_src<=!cold_reset_sys&&sound_sram_load_busy;
 sram_complete_src<=!cold_reset_sys&&sound_sram_image_complete;
 sram_fault_src<=!cold_reset_sys&&sound_sram_fault;
end
(* async_reg="true" *) reg [1:0] sram_busy_h=0,sram_complete_h=0,sram_fault_h=0;
always @(posedge clk_74a or posedge cold_reset_host)
 if(cold_reset_host)begin sram_busy_h<=0;sram_complete_h<=0;sram_fault_h<=0;end
 else begin sram_busy_h<={sram_busy_h[0],sram_busy_src};
  sram_complete_h<={sram_complete_h[0],sram_complete_src};
  sram_fault_h<={sram_fault_h[0],sram_fault_src};end
always @* begin
 if(bridge_addr==32'h11000024)bridge_rd_data={29'd0,sram_fault_h[1],sram_complete_h[1],sram_busy_h[1]};
 else bridge_rd_data=(bridge_addr[31:24]==8'h11) ? ui_rd_data : platform_rd_data;
end

wire analog_enable_host,analog_gas_enable_host,enhanced_stereo_opt_host,mode_60hz_opt_host;
wire [2:0] music_gain_sel_host,sfx_gain_sel_host;
wire [7:0] dip_a_host,dip_b_host;
wire ui_save_req,game_running,score_busy,score_durable_save_done,score_save_failed;
chase_pocket_host_ui_b02 host_ui(
 .host_clk(clk_74a),.clk_sys(clk_sys),.cold_reset_host(cold_reset_host),.cold_reset_sys(cold_reset_sys),
 .bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_wr_data),.ui_rd_data(ui_rd_data),
 .game_running(game_running),.score_busy(score_busy),.score_durable_save_done(score_durable_save_done),
 .score_save_failed(score_save_failed),.ui_save_req(ui_save_req),
 .analog_enable_host(analog_enable_host),.analog_gas_enable_host(analog_gas_enable_host),
 .music_gain_sel_host(music_gain_sel_host),.sfx_gain_sel_host(sfx_gain_sel_host),
 .enhanced_stereo_opt_host(enhanced_stereo_opt_host),.mode_60hz_opt_host(mode_60hz_opt_host),
 .dip_a_host(dip_a_host),.dip_b_host(dip_b_host),.ui_rejected_host());
chase_pocket_b02_platform_score_sram platform(
 .host_clk(clk_74a),.clk_sys(clk_sys),.clk_fwd(clk_fwd),.video_clk(video_clk),
 .video_clk_90(video_clk90),.audio_clk(audio_clk),
 .cold_reset_host(cold_reset_host),.cold_reset_sys(cold_reset_sys),
 .video_reset_async(cold_async),.audio_reset_async(cold_async),
 .bridge_rd(bridge_rd),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_wr_data(bridge_wr_data),
 .bridge_rd_data(platform_rd_data),.cont1_key(cont1_key),.cont1_joy(cont1_joy),
 // Exact APF header documents trigger upper byte as unsigned right trigger.
 // Digital gas default retained until opt-in.
 .pad_gas_host(cont1_trig[15:8]),.analog_enable_host(analog_enable_host),
 .analog_gas_enable_host(analog_gas_enable_host),.dips_valid_host(1'b1),
 .dip_a_host(dip_a_host),.dip_b_host(dip_b_host),.audio_options_valid_host(1'b1),
 .music_gain_sel_host(music_gain_sel_host),.sfx_gain_sel_host(sfx_gain_sel_host),
 .enhanced_stereo_opt_host(enhanced_stereo_opt_host),.video_options_valid_host(1'b1),
 .mode_60hz_opt_host(mode_60hz_opt_host),.ui_save_req(ui_save_req),
 .score_load_admit(),.score_load_delivered(),.score_apf_load_fault(),
 .host_save_protocol_fault(),.sys_save_protocol_fault(),.osnotify_inmenu(),
 .score_busy(score_busy),.score_durable_save_done(score_durable_save_done),
 .score_save_failed(score_save_failed),.score_save_fault(),.score_boot_ready(),.score_load_fault(),
 .dram_a(dram_a),.dram_ba(dram_ba),.dram_dqm(dram_dqm),.dram_dq(dram_dq),
 .dram_clk(dram_clk),.dram_cke(dram_cke),.dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n),
 .video_rgb(video_rgb),.video_rgb_clock(video_rgb_clock),.video_rgb_clock_90(video_rgb_clock_90),
 .video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs),
 .audio_mclk(audio_mclk),.audio_lrck(audio_lrck),.audio_dac(audio_dac),
 .game_running(game_running),.rom_loaded_sys(),.host_run(),.host_fault(),.session_fault(),
 .mem_initialized(),.mem_fault(),.video_input_fault(),.video_output_fault(),
 .raw_hs_save_done(),.raw_hs_restored(),
 .sound_sram_load_busy(sound_sram_load_busy),.sound_sram_image_complete(sound_sram_image_complete),.sound_sram_fault(sound_sram_fault),
 .sound_sram_a(sram_a),.sound_sram_dq_in(sram_dq),.sound_sram_dq_out(sound_sram_dq_out),
 .sound_sram_dq_oe(sound_sram_dq_oe),.sound_sram_oe_n(sram_oe_n),.sound_sram_we_n(sram_we_n),
 .sound_sram_lb_n(sram_lb_n),.sound_sram_ub_n(sram_ub_n));
endmodule

`default_nettype wire
