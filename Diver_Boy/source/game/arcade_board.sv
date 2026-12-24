// Hardware subsystem with external original-ROM download, sound and display.
// Raster geometry and output sync are provisional until measured PCB timing.
// No program, sound sample or image ROM contents included.
module arcade_board(
 input wire sys_clk,sys_reset,fast_clk,fast_reset,game_reset_request,fixed_60,
 input wire host_start,host_finish,host_valid,input wire[21:0]host_addr,input wire[15:0]host_data,input wire startup_hold,
 output wire host_ready,boot_active,boot_loaded,boot_error,ram_initialized,run_enabled,reload_rejected,
 input wire[15:0]controls,dips,coins,input wire pause_request,input wire [3:0] hpos,vpos,
 output wire ce_pixel,hsync,vsync,de,hblank,vblank_out,output wire [8:0] video_x,output wire [7:0] video_y,output wire[7:0]red,green,blue,
 output wire signed[15:0]audio_sample,output wire audio_valid,
 output wire line_underflow,audio_overrun,fast_fault,
 output wire[12:0]sdram_a,output wire[1:0]sdram_ba,sdram_dqm,
 output wire sdram_cke,sdram_cs_n,sdram_ras_n,sdram_cas_n,sdram_we_n,inout wire[15:0]sdram_dq
);
 wire mv,mw,mready,mp;wire[20:0]ma;wire[15:0]md;wire[63:0]mrd;wire mburst;wire[1:0]mb;
 arcade_board_logic logic_board(.sys_clk(sys_clk),.sys_reset(sys_reset),.game_reset_request(game_reset_request),.fixed_60(fixed_60),.game_reset_active(),.host_start(host_start),.host_finish(host_finish),.host_valid(host_valid),.host_addr(host_addr),.host_data(host_data),.startup_hold(startup_hold),
 .host_ready(host_ready),.boot_active(boot_active),.boot_loaded(boot_loaded),.boot_error(boot_error),.ram_initialized(ram_initialized),.run_enabled(run_enabled),.reload_rejected(reload_rejected),
 .controls(controls),.dips(dips),.coins(coins),.pause_request(pause_request),.hpos(hpos),.vpos(vpos),.ce_pixel(ce_pixel),.hsync(hsync),.vsync(vsync),.de(de),.hblank(hblank),.vblank_out(vblank_out),.video_x(video_x),.video_y(video_y),.red(red),.green(green),.blue(blue),
 .audio_sample(audio_sample),.audio_valid(audio_valid),.line_underflow(line_underflow),.audio_overrun(audio_overrun),
 .mburst(mburst),.mv(mv),.mw(mw),.ma(ma),.md(md),.mb(mb),.mready(mready),.mp(mp),.mrd(mrd));
 sdram_backend backend(.sys_clk(sys_clk),.sys_reset(sys_reset),.fast_clk(fast_clk),.fast_reset(fast_reset),.valid(mv),.burst4(mburst),.addr(ma),.write(mw),.wdata(md),.be(mb),.ready(mready),.reply(mp),.rdata(mrd),.fast_fault(fast_fault),
 .sdram_a(sdram_a),.sdram_ba(sdram_ba),.sdram_dqm(sdram_dqm),.sdram_cke(sdram_cke),.sdram_cs_n(sdram_cs_n),.sdram_ras_n(sdram_ras_n),.sdram_cas_n(sdram_cas_n),.sdram_we_n(sdram_we_n),.sdram_dq(sdram_dq));
endmodule
