// Modified 2026-12-10 by Javier (RndMnkIII): Instantiates bazset_analogizer (cartridge port, SNAC pads, analogizer.bin slot). Analogizer support only; core logic unchanged. See Analogizer.md.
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

// Cartridge port: driven by the Analogizer adapter (bazset_analogizer below).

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



// P012 GP2 actual Pocket integration. Host RESET commands hold gameplay only.
wire [15:0] sram_dq_out;
wire sram_dq_oe;
wire [15:0] sram_dq_in=sram_dq;
assign sram_dq=sram_dq_oe?sram_dq_out:16'hzzzz;
wire clk_sys,clk_sdram,clk_capture,pll_locked,audio_locked;
gp2_pocket_pll_p012 clocks(.refclk(clk_74a),.clk_sys(clk_sys),
 .clk_video90(video_rgb_clock_90),.clk_sdram(clk_sdram),.clk_capture(clk_capture),
 .locked(pll_locked),.audio_mclk(audio_mclk),.audio_locked(audio_locked));
assign video_rgb_clock=clk_sys;
wire reset_n;
wire hardware_ready,begin_ready,in_ready,transfer_complete,transfer_failed,play_ready;
wire admitted,host_error,drained,begin_load,in_valid,in_last,abort_load;
wire [31:0] asset_bytes,admitted_bytes;
wire [25:0] accepted_bytes;
wire [15:0] in_word;
wire host_run_q,top_sys_run_q;
brap_pocket_lock_reset_candidate host_q(.clk(clk_74a),.epoch_ok(pll_locked),.local_run(host_run_q));
brap_pocket_lock_reset_candidate top_sys_q(.clk(clk_sys),.epoch_ok(pll_locked),.local_run(top_sys_run_q));
(* async_reg="true" *) reg [1:0] boot_h=0,play_h=0;
(* async_reg="true" *) reg [1:0] run_s=0,error_s=0;
always @(posedge clk_74a or negedge host_run_q)begin
 if(!host_run_q)begin boot_h<=0;play_h<=0;end
 else begin boot_h<={boot_h[0],hardware_ready};play_h<={play_h[0],play_ready};end
end
always @(posedge clk_sys or negedge top_sys_run_q)begin
 if(!top_sys_run_q)begin run_s<=0;error_s<=0;end
 else begin run_s<={run_s[0],reset_n};error_s<={error_s[0],host_error};end
end
wire dip_hit,dip_ready;
wire [31:0] dip_read;
wire [63:0] dip_status;
brap_pocket_dip_candidate dip_settings(
 .host_clk(clk_74a),.sys_clk(clk_sys),.host_reset(!host_run_q),.sys_reset(!top_sys_run_q),
 .host_running(reset_n),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_wr_data),
 .read_hit(dip_hit),.read_data(dip_read),.settings_ready(dip_ready),.status(dip_status));
