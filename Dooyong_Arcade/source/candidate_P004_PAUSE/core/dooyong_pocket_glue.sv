// Dooyong Pocket platform adapter; upstream Dooyong GPL-3.0-or-later.
// Preserve upstream system/graphics clocks and memory map until parity qualification.
module dooyong_pocket_glue (
 input wire host_clk,audio_ref_clk,host_reset_n,input wire [31:0] bridge_addr,bridge_data,input wire bridge_wr,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output wire slot_ack,slot_ok,input wire allcomplete,
 input wire [31:0] pad1,pad2,input wire in_menu,
 output wire boot_done,setup_done,error,
 output reg [23:0] video_rgb=0,output wire video_rgb_clock,video_rgb_clock_90,
 output reg video_de=0,video_skip=0,video_hs=0,video_vs=0,
 output wire audio_mclk,audio_lrck,audio_dac,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,inout wire [15:0] dram_dq,
 output wire [1:0] dram_dqm,output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n,
 output wire [16:0] sram_a,inout wire [15:0] sram_dq,
    output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n
);
wire [1:0] sysclks,vclks;
wire lock_sys,lock_vid,lock_audio;
altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(2),
 .output_clock_frequency0("96.000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("96.000 MHz"),.phase_shift1("-2604 ps"),.duty_cycle1(50),
 .pll_type("General"),.pll_subtype("General"))
 game_pll(.refclk(host_clk),.rst(1'b0),.outclk(sysclks),.locked(lock_sys),.fboutclk(),.fbclk(1'b0));
altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(2),
 .output_clock_frequency0("48.000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("48.000 MHz"),.phase_shift1("5208 ps"),.duty_cycle1(50),
 .pll_type("General"),.pll_subtype("General"))
 video_pll(.refclk(host_clk),.rst(1'b0),.outclk(vclks),.locked(lock_vid),.fboutclk(),.fbclk(1'b0));
altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),.output_clock_frequency0("12.288 MHz"),
 .phase_shift0("0 ps"),.duty_cycle0(50),.pll_type("General"),.pll_subtype("General"))
 audio_pll(.refclk(audio_ref_clk),.rst(1'b0),.outclk(audio_mclk),.locked(lock_audio),.fboutclk(),.fbclk(1'b0));

wire clk_sys=sysclks[0],clk_vid=vclks[0];
assign dram_clk=sysclks[1];
assign video_rgb_clock=vclks[0]; assign video_rgb_clock_90=vclks[1];
wire mem_ready, load_idle, dl_wait;
wire locked=lock_sys&&lock_vid&&lock_audio;
(* async_reg="true" *) reg [1:0] host_lock=0;
always @(posedge host_clk or negedge locked) if(!locked) host_lock<=0; else host_lock<={host_lock[0],mem_ready};
assign boot_done=host_lock[1];
wire begin_image,end_image,byte_valid,byte_ready,running;
wire [7:0] byte_data;
reg image_complete=0, image_error=0;
localparam [24:0] IMAGE_SIZE=25'h740004;
m62_apf_stream #(.WORDS(32'h740004/4),.AB(10)) stream(
 .host_clk(host_clk),.board_clk(clk_sys),.reset_n(boot_done),.host_reset_n(host_reset_n),
 .slot_req(slot_req),.slot_id(slot_id),.slot_size(slot_size),.slot_ack(slot_ack),.slot_ok(slot_ok),
 .allcomplete(allcomplete),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
 .begin_image(begin_image),.end_image(end_image),.byte_valid(byte_valid),.byte_ready(byte_ready),.byte_data(byte_data),
 .image_complete(image_complete),.image_error(image_error),.sink_idle(load_idle),.setup_done(setup_done),.running(running),.error(error));
reg [24:0] dl_addr=0;
wire dl_we=byte_valid&&byte_ready;
wire header=dl_addr<4;
wire [15:0] dl_index=dl_addr==0?16'd1:header?16'd254:16'd0;
wire [26:0] ioctl_addr=dl_addr==0?27'd0:header?{2'b00,dl_addr}-27'd1:{2'b00,dl_addr}-27'd4;
assign byte_ready=mem_ready&&!dl_wait;
always @(posedge clk_sys) begin
 if(begin_image)begin dl_addr<=0;image_complete<=0;image_error<=0;end
 else if(dl_we)begin
  dl_addr<=dl_addr+1'b1;
  if(dl_addr==0&&byte_data>9)image_error<=1;
  if(dl_addr==3&&byte_data!=0)image_error<=1;
 end
 if(end_image)begin image_complete<=dl_addr==IMAGE_SIZE; if(dl_addr!=IMAGE_SIZE)image_error<=1;end
end
wire [33:0] controls;
m62_pocket_mailbox #(.W(34)) pad_mail(.src_clk(host_clk),.dst_clk(clk_sys),.reset(!boot_done),
 .src_data({running,in_menu,pad2[15:0],pad1[15:0]}),.dst_data(controls));
