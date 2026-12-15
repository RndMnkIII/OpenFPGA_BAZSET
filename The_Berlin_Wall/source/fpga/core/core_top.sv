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



// P012 GP2 actual Pocket integration. Host RESET commands hold gameplay only.
wire [15:0] sram_dq_out;
wire sram_dq_oe;
wire [15:0] sram_dq_in=sram_dq;
assign sram_dq=sram_dq_oe?sram_dq_out:16'hzzzz;
wire clk_sys,clk_sdram,clk_capture,clk_sdram_read,pll_locked,audio_locked;
gp2_pocket_pll_p012 clocks(.refclk(clk_74a),.clk_sys(clk_sys),
 .clk_video90(video_rgb_clock_90),.clk_sdram(clk_sdram),.clk_capture(clk_capture),.clk_sdram_read(clk_sdram_read),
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
wire [31:0] diagnostic_normal,diagnostic_alternate;
 wire diag_run,diag_accept,diag_fault,report_valid;
 wire [63:0] diag_bus;
 wire [31:0] report_data,report_status,report_table_data;
 wire [9:0] report_table_addr;
 wire report_table_wren,loader_slot_ack,loader_slot_ok;
 wire report_slot=dataslot_requestwrite_id==16'd103;
 assign dataslot_requestwrite_ack=report_slot?dataslot_requestwrite:loader_slot_ack;
 assign dataslot_requestwrite_ok=report_slot?(dataslot_requestwrite_size<=2112):loader_slot_ok;
 bw_crash_recorder crash_rec(.sys_clk(clk_sys),.host_clk(clk_74a),.run(diag_run),.accept(diag_accept),.fault(diag_fault),.bus(diag_bus),.host_wr(bridge_wr),.host_addr(bridge_addr),.host_data(bridge_wr_data),.report_data(report_data),.valid(report_valid),.status(report_status),.sprite_overruns(sprite_overruns));
 bw_report_slot report_slot_table(.clk(clk_74a),.wr(bridge_wr),.valid(report_valid),.addr(bridge_addr),.data(bridge_wr_data),.table_addr(report_table_addr),.table_wren(report_table_wren),.table_data(report_table_data));
core_bridge_cmd icb(
 .clk(clk_74a),.reset_n(reset_n),.bridge_endian_little(bridge_endian_little),
 .bridge_addr(bridge_addr),.bridge_rd(bridge_rd),.bridge_rd_data(cmd_bridge_rd_data),
 .bridge_wr(bridge_wr),.bridge_wr_data(bridge_wr_data),
 .diagnostic_normal(diagnostic_normal),.diagnostic_alternate(diagnostic_alternate),
 .status_boot_done(status_boot_done),.status_setup_done(status_setup_done),.status_running(status_running),
 .dataslot_requestread(dataslot_requestread),.dataslot_requestread_id(dataslot_requestread_id),
 .dataslot_requestread_ack(dataslot_requestread),.dataslot_requestread_ok(report_valid&&dataslot_requestread_id==16'd103),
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
 .datatable_addr(report_table_addr),.datatable_wren(report_table_wren),.datatable_data(report_table_data),.datatable_q(datatable_q)
);
gp2_pocket_apf_loader #(.AW(8),.BYTES0(32'h00620000),.BYTES1(32'h00620000),.BYTES2(32'h00620000)) loader(
 .host_clk(clk_74a),.sys_clk(clk_sys),.reset(!pll_locked),.boot_ready(status_boot_done),.host_running(reset_n),
 .slot_request(dataslot_requestwrite&&!report_slot),.slot_id(dataslot_requestwrite_id),.slot_size(dataslot_requestwrite_size),
 .bridge_addr(bridge_addr),.bridge_data(bridge_wr_data),.bridge_wr(bridge_wr),
 .allcomplete(dataslot_allcomplete),.begin_ready(begin_ready),.in_ready(in_ready),
 .transfer_complete(transfer_complete),.transfer_failed(transfer_failed),
 .slot_ack(loader_slot_ack),.slot_ok(loader_slot_ok),.admitted(admitted),
 .host_error(host_error),.drained(drained),.begin_load(begin_load),.asset_bytes(asset_bytes),
 .accepted_bytes(accepted_bytes),.admitted_bytes(admitted_bytes),
 .in_valid(in_valid),.in_last(in_last),.abort_load(abort_load),.in_word(in_word));
wire [7:0] boot_diag;
wire [3:0] native_events;
wire native_cpu_completion;
wire [3:0] cpu_trace;
wire [7:0] reset_vectors; wire [2:0] capture_sel; wire retry_reset, capture_exhausted;
wire [15:0] sprite_overruns,bg15_overruns;
wire [7:0] px,py;
wire px_valid,px_de;
wire [23:0] px_rgb;
wire signed [15:0] mono_audio;
wire ioctl_wait,loader_overflow,rom_loaded;
wire sdram_cs_n;
reg download=0;
reg [26:0] addr=0;
reg [1:0] failed_pipe=0;
assign hardware_ready=boot_diag[1]&&top_sys_run_q;
assign begin_ready=hardware_ready&&!download&&addr==0;
assign in_ready=download&&!ioctl_wait;
wire beat=in_valid&&in_ready;
always @(posedge clk_sys) begin
 if(!top_sys_run_q)begin download<=0;addr<=0;failed_pipe<=0;end
 else begin
  if(begin_load)download<=1;
  if(beat)begin addr<=addr+2;if(in_last)download<=0;end
  if(abort_load)begin download<=0;failed_pipe[0]<=1;end
  if(loader_overflow)failed_pipe[1]<=1;
 end
end
assign transfer_failed=|failed_pipe;
assign transfer_complete=rom_loaded&&addr==27'h0620000&&!transfer_failed;
assign play_ready=transfer_complete;
wire game_release=run_s[1]&&play_ready&&!error_s[1];
wire [19:0] pads;
function automatic [9:0] decode(input [31:0] p);
 begin
  decode=(p[31:28]>=1&&p[31:28]<=3)?{p[9],p[14],p[15],p[6:4],{p[3],p[2],p[1],p[0]}}:10'd0;
 end
endfunction
gp2_pocket_mailbox_p012 #(.W(20)) pads_cross(.reset(!pll_locked),.src_clk(clk_74a),.dst_clk(clk_sys),.src_data({decode(cont2_key),decode(cont1_key)}),.dst_data(pads));
reg paused=0,old_pause=0;
always @(posedge clk_sys)begin
 old_pause<=pads[9]||pads[19];
 if(!game_release)paused<=0;
 else if((pads[9]||pads[19])&&!old_pause)paused<=!paused;
end
berlinwall_boot_capture_autoretry capture_training(.clk_sys(clk_sys),.pll_locked(pll_locked),
 .rom_loaded(game_release),.mem_ready(hardware_ready),.cpu_advanced(boot_diag[7]&&(&reset_vectors)),
 .user_capture_mode(2'd0),.sdram_capture_sel(capture_sel),.game_retry_reset(retry_reset),
 .active_phase(),.exhausted(capture_exhausted));
berlinwall_mister_game_soc #(.SYS_HZ(49218750),.SDR_AW(25)) game(
 .sram_a(sram_a),.sram_dq_in(sram_dq_in),.sram_dq_out(sram_dq_out),
  .sram_dq_oe(sram_dq_oe),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
  .clk_sys(clk_sys),.clk_sdram_fast(clk_sdram),.clk_sdram_ps(clk_capture),.clk_sdram_read(clk_sdram_read),
 .crt_enable(1'b0),.crt_hpos(7'd0),.crt_vpos(5'd0),.crt_hsize(6'd0),.crt_vsize(5'd0),
 .pll_locked(pll_locked),.core_reset(!game_release||retry_reset),.paused(paused),
 .sdram_capture_delay(capture_sel),.ioctl_download(download),.ioctl_wr(beat),
 .ioctl_index(16'd0),.ioctl_dout(in_word),.ioctl_addr(addr),
 .ioctl_wait(ioctl_wait),.loader_overflow(loader_overflow),.rom_loaded(rom_loaded),
 .diag_run(diag_run),.diag_accept(diag_accept),.diag_fault(diag_fault),.diag_bus(diag_bus),
 .boot_diag(boot_diag),.pocket_native_events(native_events),.pocket_cpu_completion(native_cpu_completion),.bw1092_reset_vector_trace(reset_vectors),.bw1100_cpu_reset_words(),
 .bw1103_raw_sdram_burst(),.bw1103_raw_sdram_seen(),.bw1092_cpu_trace(cpu_trace),.bw1127_illegal_bus_trace(),
 .player1_pressed(pads[6:0]),.player2_pressed(pads[16:10]),
 .start1(pads[7]),.start2(pads[17]),.coin1(pads[8]),.coin2(pads[18]),
 .service_dip(1'b0),.tilt(1'b0),.service1(1'b0),.dip1(8'hff),.dip2(8'hff),
 .pixel_valid(px_valid),.pixel_de(px_de),.pixel_x(px),.pixel_y(py),.pixel_rgb(px_rgb),
 .v33_ce(),.v33_de(),.v33_hs(),.v33_vs(),.v33_rgb(),.v33_hpos(),.v33_vpos(),
 .mono_audio(mono_audio),.sprite_overruns(sprite_overruns),.bg15_overruns(bg15_overruns),
 .SDRAM_CLK(dram_clk),.SDRAM_CKE(dram_cke),.SDRAM_nCS(sdram_cs_n),.SDRAM_nRAS(dram_ras_n),
 .SDRAM_nCAS(dram_cas_n),.SDRAM_nWE(dram_we_n),.SDRAM_BA(dram_ba),.SDRAM_A(dram_a),
 .SDRAM_DQMH(dram_dqm[1]),.SDRAM_DQML(dram_dqm[0]),.SDRAM_DQ(dram_dq));
 bw_pocket_native_video native_video(.clk_sys(clk_sys),.top_sys_run_q(top_sys_run_q),.px_valid(px_valid),.px_de(px_de),.py(py),.px_rgb(px_rgb),.game_release(game_release),.video_rgb(video_rgb),.video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs));
 wire [31:0] pcm;
 gp2_pocket_mailbox_p012 #(.W(32)) audio(.reset(!pll_locked||!audio_locked),.src_clk(clk_sys),.dst_clk(audio_mclk),
  .src_data(game_release&&!paused?{mono_audio,mono_audio}:32'd0),.dst_data(pcm));
 gp2_pocket_i2s_p012 i2s(.mclk(audio_mclk),.reset(!pll_locked||!audio_locked),.pcm(pcm),.lrck(audio_lrck),.dac(audio_dac));
 // Passive V1 logging, config lifetime (including PLL loss and game reset).
 bw_pocket_diag_v1 diag(.host_clk(clk_74a),.sys_clk(clk_sys),.pll_locked(pll_locked),.host_error(host_error),
   .host_events({reset_n,setup_ready,1'b0,drained,|accepted_bytes,admitted,status_boot_done,1'b0}),
   .sys_events({game_release&&px_valid&&px_de&&(|px_rgb),game_release&&(|mono_audio),native_events,
                video_vs,game_release}),
   .progress_events({(&reset_vectors),|cpu_trace,game_release&&(|mono_audio),game_release&&px_valid&&px_de,
                    native_events[3:0]}),
   .completion(native_cpu_completion),
   .sys_faults({game_release&&(|sprite_overruns),game_release&&(|bg15_overruns),capture_exhausted,loader_overflow}),
   .normal(diagnostic_normal),.alternate(diagnostic_alternate));
 always @* begin
  bridge_rd_data=0;
  if(bridge_addr[31:24]==8'hf8)bridge_rd_data=cmd_bridge_rd_data;
  else if(bridge_addr>=32'h20010400 && bridge_addr<32'h20010c40) bridge_rd_data=report_data;
  else if(bridge_addr==32'hf7000008||bridge_addr==32'h20000008)bridge_rd_data=report_status;
  else case(bridge_addr)
   32'h10000000:bridge_rd_data=diagnostic_normal;
   32'h10000004:bridge_rd_data={6'd0,accepted_bytes};
   32'h10000008:bridge_rd_data=admitted_bytes;
   32'h1000000c:bridge_rd_data=diagnostic_alternate;
   default: ;
  endcase
 end
endmodule
`default_nettype wire
