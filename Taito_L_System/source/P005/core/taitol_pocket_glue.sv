// Pocket platform adapter; based on upstream TaitoL.sv (GPL-3.0).
// Preserve upstream system/graphics clocks and memory map until parity qualification.
module taitol_pocket_glue (
 input wire host_clk,audio_ref_clk,host_reset_n,input wire [31:0] bridge_addr,bridge_data,input wire bridge_wr,
 input wire slot_req,input wire [15:0] slot_id,input wire [31:0] slot_size,
 output wire slot_ack,slot_ok,input wire allcomplete,
 input wire [31:0] pad1,pad2,input wire in_menu,
 output wire boot_done,setup_done,error,
 output reg [23:0] video_rgb=0,output wire video_rgb_clock,video_rgb_clock_90,
 output reg video_de=0,video_skip=0,video_hs=0,video_vs=0,
 output wire audio_mclk,audio_lrck,audio_dac,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,inout wire [15:0] dram_dq,
 output wire [1:0] dram_dqm,output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n
);
wire [1:0] sysclks,vclks;
wire lock_sys,lock_vid,lock_audio;
altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(2),
 .output_clock_frequency0("96.000 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("48.000 MHz"),.phase_shift1("0 ps"),.duty_cycle1(50),
 .pll_type("General"),.pll_subtype("General"))
 game_pll(.refclk(host_clk),.rst(1'b0),.outclk(sysclks),.locked(lock_sys),.fboutclk(),.fbclk(1'b0));
altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(2),
 .output_clock_frequency0("26.66112 MHz"),.phase_shift0("0 ps"),.duty_cycle0(50),
 .output_clock_frequency1("26.66112 MHz"),.phase_shift1("9377 ps"),.duty_cycle1(50),
 .pll_type("General"),.pll_subtype("General"))
 video_pll(.refclk(host_clk),.rst(1'b0),.outclk(vclks),.locked(lock_vid),.fboutclk(),.fbclk(1'b0));
altera_pll #(.fractional_vco_multiplier("true"),.reference_clock_frequency("74.25 MHz"),
 .operation_mode("normal"),.number_of_clocks(1),.output_clock_frequency0("12.288 MHz"),
 .phase_shift0("0 ps"),.duty_cycle0(50),.pll_type("General"),.pll_subtype("General"))
 audio_pll(.refclk(audio_ref_clk),.rst(1'b0),.outclk(audio_mclk),.locked(lock_audio),.fboutclk(),.fbclk(1'b0));
