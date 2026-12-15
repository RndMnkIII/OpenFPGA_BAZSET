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



assign sram_a=0;
assign sram_dq=16'hzzzz;
assign sram_oe_n=1;
assign sram_we_n=1;
assign sram_ub_n=1;
assign sram_lb_n=1;
assign aux_sda=1'bz;
wire sys_clk,pix_clk,pix_90,mem_fwd,read_clk,game_lock,audio_lock,clocks_ready;
wire mclk;
baz_pocket_pll_game game_pll(.refclk(clk_74a),.sys_clk,.pix_clk,.pix_90,.mem_fwd,.read_clk,.locked(game_lock));
baz_pocket_pll_audio audio_pll(.refclk(clk_74a),.mclk,.locked(audio_lock));
reg [3:0] reset_pipe=4'hf;
wire pll_locked=game_lock&&audio_lock;
always @(posedge clk_74a or negedge pll_locked)
 if(!pll_locked)reset_pipe<=4'hf;
 else reset_pipe<={reset_pipe[2:0],1'b0};
wire rst=reset_pipe[3];
assign clocks_ready=!rst;
assign video_rgb_clock=pix_clk;
assign video_rgb_clock_90=pix_90;
assign dram_clk=mem_fwd;
assign audio_mclk=mclk;
wire [23:0] raw_rgb;
wire raw_de,raw_hs,raw_vs,raw_skip;
reg [27:0] video_bundle=0;
reg [1:0] video_reset=3;
always @(posedge pix_clk or posedge rst)
 if(rst)video_reset<=3;else video_reset<={video_reset[0],1'b0};
always @(posedge pix_clk)
 if(video_reset[1])video_bundle<=0;
 else video_bundle<={raw_rgb,raw_de,raw_hs,raw_vs,raw_skip};
assign {video_rgb,video_de,video_hs,video_vs,video_skip}=video_bundle;

wire reset_n,slot_req,slot_ack,slot_ok,allcomplete,boot_done,setup_done,running;
wire [15:0] slot_id;
wire [31:0] slot_size,cmd_rd,diagnostic_word;
wire diagnostic_alt;
wire [3:0] stage_fault_detail;
wire [2:0] boot_debug;
wire [11:0] preload_detail_host;
(* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) reg [1:0] game_lock_h=0,audio_lock_h=0;
always @(posedge clk_74a) begin game_lock_h<={game_lock_h[0],game_lock}; audio_lock_h<={audio_lock_h[0],audio_lock}; end
wire [15:0] boot_status_diag=(boot_debug[1]&&preload_detail_host[0])?{4'he,preload_detail_host}:{4'hd,game_lock_h[1],audio_lock_h[1],clocks_ready,stage_ready,stage_fault,boot_debug,stage_fault_detail};
wire read_req;
wire [15:0] read_id;
// Standalone read-only diagnostic register; does not affect gameplay or host result codes.
always @* begin
 case(bridge_addr[31:24])
  8'hf8: bridge_rd_data=cmd_rd;
  8'h10: bridge_rd_data=diagnostic_word;
  default: bridge_rd_data=0;
 endcase
end
core_bridge_cmd cmd(
 .clk(clk_74a),.reset_n,.bridge_endian_little,.bridge_addr,.bridge_rd,.bridge_rd_data(cmd_rd),.bridge_wr,.bridge_wr_data,
 .diagnostic_word(diagnostic_word),.diagnostic_alt(diagnostic_alt),.status_boot_diag(boot_status_diag),
 .status_boot_done(boot_done),.status_setup_done(setup_done&&!reset_n),.status_running(running),
 .dataslot_requestread(read_req),.dataslot_requestread_id(read_id),.dataslot_requestread_ack(read_req),.dataslot_requestread_ok(1'b0),
 .dataslot_requestwrite(slot_req),.dataslot_requestwrite_id(slot_id),.dataslot_requestwrite_size(slot_size),.dataslot_requestwrite_ack(slot_ack),.dataslot_requestwrite_ok(slot_ok),
 .dataslot_update(),.dataslot_update_id(),.dataslot_update_size(),.dataslot_allcomplete(allcomplete),.dataslot_commit_ready(setup_done),.dataslot_commit_failed(!boot_done),
 .rtc_epoch_seconds(),.rtc_date_bcd(),.rtc_time_bcd(),.rtc_valid(),
 .savestate_supported(1'b0),.savestate_addr(32'd0),.savestate_size(32'd0),.savestate_maxloadsize(32'd0),
 .osnotify_inmenu(),.savestate_start(),.savestate_start_ack(1'b0),.savestate_start_busy(1'b0),.savestate_start_ok(1'b0),.savestate_start_err(1'b0),
 .savestate_load(),.savestate_load_ack(1'b0),.savestate_load_busy(1'b0),.savestate_load_ok(1'b0),.savestate_load_err(1'b0),
 .target_dataslot_read(1'b0),.target_dataslot_write(1'b0),.target_dataslot_getfile(1'b0),.target_dataslot_openfile(1'b0),
 .target_dataslot_ack(),.target_dataslot_done(),.target_dataslot_err(),
 .target_dataslot_id(16'd0),.target_dataslot_slotoffset(32'd0),.target_dataslot_bridgeaddr(32'd0),.target_dataslot_length(32'd0),
 .target_buffer_param_struct(32'd0),.target_buffer_resp_struct(32'd0),
 .datatable_addr(10'd0),.datatable_wren(1'b0),.datatable_data(32'd0),.datatable_q());
wire stage_wr,stage_rd,stage_wack,stage_rack,stage_ready,stage_fault;
wire [23:0] stage_waddr,stage_raddr;
wire [31:0] stage_wdata,stage_rdata;
wire [15:0] dq_out;wire dq_oe;
assign dram_dq=dq_oe?dq_out:16'hzzzz;
baz_pocket_port_boundary port_boundary(
 .host_clk(clk_74a),.sys_clk,.mem_clk(sys_clk),.capture_clk(mem_fwd),.read_clk,.mclk,.rst,.clocks_ready,.stage_ready,.stage_fault,
 .host_run(reset_n),.slot_request(slot_req),.slot_id,.slot_size,.asset_wr(bridge_wr&&bridge_addr[31:24]==0),
 .all_complete(allcomplete),.asset_addr(bridge_addr),.asset_data(bridge_wr_data),
 .key1(cont1_key),.key2(cont2_key),.sw1_n(8'he1),.sw2_n(8'hda),.mute(1'b0),.diag_alt(bridge_addr[31:24]==8'hf8 ? diagnostic_alt : bridge_addr[2]),
 .slot_ack,.slot_ok,.boot_done,.setup_done,.running,.diagnostic_word,.boot_debug,.preload_detail_host,.stage_wr,.stage_rd,.stage_waddr,.stage_raddr,.stage_wdata,.stage_wack,.stage_rack,.stage_rdata,
 .sd_cke(dram_cke),.sd_nras(dram_ras_n),.sd_ncas(dram_cas_n),.sd_nwe(dram_we_n),.sd_a(dram_a),.sd_ba(dram_ba),.sd_dqm(dram_dqm),
 .dq_out,.dq_oe,.dq_in(dram_dq),.rgb(raw_rgb),.video_de(raw_de),.video_hs(raw_hs),.video_vs(raw_vs),.video_skip(raw_skip),.audio_lrck,.audio_dac);
baz_pocket_stage_psram staging(.clk(clk_74a),.rst,.stage_wr,.stage_rd,.stage_waddr,.stage_raddr,.stage_wdata,.stage_wack,.stage_rack,.stage_ready,.stage_fault,.stage_rdata,.stage_fault_detail,
 .cram_a(cram0_a),.cram_dq(cram0_dq),.cram_wait(cram0_wait),.cram_clk(cram0_clk),.cram_cre(cram0_cre),.cram_adv_n(cram0_adv_n),.cram_ce0_n(cram0_ce0_n),.cram_ce1_n(cram0_ce1_n),.cram_oe_n(cram0_oe_n),.cram_we_n(cram0_we_n),.cram_ub_n(cram0_ub_n),.cram_lb_n(cram0_lb_n));
endmodule

