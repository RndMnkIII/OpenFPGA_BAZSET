// Native Pocket memory + host + board platform; APF core_top, PLL, AV and OS metadata still external.
module asuka_pocket_platform(
 output wire [16:0] sram_a,
 inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,

 input logic host_clk,clk_sys,platform_reset,user_reset,
 input logic [31:0] bridge_addr,bridge_data,
 input logic bridge_wr,bridge_complete,
 output logic bridge_boot_ready,rom_ready,rom_error,
 output logic [25:0] rom_received,
 output logic ce_pix,
 inout wire [15:0] sdram_dq,
 output wire [12:0] sdram_a,
 output wire [1:0] sdram_ba,
 output wire sdram_dqml,sdram_dqmh,sdram_ncs,sdram_nwe,sdram_nras,sdram_ncas,sdram_clk,sdram_cke,
 input logic [15:0] joystick_0,
 input logic [15:0] joystick_1,
 input logic  coin1,
 input logic  coin2,
 input logic  start1,
 input logic  start2,
 input logic  service,
 input logic  tilt,
 input logic  pause,
 input logic [7:0] dswa,
 input logic [7:0] dswb,
 output logic [8:0] video_hpos,
 output logic [8:0] video_vpos,
 output logic  HBlank,
 output logic  VBlank,
 output logic  HSync,
 output logic  VSync,
 output logic [7:0] R,
 output logic [7:0] G,
 output logic [7:0] B,
 output logic [15:0] audio_l,
 output logic [15:0] audio_r
);
 // Asynchronous assertion, synchronized release in game domain.
 (* async_reg="true" *) reg [1:0] sys_reset_pipe=2'b11;
 always @(posedge clk_sys or posedge platform_reset)
  if(platform_reset)sys_reset_pipe<=2'b11;
  else sys_reset_pipe<={sys_reset_pipe[0],1'b0};
 wire sys_reset=sys_reset_pipe[1];
 wire mem_ready;
 wire session_reset=sys_reset || !mem_ready;
 // Host release is delayed until the mobile SDRAM has initialized.
 (* async_reg="true" *) reg [2:0] host_ready_pipe=0;
 always @(posedge host_clk or posedge session_reset)
  if(session_reset)host_ready_pipe<=0;
  else host_ready_pipe<={host_ready_pipe[1:0],1'b1};
 assign bridge_boot_ready=host_ready_pipe[2];
 wire stream_start,stream_finish,stream_valid,stream_ready,stream_error;
 wire [24:0] stream_addr;
 wire [7:0] stream_data;
 wire session_ready,session_error;
 assign rom_ready=session_ready&&!stream_error;
 assign rom_error=session_error||stream_error;
 wire [24:1] sdram_addr;
 wire [15:0] sdram_din;
 wire [15:0] sdram_dout;
 wire sdram_wrl;
 wire sdram_wrh;
 wire sdram_req;
 wire sdram_ack;
 wire [24:1] gfx_addr;
 wire [15:0] gfx_din;
 wire [15:0] gfx_dout;
 wire gfx_wrl;
 wire gfx_wrh;
 wire gfx_req;
 wire gfx_ack;
 wire [24:1] obj_addr;
 wire [15:0] obj_din;
 wire [15:0] obj_dout;
 wire obj_wrl;
 wire obj_wrh;
 wire obj_req;
 wire obj_ack;
 wire sdram_lock2;
 wire [3:0] sdram_len2;
 wire [15:0] sdram_burst_dout2;
 wire sdram_burst_valid2;
 asuka_pocket_host_stream #(.BYTES(2359296)) host_stream(
  .host_clk(host_clk),.clk_sys(clk_sys),.platform_reset(session_reset),
  .bridge_addr(bridge_addr),.bridge_data(bridge_data),.bridge_wr(bridge_wr),.bridge_complete(bridge_complete),
  .stream_ready(stream_ready),.stream_start(stream_start),.stream_finish(stream_finish),
  .stream_valid(stream_valid),.stream_addr(stream_addr),.stream_data(stream_data),.stream_error(stream_error));
 asuka_pocket_session session(
 .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
  .clk_sys(clk_sys),.platform_reset(session_reset),.user_reset(user_reset||stream_error),
  .stream_start(stream_start),.stream_finish(stream_finish),.stream_valid(stream_valid),
  .stream_addr(stream_addr),.stream_data(stream_data),.stream_ready(stream_ready),
  .rom_ready(session_ready),.rom_error(session_error),.rom_received(rom_received),.ce_pix(ce_pix),
  .sdram_addr(sdram_addr),
  .sdram_din(sdram_din),
  .sdram_dout(sdram_dout),
  .sdram_wrl(sdram_wrl),
  .sdram_wrh(sdram_wrh),
  .sdram_req(sdram_req),
  .sdram_ack(sdram_ack),
  .gfx_addr(gfx_addr),
  .gfx_din(gfx_din),
  .gfx_dout(gfx_dout),
  .gfx_wrl(gfx_wrl),
  .gfx_wrh(gfx_wrh),
  .gfx_req(gfx_req),
  .gfx_ack(gfx_ack),
  .obj_addr(obj_addr),
  .obj_din(obj_din),
  .obj_dout(obj_dout),
  .obj_wrl(obj_wrl),
  .obj_wrh(obj_wrh),
  .obj_req(obj_req),
  .obj_ack(obj_ack),
  .sdram_lock2(sdram_lock2),
  .sdram_len2(sdram_len2),
  .sdram_burst_dout2(sdram_burst_dout2),
  .sdram_burst_valid2(sdram_burst_valid2),
  .joystick_0(joystick_0),
  .joystick_1(joystick_1),
  .coin1(coin1),
  .coin2(coin2),
  .start1(start1),
  .start2(start2),
  .service(service),
  .tilt(tilt),
  .pause(pause),
  .dswa(dswa),
  .dswb(dswb),
  .video_hpos(video_hpos),
  .video_vpos(video_vpos),
  .HBlank(HBlank),
  .VBlank(VBlank),
  .HSync(HSync),
  .VSync(VSync),
  .R(R),
  .G(G),
  .B(B),
  .audio_l(audio_l),
  .audio_r(audio_r)
 );
 asuka_pocket_sdram #(.LINEAR_MAP(1'b1),.RT_PRIORITY(1'b1),.STARVE_LIMIT(3'd2),.SPRITE_RESERVE(1'b1)) memory(
  .SDRAM_DQ(sdram_dq),.SDRAM_A(sdram_a),.SDRAM_DQML(sdram_dqml),.SDRAM_DQMH(sdram_dqmh),
  .SDRAM_BA(sdram_ba),.SDRAM_nCS(sdram_ncs),.SDRAM_nWE(sdram_nwe),.SDRAM_nRAS(sdram_nras),
  .SDRAM_nCAS(sdram_ncas),.SDRAM_CLK(sdram_clk),.SDRAM_CKE(sdram_cke),
  .init(sys_reset),.init_ready(mem_ready),.clk(clk_sys),
 .addr0(sdram_addr),
 .wrl0(sdram_wrl),
 .wrh0(sdram_wrh),
 .din0(sdram_din),
 .dout0(sdram_dout),
 .req0(sdram_req),
 .ack0(sdram_ack),
 .addr1(gfx_addr),
 .wrl1(gfx_wrl),
 .wrh1(gfx_wrh),
 .din1(gfx_din),
 .dout1(gfx_dout),
 .req1(gfx_req),
 .ack1(gfx_ack),
 .addr2(obj_addr),
 .wrl2(obj_wrl),
 .wrh2(obj_wrh),
 .din2(obj_din),
 .dout2(obj_dout),
 .req2(obj_req),
 .ack2(obj_ack),
  .len2(sdram_len2),.lock2(sdram_lock2),
  .addr3(24'd0),.len3(4'd1),.req3(1'b0),.ack3(),
  .burst_dout(sdram_burst_dout2),.burst_dout_valid(sdram_burst_valid2));
endmodule
