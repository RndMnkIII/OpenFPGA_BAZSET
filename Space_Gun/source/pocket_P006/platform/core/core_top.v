// P001 APF top candidate; physical pin, PLL, slot, timing and device-fit gates OPEN.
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
// P003 external SRAM enabled only by experimental QSF macro; default rollback local.
`ifdef SPACEGUN_P003_EXTERNAL_CPU_RAM
localparam USE_EXTERNAL_CPU_RAM=1'b1;
`else
localparam USE_EXTERNAL_CPU_RAM=1'b0;
`endif
wire ram_backend_drained,ram_same_lane_conflict;
wire[3:0] ram_peak_writes;
assign dbg_tx=1'bz;assign user1=1'bz;assign aux_sda=1'bz;assign aux_scl=1'bz;assign vpll_feed=1'bz;
wire clk_sys,clk_mem,clk_cap,clk_mid,sys_locked,av_locked;
// P077 (ledger B24/B25): AV PLL must not hold off APF boot or memory ready.
wire pll_locked=sys_locked;
spacegun_pocket_syspll syspll(.refclk(clk_74a),.rst(1'b0),.clk_sys(clk_sys),.clk_mem(clk_mem),.clk_cap(clk_cap),.clk_mid(clk_mid),.locked(sys_locked));
// Toki P024 target-qualified audio reference clock pair; exact game PLL separate.
mf_pllbase avpll(.refclk(clk_74a),.rst(1'b0),.outclk_0(audio_mclk),.outclk_1(video_rgb_clock_90),
 .outclk_2(),.outclk_3(),.outclk_4(),.locked(av_locked));
assign video_rgb_clock=audio_mclk;
wire reset_n,mem_ready,rom_drained,rom_error,game_reset,video_overflow;
wire nv_load,nv_read,nv_we,nv_busy,nv_dirty;
wire [6:0] nv_addr;
wire [7:0] nv_data,nv_q;
wire nv_load_ack,nv_load_ok,nv_read_ack,nv_read_ok,nv_pending,nv_slot_busy,nv_dirty_host,nv_rejected;
wire [31:0] nv_bridge_read;
(* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] boot_sync=0,done_sync=0,run_sync=0,pend_sync=0,game_running_sync=0;
`ifndef SYNTHESIS
(* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] overflow_sync=0;
`else
// Retired development-only status. Preserve the CSR's bit layout.
wire [1:0] overflow_sync=2'b00;
`endif
always @(posedge clk_74a)begin
 boot_sync<={boot_sync[0],mem_ready&&pll_locked};
 done_sync<={done_sync[0],rom_drained};
 game_running_sync<={game_running_sync[0],!game_reset&&pll_locked};
`ifndef SYNTHESIS
 overflow_sync<={overflow_sync[0],video_overflow};
`endif
end
always @(posedge clk_sys or negedge pll_locked)begin
 if(!pll_locked)begin run_sync<=0;pend_sync<=2'b11;end
 else begin run_sync<={run_sync[0],reset_n};pend_sync<={pend_sync[0],nv_pending};end
