// Logical SDR pin boundary. This is not an emu top or a phase-qualified
// MiSTer I/O implementation. Enclosing platform supplies actual clocks.
module mug_sdram_platform_pocket #(
 parameter integer LEN0=0,LEN2=0,LEN3=0,LEN4=0,LEN5=0,
 parameter bit PAIRED_BG=1,RESPONSE_LATCH=1,
 parameter integer POWERUP=28000,CL=3,T_RCD=3,T_RAS=5,T_RP=3,T_RC=7,
 parameter integer T_WR=3,T_RTP=2,T_RFC=8,T_MRD=3,REFRESH_MAX=400,
 parameter bit SHORT_PRE=1,
 parameter integer SYS_HZ=62880000,PIXEL_HZ=6288000,MEM_HZ=62880000,
 parameter bit CHECK_CLOCK_PLAN=0,CONTINUOUS_RASTER=0
)(
 input logic clk,mem_clk,capture_clk,read_clk,rst,run_permit,
 output logic backend_operational,backend_fault,
 output wire preload_ready,
 output wire [11:0] preload_detail,
 input logic host_download,host_wr,
 input logic [15:0] host_index,
 input logic [26:0] host_addr,
 input logic [7:0] host_data,
 output logic host_wait,hps_wait,started,boot_fault,
 input logic [7:0] p1,p2,sw1_n,sw2_n,
 input logic [1:0] coin,
 input logic mute,
 output logic sd_cke,sd_ncs,sd_nras,sd_ncas,sd_nwe,
 output logic [12:0] sd_a,
 output logic [1:0] sd_ba,sd_dqm,
 output logic [15:0] dq_out,
 output logic dq_oe,
 input logic [15:0] dq_in,
 output logic video_valid,video_active,video_hsync,video_vsync,video_hblank,video_vblank,
 output logic [23:0] video_rgb,
 output logic signed [15:0] audio_l,audio_r,
 output logic audio_sample_ce,
 output logic [31:0] underflow_count,
 output logic sample_late,video_protocol_error,invalid_index,
 output logic [5:0] memory_invalid,
 output wire [5711:0] diag_pages
);
 wire capture_early;
 assign preload_ready=preload_pass_sys;
 // Existing atomic memory-domain diagnostic snapshot, stable after failure.
 wire [33:0] bist_row=diag_pages[4896+2*34+:34];
 wire [33:0] owner_row=diag_pages[4896+21*34+:34];
 assign preload_detail={owner_row[3:0],bist_row[3:0],bist_row[32],integrity_fault_sys,preload_pass_sys,owner_row[32]};
 wire backend_ready,backend_idle,b_req,b_write,b_ack;
 wire preload_pass_sys,verify_pass_sys,integrity_fault_sys,verify_request_sys,accepted_push;
 wire physical_req,physical_write,physical_ready,physical_ack;
 wire [22:0] physical_addr;wire [1:0] physical_we;wire [15:0] physical_wdata;wire [63:0] physical_rdata;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] sys_reset_sync;
 always_ff @(posedge clk or posedge rst)
  if(rst)sys_reset_sync<=3;else sys_reset_sync<={sys_reset_sync[0],1'b0};
 logic [22:0] b_word_addr;
 logic [1:0] b_we;
 logic [15:0] b_wdata;
 logic [63:0] b_rdata;
 (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION \"FORCED IF ASYNCHRONOUS\"" *) logic [1:0] mem_reset_sync;
 always_ff @(posedge mem_clk or posedge rst)
  if(rst)mem_reset_sync<=3;else mem_reset_sync<={mem_reset_sync[0],1'b0};
 mug_platform_shell_pocket #(.LEN0(LEN0),.LEN2(LEN2),.LEN3(LEN3),.LEN4(LEN4),.LEN5(LEN5),
  .PAIRED_BG(PAIRED_BG),.RESPONSE_LATCH(RESPONSE_LATCH),.SYS_HZ(SYS_HZ),.PIXEL_HZ(PIXEL_HZ),.CONTINUOUS_RASTER(CONTINUOUS_RASTER)) platform(
  .clk,.mem_clk,.rst,.run_permit,.backend_operational,.backend_ready,.backend_idle,
  .preload_pass_sys,.verify_pass_sys,.integrity_fault_sys,.verify_request_sys,.accepted_push,
  .host_download,.host_wr,.host_index,.host_addr,.host_data,.host_wait,.hps_wait,.started,.boot_fault,
  .p1,.p2,.sw1_n,.sw2_n,.coin,.mute,.b_req,.b_write,.b_word_addr,.b_we,.b_wdata,.b_ack,.b_rdata,
  .video_valid,.video_active,.video_hsync,.video_vsync,.video_hblank,.video_vblank,.video_rgb,.audio_l,.audio_r,.audio_sample_ce,
  .underflow_count,.sample_late,.video_protocol_error,.invalid_index,.memory_invalid,.diag_pages(diag_pages[4895:0]));
 b176_integrity_attach #(.LEN_BYTES(LEN0),.BLOCK_WORDS(512),.TARGET_INDEX(0),.WORD0_LOW(0),.RETRY_APERTURE(1)) integrity(
 .clk,.mem_clk,.rst,.sys_rst(sys_reset_sync[1]),.mem_rst(mem_reset_sync[1]),.accepted(accepted_push),.host_index,.host_addr,.host_data,
 .verify_request_sys,.preload_pass_sys,.verify_pass_sys,.integrity_fault_sys,
 .normal_ready(backend_ready),.normal_ack(b_ack),.normal_rdata(b_rdata),
 .normal_req(b_req),.normal_write(b_write),.normal_addr(b_word_addr),.normal_we(b_we),.normal_wdata(b_wdata),
 .physical_operational(backend_operational),.physical_idle(backend_idle),.physical_fault(backend_fault),
 .physical_ready,.physical_ack,.physical_rdata,.physical_req,.physical_write,.physical_addr,.physical_we,.physical_wdata,
 .capture_early,.integrity_page(diag_pages[5711:4896]));
 baz_sdr_closed_pocket #(.ROW_BITS(12),.COL_BITS(9),.POWERUP(POWERUP),.CL(CL),.T_RCD(T_RCD),
  .T_RAS(T_RAS),.T_RP(T_RP),.T_RC(T_RC),.T_WR(T_WR),.T_RTP(T_RTP),.T_RFC(T_RFC),.T_MRD(T_MRD),
  .REFRESH_MAX(REFRESH_MAX),.SHORT_PRE(SHORT_PRE),.REGISTERED_LAUNCH(1),.AUTO_APERTURE(1),.EARLY_ACK(1)) mem(
  .clk(mem_clk),.capture_clk,.read_clk,.rst(mem_reset_sync[1]),.capture_early,.b_req(physical_req),.b_write(physical_write),.b_word_addr(physical_addr),.b_we(physical_we),.b_wdata(physical_wdata),.b_ready(physical_ready),
  .b_ack(physical_ack),.b_rdata(physical_rdata),.operational(backend_operational),.idle(backend_idle),.fault(backend_fault),
  .sd_cke,.sd_ncs,.sd_nras,.sd_ncas,.sd_nwe,.sd_a,.sd_ba,.sd_dqm,.dq_out,.dq_oe,.dq_in);
 // Elaboration arithmetic only. PLL frequency and physical clocks must match.
 initial if(CHECK_CLOCK_PLAN)begin
  if(SYS_HZ<24000000||PIXEL_HZ<=0||MEM_HZ<=0)$fatal(1,"invalid platform rate");
  else if(SYS_HZ%PIXEL_HZ!=0||SYS_HZ/PIXEL_HZ<4||(MEM_HZ%SYS_HZ!=0 && SYS_HZ%MEM_HZ!=0))
   $fatal(1,"clock plan violates integer ratio rule");
 end
endmodule
