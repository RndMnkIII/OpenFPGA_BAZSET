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



 // Generic Pocket integration; no save-state, high-score or target file commands in P001.
 // P002: SRAM pins driven solely by sound program ROM controller.
 wire reset_n,locked,clk_sys;
 wire [31:0] cmd_bridge_rd_data;
 wire boot_ready,rom_ready,rom_error;
 wire [25:0] rom_received,received_host;
 wire [15:0] j1,j2,audio_l,audio_r;
 wire s1,s2,c1,c2,service1,service2;
 wire hb,vb,hs,vs,pixel_ce;
 wire [8:0] video_x,video_y;
 wire [7:0] r,g,b;
 wire dram_ncs_unused;
 wire [31:0] pcm;
 (* async_reg="true" *) reg [1:0] host_running_sync=0,rom_ready_sync=0,rom_error_sync=0,host_lock_sync=0;
 always @(posedge clk_sys or negedge locked)
  if(!locked)host_running_sync<=0;else host_running_sync<={host_running_sync[0],reset_n};
 always @(posedge clk_74a or negedge locked)
  if(!locked)begin rom_ready_sync<=0;rom_error_sync<=0;host_lock_sync<=0;end
  else begin rom_ready_sync<={rom_ready_sync[0],rom_ready};rom_error_sync<={rom_error_sync[0],rom_error};host_lock_sync<={host_lock_sync[0],locked};end
 wire status_boot_done=boot_ready&&host_lock_sync[1];
 wire status_setup_done=status_boot_done&&rom_ready_sync[1]&&!rom_error_sync[1]&&!reset_n;
 wire status_running=reset_n&&rom_ready_sync[1]&&!rom_error_sync[1];
 wire dataslot_requestread,dataslot_requestwrite,dataslot_update,dataslot_allcomplete;
 wire [15:0] dataslot_requestread_id,dataslot_requestwrite_id,dataslot_update_id;
 wire [31:0] dataslot_requestwrite_size,dataslot_update_size;
 wire dataslot_requestread_ack=dataslot_requestread;
 wire dataslot_requestread_ok=1'b0;
 wire dataslot_requestwrite_ack=dataslot_requestwrite;
 reg admitted=1'b0;
 wire dataslot_requestwrite_ok=dataslot_requestwrite&&status_boot_done&&!reset_n&&!rom_error_sync[1]&&!admitted&&dataslot_requestwrite_id==0&&dataslot_requestwrite_size==32'd2699264;
 always @(posedge clk_74a or negedge locked)
  if(!locked)admitted<=0;
  else if(dataslot_requestwrite_ok)admitted<=1;
 wire [31:0] rtc_epoch_seconds,rtc_date_bcd,rtc_time_bcd;
 wire rtc_valid,osnotify_inmenu;
 wire savestate_supported=0;
 wire [31:0] savestate_addr=0,savestate_size=0,savestate_maxloadsize=0;
 wire savestate_start,savestate_load,savestate_start_ack=0,savestate_start_busy=0,savestate_start_ok=0,savestate_start_err=1;
 wire savestate_load_ack=0,savestate_load_busy=0,savestate_load_ok=0,savestate_load_err=1;
 wire target_dataslot_read=0,target_dataslot_write=0,target_dataslot_getfile=0,target_dataslot_openfile=0;
 wire target_dataslot_ack,target_dataslot_done;
 wire [2:0] target_dataslot_err;
 wire [15:0] target_dataslot_id=0;
 wire [31:0] target_dataslot_slotoffset=0,target_dataslot_bridgeaddr=0,target_dataslot_length=0;
 wire [31:0] target_buffer_param_struct=0,target_buffer_resp_struct=0;
 wire [9:0] datatable_addr=0;wire datatable_wren=0;wire [31:0] datatable_data=0,datatable_q;
 always @* begin
  if(bridge_addr[31:24]==8'hf8)bridge_rd_data=cmd_bridge_rd_data;
  else if(bridge_addr==32'h10000000)bridge_rd_data={received_host,2'b0,rom_error_sync[1],rom_ready_sync[1],status_boot_done,reset_n};
  else bridge_rd_data=0;
 end
core_bridge_cmd icb (

    .clk                ( clk_74a ),
    .reset_n            ( reset_n ),

    .bridge_endian_little   ( bridge_endian_little ),
    .bridge_addr            ( bridge_addr ),
    .bridge_rd              ( bridge_rd ),
    .bridge_rd_data         ( cmd_bridge_rd_data ),
    .bridge_wr              ( bridge_wr ),
    .bridge_wr_data         ( bridge_wr_data ),
    
    .status_boot_done       ( status_boot_done ),
    .status_setup_done      ( status_setup_done ),
    .status_running         ( status_running ),

    .dataslot_requestread       ( dataslot_requestread ),
    .dataslot_requestread_id    ( dataslot_requestread_id ),
    .dataslot_requestread_ack   ( dataslot_requestread_ack ),
    .dataslot_requestread_ok    ( dataslot_requestread_ok ),

    .dataslot_requestwrite      ( dataslot_requestwrite ),
    .dataslot_requestwrite_id   ( dataslot_requestwrite_id ),
    .dataslot_requestwrite_size ( dataslot_requestwrite_size ),
    .dataslot_requestwrite_ack  ( dataslot_requestwrite_ack ),
    .dataslot_requestwrite_ok   ( dataslot_requestwrite_ok ),

    .dataslot_update            ( dataslot_update ),
    .dataslot_update_id         ( dataslot_update_id ),
    .dataslot_update_size       ( dataslot_update_size ),
    
    .dataslot_allcomplete   ( dataslot_allcomplete ),

    .rtc_epoch_seconds      ( rtc_epoch_seconds ),
    .rtc_date_bcd           ( rtc_date_bcd ),
    .rtc_time_bcd           ( rtc_time_bcd ),
    .rtc_valid              ( rtc_valid ),
    
    .savestate_supported    ( savestate_supported ),
    .savestate_addr         ( savestate_addr ),
    .savestate_size         ( savestate_size ),
    .savestate_maxloadsize  ( savestate_maxloadsize ),

    .savestate_start        ( savestate_start ),
    .savestate_start_ack    ( savestate_start_ack ),
    .savestate_start_busy   ( savestate_start_busy ),
    .savestate_start_ok     ( savestate_start_ok ),
    .savestate_start_err    ( savestate_start_err ),

    .savestate_load         ( savestate_load ),
    .savestate_load_ack     ( savestate_load_ack ),
    .savestate_load_busy    ( savestate_load_busy ),
    .savestate_load_ok      ( savestate_load_ok ),
    .savestate_load_err     ( savestate_load_err ),

    .osnotify_inmenu        ( osnotify_inmenu ),
    
    .target_dataslot_read       ( target_dataslot_read ),
    .target_dataslot_write      ( target_dataslot_write ),
    .target_dataslot_getfile    ( target_dataslot_getfile ),
    .target_dataslot_openfile   ( target_dataslot_openfile ),
    
    .target_dataslot_ack        ( target_dataslot_ack ),
    .target_dataslot_done       ( target_dataslot_done ),
    .target_dataslot_err        ( target_dataslot_err ),

    .target_dataslot_id         ( target_dataslot_id ),
    .target_dataslot_slotoffset ( target_dataslot_slotoffset ),
    .target_dataslot_bridgeaddr ( target_dataslot_bridgeaddr ),
    .target_dataslot_length     ( target_dataslot_length ),

    .target_buffer_param_struct ( target_buffer_param_struct ),
    .target_buffer_resp_struct  ( target_buffer_resp_struct ),
    
    .datatable_addr         ( datatable_addr ),
    .datatable_wren         ( datatable_wren ),
    .datatable_data         ( datatable_data ),
    .datatable_q            ( datatable_q )

);
 asuka_pocket_clocks clocks(.refclk(clk_74a),.clk_sys(clk_sys),.clk_video90(video_rgb_clock_90),.clk_audio(audio_mclk),.locked(locked));
 assign video_rgb_clock=clk_sys;
 asuka_pocket_pad p1(clk_74a,clk_sys,!locked,cont1_key,j1,s1,c1,service1);
 asuka_pocket_pad p2(clk_74a,clk_sys,!locked,cont2_key,j2,s2,c2,service2);
 asuka_pocket_platform platform(
 .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
  .host_clk(clk_74a),.clk_sys(clk_sys),.platform_reset(!locked),.user_reset(!host_running_sync[1]),
  .bridge_addr(bridge_addr),.bridge_data(bridge_wr_data),.bridge_wr(bridge_wr&&admitted),
  .bridge_complete(dataslot_allcomplete&&admitted),.bridge_boot_ready(boot_ready),
  .rom_ready(rom_ready),.rom_error(rom_error),.rom_received(rom_received),.ce_pix(pixel_ce),
  .sdram_dq(dram_dq),.sdram_a(dram_a),.sdram_ba(dram_ba),.sdram_dqml(dram_dqm[0]),.sdram_dqmh(dram_dqm[1]),
  .sdram_ncs(dram_ncs_unused),.sdram_nwe(dram_we_n),.sdram_nras(dram_ras_n),.sdram_ncas(dram_cas_n),.sdram_clk(dram_clk),.sdram_cke(dram_cke),
  .joystick_0(j1),.joystick_1(j2),.coin1(c1),.coin2(c2),.start1(s1),.start2(s2),.service(service1||service2),.tilt(1'b0),.pause(1'b0),
  .dswa(8'hfe),.dswb(8'hbf),
  .video_hpos(video_x),.video_vpos(video_y),.HBlank(hb),.VBlank(vb),.HSync(hs),.VSync(vs),.R(r),.G(g),.B(b),.audio_l(audio_l),.audio_r(audio_r));
 asuka_pocket_video video(clk_sys,!locked,pixel_ce,rom_ready&&host_running_sync[1],{r,g,b},hb,vb,hs,vs,video_rgb,video_de,video_skip,video_hs,video_vs);
 asuka_pocket_mailbox #(.W(32)) audio_link(clk_sys,audio_mclk,!locked,(rom_ready&&host_running_sync[1])?{audio_l,audio_r}:32'd0,pcm);
 asuka_pocket_i2s i2s(audio_mclk,!locked,pcm[31:16],pcm[15:0],audio_lrck,audio_dac);
 asuka_pocket_mailbox #(.W(26)) debug_link(clk_sys,clk_74a,!locked,rom_received,received_host);
endmodule
`default_nettype wire
