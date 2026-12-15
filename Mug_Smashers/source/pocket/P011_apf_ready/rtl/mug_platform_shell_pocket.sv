// Asset-free board platform shell. Clocks, physical SDRAM, HPS adapter and
// manifest lengths are supplied by the enclosing platform, not inferred.
// Cold boot only; coherent external reset must cancel BOTH memory domains.
module mug_platform_shell_pocket #(
 parameter integer LEN0=0,LEN2=0,LEN3=0,LEN4=0,LEN5=0,
 parameter bit PAIRED_BG=1,RESPONSE_LATCH=1,
 parameter integer SYS_HZ=60000000,PIXEL_HZ=6288000,
 parameter bit CONTINUOUS_RASTER=0
)(
 input logic clk,mem_clk,rst,run_permit,
 input logic backend_operational,backend_ready,backend_idle,
 input wire preload_pass_sys,verify_pass_sys,integrity_fault_sys,
 output wire verify_request_sys,accepted_push,
 input logic host_download,host_wr,
 input logic [15:0] host_index,
 input logic [26:0] host_addr,
 input logic [7:0] host_data,
 output logic host_wait,hps_wait,started,boot_fault,
 input logic [7:0] p1,p2,sw1_n,sw2_n,
 input logic [1:0] coin,
 input logic mute,
 output logic b_req,b_write,
 output logic [22:0] b_word_addr,
 output logic [1:0] b_we,
 output logic [15:0] b_wdata,
 input logic b_ack,
 input logic [63:0] b_rdata,
 output logic video_valid,video_active,video_hsync,video_vsync,video_hblank,video_vblank,
 output logic [23:0] video_rgb,
 output logic signed [15:0] audio_l,audio_r,
 output logic audio_sample_ce,
 output logic [31:0] underflow_count,
 output logic sample_late,video_protocol_error,invalid_index,
 output logic [5:0] memory_invalid,
 output wire [4895:0] diag_pages
);
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] reset_sync,op_sync,idle_sync,fault_sync;
 wire sys_rst=reset_sync[1];
 logic backend_fault,src_transport_fault;
 always_ff @(posedge clk or posedge rst)
  if(rst)begin reset_sync<=3;op_sync<=0;idle_sync<=0;fault_sync<=0;end
  else begin
   reset_sync<={reset_sync[0],1'b0};
   op_sync<={op_sync[0],backend_operational};
   idle_sync<={idle_sync[0],backend_idle};
   fault_sync<={fault_sync[0],backend_fault};
  end
 logic begin_set,download,wr,loader_wait,loader_ready,loader_busy,loader_fault;
 logic game_reset,load_req,load_ack,mem_req,mem_write,mem_ack;
 logic [2:0] load_region;
 logic [26:0] load_offset;
 logic [7:0] load_data;
 logic [23:0] mem_addr;
 logic [1:0] mem_we;
 logic [15:0] mem_wdata,mem_rdata;
 wire healthy=op_sync[1]&&!fault_sync[1]&&!src_transport_fault;
 wire drained=idle_sync[1]&&!mem_req&&!mem_ack&&!load_req&&!load_ack;
 // hps_io forwards wait into sys_top's shared ACK path. Never hold it
 // during idle runtime or permanently after a fault. Only throttle a stream.
 assign hps_wait=!sys_rst&&!boot_fault&&(host_download||host_wr||loader_busy)&&host_wait;
 baz_integrity_cold_boot boot(.clk,.rst(sys_rst),.operational(healthy),.transport_idle(drained),
  .host_download,.host_wr,.loader_ready,.loader_busy,.loader_fault,.loader_wait,
  .preload_pass(preload_pass_sys),.verify_pass(verify_pass_sys),.integrity_fault(integrity_fault_sys),.verify_request(verify_request_sys),
  .begin_set,.download,.wr,.host_wait,.game_reset,.started,.fault(boot_fault));
 baz_indexed_loader #(.LEN0(LEN0),.LEN2(LEN2),.LEN3(LEN3),.LEN4(LEN4),.LEN5(LEN5)) loader(
  .clk,.rst(sys_rst),.begin_set,.download,.wr,.index(host_index),.addr(host_addr),.data(host_data),
  .host_wait(loader_wait),.ready(loader_ready),.busy(loader_busy),.fault(loader_fault),.complete(),.accepted_push,
  .req(load_req),.region(load_region),.offset(load_offset),.wdata(load_data),.ack(load_ack),.invalid(memory_invalid[5]));
 wire [815:0] diag_native_page;
 wire [11:0] diag_events; wire [23:0] diag_cpu_addr;wire diag_cpu_write,diag_cpu_rom;wire [15:0] diag_cpu_rdata,diag_cpu_wdata;wire diag_ext_commit;wire [15:0] diag_ext_consumer;
 logic raw_active,raw_valid;
 logic [23:0] raw_rgb;
 logic signed [15:0] raw_l,raw_r;
 wire visible=!sys_rst&&started&&!boot_fault&&healthy&&run_permit;
 assign video_active=CONTINUOUS_RASTER?raw_active:visible&&raw_active;
 assign video_valid=!sys_rst&&(CONTINUOUS_RASTER||started)&&raw_valid;
 assign video_rgb=visible?raw_rgb:24'd0;
 assign audio_l=visible?raw_l:16'sd0;
 assign audio_r=visible?raw_r:16'sd0;
 mug_hardware_system #(.PAIRED_BG(PAIRED_BG),.RESPONSE_LATCH(RESPONSE_LATCH),.SAMPLE_BYTES(LEN5),.SYS_HZ(SYS_HZ),.PIXEL_HZ(PIXEL_HZ),.CONTINUOUS_RASTER(CONTINUOUS_RASTER)) board(
  .clk,.rst(sys_rst),.game_reset(game_reset||!run_permit),.mute(mute||!visible),.p1,.p2,.sw1_n,.sw2_n,.coin,
  .load_req,.load_region,.load_offset,.load_data,.load_ack,
  .mem_req,.mem_write,.mem_addr,.mem_we,.mem_wdata,.mem_ack,.mem_rdata,
  .video_valid(raw_valid),.video_active(raw_active),.video_hsync,.video_vsync,.video_hblank,.video_vblank,.video_rgb(raw_rgb),
  .audio_l(raw_l),.audio_r(raw_r),.audio_sample_ce,.underflow_count,.sample_late,.video_protocol_error,.invalid_index,.memory_invalid,.diag_events,.diag_cpu_addr,.diag_cpu_write,.diag_cpu_rom,.diag_cpu_rdata,.diag_cpu_wdata,.diag_ext_commit,.diag_ext_consumer,.diag_native_page);
 baz_source_cache_transport #(.LINES(8192)) transport(
  .src_clk(clk),.dst_clk(mem_clk),.rst,.src_req(mem_req),.src_write(mem_write),
  .src_addr(mem_addr),.src_we(mem_we),.src_wdata(mem_wdata),.src_ack(mem_ack),.src_rdata(mem_rdata),
  .backend_ready(backend_ready&&backend_operational),.flush_src(1'b0),.backend_ready_src(),.backend_fault,.src_fault(src_transport_fault),
  .b_req,.b_write,.b_word_addr,.b_we,.b_wdata,.b_ack,.b_rdata);
 bazset_hw_diag diag(.clk,.rst(sys_rst),.host_download,.host_wr,.host_wait(hps_wait),.host_index,.host_addr,
  .started,.boot_fault,.backend_ready(healthy),.loader_ready,.loader_busy,.loader_fault,.game_reset,.load_ack,.load_req,.load_region,.mem_req,.mem_ack,.mem_write,.mem_addr,
  .events(diag_events),.cpu_addr(diag_cpu_addr),.cpu_write(diag_cpu_write),.cpu_rom(diag_cpu_rom),.cpu_rdata(diag_cpu_rdata),.cpu_wdata(diag_cpu_wdata),.cpu_commit(diag_ext_commit),.cpu_consumer(diag_ext_consumer),.video_valid(raw_valid),.video_active(raw_active),.video_rgb(raw_rgb),.underflow_count,.video_protocol_error,
  .audio_sample_ce,.audio_l(raw_l),.audio_r(raw_r),.sample_late,.memory_invalid,.invalid_index,.pages(diag_pages[4079:0]));
 assign diag_pages[4895:4080]=diag_native_page;
endmodule