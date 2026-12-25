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
wire gun_cfg_selected;
wire [31:0] gun_cfg_rd_data;
always @* begin
 bridge_rd_data=0;
 if(bridge_addr[31:24]==8'hF8) bridge_rd_data=cmd_bridge_rd_data;
 else if(gun_cfg_selected) bridge_rd_data=gun_cfg_rd_data;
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
// Seta 68K: native 96 MHz system and related SDRAM/video clocks.
wire clk,vidclk,vid90,sdclk,sdreadclk,mclk,cold_reset,sys_reset,vid_reset,aud_reset,audio_cold_reset;
seta_pocket_clocks clocks(.refclk(clk_74a),.audio_refclk(clk_74b),.clk(clk),.vidclk(vidclk),.vid90(vid90),.sdclk(sdclk),.sdreadclk(sdreadclk),.mclk(mclk),.reset(cold_reset),.audio_reset(audio_cold_reset));
seta_local_reset sr(clk,cold_reset,sys_reset);
seta_local_reset ar(mclk,audio_cold_reset,aud_reset);
seta_local_reset vr(vidclk,cold_reset,vid_reset);
assign video_rgb_clock=vidclk;assign video_rgb_clock_90=vid90;assign audio_mclk=mclk;
seta_ddio_clock_forward sdclock_forward(.clk(sdclk),.pin_clock(dram_clk));
wire [114:0] pad_snapshot;
wire [97:0] controls=pad_snapshot[97:0];
// Gun settings and controller types extend the same coherent pad snapshot.
wire gun_pad_src_reset,gun_show_host;
wire [3:0] gun_speed1_host,gun_speed2_host;
// Original 3-host-edge config reset release: reuse pad sr[1] then extend
// synchronously by one edge. OR preserves immediate raw assertion via sr[1].
reg gun_cfg_reset_hold=1'b1;
always @(posedge clk_74a) gun_cfg_reset_hold<=gun_pad_src_reset;
wire gun_host_reset=gun_pad_src_reset|gun_cfg_reset_hold;
seta_zombie_menu gun_cfg(.clk(clk_74a),.reset(gun_host_reset),.bridge_wr(bridge_wr),
 .bridge_addr(bridge_addr),.bridge_wr_data(bridge_wr_data),
 .selected(gun_cfg_selected),.rd_data(gun_cfg_rd_data),
 .show(gun_show_host),.speed1(gun_speed1_host),.speed2(gun_speed2_host));
seta_mailbox #(.W(115),.INIT({1'b1,4'd5,4'd5,8'd0,98'd0})) pad_mail(
 .src_clk(clk_74a),.dst_clk(clk),.reset(cold_reset),
 .src_data({gun_show_host,gun_speed2_host,gun_speed1_host,cont2_key[31:28],cont1_key[31:28],
            reset_n&&setup_done&&!error,osnotify_inmenu,cont2_joy[15:0],cont1_joy[15:0],
            cont4_key[15:0],cont3_key[15:0],cont2_key[15:0],cont1_key[15:0]}),
 .dst_data(pad_snapshot),.src_reset(gun_pad_src_reset));
wire [80:0] gun_snapshot={pad_snapshot[114:98],controls[95:64],controls[31:0]};
wire active,ce,hs,vs,de,ignored_clk,ignored_cs;
wire [7:0] r,g,b;wire [4:0] game_mode;wire [1:0] rotation;
wire signed [15:0] left_audio,right_audio;
wire rom_word_valid;
wire [31:0] rom_word_addr,rom_word_data;
// APF slot 1 spans the full 32 MiB SDRAM bridge window at 0x10000000.
// Its ST69 payload size is separately bounded by seta_apf_ingress.
seta_apf_bridge_window rom_window(.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),
 .bridge_wr_data(bridge_wr_data),.word_valid(rom_word_valid),.word_addr(rom_word_addr),.word_data(rom_word_data));
seta_pocket_game game(
 .host_clk(clk_74a),.clk(clk),.sdreadclk(sdreadclk),.reset(cold_reset),.host_run(controls[97]),.menu(controls[96]),
 .slot_req(slot_req),.slot_id(slot_id),.slot_size(slot_size),.slot_ack(slot_ack),.slot_ok(slot_ok),
 .word_valid(rom_word_valid),.word_addr(rom_word_addr),.word_data(rom_word_data),
 .allcomplete(allcomplete),.boot_done(boot_done),.setup_done(setup_done),.host_fault(error),.active(active),
 .k1(controls[15:0]),.k2(controls[31:16]),.k3(controls[47:32]),.k4(controls[63:48]),
 .j1(controls[79:64]),.j2(controls[95:80]),.gun_snapshot(gun_snapshot),.red(r),.green(g),.blue(b),.ce(ce),.hs(hs),.vs(vs),.de(de),
 .left_audio(left_audio),.right_audio(right_audio),.game_rot(rotation),.game(game_mode),
 .SDRAM_DQ(dram_dq),.SDRAM_A(dram_a),.SDRAM_DQML(dram_dqm[0]),.SDRAM_DQMH(dram_dqm[1]),
 .SDRAM_BA(dram_ba),.SDRAM_nCS(ignored_cs),.SDRAM_nWE(dram_we_n),.SDRAM_nRAS(dram_ras_n),
 .SDRAM_nCAS(dram_cas_n),.SDRAM_CKE(dram_cke),.SDRAM_CLK(ignored_clk),
 .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n));
seta_video_out vid(clk,sys_reset,vidclk,vid_reset,active,ce,hs,vs,de,{r,g,b},game_mode,rotation,video_rgb,video_de,video_skip,video_hs,video_vs);
wire [31:0] pcm;
// Common audio-domain reset coherently flushes both mailbox endpoints. It
// cannot reset sys/game/host. Serializer reset releases only on mclk.
seta_mailbox #(.W(32)) audio_mail(.src_clk(clk),.dst_clk(mclk),.reset(audio_cold_reset),
 .src_data(active&&!controls[96]?{left_audio,right_audio}:32'd0),.dst_data(pcm),.src_reset());
wire audio_lrck_int,audio_dac_int;
seta_stereo_i2s serializer(.mclk(mclk),.reset(aud_reset),.pcm(pcm),.lrck(audio_lrck_int),.dac(audio_dac_int));
// MCLK may stop during loss: asynchronously asserted aud_reset holds the
// output pins at idle/silence even if the sampled serializer state freezes.
assign audio_lrck=aud_reset?1'b1:audio_lrck_int;
assign audio_dac=aud_reset?1'b0:audio_dac_int;
endmodule


