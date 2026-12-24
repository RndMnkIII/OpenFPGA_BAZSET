// Joined 68000/Z80 memory fabric. External memory contract, no game data.
// Keep clock_reset separate from CPU reset so FX68K phases run during cold reset.
`ifndef D009_WAIT_RECOVERY_ENABLE
`define D009_WAIT_RECOVERY_ENABLE 0
`endif
module arcade_cpu_fabric #(parameter bit SOUND_ROM_CACHE=0, WAIT_CATCHUP=`D009_WAIT_RECOVERY_ENABLE)(
 input wire clk,clock_reset,cpu_reset,paused,fixed_60,
 input wire [15:0] controls,dips,coins,
 output wire [1:0] sample_bank,output wire sample_cmd_valid,output wire [7:0] sample_cmd,
 input wire [7:0] sample_status,
 output wire mem_valid,output wire [20:0] mem_word_addr,output wire mem_write,
 output wire [15:0] mem_data,output wire [1:0] mem_be,
 input wire mem_ready,mem_reply,input wire [15:0] mem_rdata,
 output wire [23:0] main_pc_bus,output wire [15:0] sound_pc_bus,output wire sound_halt_n,
 output wire [8:0] raster_x,output wire [7:0] raster_y,output wire raster_active,raster_vblank,raster_pixel_ce,raster_frame_start,adpcm_ce
);
 wire phi1 /* verilator public_flat */,phi2 /* verilator public_flat */,nom_phi1,nom_phi2,sound_ce,pixel_ce;
 wire catchup_phi1,catchup_phi2;
 wire main_wait_repeat /* verilator public_flat */, main_bus_pending /* verilator public_flat */,main_cpu_cycle;
 wire main_extra /* verilator public_flat */,main_lost /* verilator public_flat */;
 wire [4:0] main_debt /* verilator public_flat */;
 wire vblank_start,main_irq_ack; assign raster_pixel_ce=pixel_ce; assign raster_frame_start=vblank_start; wire [2:0] main_irq_level,main_irq_ack_level;
 board_clock_plan clocks(.clk(clk),.reset(clock_reset),.paused(paused&&!cpu_reset),.fixed_60(fixed_60),.ce_pixel(pixel_ce),.ce_main(),.ce_sound(sound_ce),.ce_adpcm(adpcm_ce),.ce_phi1(nom_phi1),.ce_phi2(nom_phi2));
 wire main_halt_n;
 wire mv,mw,mready,mreply;wire [23:0] ma;wire [15:0] mdata,mrd;wire [1:0] mbe;
 wire zv,zw,zready,zreply;wire [15:0] za;wire [7:0] zdata,zrd;wire irq_n;
 wire av,aw,ar,ap;wire [21:0] aa;wire [15:0] ad,ard;wire [1:0] abe;
 wire bv,bw,br,bp;wire [21:0] ba;wire [7:0] bd,brd;
 wire command_valid;wire [7:0] command_data;
 video_frame_position raster(.clk(clk),.reset(clock_reset),.ce_pixel(pixel_ce),.x(raster_x),.y(raster_y),.active_video(raster_active),.vblank(raster_vblank),.vblank_start(vblank_start));
 held_video_irq main_irq(.clk(clk),.reset(cpu_reset),.event_pulse(vblank_start),.ack(main_irq_ack),.ack_level(main_irq_ack_level),.irq_level(main_irq_level));
 // Disabled mode is an exact nominal-phase bypass; explicit opt-in only.
 assign phi1=WAIT_CATCHUP?catchup_phi1:nom_phi1;
 assign phi2=WAIT_CATCHUP?catchup_phi2:nom_phi2;
 wire main_external=(!mw&&ma<24'h040000)||ma[23:14]==10'h020||(mw&&ma[23:11]==13'h280);
 d009_wait_ce_scheduler main_catchup(.clk(clk),.clock_reset(clock_reset),.enable(WAIT_CATCHUP&&!cpu_reset&&!paused),
 .nominal_ce(nom_phi1||nom_phi2),.wait_repeat(main_wait_repeat),.external_cycle(main_cpu_cycle&&main_external),
 .bus_pending(main_bus_pending),.phi1(catchup_phi1),.phi2(catchup_phi2),.extra(main_extra),.lost_cycle(main_lost),.debt(main_debt));
 m68k_interrupt_port maincpu(.clk(clk),.reset(cpu_reset),.phi1(phi1),.phi2(phi2),.irq_level(main_irq_level),.irq_ack(main_irq_ack),.irq_ack_level(main_irq_ack_level),.req_valid(mv),.req_addr(ma),.req_write(mw),.req_wdata(mdata),.req_be(mbe),.req_ready(mready),.reply_valid(mreply),.reply_rdata(mrd),.cpu_addr(main_pc_bus),.cpu_cycle(main_cpu_cycle),.cpu_halted_n(main_halt_n),.wait_repeat(main_wait_repeat),.bus_pending(main_bus_pending),.diag_mug_cpu_ack(),.diag_mug_cpu_bus_data());
 z80_memory_port soundcpu(.clk(clk),.reset(cpu_reset),.ce(sound_ce),.irq_n(irq_n),.nmi_n(1'b1),.req_valid(zv),.req_addr(za),.req_write(zw),.req_wdata(zdata),.req_ready(zready),.reply_valid(zreply),.reply_rdata(zrd),.halt_n(sound_halt_n),.cpu_addr(sound_pc_bus),.mem_cycle(),.mem_write());
 arcade_main_target #(.HOLD_REQ_PAYLOAD(1),.LOCAL_WORK_RAM(1)) main_target(.clk(clk),.reset(cpu_reset),.cold_reset(clock_reset),.req_valid(mv),.req_addr(ma),.req_write(mw),.req_wdata(mdata),.req_be(mbe),.req_ready(mready),.reply_valid(mreply),.reply_data(mrd),
 .controls_in(controls),.dips_in(dips),.coins_in(coins),.sound_write(command_valid),.sound_data(command_data),.ext_valid(av),.ext_ready(ar),.ext_addr(aa),.ext_write(aw),.ext_wdata(ad),.ext_be(abe),.ext_reply(ap),.ext_rdata(ard));
 arcade_sound_target sound_target(.clk(clk),.reset(cpu_reset),.req_valid(zv),.req_addr(za),.req_write(zw),.req_wdata(zdata),.req_ready(zready),.reply_valid(zreply),.reply_data(zrd),.command_valid(command_valid),.command_data(command_data),.irq_n(irq_n),
 .sample_bank(sample_bank),.chip_write(sample_cmd_valid),.chip_wdata(sample_cmd),.chip_status(sample_status),
 .ext_valid(bv),.ext_ready(br),.ext_addr(ba),.ext_write(bw),.ext_wdata(bd),.ext_reply(bp),.ext_rdata(brd));
 shared_memory_arbiter #(.SOUND_ROM_CACHE(SOUND_ROM_CACHE)) arb(.clk(clk),.reset(cpu_reset),.a_valid(av),.a_addr(aa),.a_write(aw),.a_data(ad),.a_be(abe),.a_ready(ar),.a_reply(ap),.a_rdata(ard),
 .b_valid(bv),.b_addr(ba),.b_write(bw),.b_data(bd),.b_ready(br),.b_reply(bp),.b_rdata(brd),.mem_valid(mem_valid),.mem_word_addr(mem_word_addr),.mem_write(mem_write),.mem_data(mem_data),.mem_be(mem_be),.mem_ready(mem_ready),.mem_reply(mem_reply),.mem_rdata(mem_rdata));
endmodule