wire status_boot_done=boot_h[1];
wire setup_ready=drained&&play_h[1]&&!host_error;
wire status_setup_done=setup_ready&&!reset_n;
wire status_running=reset_n&&setup_ready;
wire [31:0] cmd_bridge_rd_data;
wire dataslot_requestread;
wire [15:0] dataslot_requestread_id;
wire dataslot_requestwrite;
wire [15:0] dataslot_requestwrite_id;
wire [31:0] dataslot_requestwrite_size;
wire dataslot_requestwrite_ack,dataslot_requestwrite_ok;
wire dataslot_allcomplete;
wire dataslot_update;
wire [15:0] dataslot_update_id;
wire [31:0] dataslot_update_size;
wire [31:0] rtc_epoch_seconds,rtc_date_bcd,rtc_time_bcd;
wire rtc_valid,osnotify_inmenu;
wire savestate_start,savestate_load;
wire target_dataslot_ack,target_dataslot_done;
wire [2:0] target_dataslot_err;
wire [31:0] datatable_q;
// Analogizer: bridge read-back window, data-slot router and SNAC pad mix.
wire ana_bridge_hit;
wire [31:0] ana_bridge_rd_data;
wire loader_slot_req,loader_slot_ack,loader_slot_ok;
wire [31:0] cont1_key_ana,cont2_key_ana;
wire ana_pocket_blank;
wire [23:0] video_rgb_core;
always @* begin
 bridge_rd_data=32'd0;
 if(bridge_addr[31:24]==8'hf8)bridge_rd_data=cmd_bridge_rd_data;
 else if(dip_hit)bridge_rd_data=dip_read;
 else if(bridge_addr==32'h10000004)bridge_rd_data={6'd0,accepted_bytes};
 else if(bridge_addr==32'h10000008)bridge_rd_data=admitted_bytes;
 else if(bridge_addr==32'h10000000)bridge_rd_data={24'd0,status_running,setup_ready,play_h[1],drained,host_error,admitted,boot_h[1],pll_locked};
 else if(ana_bridge_hit)bridge_rd_data=ana_bridge_rd_data;
end
core_bridge_cmd icb(
 .clk(clk_74a),.reset_n(reset_n),.bridge_endian_little(bridge_endian_little),
 .bridge_addr(bridge_addr),.bridge_rd(bridge_rd),.bridge_rd_data(cmd_bridge_rd_data),
 .bridge_wr(bridge_wr),.bridge_wr_data(bridge_wr_data),
 .status_boot_done(status_boot_done),.status_setup_done(status_setup_done),.status_running(status_running),
 .dataslot_requestread(dataslot_requestread),.dataslot_requestread_id(dataslot_requestread_id),
 .dataslot_requestread_ack(dataslot_requestread),.dataslot_requestread_ok(1'b0),
 .dataslot_requestwrite(dataslot_requestwrite),.dataslot_requestwrite_id(dataslot_requestwrite_id),
 .dataslot_requestwrite_size(dataslot_requestwrite_size),.dataslot_requestwrite_ack(dataslot_requestwrite_ack),
 .dataslot_requestwrite_ok(dataslot_requestwrite_ok),
 .dataslot_update(dataslot_update),.dataslot_update_id(dataslot_update_id),.dataslot_update_size(dataslot_update_size),
 .dataslot_allcomplete(dataslot_allcomplete),.rtc_epoch_seconds(rtc_epoch_seconds),.rtc_date_bcd(rtc_date_bcd),
 .rtc_time_bcd(rtc_time_bcd),.rtc_valid(rtc_valid),.osnotify_inmenu(osnotify_inmenu),
 .savestate_supported(1'b0),.savestate_addr(32'd0),.savestate_size(32'd0),.savestate_maxloadsize(32'd0),
 .savestate_start(savestate_start),.savestate_start_ack(1'b0),.savestate_start_busy(1'b0),
 .savestate_start_ok(1'b0),.savestate_start_err(1'b1),
 .savestate_load(savestate_load),.savestate_load_ack(1'b0),.savestate_load_busy(1'b0),
 .savestate_load_ok(1'b0),.savestate_load_err(1'b1),
 .target_dataslot_read(1'b0),.target_dataslot_write(1'b0),.target_dataslot_getfile(1'b0),.target_dataslot_openfile(1'b0),
 .target_dataslot_ack(target_dataslot_ack),.target_dataslot_done(target_dataslot_done),.target_dataslot_err(target_dataslot_err),
 .target_dataslot_id(16'd0),.target_dataslot_slotoffset(32'd0),.target_dataslot_bridgeaddr(32'd0),
 .target_dataslot_length(32'd0),.target_buffer_param_struct(32'd0),.target_buffer_resp_struct(32'd0),
 .datatable_addr(10'd0),.datatable_wren(1'b0),.datatable_data(32'd0),.datatable_q(datatable_q)
);
gp2_pocket_apf_loader #(.AW(8)) loader(
 .host_clk(clk_74a),.sys_clk(clk_sys),.reset(!pll_locked),.boot_ready(status_boot_done),.host_running(reset_n),
 .slot_request(loader_slot_req),.slot_id(dataslot_requestwrite_id),.slot_size(dataslot_requestwrite_size),
 .bridge_addr(bridge_addr),.bridge_data(bridge_wr_data),.bridge_wr(bridge_wr),
 .allcomplete(dataslot_allcomplete),.begin_ready(begin_ready),.in_ready(in_ready),
 .transfer_complete(transfer_complete),.transfer_failed(transfer_failed),
 .slot_ack(loader_slot_ack),.slot_ok(loader_slot_ok),.admitted(admitted),
 .host_error(host_error),.drained(drained),.begin_load(begin_load),.asset_bytes(asset_bytes),
 .accepted_bytes(accepted_bytes),.admitted_bytes(admitted_bytes),
 .in_valid(in_valid),.in_last(in_last),.abort_load(abort_load),.in_word(in_word));
wire [15:0] joystick_0,joystick_1,joystick_2;
wire [1:0] buttons;
wire native_ce,native_hs,native_vs,native_de,native_hb,native_vb,video_running;
wire [23:0] native_rgb;
wire [15:0] native_audio_l,native_audio_r;
wire [15:0] dq_in,dq_out;
wire dq_oe;
brap_pocket_native native(
 .sram_a(sram_a),
 .sram_dq_in(sram_dq_in),
 .sram_dq_out(sram_dq_out),
 .sram_dq_oe(sram_dq_oe),
 .sram_oe_n(sram_oe_n),
 .sram_we_n(sram_we_n),
 .sram_ub_n(sram_ub_n),
 .sram_lb_n(sram_lb_n),
  .clk_sys(clk_sys),.clk_sdram(clk_sdram),.pll_locked(pll_locked),.platform_reset(!pll_locked),
 .host_play_enable(run_s[1]&&!error_s[1]&&dip_ready),.hardware_ready(hardware_ready),
 .status(dip_status),.joystick_0(joystick_0),.joystick_1(joystick_1),.joystick_2(joystick_2),
 .begin_load(begin_load),.asset_bytes(asset_bytes),.in_valid(in_valid),.in_last(in_last),.abort_load(abort_load),
 .in_word(in_word),.begin_ready(begin_ready),.in_ready(in_ready),.transfer_complete(transfer_complete),
 .transfer_failed(transfer_failed),.play_ready(play_ready),
 .SDRAM_CKE(dram_cke),.SDRAM_nCS(),.SDRAM_nRAS(dram_ras_n),.SDRAM_nCAS(dram_cas_n),.SDRAM_nWE(dram_we_n),
 .SDRAM_BA(dram_ba),.SDRAM_A(dram_a),.SDRAM_DQM(dram_dqm),
 .SDRAM_DQ_IN(dq_in),.SDRAM_DQ_OUT(dq_out),.SDRAM_DQ_OE(dq_oe),
 .video_running(video_running),.video_ce(native_ce),.video_hs(native_hs),.video_vs(native_vs),.video_de(native_de),.video_rgb(native_rgb),
 .video_hblank(native_hb),.video_vblank(native_vb),
 .audio_l(native_audio_l),.audio_r(native_audio_r));
gp2_pocket_sdram_phy_p012 phy(.clk_fast(clk_sdram),.clk_capture(clk_capture),.pll_locked(pll_locked),
 .dq_out(dq_out),.dq_oe(dq_oe),.dram_dq(dram_dq),.dram_clk(dram_clk),.dq_in(dq_in));
gp2_pocket_av_p012 av(.host_clk(clk_74a),.clk_sys(clk_sys),.reset(!pll_locked),.audio_mclk(audio_mclk),
 .video_running(video_running),.audio_locked(audio_locked),.pad1(cont1_key_ana),.pad2(cont2_key_ana),.pad3(cont3_key),
 .native_ce(native_ce),.native_hs(native_hs),.native_vs(native_vs),.native_de(native_de),.native_rgb(native_rgb),
 .native_audio_l(native_audio_l),.native_audio_r(native_audio_r),
 .joystick_0(joystick_0),.joystick_1(joystick_1),.joystick_2(joystick_2),.buttons(buttons),
 .video_rgb(video_rgb_core),.video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs),
 .audio_lrck(audio_lrck),.audio_dac(audio_dac));

// ---------------------------------------------------------------------------
// Analogizer (always on). Native 6 MHz raster in clk_sys (48 MHz). LINE_LENGTH 320
// covers both kaneko_gamecfg windows (256 and 320 visible pixels).
// Pocket video is untouched except for the optional "blank Pocket screen"
// setting, which only zeroes active-area pixels (APF control words kept).
// ---------------------------------------------------------------------------
assign video_rgb=(ana_pocket_blank&&video_de)?24'd0:video_rgb_core;

bazset_analogizer #(
 .MASTER_CLK_FREQ(48_000_000),.LINE_LENGTH(320),
 .NTSC_PHASE_INC(40'd81994830196),.PAL_PHASE_INC(40'd101558653516),
 .COLORBURST_RANGE({7'd40,10'd200,10'd240})
) analogizer_if(
 .clk_74a(clk_74a),.reset_n(reset_n),.pll_locked(pll_locked),
 .bridge_endian_little(bridge_endian_little),.bridge_addr(bridge_addr),.bridge_rd(bridge_rd),
 .bridge_wr(bridge_wr),.bridge_wr_data(bridge_wr_data),
 .bridge_rd_hit(ana_bridge_hit),.bridge_rd_data(ana_bridge_rd_data),
 .slot_req(dataslot_requestwrite),.slot_id(dataslot_requestwrite_id),
 .core_slot_req(loader_slot_req),.core_slot_ack(loader_slot_ack),.core_slot_ok(loader_slot_ok),
 .slot_ack(dataslot_requestwrite_ack),.slot_ok(dataslot_requestwrite_ok),
 .cont1_key_in(cont1_key),.cont2_key_in(cont2_key),.cont1_key_out(cont1_key_ana),.cont2_key_out(cont2_key_ana),
 .clk_vid(clk_sys),.ce_pix(native_ce),.r(native_rgb[23:16]),.g(native_rgb[15:8]),.b(native_rgb[7:0]),
 .hs(native_hs),.vs(native_vs),.hblank(native_hb),.vblank(native_vb),
 .pocket_blank_screen(ana_pocket_blank),
 .cart_tran_bank2(cart_tran_bank2),.cart_tran_bank2_dir(cart_tran_bank2_dir),
 .cart_tran_bank3(cart_tran_bank3),.cart_tran_bank3_dir(cart_tran_bank3_dir),
 .cart_tran_bank1(cart_tran_bank1),.cart_tran_bank1_dir(cart_tran_bank1_dir),
 .cart_tran_bank0(cart_tran_bank0),.cart_tran_bank0_dir(cart_tran_bank0_dir),
 .cart_tran_pin30(cart_tran_pin30),.cart_tran_pin30_dir(cart_tran_pin30_dir),
 .cart_pin30_pwroff_reset(cart_pin30_pwroff_reset),
 .cart_tran_pin31(cart_tran_pin31),.cart_tran_pin31_dir(cart_tran_pin31_dir));
endmodule
`default_nettype wire
