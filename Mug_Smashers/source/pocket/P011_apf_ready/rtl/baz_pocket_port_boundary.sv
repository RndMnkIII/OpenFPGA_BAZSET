 // Existing B202 platform on Pocket logical boundaries. Physical APF pins,
 // clock generators, SDR I/O timing, PSRAM pins and SPI command module are external.
module baz_pocket_port_boundary #(
 parameter integer L0=524288,L2=32768,L3=2097152,L4=3145728,L5=262144,
 parameter integer BYTES=L0+L2+L3+L4+L5
)(
 input logic host_clk,sys_clk,mem_clk,capture_clk,read_clk,mclk,rst,clocks_ready,stage_ready,stage_fault,
 input logic host_run,slot_request,
 input logic [15:0] slot_id,
 input logic [31:0] slot_size,
 input logic asset_wr,all_complete,
 input logic [31:0] asset_addr,asset_data,
 input logic [31:0] key1,key2,
 input logic [7:0] sw1_n,sw2_n,
 input logic mute,diag_alt,
 output logic slot_ack,slot_ok,boot_done,setup_done,running,
 output logic [31:0] diagnostic_word,
 output wire [2:0] boot_debug,
 output wire [11:0] preload_detail_host,
 output logic stage_wr,stage_rd,
 output logic [23:0] stage_waddr,stage_raddr,
 output logic [31:0] stage_wdata,
 input logic stage_wack,stage_rack,
 input logic [31:0] stage_rdata,
 output logic sd_cke,sd_nras,sd_ncas,sd_nwe,
 output logic [12:0] sd_a,
 output logic [1:0] sd_ba,sd_dqm,
 output logic [15:0] dq_out,
 output logic dq_oe,
 input logic [15:0] dq_in,
 output logic [23:0] rgb,
 output logic video_de,video_hs,video_vs,video_skip,
 output logic audio_lrck,audio_dac
);
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] hr,sr;
 always_ff @(posedge host_clk or posedge rst)if(rst)hr<=3;else hr<={hr[0],1'b0};
 always_ff @(posedge sys_clk or posedge rst)if(rst)sr<=3;else sr<={sr[0],1'b0};
 wire host_rst=hr[1],sys_rst=sr[1];
 wire backend_operational,backend_fault,boot_fault,verified,replay_done,replay_fault;
 wire preload_ready;
 wire [11:0] preload_detail;
 baz_pocket_coherent #(.W(12)) preload_cdc(.src_clk(sys_clk),.dst_clk(host_clk),.rst,.src_data(preload_detail),.dst_data(preload_detail_host));
 wire admitted,asset_ready,ingress_fault,permit,lifecycle_fault;
 wire [24:0] accepted_bytes,retired_bytes;
 assign boot_debug={ram_sync[1],error_sync[1],lifecycle_fault};
 // Only sticky/single-bit status crosses directly. All payloads use handshakes.
 (* altera_attribute="-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] ram_sync,preload_sync,done_sync,verified_sync,error_sync,ready_sync,storage_error_sync,permit_sync;
 always_ff @(posedge host_clk)begin
  if(host_rst)begin ram_sync<=0;preload_sync<=0;done_sync<=0;verified_sync<=0;error_sync<=0;end
  else begin ram_sync<={ram_sync[0],backend_operational};preload_sync<={preload_sync[0],preload_ready};done_sync<={done_sync[0],replay_done};verified_sync<={verified_sync[0],verified};error_sync<={error_sync[0],(boot_fault||backend_fault||replay_fault)};end
 end
 always_ff @(posedge sys_clk)begin
  if(sys_rst)begin ready_sync<=0;storage_error_sync<=0;permit_sync<=0;end
  else begin ready_sync<={ready_sync[0],asset_ready};storage_error_sync<={storage_error_sync[0],(ingress_fault||stage_fault||lifecycle_fault)};permit_sync<={permit_sync[0],permit};end
 end
 baz_pocket_lifecycle #(.BYTES(BYTES)) lifecycle(.clk(host_clk),.reset(host_rst),.clocks_ready,.ram_ready(stage_ready&&ram_sync[1]&&preload_sync[1]),.host_run,.request(slot_request),.slot_id,.slot_size,.asset_ready,.replay_done(done_sync[1]),.verified(verified_sync[1]),.failed(ingress_fault||stage_fault||error_sync[1]),.ack(slot_ack),.ok(slot_ok),.admitted,.boot_done,.setup_done,.running,.run_permit(permit),.fault(lifecycle_fault));
 logic prev_complete;
 always_ff @(posedge host_clk)if(host_rst)prev_complete<=0;else prev_complete<=all_complete;
 baz_pocket_stage_ingress #(.BYTES(BYTES),.AW(6)) ingress(.clk(host_clk),.rst(host_rst),.admitted,.asset_wr,.all_complete(all_complete&&!prev_complete),.asset_addr,.asset_data,.wr_req(stage_wr),.wr_addr(stage_waddr),.wr_data(stage_wdata),.wr_ack(stage_wack),.image_ready(asset_ready),.fault(ingress_fault),.accepted_bytes,.retired_bytes);
 wire rd_req,rd_ack,host_download,host_wr,host_wait;
 wire [23:0] rd_addr;
 wire [31:0] rd_data;
 wire [15:0] host_index;
 wire [26:0] host_addr;
 wire [7:0] host_data;
 baz_pocket_read_cdc read_cdc(.src_clk(sys_clk),.dst_clk(host_clk),.rst,.src_req(rd_req),.src_addr(rd_addr),.src_ack(rd_ack),.src_data(rd_data),.dst_req(stage_rd),.dst_addr(stage_raddr),.dst_ack(stage_rack),.dst_data(stage_rdata));
 baz_pocket_staged_replay #(.L0(L0),.L2(L2),.L3(L3),.L4(L4),.L5(L5)) replay(.clk(sys_clk),.rst(sys_rst),.image_ready(ready_sync[1]),.storage_fault(storage_error_sync[1]),.boot_fault,.rd_req,.rd_addr,.rd_ack,.rd_data,.host_wait,.host_download,.host_wr,.host_index,.host_addr,.host_data,.replay_done,.fault(replay_fault));
 wire [7:0] p1_host,p2_host,p1,p2;
 wire [1:0] coin_host,coin;
 baz_pocket_arcade_pad pads(.key1,.key2,.p1(p1_host),.p2(p2_host),.coin(coin_host));
 baz_pocket_coherent #(.W(18)) pad_cdc(.src_clk(host_clk),.dst_clk(sys_clk),.rst,.src_data({p1_host,p2_host,coin_host}),.dst_data({p1,p2,coin}));
 wire sd_ncs,nras,ncas,nwe;
 wire native_ce,native_de,native_hs,native_vs;
 wire [23:0] native_rgb;
 wire signed [15:0] pcm_l,pcm_r;
 wire audio_sample_ce,sample_late,video_protocol_error,invalid_index;
 wire [31:0] underflow_count;
 wire [5:0] memory_invalid;
 wire [15:0] dip;
 baz_pocket_coherent #(.W(16)) dip_cdc(.src_clk(host_clk),.dst_clk(sys_clk),.rst,.src_data({sw1_n,sw2_n}),.dst_data(dip));
 mug_sdram_platform_pocket #(.LEN0(L0),.LEN2(L2),.LEN3(L3),.LEN4(L4),.LEN5(L5),.CONTINUOUS_RASTER(1),.CHECK_CLOCK_PLAN(1)) machine(
 .clk(sys_clk),.mem_clk,.capture_clk,.read_clk,.rst(sys_rst),.run_permit(permit_sync[1]),.backend_operational,.backend_fault,.preload_ready,.preload_detail,.host_download,.host_wr,.host_index,.host_addr,.host_data,.host_wait,.hps_wait(),.started(verified),.boot_fault,.p1,.p2,.sw1_n(dip[15:8]),.sw2_n(dip[7:0]),.coin,.mute,
 .sd_cke,.sd_ncs,.sd_nras(nras),.sd_ncas(ncas),.sd_nwe(nwe),.sd_a,.sd_ba,.sd_dqm,.dq_out,.dq_oe,.dq_in,
 .video_valid(native_ce),.video_active(native_de),.video_hsync(native_hs),.video_vsync(native_vs),.video_hblank(),.video_vblank(),.video_rgb(native_rgb),.audio_l(pcm_l),.audio_r(pcm_r),.audio_sample_ce,.underflow_count,.sample_late,.video_protocol_error,.invalid_index,.memory_invalid,.diag_pages());
 // Pocket has no CS pin. Translate deselected commands to NOP.
 assign {sd_nras,sd_ncas,sd_nwe}={nras,ncas,nwe};
 baz_pocket_video_event vid(.clk(sys_clk),.rst(sys_rst),.ce(native_ce),.native_de,.native_hs_n(native_hs),.native_vs_n(native_vs),.native_rgb,.de(video_de),.hs(video_hs),.vs(video_vs),.skip(video_skip),.rgb);
 baz_pocket_stereo audio(.sys_clk,.mclk,.rst,.pcm_l(pcm_l),.pcm_r(pcm_r),.lrck(audio_lrck),.dac(audio_dac));
 wire [5:0] host_milestones;
 baz_pocket_coherent #(.W(6)) diag_cdc(.src_clk(host_clk),.dst_clk(sys_clk),.rst,.src_data({host_run,setup_done,asset_ready,|accepted_bytes,admitted,boot_done}),.dst_data(host_milestones));
 logic prev_ack;
 always_ff @(posedge sys_clk)if(sys_rst)prev_ack<=0;else prev_ack<=rd_ack;
 bazset_pocket_diag_v1 diag(.sys_clk,.sys_reset(sys_rst),.host_clk,.host_reset(host_rst),
 .status_event({native_de&&(|native_rgb),audio_sample_ce,2'b00,rd_ack,rd_req,native_ce&&!native_vs,permit_sync[1]&&verified,host_milestones[5],host_milestones[4],verified,host_milestones[3],host_milestones[2],host_milestones[1],host_milestones[0],host_milestones[0]}),
 .progress_event({4'd0,|underflow_count,sample_late,video_protocol_error,native_vs}),
 .completion(rd_ack&&!prev_ack),.fault_valid(boot_fault||replay_fault||storage_error_sync[1]||invalid_index||(|memory_invalid)),.fault_detail({6'd0,boot_fault,replay_fault,storage_error_sync[1],invalid_index,memory_invalid}),.alt_page(diag_alt),.diagnostic_word);
endmodule