wire clk_sys=sysclks[0],clk_sdram=sysclks[0],clk_ym=sysclks[1],clk_vid=vclks[0];
assign video_rgb_clock=vclks[0]; assign video_rgb_clock_90=vclks[1];
wire locked=lock_sys&&lock_vid&&lock_audio;
wire mem_init=!lock_sys,mem_ready,dram_ncs_unused;
(* async_reg="true" *) reg [1:0] host_lock=0;
always @(posedge host_clk or negedge locked) if(!locked)host_lock<=0;else host_lock<={host_lock[0],mem_ready};
assign boot_done=host_lock[1];
wire begin_image,end_image,byte_valid,byte_ready,running;
wire [7:0] byte_data;
reg image_complete=0;
wire dl_wait;
m62_apf_stream #(.WORDS(32'h3A0830/4),.AB(8)) stream(
 .host_clk(host_clk),.board_clk(clk_sys),.reset_n(boot_done),.host_reset_n(host_reset_n),
 .slot_req(slot_req),.slot_id(slot_id),.slot_size(slot_size),.slot_ack(slot_ack),.slot_ok(slot_ok),
 .allcomplete(allcomplete),.bridge_wr(bridge_wr),.bridge_addr(bridge_addr),.bridge_data(bridge_data),
 .begin_image(begin_image),.end_image(end_image),.byte_valid(byte_valid),.byte_ready(byte_ready),.byte_data(byte_data),
 .image_complete(image_complete),.image_error(1'b0),.sink_idle(!dl_busy),.setup_done(setup_done),.running(running),.error(error));
reg [24:0] dl_addr=0;
wire dl_we=byte_valid&&byte_ready;
wire [7:0] dl_data=byte_data;
assign byte_ready=mem_ready&&!dl_wait;
reg [7:0] sw[0:1];
initial begin sw[0]=8'hff;sw[1]=8'hff;end
always @(posedge clk_sys) begin
 if(begin_image)begin dl_addr<=0;image_complete<=0;end
 else if(dl_we)begin
  dl_addr<=dl_addr+1'b1;
  if(dl_addr==25'h3a082b)sw[0]<=byte_data;
  if(dl_addr==25'h3a082c)sw[1]<=byte_data;
 end
 if(end_image)image_complete<=1;
end
wire [33:0] controls;
m62_pocket_mailbox #(.W(34)) pad_mail(.src_clk(host_clk),.dst_clk(clk_sys),.reset(!boot_done),
 .src_data({running,in_menu,pad2[15:0],pad1[15:0]}),.dst_data(controls));
wire run_sys=controls[33];
wire pause_raw;
reg pause_active=0;
always @(posedge clk_sys) pause_active <= pause_raw;
taitol_pause pause_ctrl(.clk(clk_sys),.running(run_sys),.menu(controls[32]),.button(controls[9]),.paused(pause_raw));
wire [15:0] p1=pause_active?16'd0:controls[15:0],p2=pause_active?16'd0:controls[31:16];
reg [31:0] sig;
always @* begin
 sig=0;
 sig[1]=p1[0];sig[2]=p1[1];sig[3]=p1[2];sig[4]=p1[3];sig[5]=p1[4];sig[6]=p1[5];
 sig[8]=p2[0];sig[9]=p2[1];sig[10]=p2[2];sig[11]=p2[3];sig[12]=p2[4];sig[13]=p2[5];
 sig[15]=p1[14];sig[16]=p2[14];sig[17]=p1[15];sig[18]=p2[15]|p1[6];sig[19]=p1[8];
end
wire [119:0] cfg_in_id;wire [23:0] cfg_in_idle;
wire [7:0] in0,in1,in2;
taitol_ctrl u_ctrl(.id_flat(cfg_in_id),.idle(cfg_in_idle),.sig(sig),.in0(in0),.in1(in1),.in2(in2));
reg tb_add_x=0,tb_add_y=0;reg signed [8:0] tb_dx=0,tb_dy=0;reg [16:0] tb_tick=0;
always @(posedge clk_sys)begin
 tb_add_x<=0;tb_add_y<=0;
 tb_tick<=tb_tick==17'd79999 ? 0:tb_tick+1'b1;
 if(tb_tick==0)begin
  if(p1[0]^p1[1])begin tb_add_x<=1;tb_dx<=p1[0]?9'sd1:-9'sd1;end
  if(p1[2]^p1[3])begin tb_add_y<=1;tb_dy<=p1[3]?9'sd1:-9'sd1;end
 end
end
reg mc_rst=1;
always @(posedge clk_sys)mc_rst<=!run_sys||!mem_ready;
(* async_reg="true" *) reg [1:0] vid_reset=2'b11;
always @(posedge clk_vid)vid_reset<={vid_reset[0],mc_rst};
wire vid_rst=vid_reset[1];
wire        p_req, g0_req, g1_req, gs_req, s_req, a_req, m_req;
wire [18:4] m_addr;
wire        m_wr, m_done;
wire  [2:0] m_idx;
wire [15:0] m_data;
wire [19:4] p_addr;
wire [16:4] s_addr;
wire [15:4] a_addr;
wire        s_wr, a_wr, s_done, a_done;
wire  [2:0] s_idx, a_idx;
wire [15:0] s_data, a_data;
wire [24:1] g0_addr, g1_addr, gs_addr;
wire        p_wr, g0_wr, g1_wr, gs_wr, p_done, g0_done, g1_done, gs_done;
wire  [2:0] p_idx;
wire  [1:0] g0_idx, g1_idx, gs_idx;
wire [15:0] p_data, g0_data, g1_data, gs_data;
wire        dl_busy;
wire  [3:0] cfg_board;

wire [15:0] cfg_n8;
wire [17:0] cfg_pmask;
wire [19:0] cfg_rmask;
wire  [1:0] cfg_rot;
wire  [7:0] cfg_flags;
wire        mcu_we;
wire [10:0] mcu_waddr;
wire  [7:0] mcu_wdata;
wire        sub_we;
wire [15:0] sub_waddr;
wire  [7:0] sub_wdata;

taitol_mem u_mem
(
	.clk(clk_sys), .clk_sdram(clk_sdram), .init(mem_init), .rd_late(1'b1), .ready(mem_ready),
	.dl_we(dl_we), .dl_addr(dl_addr), .dl_data(dl_data), .dl_wait(dl_wait), .dl_busy(dl_busy),
	.cfg_board(cfg_board), .cfg_n8(cfg_n8), .cfg_pmask(cfg_pmask), .cfg_rmask(cfg_rmask), .cfg_rot(cfg_rot), .cfg_flags(cfg_flags),
	.cfg_in_id(cfg_in_id), .cfg_in_idle(cfg_in_idle), .mcu_we(mcu_we), .mcu_waddr(mcu_waddr), .mcu_wdata(mcu_wdata),
	.sub_we(sub_we), .sub_waddr(sub_waddr), .sub_wdata(sub_wdata),
	.p_req(p_req), .p_addr(p_addr), .p_wr(p_wr), .p_idx(p_idx), .p_data(p_data), .p_done(p_done),
	.s_req(s_req), .s_addr(s_addr), .s_wr(s_wr), .s_idx(s_idx), .s_data(s_data), .s_done(s_done),
	.a_req(a_req), .a_addr(a_addr), .a_wr(a_wr), .a_idx(a_idx), .a_data(a_data), .a_done(a_done),
	.m_req(m_req), .m_addr(m_addr), .m_wr(m_wr), .m_idx(m_idx), .m_data(m_data), .m_done(m_done),
	.g0_req(g0_req), .g0_addr(g0_addr), .g0_wr(g0_wr), .g0_idx(g0_idx), .g0_data(g0_data), .g0_done(g0_done),
	.g1_req(g1_req), .g1_addr(g1_addr), .g1_wr(g1_wr), .g1_idx(g1_idx), .g1_data(g1_data), .g1_done(g1_done),
	.gs_req(gs_req), .gs_addr(gs_addr), .gs_wr(gs_wr), .gs_idx(gs_idx), .gs_data(gs_data), .gs_done(gs_done),
	.SDRAM_DQ(dram_dq), .SDRAM_A(dram_a), .SDRAM_DQML(dram_dqm[0]), .SDRAM_DQMH(dram_dqm[1]), .SDRAM_BA(dram_ba),
	.SDRAM_nCS(dram_ncs_unused), .SDRAM_nWE(dram_we_n), .SDRAM_nRAS(dram_ras_n), .SDRAM_nCAS(dram_cas_n),
	.SDRAM_CKE(dram_cke), .SDRAM_CLK(dram_clk)
);

wire        ce_pix, hblank, vblank, hsync, vsync, vb_next;
wire [23:0] rgb;
wire signed [15:0] snd_l, snd_r;
wire        snd_valid;
wire        dbg_ovr, dbg_irq, dbg_m1, dbg_ym_wr;

taitol_core u_core
(
	.clk(clk_sys), .clk_ym(clk_ym), .clk_vid(clk_vid), .rst(mc_rst), .pause(pause_active), .vid_rst(mc_rst),
	.cache_inval(!run_sys | mem_init),
	.cfg_board(cfg_board), .cfg_pmask(cfg_pmask), .cfg_n8({1'b0, cfg_n8}), .cfg_rmask(cfg_rmask), .cfg_flags(cfg_flags), .opt_scr_latch(1'b0),
	.p_req(p_req), .p_addr(p_addr), .p_wr(p_wr), .p_idx(p_idx), .p_data(p_data), .p_done(p_done),
	.s_req(s_req), .s_addr(s_addr), .s_wr(s_wr), .s_idx(s_idx), .s_data(s_data), .s_done(s_done),
	.a_req(a_req), .a_addr(a_addr), .a_wr(a_wr), .a_idx(a_idx), .a_data(a_data), .a_done(a_done),
	.m_req(m_req), .m_addr(m_addr), .m_wr(m_wr), .m_idx(m_idx), .m_data(m_data), .m_done(m_done),
	.g0_req(g0_req), .g0_addr(g0_addr), .g0_wr(g0_wr), .g0_idx(g0_idx), .g0_data(g0_data), .g0_done(g0_done),
	.g1_req(g1_req), .g1_addr(g1_addr), .g1_wr(g1_wr), .g1_idx(g1_idx), .g1_data(g1_data), .g1_done(g1_done),
	.gs_req(gs_req), .gs_addr(gs_addr), .gs_wr(gs_wr), .gs_idx(gs_idx), .gs_data(gs_data), .gs_done(gs_done),
	.dswa(sw[0]), .dswb(sw[1]), .in0(in0), .in1(in1), .in2(in2),
	.mcu_we(mcu_we), .mcu_waddr(mcu_waddr), .mcu_wdata(mcu_wdata),
	.sub_we(sub_we), .sub_waddr(sub_waddr), .sub_wdata(sub_wdata),
	.tb_add_x(tb_add_x), .tb_add_y(tb_add_y), .tb_dx(tb_dx), .tb_dy(tb_dy),
	.ce_pix(ce_pix), .hblank(hblank), .vblank(vblank), .hsync(hsync), .vsync(vsync), .vb_next(vb_next), .rgb(rgb),
	.snd_l(snd_l), .snd_r(snd_r), .snd_valid(snd_valid),
	.dbg_ovr(dbg_ovr), .dbg_irq(dbg_irq), .dbg_m1(dbg_m1), .dbg_ym_wr(dbg_ym_wr)
);


// APF video bus: only active RGB or the endline scaler-slot command.
wire [1:0] rot_vid;
m62_pocket_mailbox #(.W(2)) rot_mail(.src_clk(clk_sys),.dst_clk(clk_vid),.reset(!boot_done),.src_data(cfg_rot),.dst_data(rot_vid));
reg ce_d=0,hs_d=0,vs_d=0;reg [1:0] hs_after_vs=0;
always @(posedge clk_vid)begin
 ce_d<=ce_pix;video_hs<=0;video_vs<=0;
 if(vid_rst)begin video_rgb<=0;video_de<=0;video_skip<=0;hs_d<=0;vs_d<=0;hs_after_vs<=0;end
 else begin
  if(hs_after_vs!=0)begin hs_after_vs<=hs_after_vs-1'b1;if(hs_after_vs==1)video_hs<=1;end
  if(ce_d)begin
   hs_d<=hsync;vs_d<=vsync;video_vs<=vsync&&!vs_d;
   if(hsync&&!hs_d)begin if(vsync&&!vs_d)hs_after_vs<=3;else video_hs<=1;end
   video_skip<=0;
   if(!hblank&&!vblank)begin video_de<=1;video_rgb<=rgb;end
   else begin video_rgb<=video_de?{9'd0,rot_vid,13'd0}:24'd0;video_de<=0;end
  end else begin video_skip<=video_de;if(!video_de)video_rgb<=0;end
 end
end
reg [31:0] audio_hold=0;
always @(posedge clk_sys)if(mc_rst||pause_active)audio_hold<=0;else if(snd_valid)audio_hold<={snd_l,snd_r};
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