end
wire status_boot_done=boot_sync[1];
wire setup_ok=boot_sync[1]&&done_sync[1]&&!rom_error&&!nv_pending;
wire status_setup_done=setup_ok&&!reset_n,status_running=setup_ok&&reset_n&&game_running_sync[1];
wire [31:0] cmd_bridge_rd_data;
wire dataslot_requestread,dataslot_requestwrite,dataslot_allcomplete;
wire [15:0] dataslot_requestread_id,dataslot_requestwrite_id;
wire [31:0] dataslot_requestwrite_size;
reg rom_admitted=0;
wire rom_ok=dataslot_requestwrite&&dataslot_requestwrite_id==0&&status_boot_done&&!reset_n&&!rom_error&&!rom_admitted&&dataslot_requestwrite_size==32'h006c0000;
always @(posedge clk_74a)if(!pll_locked)rom_admitted<=0;else if(rom_ok)rom_admitted<=1;
wire dataslot_requestwrite_ack=(dataslot_requestwrite_id==1)?nv_load_ack:dataslot_requestwrite;
wire dataslot_requestwrite_ok=(dataslot_requestwrite_id==1)?nv_load_ok:rom_ok;
// Never arbitrate EEPROM reads into a live ROM stream. Reject early reads explicitly.
wire nv_read_allowed=setup_ok;
wire dataslot_requestread_ack=(dataslot_requestread_id==1&&nv_read_allowed)?nv_read_ack:dataslot_requestread;
wire dataslot_requestread_ok=(dataslot_requestread_id==1)&&nv_read_allowed&&nv_read_ok;
wire dataslot_update;wire [15:0] dataslot_update_id;wire [31:0] dataslot_update_size;
wire [31:0] rtc_epoch_seconds,rtc_date_bcd,rtc_time_bcd;wire rtc_valid;
wire savestate_start,savestate_load,osnotify_inmenu;
wire target_dataslot_ack,target_dataslot_done;wire [2:0] target_dataslot_err;
wire [31:0] datatable_q;
core_bridge_cmd icb(
 .clk(clk_74a),.reset_n(reset_n),.bridge_endian_little(bridge_endian_little),
 .bridge_addr(bridge_addr),.bridge_rd(bridge_rd),.bridge_rd_data(cmd_bridge_rd_data),.bridge_wr(bridge_wr),.bridge_wr_data(bridge_wr_data),
 .status_boot_done(status_boot_done),.status_setup_done(status_setup_done),.status_running(status_running),
 .dataslot_requestread(dataslot_requestread),.dataslot_requestread_id(dataslot_requestread_id),.dataslot_requestread_ack(dataslot_requestread_ack),.dataslot_requestread_ok(dataslot_requestread_ok),
 .dataslot_requestwrite(dataslot_requestwrite),.dataslot_requestwrite_id(dataslot_requestwrite_id),.dataslot_requestwrite_size(dataslot_requestwrite_size),.dataslot_requestwrite_ack(dataslot_requestwrite_ack),.dataslot_requestwrite_ok(dataslot_requestwrite_ok),
 .dataslot_update(dataslot_update),.dataslot_update_id(dataslot_update_id),.dataslot_update_size(dataslot_update_size),.dataslot_allcomplete(dataslot_allcomplete),
 .rtc_epoch_seconds(rtc_epoch_seconds),.rtc_date_bcd(rtc_date_bcd),.rtc_time_bcd(rtc_time_bcd),.rtc_valid(rtc_valid),.osnotify_inmenu(osnotify_inmenu),
 .savestate_supported(1'b0),.savestate_addr(32'd0),.savestate_size(32'd0),.savestate_maxloadsize(32'd0),
 .savestate_start(savestate_start),.savestate_start_ack(1'b0),.savestate_start_busy(1'b0),.savestate_start_ok(1'b0),.savestate_start_err(1'b1),
 .savestate_load(savestate_load),.savestate_load_ack(1'b0),.savestate_load_busy(1'b0),.savestate_load_ok(1'b0),.savestate_load_err(1'b1),
 .target_dataslot_read(1'b0),.target_dataslot_write(1'b0),.target_dataslot_getfile(1'b0),.target_dataslot_openfile(1'b0),
 .target_dataslot_ack(target_dataslot_ack),.target_dataslot_done(target_dataslot_done),.target_dataslot_err(target_dataslot_err),
 .target_dataslot_id(16'd0),.target_dataslot_slotoffset(32'd0),.target_dataslot_bridgeaddr(32'd0),.target_dataslot_length(32'd0),
 .target_buffer_param_struct(32'd0),.target_buffer_resp_struct(32'd0),
 .datatable_addr(10'd0),.datatable_wren(1'b0),.datatable_data(32'd0),.datatable_q(datatable_q));
spacegun_pocket_nvram_slot nvram(.host_clk(clk_74a),.clk_sys(clk_sys),.cold_reset(!pll_locked),.host_running(reset_n),.slot_ready(boot_sync[1]),
 .load_req(dataslot_requestwrite&&dataslot_requestwrite_id==1),.load_size(dataslot_requestwrite_size),.read_req(dataslot_requestread&&dataslot_requestread_id==1&&nv_read_allowed),
 .allcomplete(dataslot_allcomplete),.bridge_wr(bridge_wr),.bridge_rd(bridge_rd),.bridge_addr(bridge_addr),.bridge_data(bridge_wr_data),
 .load_ack(nv_load_ack),.load_ok(nv_load_ok),.read_ack(nv_read_ack),.read_ok(nv_read_ok),.bridge_read(nv_bridge_read),.busy(nv_slot_busy),
 .load_pending(nv_pending),.dirty_host(nv_dirty_host),.rejected(nv_rejected),
 .nv_load(nv_load),.nv_read(nv_read),.nv_we(nv_we),.nv_addr(nv_addr),.nv_data(nv_data),.nv_q(nv_q),.nv_busy(nv_busy),.nv_dirty(nv_dirty));
reg [7:0] dswa_host=8'hff,dswb_host=8'hff;
reg [1:0] speed_host=0,reticle_host=1;
reg service_host=0;
always @(posedge clk_74a)if(bridge_wr)case(bridge_addr)
 32'h11000000:if(bridge_wr_data<=255)dswa_host<=bridge_wr_data[7:0];
 32'h11000004:if(bridge_wr_data<=255)dswb_host<=bridge_wr_data[7:0];
 32'h11000008:if(bridge_wr_data<=3)speed_host<=bridge_wr_data[1:0];
 32'h1100000c:if(bridge_wr_data<=2)reticle_host<=bridge_wr_data[1:0];
 32'h11000010:if(bridge_wr_data<=1)service_host<=bridge_wr_data[0];
 default:;
endcase
// Bundled DIP/reticle transfer. Stable mailbox until synchronized acknowledgement.
reg [17:0] opt_hold=18'h3fffd,opt_sys=18'h3fffd;
reg opt_req=0,opt_ack=0;
(* preserve, altera_attribute="-name SYNCHRONIZER_IDENTIFICATION FORCED_IF_ASYNCHRONOUS" *) reg [1:0] opt_rsync=0,opt_async=0;
always @(posedge clk_74a)begin
 if(!pll_locked)begin opt_req<=0;opt_async<=0;end
 else begin opt_async<={opt_async[0],opt_ack};if(opt_async[1]==opt_req)begin opt_hold<={dswa_host,dswb_host,reticle_host};opt_req<=~opt_req;end end
end
always @(posedge clk_sys)begin
 if(!pll_locked)begin opt_ack<=0;opt_rsync<=0;opt_sys<=18'h3fffd;end
 else begin opt_rsync<={opt_rsync[0],opt_req};if(opt_rsync[1]!=opt_ack)begin opt_sys<=opt_hold;opt_ack<=opt_rsync[1];end end
end
always @* begin
 bridge_rd_data=0;
 case(bridge_addr[31:24])
 8'hf8:bridge_rd_data=cmd_bridge_rd_data;
 8'h12:bridge_rd_data=nv_bridge_read;
 8'h10:bridge_rd_data={25'd0,nv_rejected,nv_dirty_host,nv_slot_busy,overflow_sync[1],rom_error,done_sync[1],boot_sync[1]};
 8'h11:case(bridge_addr[7:0])
 8'h00:bridge_rd_data={24'd0,dswa_host};
 8'h04:bridge_rd_data={24'd0,dswb_host};
 8'h08:bridge_rd_data={30'd0,speed_host};
 8'h0c:bridge_rd_data={30'd0,reticle_host};
 8'h10:bridge_rd_data={31'd0,service_host};
 default:bridge_rd_data=0;
 endcase
 default:bridge_rd_data=0;
 endcase
