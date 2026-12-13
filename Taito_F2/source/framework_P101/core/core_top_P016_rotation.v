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



assign aux_sda=1'bz;
wire reset_n,boot_done,setup_done,error,slot_req,slot_ack,slot_ok,allcomplete;
wire [15:0] slot_id;
wire [31:0] slot_size,cmd_bridge_rd_data;
wire read_req,osnotify_inmenu;
wire [15:0] read_id;
always @* begin
 bridge_rd_data=0;
 if(bridge_addr[31:24]==8'hF8) bridge_rd_data=cmd_bridge_rd_data;
end
core_bridge_cmd icb (
 .clk(clk_74a),.reset_n(reset_n),
 .bridge_endian_little(bridge_endian_little),.bridge_addr(bridge_addr),
 .bridge_rd(bridge_rd),.bridge_rd_data(cmd_bridge_rd_data),
 .bridge_wr(bridge_wr),.bridge_wr_data(bridge_wr_data),
 .status_boot_done(boot_done),.status_setup_done(setup_done&&!reset_n),.status_running(reset_n&&setup_done&&!error),
 .dataslot_requestread(read_req),.dataslot_requestread_id(read_id),
 .dataslot_requestread_ack(read_req),.dataslot_requestread_ok(1'b0),
 .dataslot_requestwrite(slot_req),.dataslot_requestwrite_id(slot_id),.dataslot_requestwrite_size(slot_size),
 .dataslot_requestwrite_ack(slot_ack),.dataslot_requestwrite_ok(slot_ok),.dataslot_allcomplete(allcomplete),
 .savestate_supported(1'b0),.savestate_addr(32'd0),.savestate_size(32'd0),.savestate_maxloadsize(32'd0),
 .savestate_start_ack(1'b0),.savestate_start_busy(1'b0),.savestate_start_ok(1'b0),.savestate_start_err(1'b1),
 .savestate_load_ack(1'b0),.savestate_load_busy(1'b0),.savestate_load_ok(1'b0),.savestate_load_err(1'b1),
 .osnotify_inmenu(osnotify_inmenu),
 .target_dataslot_read(1'b0),.target_dataslot_write(1'b0),.target_dataslot_getfile(1'b0),.target_dataslot_openfile(1'b0),
 .target_dataslot_id(16'd0),.target_dataslot_slotoffset(32'd0),.target_dataslot_bridgeaddr(32'd0),.target_dataslot_length(32'd0),
 .target_buffer_param_struct(32'd0),.target_buffer_resp_struct(32'd0),
 .datatable_addr(10'd0),.datatable_wren(1'b0),.datatable_data(32'd0),.datatable_q(),
 .dataslot_update(),.dataslot_update_id(),.dataslot_update_size(),.rtc_epoch_seconds(),.rtc_date_bcd(),.rtc_time_bcd(),.rtc_valid(),
 .savestate_start(),.savestate_load(),.target_dataslot_ack(),.target_dataslot_done(),.target_dataslot_err()
);
// ROM slot base follows proven BAZSET APF mapping and is converted to byte offsets.
wire clk,memclk,vid90,mclk,cold_reset;
f2_pocket_clocks clocks(.refclk(clk_74a),.clk(clk),.memclk(memclk),.vid90(vid90),.mclk(mclk),.reset(cold_reset));
wire sys_reset,audio_reset;
f2_local_reset sys_domain_reset(clk,cold_reset,sys_reset);
f2_local_reset audio_domain_reset(mclk,cold_reset,audio_reset);
assign video_rgb_clock=clk;assign video_rgb_clock_90=vid90;assign audio_mclk=mclk;
wire [83:0] controls;
wire active=controls[81];
wire pause;
f2_pause_control pause_control(clk,sys_reset,active,controls[80],
 controls[9] | controls[25] | controls[41] | controls[57],pause);
wire [7:0] analog1,analog2;
wire [9:0] joy1,joy2,joy3,joy4;
f2_rotary_input rotary1(joy1,controls[71:64],controls[82],analog1);
f2_rotary_input rotary2(joy2,controls[79:72],controls[83],analog2);
wire [3:0] starts,coins;
wire ce,hs,vs,hb,vb;
wire [7:0] r,g,b;
wire [15:0] audio,pcm,gated_audio;
wire [31:0] observed_bytes,observed_crc;
wire crc_valid;wire [7:0] game_mode;
wire [1:0] vertical_pad=(game_mode==8'd27)?2'd2:((game_mode==8'd8||game_mode==8'd9)?2'd1:2'd0);
wire ignored_cs;
f2_pocket_mailbox #(.W(84)) pad_mail(.src_clk(clk_74a),.dst_clk(clk),.reset(cold_reset),
 .src_data({cont2_key[31:28]==4'd3,cont1_key[31:28]==4'd3,reset_n&&setup_done&&!error,osnotify_inmenu,cont2_joy[7:0],cont1_joy[7:0],
 cont4_key[15:0],cont3_key[15:0],cont2_key[15:0],cont1_key[15:0]}),.dst_data(controls));
f2_pocket_pad p1(clk,sys_reset||!active,vb,controls[15:0],joy1,starts[0],coins[0]);
f2_pocket_pad p2(clk,sys_reset||!active,vb,controls[31:16],joy2,starts[1],coins[1]);
f2_pocket_pad p3(clk,sys_reset||!active,vb,controls[47:32],joy3,starts[2],coins[2]);
f2_pocket_pad p4(clk,sys_reset||!active,vb,controls[63:48],joy4,starts[3],coins[3]);
f2_host_game game(
 .host_clk(clk_74a),.clk(clk),.memclk(memclk),.reset(cold_reset),.host_run(reset_n&&setup_done&&!error),
 .slot_req(slot_req),.slot_id(slot_id),.slot_size(slot_size),.slot_ack(slot_ack),.slot_ok(slot_ok),
 .word_valid(bridge_wr&&bridge_addr[31:24]==8'h10),.word_addr(bridge_addr-32'h10000000),
 .word_data({bridge_wr_data[7:0],bridge_wr_data[15:8],bridge_wr_data[23:16],bridge_wr_data[31:24]}),
 .allcomplete(allcomplete),.boot_done(boot_done),.setup_done(setup_done),.host_fault(error),
 .received_bytes(observed_bytes),.stream_crc(observed_crc),.crc_valid(crc_valid),.game_mode(game_mode),
 .joystick_p1(joy1),.joystick_p2(joy2),.joystick_p3(joy3),.joystick_p4(joy4),.start(starts),.coin(coins),
 .analog_inc(1'b0),.analog_abs(1'b1),.analog_p1(analog1),.analog_p2(analog2),
 .dswa(8'd0),.dswb(8'd0),.dip_override(1'b0),.audio_filter_en(2'b11),.sync_fix(1'b1),.pause(pause),
 .ce_pixel(ce),.hsync(hs),.vsync(vs),.hblank(hb),.vblank(vb),.red(r),.green(g),.blue(b),.audio_out(audio),
 .SDRAM_DQ(dram_dq),.SDRAM_A(dram_a),.SDRAM_DQML(dram_dqm[0]),.SDRAM_DQMH(dram_dqm[1]),
 .SDRAM_BA(dram_ba),.SDRAM_nCS(ignored_cs),.SDRAM_nWE(dram_we_n),.SDRAM_nRAS(dram_ras_n),
 .SDRAM_nCAS(dram_cas_n),.SDRAM_CKE(dram_cke),.SDRAM_CLK(dram_clk),
 .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n));
f2_pocket_video vid(clk,sys_reset,active,vertical_pad,ce,hs,vs,hb,vb,{r,g,b},video_rgb,video_de,video_skip,video_hs,video_vs);
f2_pocket_audio_gate mute_gate(clk,sys_reset,active,pause,audio,gated_audio);
f2_pocket_mailbox #(.W(16)) audio_mail(.src_clk(clk),.dst_clk(mclk),.reset(cold_reset),
 .src_data(gated_audio),.dst_data(pcm));
f2_pocket_i2s serializer(.mclk(mclk),.reset(audio_reset),.pcm(pcm),.lrck(audio_lrck),.dac(audio_dac));
endmodule
