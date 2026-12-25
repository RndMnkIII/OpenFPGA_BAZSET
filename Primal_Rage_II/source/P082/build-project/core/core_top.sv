//
// User core top-level
//
// Instantiated by the real top-level: apf_top
//

`default_nettype none

module core_top #(parameter integer VRAM_CLEAR_BYTES=1050624) (

    //
    // physical connections
    //

    ///////////////////////////////////////////////////
    // clock inputs 74.25mhz. not phase aligned, so treat these domains as asynchronous

    input wire clk_74a,  // mainclk1
    input wire clk_74b,  // mainclk1

    ///////////////////////////////////////////////////
    // cartridge interface
    // switches between 3.3v and 5v mechanically
    // output enable for multibit translators controlled by pic32

    // GBA AD[15:8]
    inout  wire [7:0] cart_tran_bank2,
    output wire       cart_tran_bank2_dir,

    // GBA AD[7:0]
    inout  wire [7:0] cart_tran_bank3,
    output wire       cart_tran_bank3_dir,

    // GBA A[23:16]
    inout  wire [7:0] cart_tran_bank1,
    output wire       cart_tran_bank1_dir,

    // GBA [7] PHI#
    // GBA [6] WR#
    // GBA [5] RD#
    // GBA [4] CS1#/CS#
    //     [3:0] unwired
    inout  wire [7:4] cart_tran_bank0,
    output wire       cart_tran_bank0_dir,

    // GBA CS2#/RES#
    inout  wire cart_tran_pin30,
    output wire cart_tran_pin30_dir,
    // when GBC cart is inserted, this signal when low or weak will pull GBC /RES low with a special circuit
    // the goal is that when unconfigured, the FPGA weak pullups won't interfere.
    // thus, if GBC cart is inserted, FPGA must drive this high in order to let the level translators
    // and general IO drive this pin.
    output wire cart_pin30_pwroff_reset,

    // GBA IRQ/DRQ
    inout  wire cart_tran_pin31,
    output wire cart_tran_pin31_dir,

    // infrared
    input  wire port_ir_rx,
    output wire port_ir_tx,
    output wire port_ir_rx_disable,

    // GBA link port
    inout  wire port_tran_si,
    output wire port_tran_si_dir,
    inout  wire port_tran_so,
    output wire port_tran_so_dir,
    inout  wire port_tran_sck,
    output wire port_tran_sck_dir,
    inout  wire port_tran_sd,
    output wire port_tran_sd_dir,

    ///////////////////////////////////////////////////
    // cellular psram 0 and 1, two chips (64mbit x2 dual die per chip)

    output wire [21:16] cram0_a,
    inout  wire [ 15:0] cram0_dq,
    input  wire         cram0_wait,
    output wire         cram0_clk,
    output wire         cram0_adv_n,
    output wire         cram0_cre,
    output wire         cram0_ce0_n,
    output wire         cram0_ce1_n,
    output wire         cram0_oe_n,
    output wire         cram0_we_n,
    output wire         cram0_ub_n,
    output wire         cram0_lb_n,

    output wire [21:16] cram1_a,
    inout  wire [ 15:0] cram1_dq,
    input  wire         cram1_wait,
    output wire         cram1_clk,
    output wire         cram1_adv_n,
    output wire         cram1_cre,
    output wire         cram1_ce0_n,
    output wire         cram1_ce1_n,
    output wire         cram1_oe_n,
    output wire         cram1_we_n,
    output wire         cram1_ub_n,
    output wire         cram1_lb_n,

    ///////////////////////////////////////////////////
    // sdram, 512mbit 16bit

    output wire [12:0] dram_a,
    output wire [ 1:0] dram_ba,
    inout  wire [15:0] dram_dq,
    output wire [ 1:0] dram_dqm,
    output wire        dram_clk,
    output wire        dram_cke,
    output wire        dram_ras_n,
    output wire        dram_cas_n,
    output wire        dram_we_n,

    ///////////////////////////////////////////////////
    // sram, 1mbit 16bit

    output wire [16:0] sram_a,
    inout  wire [15:0] sram_dq,
    output wire        sram_oe_n,
    output wire        sram_we_n,
    output wire        sram_ub_n,
    output wire        sram_lb_n,

    ///////////////////////////////////////////////////
    // vblank driven by dock for sync in a certain mode

    input wire vblank,

    ///////////////////////////////////////////////////
    // i/o to 6515D breakout usb uart

    output wire dbg_tx,
    input  wire dbg_rx,

    ///////////////////////////////////////////////////
    // i/o pads near jtag connector user can solder to

    output wire user1,
    input  wire user2,

    ///////////////////////////////////////////////////
    // RFU internal i2c bus

    inout  wire aux_sda,
    output wire aux_scl,

    ///////////////////////////////////////////////////
    // RFU, do not use
    output wire vpll_feed,


    //
    // logical connections
    //

    ///////////////////////////////////////////////////
    // video, audio output to scaler
    output wire [23:0] video_rgb,
    output wire        video_rgb_clock,
    output wire        video_rgb_clock_90,
    output wire        video_de,
    output wire        video_skip,
    output wire        video_vs,
    output wire        video_hs,

    output wire audio_mclk,
    input  wire audio_adc,
    output wire audio_dac,
    output wire audio_lrck,

    ///////////////////////////////////////////////////
    // bridge bus connection
    // synchronous to clk_74a
    output wire        bridge_endian_little,
    input  wire [31:0] bridge_addr,
    input  wire        bridge_rd,
    output reg  [31:0] bridge_rd_data,
    input  wire        bridge_wr,
    input  wire [31:0] bridge_wr_data,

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
    //   [28:16] <unused>
    //   [31:29] type
    // joy values - unsigned
    //   [ 7: 0] lstick_x
    //   [15: 8] lstick_y
    //   [23:16] rstick_x
    //   [31:24] rstick_y
    // trigger values - unsigned
    //   [ 7: 0] ltrig
    //   [15: 8] rtrig
    //
    input wire [31:0] cont1_key,
    input wire [31:0] cont2_key,
    input wire [31:0] cont3_key,
    input wire [31:0] cont4_key,
    input wire [31:0] cont1_joy,
    input wire [31:0] cont2_joy,
    input wire [31:0] cont3_joy,
    input wire [31:0] cont4_joy,
    input wire [15:0] cont1_trig,
    input wire [15:0] cont2_trig,
    input wire [15:0] cont3_trig,
    input wire [15:0] cont4_trig,

    input  wire altera_reserved_tck,
    input  wire altera_reserved_tdi,
    output wire altera_reserved_tdo,
    input  wire altera_reserved_tms

);
// Local APF hardware integration. The game remains held until all cold-load
// transactions complete. Related 1x/2x/3x clocks are timed, not false-pathed.
 assign bridge_endian_little=1'b1;
 assign port_ir_tx=0;assign port_ir_rx_disable=1;
 assign cart_tran_bank1=8'hzz;assign cart_tran_bank2=8'hzz;assign cart_tran_bank3=8'hzz;
 assign cart_tran_bank1_dir=0;assign cart_tran_bank2_dir=0;assign cart_tran_bank3_dir=0;
 assign cart_tran_bank0=4'hf;assign cart_tran_bank0_dir=1;
 assign cart_tran_pin30=0;assign cart_tran_pin30_dir=0;assign cart_pin30_pwroff_reset=0;
 assign cart_tran_pin31=1'bz;assign cart_tran_pin31_dir=0;
 assign port_tran_si=1'bz;assign port_tran_si_dir=0;assign port_tran_so=1'bz;assign port_tran_so_dir=0;
 assign port_tran_sck=1'bz;assign port_tran_sck_dir=0;assign port_tran_sd=1'bz;assign port_tran_sd_dir=0;
 wire [15:0] disk_sram_q;wire disk_sram_oe; // disk read-ahead buffer (pr2_disk_sram.sv)
 assign sram_dq=disk_sram_oe?disk_sram_q:16'hzzzz;assign sram_ub_n=0;assign sram_lb_n=0;
 assign dbg_tx=1'bz;assign user1=1'bz;assign aux_scl=1'bz;assign aux_sda=1'bz;assign vpll_feed=1'bz;
 assign altera_reserved_tdo=1'b0;
 wire clk1,clk2,clk3,clkvid,clkvid90,psram_phase,audio_clock,clk_sdram_pin;
 wire cpu_lock,video_lock,audio_lock;
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(5),.pll_type("General"),.pll_subtype("General"),
 .output_clock_frequency0("33.868800 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("67.737600 MHz"),.phase_shift1("0 ps"),.duty_cycle1(50),
 .output_clock_frequency2("101.606400 MHz"),.phase_shift2("0 ps"),.duty_cycle2(50),
 .output_clock_frequency3("101.606400 MHz"),.phase_shift3("4716 ps"),.duty_cycle3(50),
  .output_clock_frequency4("101.606400 MHz"),.phase_shift4("410 ps"),.duty_cycle4(50)) cpu_pll(
 .refclk(clk_74a),.rst(1'b0),.fbclk(1'b0),.fboutclk(),.locked(cpu_lock),.outclk({clk_sdram_pin,psram_phase,clk3,clk2,clk1}));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(2),.pll_type("General"),.pll_subtype("General"),
 .output_clock_frequency0("53.693175 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("53.693175 MHz"),.phase_shift1("4656 ps"),.duty_cycle1(50)) video_pll(
 .refclk(clk_74a),.rst(1'b0),.fbclk(1'b0),.fboutclk(),.locked(video_lock),.outclk({clkvid90,clkvid}));
 altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),.pll_type("General"),.pll_subtype("General"),
 .output_clock_frequency0("12.288000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50)) audio_pll(
 .refclk(clk_74b),.rst(1'b0),.fbclk(1'b0),.fboutclk(),.locked(audio_lock),.outclk(audio_clock));
 wire clocks_locked=cpu_lock&&video_lock&&audio_lock;
 (* async_reg="true" *) reg [3:0] reset_hold=4'hf;
 always @(posedge clk_74a or negedge clocks_locked)if(!clocks_locked)reset_hold<=4'hf;else reset_hold<={reset_hold[2:0],1'b0};
 wire cold_reset=reset_hold[3];
 (* async_reg="true" *) reg [2:0] cpu_reset_pipe=7,mem_reset_pipe=7;
 always @(posedge clk1 or posedge cold_reset) if(cold_reset)cpu_reset_pipe<=7;else cpu_reset_pipe<={cpu_reset_pipe[1:0],1'b0};
 always @(posedge clk3 or posedge cold_reset) if(cold_reset)mem_reset_pipe<=7;else mem_reset_pipe<={mem_reset_pipe[1:0],1'b0};
 wire cpu_reset=cpu_reset_pipe[2],mem_reset=mem_reset_pipe[2];
 wire host_reset_n,osmenu,ds_update,ds_allcomplete;
 reg host_transport_seen=0;
 always @(posedge clk_74a) if(cold_reset)host_transport_seen<=0;else if(ds_allcomplete)host_transport_seen<=1;
 wire [15:0] ds_id;wire [31:0] ds_size,cmd_bridge_rdata,storage_rdata;
 wire t_valid,t_write,t_ready,t_done,t_rd,t_wr,apf_done;
 wire [2:0] t_error,apf_error;
 wire [15:0] t_id,apf_id;
 wire [31:0] t_offset,t_bridge,t_length,apf_offset,apf_bridge,apf_length;
 wire boot_ready,boot_fault,platform_fault,game_reset,paused;
  wire diag_revision,diag_dinosaurs,diag_audio_fault,diag_vram_guard_fault,diag_transport_fault;
  wire diag_slot_r,diag_slot_ack,diag_slot_w,diag_slot_ok,diag_hit,diag_publish;
  wire [15:0] diag_slot_rid,diag_slot_wid;
  wire [31:0] diag_slot_size,diag_rd,diag_publish_bytes;
  wire [7:0] diag_publish_word;
 wire diag_mount_ready,diag_mount_fault;
 wire [5:0] diag_reset_bits;
 wire [2:0] diag_board_bits,diag_vram_bits;
 wire [3:0] diag_video_bits;
 wire [3:0] diag_init_hist;
 wire [3:0] diag_cpu_hist;
  wire [3:0] diag_cpu_request_hist;
 wire [2:0] diag_storage_hist;
 wire [3:0] diag_first_watchdog;
 wire [2:0] diag_watchdog_phase;
 wire [9:0] scan_addr;
 wire [31:0] table_q;
 wire scan_active,table_valid,table_failed;
 wire [3:0] table_mask;
 wire recorder_found;wire [7:0] recorder_word;wire [31:0] recorder_size;
 wire host_table_wr=bridge_wr&&(bridge_addr[31:24]==8'hf8)&&(bridge_addr[15:12]==4'h2);
 wire table_invalidate=host_table_wr||ds_update;
 pr2_apf_table_scan media_scan(.hclk(clk_74a),.reset(cold_reset),.ds_allcomplete(ds_allcomplete),
  .host_table_wr(host_table_wr),.ds_update(ds_update),.diag_publish(diag_publish),.table_q(table_q),
  .table_addr(scan_addr),.scan_active(scan_active),.valid_mask(table_mask),.table_valid(table_valid),.snapshot_failed(table_failed),
  .recorder_found(recorder_found),.recorder_word(recorder_word),.recorder_size(recorder_size));
 (* async_reg="true" *) reg [1:0] boot_h=0;
 always @(posedge clk_74a)boot_h<={boot_h[0],boot_ready};
 // APF must announce setup before requesting file reads. Guest reset remains
 // independently asserted inside pr2_platform until the physical load ends.
 core_bridge_cmd bridge(
 .clk(clk_74a),.reset_n(host_reset_n),.bridge_endian_little(bridge_endian_little),
 .bridge_addr(bridge_addr),.bridge_rd(bridge_rd),.bridge_rd_data(cmd_bridge_rdata),.bridge_wr(bridge_wr),.bridge_wr_data(bridge_wr_data),
 .status_boot_done(!cold_reset),.status_setup_done(!cold_reset),.status_running(host_reset_n),
 .dataslot_requestread(diag_slot_r),.dataslot_requestread_id(diag_slot_rid),.dataslot_requestread_ack(diag_slot_ack),.dataslot_requestread_ok(diag_slot_ok),
 .dataslot_requestwrite(diag_slot_w),.dataslot_requestwrite_id(diag_slot_wid),.dataslot_requestwrite_size(diag_slot_size),.dataslot_requestwrite_ack(diag_slot_w),.dataslot_requestwrite_ok(1'b1),
 .dataslot_update(ds_update),.dataslot_update_id(ds_id),.dataslot_update_size(ds_size),.dataslot_allcomplete(ds_allcomplete),
 .rtc_epoch_seconds(),.rtc_date_bcd(),.rtc_time_bcd(),.rtc_valid(),.osnotify_inmenu(osmenu),
 .savestate_supported(1'b0),.savestate_addr(32'b0),.savestate_size(32'b0),.savestate_maxloadsize(32'b0),
 .savestate_start(),.savestate_start_ack(1'b0),.savestate_start_busy(1'b0),.savestate_start_ok(1'b0),.savestate_start_err(1'b0),
 .savestate_load(),.savestate_load_ack(1'b0),.savestate_load_busy(1'b0),.savestate_load_ok(1'b0),.savestate_load_err(1'b0),
 .target_dataslot_read(t_rd),.target_dataslot_write(t_wr),.target_dataslot_getfile(1'b0),.target_dataslot_openfile(1'b0),
 .target_dataslot_ack(),.target_dataslot_done(apf_done),.target_dataslot_err(apf_error),
 .target_dataslot_id(apf_id),.target_dataslot_slotoffset(apf_offset),.target_dataslot_bridgeaddr(apf_bridge),.target_dataslot_length(apf_length),
 .target_buffer_param_struct(32'b0),.target_buffer_resp_struct(32'b0),.datatable_addr(diag_publish ? {2'b0,diag_publish_word} : scan_active ? scan_addr : {2'b0,diag_publish_word}),
 .datatable_wren(diag_publish),.datatable_data(diag_publish_bytes),.datatable_q(table_q));
 psx_apf_target_arb #(.CLIENTS(1)) target(.clk(clk_74a),.reset(cold_reset),.p_valid(t_valid),.p_write(t_write),
 .p_ready(t_ready),.p_busy(),.p_id(t_id),.p_offset(t_offset),.p_bridge(t_bridge),.p_length(t_length),
 .p_done(t_done),.p_issued(),.p_error(t_error),.target_read(t_rd),.target_write(t_wr),
 .target_id(apf_id),.target_offset(apf_offset),.target_bridge(apf_bridge),.target_length(apf_length),
 .target_done(apf_done),.target_error(apf_error),.protocol_error());
 wire [15:0] pad1,pad2;
 psx_pocket_pad a(.clk1x(clk1),.reset_n(!cpu_reset),.apf_keys(cont1_key[15:0]),.buttons(pad1));
 psx_pocket_pad b(.clk1x(clk1),.reset_n(!cpu_reset),.apf_keys(cont2_key[15:0]),.buttons(pad2));
 function automatic [11:0] arcade_pad(input [15:0] pad);
  arcade_pad={pad[14]&&!pad[15],pad[15]&&!pad[14],pad[9],pad[5],pad[4],pad[8],pad[7],pad[6],pad[0],pad[1],pad[2],pad[3]};
 endfunction
 reg pause_chord_d=0,manual_pause=0; wire pause_chord=(pad1[14]&&pad1[15])||pad1[10]||(pad2[14]&&pad2[15])||pad2[10]; always @(posedge clk1) if(cpu_reset)begin pause_chord_d<=0;manual_pause<=0;end else begin pause_chord_d<=pause_chord;if(pause_chord&&!pause_chord_d)manual_pause<=!manual_pause;end
 wire [7:0] red,green,blue;wire ce,hs,vs,hb,vb,interlace;
 wire [15:0] al,ar;wire audio_tick;
 wire g_rd,g_we,g_busy,g_ready;wire [24:0] g_addr;wire [7:0] g_count,g_be;wire [63:0] g_din,g_dout;
 wire c_rd,c_we,c_busy,c_ready;wire [24:0] c_addr;wire [7:0] c_count,c_be;wire [63:0] c_din,c_dout;
 wire c_aux_req,c_aux_we,c_aux_done,c_card_write;wire [22:0] c_aux_addr;wire [31:0] c_aux_din;
 // Cold ownership is independent of the controller's warm-reset epoch.
 // Writes are posted, so only a successful last-word readback releases ownership.
 wire clear_owns,graphics_ready,cold_graphics_ready,clear_fault;
 wire clear_rd,clear_we;wire [24:0] clear_addr;wire [7:0] clear_count,clear_be;
 wire [63:0] clear_din;
 wire x3_rd,x3_we;wire [24:0] x3_addr;wire [7:0] x3_count,x3_be;
 wire [63:0] x3_din;
 wire x3_aux_req,x3_aux_we;
 wire cold_owner=mem_reset||clear_owns;
 assign graphics_ready=cold_graphics_ready&&!clear_fault;
 (* async_reg="true" *) reg [1:0] clear_fault_n=0;
 always @(posedge clk1)if(cpu_reset)clear_fault_n<=0;else clear_fault_n<={clear_fault_n[0],clear_fault};
 assign boot_fault=platform_fault||clear_fault_n[1];
 pr2_vram_cold_clear #(.CLEAR_BYTES(VRAM_CLEAR_BYTES)) cold_vram(
  .clk(clk3),.reset(mem_reset),.c_busy(c_busy),.c_ready(c_ready),.c_dout(c_dout),
  .clear_owns(clear_owns),.graphics_ready(cold_graphics_ready),.fault(clear_fault),
  .c_rd(clear_rd),.c_we(clear_we),.c_addr(clear_addr),.c_count(clear_count),
  .c_be(clear_be),.c_din(clear_din));
 assign c_rd=cold_owner?clear_rd:x3_rd;
 assign c_we=cold_owner?clear_we:x3_we;
 assign c_addr=cold_owner?clear_addr:x3_addr;
 assign c_count=cold_owner?clear_count:x3_count;
 assign c_be=cold_owner?clear_be:x3_be;
 assign c_din=cold_owner?clear_din:x3_din;
 assign c_aux_req=!cold_owner&&x3_aux_req;
 assign c_aux_we=!cold_owner&&x3_aux_we;
 reg ever_launched=0;
 always @(posedge clk1) if(cpu_reset)ever_launched<=0;else if(boot_ready&&!game_reset)ever_launched<=1;
 wire vram_reset=mem_reset||(ever_launched&&game_reset);
 pr2_platform #(.DEFERRED_TABLE(1)) platform(.hclk(clk_74a),.clk1(clk1),.clk2(clk2),.clk3(clk3),.clk_sdram_pin(clk_sdram_pin),.clkvid(clkvid),
 .hreset(cold_reset),.nreset(cpu_reset),.sdram_reset(mem_reset),.guest_reset(!host_reset_n),.pause(osmenu||manual_pause),
 .ds_update(ds_update),.ds_id(ds_id),.ds_size(ds_size),.ds_allcomplete(ds_allcomplete),
 .table_valid(table_valid),.table_mask(table_mask),.table_invalidate(table_invalidate),.table_failed(table_failed),
 .bridge_wr(bridge_wr),.bridge_rd(bridge_rd),.bridge_addr(bridge_addr),.bridge_wdata(bridge_wr_data),.bridge_rdata(storage_rdata),
 .target_valid(t_valid),.target_write(t_write),.target_ready(t_ready),.target_done(t_done),.target_error(t_error),
 .target_id(t_id),.target_offset(t_offset),.target_bridge(t_bridge),.target_length(t_length),
 .boot_ready(boot_ready),.boot_fault(platform_fault),.game_reset_out(game_reset),.is_paused(paused),
  .diagnostic_revision_verified(diag_revision),.diagnostic_dinosaurs_on(diag_dinosaurs),
  .diagnostic_vram_guard_fault(diag_vram_guard_fault),.diagnostic_transport_fault(diag_transport_fault),
  .diagnostic_mount_ready(diag_mount_ready),.diagnostic_mount_fault(diag_mount_fault),
  .diagnostic_reset_bits(diag_reset_bits),
  .diagnostic_board_bits(diag_board_bits),.diagnostic_vram_bits(diag_vram_bits),
  .diagnostic_init_hist(diag_init_hist),
  .diagnostic_cpu_hist(diag_cpu_hist),
   .diagnostic_cpu_request_hist(diag_cpu_request_hist),
  .diagnostic_storage_hist(diag_storage_hist),
  .diagnostic_first_watchdog(diag_first_watchdog),
 .diagnostic_watchdog_phase(diag_watchdog_phase),
 .p1(arcade_pad(pad1)),.p2(arcade_pad(pad2)),.service(pad1[12]),.test_mode(pad1[13]),.dsw_active_low(8'hff),
 .video_r(red),.video_g(green),.video_b(blue),.video_ce(ce),.hs(hs),.vs(vs),.hblank(hb),.vblank(vb),.interlace(interlace),
 .audio_l(al),.audio_r(ar),.audio_tick(audio_tick),.graphics_ready(graphics_ready),
 .vram_rd(g_rd),.vram_we(g_we),.vram_addr(g_addr),.vram_count(g_count),.vram_be(g_be),.vram_din(g_din),
 .vram_busy(g_busy),.vram_ready(g_ready),.vram_dout(g_dout),
 .disk_sram_a(sram_a),.disk_sram_q(disk_sram_q),.disk_sram_oe(disk_sram_oe),.disk_sram_d(sram_dq),.disk_sram_oe_n(sram_oe_n),.disk_sram_we_n(sram_we_n),
 .cache_enable(cache_enable),.cache_reset2(cache_reset2),.cache_req(cache_req),.cache_we(cache_we),.cache_addr(cache_addr),.cache_din(cache_din),.cache_done(cache_done),.cache_dout(cache_dout),
 .SDRAM_DQ(dram_dq),.SDRAM_A(dram_a),.SDRAM_DQML(dram_dqm[0]),.SDRAM_DQMH(dram_dqm[1]),.SDRAM_BA(dram_ba),
 .SDRAM_nCS(),.SDRAM_nWE(dram_we_n),.SDRAM_nRAS(dram_ras_n),.SDRAM_nCAS(dram_cas_n),.SDRAM_CKE(dram_cke),.SDRAM_CLK(dram_clk));
 // P081 disk cache in the unused PSRAM. It forgets everything when the graphics memory is reset.
 wire cache_req,cache_we,cache_done;wire [22:0] cache_addr;wire [31:0] cache_din,cache_dout;
 // One register in front of the bridge reset (timing). The bridge starts and ends its reset one clk2 later, while
 // the GPU is held (guest reset) or the cold clear still discards its traffic.
 (* preserve *) reg x3_reset=1;always @(posedge clk2)x3_reset<=vram_reset||cold_owner;
 reg cache_down=1;always @(posedge clk2)cache_down<=x3_reset||!graphics_ready;
 (* async_reg="true" *) reg [1:0] cache_down_h=3;reg [9:0] cache_wait=0;wire cache_enable=cache_wait[9];
 always @(posedge clk_74a)begin cache_down_h<={cache_down_h[0],cache_down};if(cache_down_h[1])cache_wait<=0;else if(!cache_wait[9])cache_wait<=cache_wait+1'b1;end
 (* async_reg="true" *) reg [1:0] cache_en_2=0;always @(posedge clk2)cache_en_2<={cache_en_2[0],cache_enable};
 reg cache_reset2=1;always @(posedge clk2)cache_reset2<=cache_down||!cache_en_2[1];
 psx_vram_x3 graphics_x3(.clk2x(clk2),.clk3x(clk3),.reset(x3_reset),.cold_discard(cold_owner),
 .ddr_busy(g_busy),.ddr_burstcnt(g_count),.ddr_addr(g_addr),.ddr_dout(g_dout),.ddr_dout_ready(g_ready),
 .ddr_rd(g_rd),.ddr_din(g_din),.ddr_be(g_be),.ddr_we(g_we),.aux_req(cache_req),.aux_we(cache_we),
 .aux_addr(cache_addr),.aux_din(cache_din),.aux_done(cache_done),.card_write(),
 .c_busy(cold_owner||c_busy),.c_burstcnt(x3_count),.c_addr(x3_addr),.c_dout(c_dout),
 .c_dout_ready(!cold_owner&&c_ready),.c_rd(x3_rd),.c_din(x3_din),.c_be(x3_be),.c_we(x3_we),
 .c_aux_req(x3_aux_req),.c_aux_we(x3_aux_we),.c_aux_addr(c_aux_addr),.c_aux_din(c_aux_din),
 .c_aux_done(!cold_owner&&c_aux_done),.c_card_write(!cold_owner&&c_card_write));
 wire [15:0] dq0_out,dq1_out,oe0,oe1;wire en0,en1;
 psx_vram_psram #(.LATENCY(6),.CLK_KHZ(101606),.FULL_AUX(1),.FULL_RATE(1),.SLOW_DIV(3),.READ_PIPE(0),.OUT_REG(1),.REGISTER_ONLY(1)) graphics(
 .clk(clk3),.reset(vram_reset),.park(1'b0),.ddr_busy(c_busy),.ddr_burstcnt(c_count),.ddr_addr(c_addr),
 .ddr_dout(c_dout),.ddr_dout_ready(c_ready),.ddr_rd(c_rd),.ddr_din(c_din),.ddr_be(c_be),.ddr_we(c_we),
 .aux_req(c_aux_req),.aux_we(c_aux_we),.aux_addr(c_aux_addr),.aux_din(c_aux_din),.aux_dout(cache_dout),.aux_done(c_aux_done),.card_write(c_card_write),
 .cram0_a(cram0_a),.cram0_dq_out(dq0_out),.cram0_dq_oe(),.cram0_dq_oe_pin(oe0),.cram0_dq_in(cram0_dq),.cram0_clk(en0),
 .cram0_adv_n(cram0_adv_n),.cram0_cre(cram0_cre),.cram0_ce0_n(cram0_ce0_n),.cram0_ce1_n(cram0_ce1_n),
 .cram0_oe_n(cram0_oe_n),.cram0_we_n(cram0_we_n),.cram0_ub_n(cram0_ub_n),.cram0_lb_n(cram0_lb_n),
 .cram1_a(cram1_a),.cram1_dq_out(dq1_out),.cram1_dq_oe(),.cram1_dq_oe_pin(oe1),.cram1_dq_in(cram1_dq),.cram1_clk(en1),
 .cram1_adv_n(cram1_adv_n),.cram1_cre(cram1_cre),.cram1_ce0_n(cram1_ce0_n),.cram1_ce1_n(cram1_ce1_n),
 .cram1_oe_n(cram1_oe_n),.cram1_we_n(cram1_we_n),.cram1_ub_n(cram1_ub_n),.cram1_lb_n(cram1_lb_n));
 genvar i;generate for(i=0;i<16;i=i+1)begin: pins
  assign cram0_dq[i]=oe0[i]?dq0_out[i]:1'bz;assign cram1_dq[i]=oe1[i]?dq1_out[i]:1'bz;
 end endgenerate
 altddio_out #(.width(2),.intended_device_family("Cyclone V"),.oe_reg("UNREGISTERED")) psram_clk_pin(
 .outclock(psram_phase),.datain_h({en1,en0}),.datain_l(2'b0),.dataout({cram1_clk,cram0_clk}),
 .aclr(1'b0),.aset(1'b0),.sclr(1'b0),.sset(1'b0),.outclocken(1'b1),.oe(1'b1),.oe_out());
 // Debug boot witness: source-register independent levels before the two host stages.
 // Source timing is real, normal timing; only the first host synchronizer stage is asynchronous.
 // This prevents multi-register state decode/OR transients feeding the host synchronizer.
 (* preserve, dont_merge *) reg [1:0] boot_w_1x=0,boot_w_3x=0;
 always @(posedge clk1) begin
  if(cpu_reset) boot_w_1x<=0;
  else boot_w_1x<={boot_fault,!game_reset};
 end
 always @(posedge clk3) begin
  if(mem_reset) boot_w_3x<=0;
  else boot_w_3x<={clear_fault,graphics_ready};
 end
 (* async_reg="true", preserve, dont_merge *) reg [3:0] boot_w_meta=0,boot_w_sync=0;
 always @(posedge clk_74a)begin
  if(cold_reset)begin boot_w_meta<=0;boot_w_sync<=0;end
  else begin
   // Unchanged encoding: {VRAM fault, boot fault, graphics ready, guest running}.
   boot_w_meta<={boot_w_3x[1],boot_w_1x[1],boot_w_3x[0],boot_w_1x[0]};
   boot_w_sync<=boot_w_meta;
  end
 end
 (* async_reg="true", preserve, dont_merge *) reg video_guest_meta=0,video_guest_sync=0;
 wire [3:0] boot_status=diag_mount_fault?4'd5:boot_w_sync[3]?4'd6:boot_w_sync[2]?4'd7:
  !diag_mount_ready?(host_transport_seen?4'd0:4'd8):!boot_w_sync[1]?4'd1:!boot_h[1]?4'd2:!boot_w_sync[0]?4'd3:4'd4;
 (* async_reg="true", preserve, dont_merge *) reg [5:0] reset_diag_meta=0,reset_diag_sync=0;
 (* async_reg="true", preserve, dont_merge *) reg [2:0] board_diag_meta=0,board_diag_sync=0;
 (* async_reg="true", preserve, dont_merge *) reg [2:0] vram_diag_meta=0,vram_diag_sync=0;
 (* async_reg="true", preserve, dont_merge *) reg [3:0] video_diag_meta=0,video_diag_sync=0;
 (* async_reg="true", preserve, dont_merge *) reg [3:0] init_diag_meta=0,init_diag_sync=0;
 (* async_reg="true", preserve, dont_merge *) reg [3:0] cpu_diag_meta=0,cpu_diag_sync=0;
 (* async_reg="true", preserve, dont_merge *) reg [3:0] cpu_req_diag_meta=0,cpu_req_diag_sync=0;
 always @(posedge clk_74a) begin
  if(cold_reset)begin cpu_req_diag_meta<=0;cpu_req_diag_sync<=0;end
  else begin cpu_req_diag_meta<=diag_cpu_request_hist;cpu_req_diag_sync<=cpu_req_diag_meta;end
 end
 (* async_reg="true", preserve, dont_merge *) reg [2:0] storage_diag_meta=0,storage_diag_sync=0;
 (* async_reg="true", preserve, dont_merge *) reg [3:0] watchdog_diag_meta=0,watchdog_diag_sync=0;
 (* async_reg="true", preserve, dont_merge *) reg [2:0] phase_diag_meta=0,phase_diag_sync=0;
 always @(posedge clk_74a) begin
  if(cold_reset)begin init_diag_meta<=0;init_diag_sync<=0;cpu_diag_meta<=0;cpu_diag_sync<=0;storage_diag_meta<=0;storage_diag_sync<=0;watchdog_diag_meta<=0;watchdog_diag_sync<=0;phase_diag_meta<=0;phase_diag_sync<=0;end
  else begin init_diag_meta<=diag_init_hist;init_diag_sync<=init_diag_meta;cpu_diag_meta<=diag_cpu_hist;cpu_diag_sync<=cpu_diag_meta;storage_diag_meta<=diag_storage_hist;storage_diag_sync<=storage_diag_meta;watchdog_diag_meta<=diag_first_watchdog;watchdog_diag_sync<=watchdog_diag_meta;phase_diag_meta<=diag_watchdog_phase;phase_diag_sync<=phase_diag_meta;end
 end
 always @(posedge clk_74a) begin
   if(cold_reset)begin board_diag_meta<=0;board_diag_sync<=0;vram_diag_meta<=0;vram_diag_sync<=0;video_diag_meta<=0;video_diag_sync<=0;end
   else begin board_diag_meta<=diag_board_bits;board_diag_sync<=board_diag_meta;vram_diag_meta<=diag_vram_bits;vram_diag_sync<=vram_diag_meta;video_diag_meta<=diag_video_bits;video_diag_sync<=video_diag_meta;end
 end
 always @(posedge clk_74a) begin
   if(cold_reset)begin reset_diag_meta<=0;reset_diag_sync<=0;end
   else begin reset_diag_meta<=diag_reset_bits;reset_diag_sync<=reset_diag_meta;end
 end
 // Prioritize current reset causes; history is separately visible even when
 // a watchdog pulse ends before the Pocket menu can sample it.
 wire [2:0] reset_hold_reason=boot_w_sync[0]?3'd0:
   (!host_reset_n||reset_diag_sync[0])?3'd1:
   reset_diag_sync[1]?3'd2:reset_diag_sync[2]?3'd3:
   reset_diag_sync[3]?3'd4:reset_diag_sync[4]?3'd5:3'd6;
 always @* begin
   if(bridge_addr[31:24]==8'hf8)bridge_rd_data=cmd_bridge_rdata;
  else if(bridge_addr==32'h2000000c||bridge_addr==32'hf700000c)bridge_rd_data={28'b0,boot_status}; // Debug-only boot witness
  else if(bridge_addr==32'h20000010||bridge_addr==32'hf7000010)bridge_rd_data={31'b0,video_guest_sync}; // Debug-only final video source
  else if(bridge_addr==32'h20000014||bridge_addr==32'hf7000014)bridge_rd_data={29'b0,reset_hold_reason};
   else if(bridge_addr==32'h20000018||bridge_addr==32'hf7000018)bridge_rd_data={30'b0,reset_diag_sync[5:4]};
   else if(bridge_addr==32'h2000001c||bridge_addr==32'hf700001c)bridge_rd_data={29'b0,board_diag_sync};
   else if(bridge_addr==32'h20000020||bridge_addr==32'hf7000020)bridge_rd_data={29'b0,vram_diag_sync};
   else if(bridge_addr==32'h20000024||bridge_addr==32'hf7000024)bridge_rd_data={28'b0,video_diag_sync};
   else if(bridge_addr==32'h20000028||bridge_addr==32'hf7000028)bridge_rd_data={28'b0,init_diag_sync};
   else if(bridge_addr==32'h2000002c||bridge_addr==32'hf700002c)bridge_rd_data={28'b0,cpu_diag_sync};
   else if(bridge_addr==32'h20000030||bridge_addr==32'hf7000030)bridge_rd_data={29'b0,storage_diag_sync};
   else if(bridge_addr==32'h20000034||bridge_addr==32'hf7000034)bridge_rd_data={28'b0,watchdog_diag_sync};
   else if(bridge_addr==32'h20000038||bridge_addr==32'hf7000038)bridge_rd_data={29'b0,phase_diag_sync};
   else if(bridge_addr==32'h2000003c||bridge_addr==32'hf700003c)bridge_rd_data={28'b0,cpu_req_diag_sync};
   else if(diag_hit)bridge_rd_data=diag_rd;
  else if(bridge_addr[31:12]==20'h24000)bridge_rd_data=storage_rdata;
  else bridge_rd_data=0;
 end
 assign video_rgb_clock=clkvid;assign video_rgb_clock_90=clkvid90;
 (* async_reg="true" *) reg [1:0] video_blank=3;
 always @(posedge clkvid)video_blank<={video_blank[0],game_reset};
 wire diag_content_de,using_guest_video;
 // Debug-only final APF source witness. Never changes source or reset.
 always @(posedge clk_74a) begin
  if(cold_reset) begin video_guest_meta<=0;video_guest_sync<=0;end
  else begin video_guest_meta<=using_guest_video;video_guest_sync<=video_guest_meta;end
 end
 wire guest_video_hs,guest_video_vs,guest_video_de,guest_video_skip,guest_content_de;
 wire [23:0] guest_video_rgb;
 (* async_reg="true" *) reg [2:0] video_reset_pipe=7;
 always @(posedge clkvid or posedge cold_reset)
   if(cold_reset) video_reset_pipe<=7;
   else video_reset_pipe<={video_reset_pipe[1:0],1'b0};
 psx_apf_video #(.STEADY_INTERLACE(0),.SLOT_SELECT(1),.INTERLACE_FEATURE(1),.SLOT480(1),.PAD_LINES(1),.LEAD_LINE(1),.VS_ON_HS(1),.BLANK_TOP(1)) scaler(
 .clk(clkvid),.ce(ce),.hsync(hs),.vsync(vs),.hblank(hb),.vblank(vb),.interlace(interlace),
 .blank(video_blank[1]),.weave(1'b1),.field_swap(1'b0),.video_test(2'b0),.rgb_in({red,green,blue}),
 .hs(guest_video_hs),.vs(guest_video_vs),.de(guest_video_de),.skip(guest_video_skip),.rgb(guest_video_rgb),.content_de(guest_content_de));
 pr2_apf_idle_mux idle_guard(
 .clk(clkvid),.rst(video_reset_pipe[2]),.blocked(video_blank[1]),
 .g_hs(guest_video_hs),.g_vs(guest_video_vs),.g_de(guest_video_de),.g_skip(guest_video_skip),
 .g_rgb(guest_video_rgb),.g_content_de(guest_content_de),.using_guest(using_guest_video),.diagnostic_video_bits(diag_video_bits),
 .hs(video_hs),.vs(video_vs),.de(video_de),.skip(video_skip),.rgb(video_rgb),.content_de(diag_content_de));
 assign audio_mclk=audio_clock;
 // Pausing disc/guest clock does not leave stale audio queued on resume.
 reg sound_reset=1; always @(posedge clk1)sound_reset<=game_reset||paused;
 // The board's line level is about -18 dBFS peak (its cabinet amplifier does the rest). x3 with rounded peaks.
 // P082: loud hits used to run flat into the rails (10-18% of the samples of a big hit), which crackled.
 // Up to half scale it is still exactly x3; above that the slope drops to 3/4, so peaks stay rounded.
 function automatic [15:0] boost3(input [15:0] v);
  reg signed [18:0] t,k,y;
  begin t={{3{v[15]}},v}+{{2{v[15]}},v,1'b0};
   k=t[18]?-19'sd16384:19'sd16384;
   y=(t>19'sd16384||t<-19'sd16384)?k+((t-k)>>>2):t;
   boost3=(y>19'sd32767)?16'h7fff:(y<-19'sd32767)?16'h8001:y[15:0];end
 endfunction
 pr2_audio_bridge sound(.src_clk(clk1),.audio_clk(audio_clock),.reset_async(cold_reset||sound_reset),
 .src_running(!game_reset&&!paused),.src_valid(audio_tick&&!game_reset&&!paused),.src_frame({boost3(ar),boost3(al)}),
 .src_full(),.src_overflow(),.frame_tick(),.output_frame(),.buffered_frames(),.fault(diag_audio_fault),.status(),.rate_correction(),
 .audio_lrck(audio_lrck),.audio_dac(audio_dac));
 // P081: the debug recorder is removed to make room for the disk cache. No data slot uses these handshakes.
 assign diag_slot_ack=1'b1;assign diag_slot_ok=1'b1;assign diag_hit=1'b0;assign diag_rd=32'b0;
 assign diag_publish=1'b0;assign diag_publish_word=8'b0;assign diag_publish_bytes=32'b0;
endmodule
`default_nettype wire


