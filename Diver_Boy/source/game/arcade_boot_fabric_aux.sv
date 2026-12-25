// Integrated boot, deterministic RAM clear, CPUs, and auxiliary R/O clients.
// Old D005 fabric remains unchanged for historical replay comparisons.
module arcade_boot_fabric_aux_c82(
 input wire clk,reset,startup_hold,game_reset_request,
 input wire paused,fixed_60,
 output wire game_reset_active,
 input wire host_start,host_finish,host_valid,input wire[21:0]host_addr,input wire[15:0]host_data,
 output wire host_ready,boot_active,boot_loaded,boot_error,ram_initialized,run_enabled,
 output reg reload_rejected,
 input wire[15:0]controls,dips,coins,
 output wire[1:0]sample_bank,output wire sample_cmd_valid,output wire[7:0]sample_cmd,input wire[7:0]sample_status,
 input wire video_valid,input wire[20:0]video_addr,output wire video_ready,video_reply,output wire[63:0]video_rdata,
 input wire audio_valid,input wire[21:0]audio_addr,output wire audio_ready,audio_reply,output wire[7:0]audio_rdata,
 output wire [8:0] raster_x,output wire [7:0] raster_y,output wire raster_active,raster_vblank,raster_pixel_ce,raster_frame_start,adpcm_ce,
 output wire snoop_write,output wire[20:0]snoop_addr,output wire[15:0]snoop_data,output wire[1:0]snoop_be,
 output wire mem_burst4,
 output wire mem_valid,output wire[20:0]mem_addr,output wire mem_write,output wire[15:0]mem_data,output wire[1:0]mem_be,
 input wire mem_ready,mem_reply,input wire[63:0]mem_rdata
);
 wire iv,ir,ip,zv,zr,zp;
 wire[20:0]ia,za;wire[15:0]id;wire[1:0]ib;
 wire bv,br,bp,rv,rw,rr,rp;wire[20:0]ba,ra;wire[15:0]bd,rd;wire[63:0]rrd;wire rburst;
 assign mem_burst4=run_enabled&&rburst;wire[1:0]bb,rb;
 wire cv,cw,cr,cp;wire[20:0]ca;wire[15:0]cd,crd;wire[1:0]cb;
 wire quiesce_runtime,drain_idle;
 wire cpu_reset=reset||!run_enabled||game_reset_active;
 game_reset_controller game_reset_control(.clk(clk),.cold_reset(reset),.boot_running(run_enabled),.request(game_reset_request),
  .mux_idle(drain_idle),.quiesce(quiesce_runtime),.game_reset(game_reset_active));
 always @(posedge clk)begin
  if(reset)reload_rejected<=0;
  else if((host_start&&(boot_loaded||run_enabled))||(startup_hold&&run_enabled))reload_rejected<=1;
 end
 rom_linear_ingress ingress(.clk(clk),.reset(reset),.start(host_start&&!boot_loaded&&!run_enabled),.finish(host_finish),
 .in_valid(host_valid),.in_addr(host_addr),.in_data(host_data),.in_ready(host_ready),.mem_valid(iv),.mem_word_addr(ia),.mem_data(id),.mem_be(ib),.mem_ready(ir),.mem_reply(ip),.active(boot_active),.loaded(boot_loaded),.error(boot_error));
 boot_ram_clear clear(.clk(clk),.reset(reset),.start(boot_loaded),.valid(zv),.addr(za),.ready(zr),.reply(zp),.done(ram_initialized));
 // Ingress asserts loaded only after all its memory responses have drained.
 assign bv=boot_loaded?zv:iv;
 assign ba=boot_loaded?za:ia;
 assign bd=boot_loaded?16'd0:id;
 assign bb=boot_loaded?2'b11:ib;
 assign ir=!boot_loaded&&br;assign ip=!boot_loaded&&bp;
 assign zr=boot_loaded&&br;assign zp=boot_loaded&&bp;
 memory_boot_switch sw(.clk(clk),.reset(reset),.boot_done(boot_loaded&&ram_initialized&&!startup_hold),
 .boot_valid(bv),.boot_addr(ba),.boot_data(bd),.boot_be(bb),.boot_ready(br),.boot_reply(bp),
 .run_valid(rv),.run_addr(ra),.run_write(rw),.run_data(rd),.run_be(rb),.run_ready(rr),.run_reply(rp),.run_rdata(rrd),
 .mem_valid(mem_valid),.mem_addr(mem_addr),.mem_write(mem_write),.mem_data(mem_data),.mem_be(mem_be),.mem_ready(mem_ready),.mem_reply(mem_reply),.mem_rdata(mem_rdata),.running(run_enabled));
 arcade_cpu_fabric #(.SOUND_ROM_CACHE(1),.WAIT_CATCHUP(1)) cpu(.clk(clk),.clock_reset(reset),.cpu_reset(cpu_reset),.paused(paused),.fixed_60(fixed_60),.controls(controls),.dips(dips),.coins(coins),
 .sample_bank(sample_bank),.sample_cmd_valid(sample_cmd_valid),.sample_cmd(sample_cmd),.sample_status(sample_status),
 .mem_valid(cv),.mem_word_addr(ca),.mem_write(cw),.mem_data(cd),.mem_be(cb),.mem_ready(cr),.mem_reply(cp),.mem_rdata(crd),.raster_x(raster_x),.raster_y(raster_y),.raster_active(raster_active),.raster_vblank(raster_vblank),.raster_pixel_ce(raster_pixel_ce),.raster_frame_start(raster_frame_start),.adpcm_ce(adpcm_ce));
 runtime_memory_mux mux(.clk(clk),.reset(cpu_reset),.quiesce(quiesce_runtime),.drain_idle(drain_idle),.cpu_valid(cv),.cpu_addr(ca),.cpu_write(cw),.cpu_data(cd),.cpu_be(cb),.cpu_ready(cr),.cpu_reply(cp),.cpu_rdata(crd),
 .video_valid(video_valid),.video_addr(video_addr),.video_ready(video_ready),.video_reply(video_reply),.video_rdata(video_rdata),
 .audio_valid(audio_valid),.audio_addr(audio_addr),.audio_ready(audio_ready),.audio_reply(audio_reply),.audio_rdata(audio_rdata),
 .mem_burst4(rburst),.mem_valid(rv),.mem_addr(ra),.mem_write(rw),.mem_data(rd),.mem_be(rb),.mem_ready(rr),.mem_reply(rp),.mem_rdata(rrd));
 // Shadow RAM observes accepted physical writes (including startup zeroes).
 assign snoop_write=mem_valid&&mem_ready&&mem_write;
 assign snoop_addr=mem_addr;assign snoop_data=mem_data;assign snoop_be=mem_be;
endmodule
