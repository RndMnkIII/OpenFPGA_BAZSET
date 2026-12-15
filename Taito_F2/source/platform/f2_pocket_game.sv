// P002 source-bound integration candidate. APF, PLL, pad mapping and I2S
// are outside this module. No save-state commands exposed in this build.
// Original F2 game logic remains in the unchanged upstream tree.
module f2_pocket_game(
 input wire clk,memclk,reset,game_enable,
 input wire load_begin,load_end,byte_valid,input wire [7:0] byte_data,
 output wire begin_ready,byte_ready,run_ready,load_error,ddr_fault,
 output wire [7:0] game_mode,
 input wire [9:0] joystick_p1,joystick_p2,joystick_p3,joystick_p4,
 input wire [3:0] start,coin,
 input wire analog_inc,analog_abs,input wire [7:0] analog_p1,analog_p2,
 input wire [7:0] dswa,dswb,input wire dip_override,input wire [1:0] audio_filter_en,
 input wire sync_fix,pause,
 output wire ce_pixel,hsync,hblank,vsync,vblank,
 output wire [7:0] red,green,blue,output wire [15:0] audio_out,
 inout wire [15:0] SDRAM_DQ,output wire [12:0] SDRAM_A,
 output wire SDRAM_DQML,SDRAM_DQMH,output wire [1:0] SDRAM_BA,
 output wire SDRAM_nCS,SDRAM_nWE,SDRAM_nRAS,SDRAM_nCAS,SDRAM_CKE,SDRAM_CLK,
 output wire [16:0] sram_a,inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
 wire [7:0] mode,bram_data;
 assign game_mode=mode;
 `include "f2_dip_defaults.vh"
 wire [15:0] dips=default_dips(mode);
 wire [24:0] bram_addr;
 wire bram_wr,rom_ready,raw_run_ready;
 wire [16:0] sound_prog_addr;
 wire sound_prog_wr;
 wire [7:0] sound_prog_data,sound_prog_q;
 assign run_ready=raw_run_ready&&rom_ready;
 f2_sound_sram sound_sram(.clk(clk),.reset(reset),.write(sound_prog_wr),
 .address(sound_prog_addr),.data(sound_prog_data),.q(sound_prog_q),.ready(rom_ready),
 .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n));
 wire [26:0] ch1_addr,ch2_addr,cpu_addr,ch4_addr;
 wire cpu_rnw;wire [15:0] cpu_data;wire [1:0] cpu_be;
 wire ch1_req,ch2_req,cpu_req,ch4_req,ch1_ack,ch2_ack,cpu_ack,ch4_ack;
 wire [31:0] ch1_q;
 wire [15:0] ch2_q;
 wire [63:0] cpu_q,ch4_q;
 ddr_if ddr();
 F2 game(
 .clk(clk),.reset(reset||!run_ready||!game_enable),.game(system_consts::game_t'(mode)),
 .ce_pixel(ce_pixel),.hsync(hsync),.hblank(hblank),.vsync(vsync),.vblank(vblank),
 .red(red),.green(green),.blue(blue),
 .joystick_p1(joystick_p1),.joystick_p2(joystick_p2),.joystick_p3(joystick_p3),.joystick_p4(joystick_p4),
 .start(start),.coin(coin),.analog_inc(analog_inc),.analog_abs(analog_abs),.analog_p1(analog_p1),.analog_p2(analog_p2),
 .dswa(dip_override?dswa:dips[15:8]),.dswb(dip_override?dswb:dips[7:0]),
 .sdr_cpu_addr(cpu_addr),.sdr_cpu_q(cpu_q),.sdr_cpu_req(cpu_req),.sdr_cpu_ack(cpu_ack),
 .sdr_cpu_rnw(cpu_rnw),.sdr_cpu_data(cpu_data),.sdr_cpu_be(cpu_be),
 .sdr_scn0_addr(ch1_addr),.sdr_scn0_q(ch1_q),.sdr_scn0_req(ch1_req),.sdr_scn0_ack(ch1_ack),
 .sdr_audio_addr(ch2_addr),.sdr_audio_q(ch2_q),.sdr_audio_req(ch2_req),.sdr_audio_ack(ch2_ack),
 .sdr_scn_mux_addr(ch4_addr),.sdr_scn_mux_q(ch4_q),.sdr_scn_mux_req(ch4_req),.sdr_scn_mux_ack(ch4_ack),
 .ddr(ddr),.obj_debug_idx(13'h1fff),.audio_out(audio_out),.audio_filter_en(audio_filter_en),
 .ss_do_save(1'b0),.ss_do_restore(1'b0),.ss_index(2'b0),.ss_state_out(),
 .bram_addr(bram_addr[23:0]),.bram_data(bram_data),.bram_wr(bram_wr&&rom_ready),
 .sound_prog_addr(sound_prog_addr),.sound_prog_wr(sound_prog_wr),.sound_prog_data(sound_prog_data),.sound_prog_q(sound_prog_q),
 .sync_fix(sync_fix),.pause(pause));
 f2_memory_path_rw memory(
 .clk(clk),.memclk(memclk),.reset(reset),
 .load_begin(load_begin),.load_end(load_end),.byte_valid(byte_valid),.byte_data(byte_data),
 .begin_ready(begin_ready),.byte_ready(byte_ready),.run_ready(raw_run_ready),.load_error(load_error),.ddr_fault(ddr_fault),
 .game_mode(mode),.bram_wr(bram_wr),.bram_addr(bram_addr),.bram_data(bram_data),.bram_ready(rom_ready),
 .ch1_addr(ch1_addr),.ch2_addr(ch2_addr),.cpu_addr(cpu_addr),.ch4_addr(ch4_addr),
 .ch1_req(ch1_req),.ch2_req(ch2_req),.cpu_req(cpu_req),.ch4_req(ch4_req),
 .cpu_rnw(cpu_rnw),.cpu_data(cpu_data),.cpu_be(cpu_be),
 .ch1_ack(ch1_ack),.ch2_ack(ch2_ack),.cpu_ack(cpu_ack),.ch4_ack(ch4_ack),
 .ch1_q(ch1_q),.ch2_q(ch2_q),.cpu_q(cpu_q),.ch4_q(ch4_q),
 .ddr_addr(ddr.addr),.ddr_read(ddr.read),.ddr_write(ddr.write),
 .ddr_burstcnt(ddr.burstcnt),.ddr_byteenable(ddr.byteenable),.ddr_wdata(ddr.wdata),
 .ddr_busy(ddr.busy),.ddr_rdata_ready(ddr.rdata_ready),.ddr_rdata(ddr.rdata),
 .doRefresh(run_ready&&(hblank||vblank)),
 .SDRAM_DQ(SDRAM_DQ),.SDRAM_A(SDRAM_A),.SDRAM_DQML(SDRAM_DQML),.SDRAM_DQMH(SDRAM_DQMH),
 .SDRAM_BA(SDRAM_BA),.SDRAM_nCS(SDRAM_nCS),.SDRAM_nWE(SDRAM_nWE),.SDRAM_nRAS(SDRAM_nRAS),
 .SDRAM_nCAS(SDRAM_nCAS),.SDRAM_CKE(SDRAM_CKE),.SDRAM_CLK(SDRAM_CLK));
endmodule