end
// APF analog fields are unsigned. Explicit physical controller axis qualification pending.
wire analog1=(cont1_key[31:28]==2||cont1_key[31:28]==3);
wire analog2=(cont2_key[31:28]==2||cont2_key[31:28]==3);
wire recoil1,recoil2;
spacegun_pocket_runtime #(.USE_EXTERNAL_CPU_RAM(USE_EXTERNAL_CPU_RAM)) runtime(.host_clk(clk_74a),.clk_sys(clk_sys),.clk_mem(clk_mem),.clk_cap(clk_cap),.clk_mid(clk_mid),.video_clk(video_rgb_clock),.audio_mclk(audio_mclk),
 .platform_reset(1'b0),.pll_locked(pll_locked),.av_locked(av_locked),.soft_reset(!run_sync[1]||pend_sync[1]),
 .bridge_addr(bridge_addr),.bridge_data(bridge_wr_data),.rom_wr(bridge_wr&&rom_admitted),
 .rom_complete(dataslot_allcomplete&&rom_admitted),.cont1_key(cont1_key),.cont2_key(cont2_key),
 .service(service_host),.aim_speed(speed_host),
 .p1_analog_valid(analog1),.p2_analog_valid(analog2),
 .p1_analog_x(cont1_joy[7:0]),.p1_analog_y(cont1_joy[15:8]),.p2_analog_x(cont2_joy[7:0]),.p2_analog_y(cont2_joy[15:8]),
 .dswa(opt_sys[17:10]),.dswb(opt_sys[9:2]),.reticle_mode(opt_sys[1:0]),
 .nv_load(nv_load),.nv_read(nv_read),.nv_we(nv_we),.nv_addr(nv_addr),.nv_data(nv_data),.nv_q(nv_q),.nv_busy(nv_busy),.nv_dirty(nv_dirty),
 .rom_error(rom_error),.rom_drained(rom_drained),.mem_ready(mem_ready),.game_reset(game_reset),.video_overflow(video_overflow),
 .video_rgb(video_rgb),.video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs),
 .audio_lrck(audio_lrck),.audio_dac(audio_dac),.dram_a(dram_a),.dram_ba(dram_ba),.dram_dqm(dram_dqm),.dram_dq(dram_dq),
 .dram_clk(dram_clk),.dram_cke(dram_cke),.dram_ras_n(dram_ras_n),.dram_cas_n(dram_cas_n),.dram_we_n(dram_we_n),
  .recoil1(recoil1),.recoil2(recoil2),
 .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
 .ram_backend_drained(ram_backend_drained),.ram_same_lane_conflict(ram_same_lane_conflict),.ram_peak_writes(ram_peak_writes));
endmodule
`default_nettype wire