wire run_sys=controls[33];
wire pause_active;
dy_pause pause_ctrl(.clk(clk_sys),.running(run_sys),.menu(controls[32]),.button(controls[9]|controls[25]),.paused(pause_active));
wire [15:0] p1=controls[15:0],p2=controls[31:16];
wire [3:0] game;
wire b3_on=(game==5)||(game>=7);
wire [7:0] in1=~{1'b0,b3_on&p1[6],p1[5],p1[4],p1[0],p1[1],p1[2],p1[3]};
wire [7:0] in2=~{1'b0,b3_on&p2[6],p2[5],p2[4],p2[0],p2[1],p2[2],p2[3]};
wire [7:0] sys=~{3'b000,p1[8]|p2[8],p2[15],p2[14],p1[15],p1[14]};
wire [7:0] r,g,b;
wire hs,vs,de,ce_pix;
wire signed [15:0] snd;
wire dram_ncs_unused;
dy_board board(
 .clk(clk_sys),.i_sdram_rst_n(lock_sys),.i_reset(!run_sys),.i_pause(pause_active),
 .i_ioctl_download(!image_complete),.i_ioctl_wr(dl_we&&dl_addr!=3),
 .i_ioctl_addr(ioctl_addr),.i_ioctl_dout(byte_data),.i_ioctl_index(dl_index),
 .o_ioctl_wait(dl_wait),.o_mem_ready(mem_ready),.o_load_idle(load_idle),
 .i_p1(in1),.i_p2(in2),.i_system(sys),.i_crt_h(4'd0),.i_crt_v(3'd0),.i_osd_flip(1'b0),
 .o_r(r),.o_g(g),.o_b(b),.o_hblank(),.o_vblank(),.o_hs(hs),.o_vs(vs),.o_de(de),
 .o_ce_pix(ce_pix),.o_audio(snd),.o_game(game),.o_pen(),.o_vbl_irq(),.o_dbg_overruns(),.o_dbg_maxcyc(),
 .SDRAM_A(dram_a),.SDRAM_BA(dram_ba),.SDRAM_DQ(dram_dq),.SDRAM_DQML(dram_dqm[0]),.SDRAM_DQMH(dram_dqm[1]),
 .SDRAM_nCS(dram_ncs_unused),.SDRAM_nRAS(dram_ras_n),.SDRAM_nCAS(dram_cas_n),.SDRAM_nWE(dram_we_n),.SDRAM_CKE(dram_cke),.sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n));
// Synchronous source pixel event crosses between phase-related generated clocks as a held bundle.
// Timing, alignment and rotation require simulation/STA qualification.
reg [26:0] pix_hold=0;
reg pixel_toggle=0;
always @(posedge clk_sys)if(ce_pix)begin pix_hold<={hs,vs,de,r,g,b};pixel_toggle<=~pixel_toggle;end
reg [1:0] pix_sync=0;reg pix_seen=0;
wire [1:0] rot_sys=(game==5||game==6)?2'd2:(game==9)?2'd0:2'd1;
wire [1:0] rot_vid;
m62_pocket_mailbox #(.W(2)) rot_mail(.src_clk(clk_sys),.dst_clk(clk_vid),.reset(!boot_done),.src_data(rot_sys),.dst_data(rot_vid));
reg hs_d=0,vs_d=0;reg [1:0] hs_after_vs=0;
always @(posedge clk_vid)begin
 pix_sync<={pix_sync[0],pixel_toggle};
 video_hs<=0;video_vs<=0;
 if(!locked)begin video_rgb<=0;video_de<=0;video_skip<=0;hs_d<=0;vs_d<=0;hs_after_vs<=0;pix_seen<=pix_sync[1];end
 else begin
  if(hs_after_vs!=0)begin hs_after_vs<=hs_after_vs-1'b1;if(hs_after_vs==1)video_hs<=1;end
  if(pix_sync[1]!=pix_seen)begin
   pix_seen<=pix_sync[1];hs_d<=pix_hold[26];vs_d<=pix_hold[25];
   video_vs<=pix_hold[25]&&!vs_d;
   if(pix_hold[26]&&!hs_d)begin if(pix_hold[25]&&!vs_d)hs_after_vs<=3;else video_hs<=1;end
   video_skip<=0;
   if(pix_hold[24])begin video_de<=1;video_rgb<=pix_hold[23:0];end
   else begin video_rgb<=video_de?{9'd0,rot_vid,13'd0}:24'd0;video_de<=0;end
  end else begin video_skip<=video_de;if(!video_de)video_rgb<=0;end
 end
end
reg [31:0] audio_hold=0;
always @(posedge clk_sys)if(!run_sys||pause_active)audio_hold<=0;else audio_hold<={snd,snd};
wire [31:0] stereo;
m62_pocket_mailbox #(.W(32)) audio_mail(.src_clk(clk_sys),.dst_clk(audio_mclk),.reset(!boot_done),.src_data(audio_hold),.dst_data(stereo));
reg [7:0] count=0;
reg [31:0] sample=0;
reg lrck=1,dac=0;
wire [4:0] bitnum=count[6:2];
always @(negedge audio_mclk)begin
 if(!lock_audio)begin count<=0;sample<=0;lrck<=1;dac<=0;end
 else begin count<=count+1'b1;
  if(count[1:0]==2'b11)begin
   lrck<=count[7];if(count==8'd3)sample<=stereo;
   if(bitnum>=1&&bitnum<=16)dac<=count[7]?sample[16-bitnum]:sample[32-bitnum];else dac<=0;
  end
 end
end
assign audio_lrck=lrck;assign audio_dac=dac;
endmodule
