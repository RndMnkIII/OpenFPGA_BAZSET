// Space Gun Pocket P001 logical platform composition.
// APF top must provide PLL, synchronized slot service and exact physical pin constraints.
// Baseline SDRAM controller only addresses lower 32 MiB; physical 64MiB part/phase qualification pending.
`default_nettype none
module spacegun_pocket_runtime #(parameter USE_EXTERNAL_CPU_RAM=1'b0) (
 input wire host_clk, clk_sys, clk_mem, clk_cap, clk_mid, video_clk, audio_mclk,
 input wire platform_reset, pll_locked, av_locked, soft_reset,
 input wire [31:0] bridge_addr, bridge_data, input wire rom_wr, rom_complete,
 input wire [31:0] cont1_key, cont2_key,
 input wire service, input wire [1:0] aim_speed,
 input wire p1_analog_valid,p2_analog_valid,
 input wire [7:0] p1_analog_x,p1_analog_y,p2_analog_x,p2_analog_y,
 input wire [7:0] dswa, dswb, input wire [1:0] reticle_mode,
 // NVRAM transaction is already in clk_sys domain; APF slot CDC not implemented here.
 input wire nv_load,nv_read,nv_we, input wire [6:0] nv_addr, input wire [7:0] nv_data,
 output wire [7:0] nv_q, output wire nv_busy,nv_dirty,
 output wire rom_error,rom_drained,mem_ready,game_reset,video_overflow,
 output wire [23:0] video_rgb,output wire video_de,video_skip,video_hs,video_vs,
 output wire audio_lrck,audio_dac,
 output wire [12:0] dram_a,output wire [1:0] dram_ba,dram_dqm,
 inout wire [15:0] dram_dq,
 output wire dram_clk,dram_cke,dram_ras_n,dram_cas_n,dram_we_n,
 output wire recoil1,recoil2,
 output wire[16:0] sram_a,inout wire[15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 output wire ram_backend_drained,ram_same_lane_conflict,
 output wire[3:0] ram_peak_writes
);
wire reset_loader=platform_reset||!pll_locked;
wire nv_select=nv_load||nv_read;
wire download,byte_wr,dl_idle,byte_ready;
wire [26:0] byte_addr;
wire [7:0] byte_data;
wire [7:0] io0,io2,gx1,gy1,gx2,gy2;
wire p1_sel,p2_sel;
wire ce,hb,vb,hs,vs;
wire [8:0] h,v;
wire [7:0] r,g,b;
wire [23:0] rgb_overlay;
wire signed [15:0] pcm_l,pcm_r;
wire [24:1] dl_addr,a_addr,b_addr,gfx_addr;
wire dl_lo,dl_hi,dl_req,a_req,b_req,gfx_req;
wire [15:0] dl_din,a_data,b_data,burst_data;
wire [3:0] gfx_len;
wire dl_ack,a_ack,b_ack,gfx_ack,burst_valid;
wire ignored_cs,ignored_owner;
wire board_reset, sdram_quiescent;
assign game_reset=reset_loader||soft_reset||!rom_drained||!mem_ready||nv_busy||nv_load||!dl_idle||board_reset;
spacegun_pocket_rom_ingest ingest(.host_clk(host_clk),.sys_clk(clk_sys),.reset(reset_loader),
 .addr(bridge_addr),.data(bridge_data),.wr(rom_wr),.complete(rom_complete),
 .wait_byte(!byte_ready||nv_select),.download_idle(dl_idle),
 .download(download),.byte_wr(byte_wr),.byte_addr(byte_addr),.byte_data(byte_data),
 .host_error(rom_error),.drained(rom_drained));
spacegun_pocket_controls controls(.host_clk(host_clk),.clk_sys(clk_sys),.reset(game_reset),.vblank(vb),
 .cont1_key(cont1_key),.cont2_key(cont2_key),.service(service),.aim_speed(aim_speed),
 .p1_analog_valid(p1_analog_valid),.p2_analog_valid(p2_analog_valid),.p1_analog_x(p1_analog_x),.p1_analog_y(p1_analog_y),.p2_analog_x(p2_analog_x),.p2_analog_y(p2_analog_y),
 .io_in0(io0),.io_in2(io2),.gun_x1(gx1),.gun_y1(gy1),.gun_x2(gx2),.gun_y2(gy2),
 .joy_p1_selected(p1_sel),.joy_p2_selected(p2_sel));
spacegun_pocket_game_adapter #(.USE_EXTERNAL_CPU_RAM(USE_EXTERNAL_CPU_RAM),.USE_FLAT_ROM_DOWNLOAD(1'b1),.POCKET_SDRAM_QUIESCE(1'b1)) game(.clk_sys(clk_sys),.pll_locked(pll_locked&&!platform_reset),
 .core_reset(soft_reset||nv_load),.sdram_ready(mem_ready),.rom_verified(rom_drained),.sdram_quiescent(sdram_quiescent),
 .ioctl_download(download||nv_load),.ioctl_wr(nv_load?nv_we:byte_wr),
 .ioctl_addr(nv_select?{20'd0,nv_addr}:byte_addr),
 .ioctl_index(nv_select?8'd1:8'd0),.ioctl_dout(nv_load?nv_data:byte_data),
 .ioctl_wait(),.download_idle(dl_idle),.rom_byte_ready(byte_ready),
 .dswa_game(dswa|8'h04),.dswb(dswb),.io_in0(io0),.io_in2(io2),
 .gun_x1(gx1),.gun_y1(gy1),.gun_x2(gx2),.gun_y2(gy2),.diag_clear_sys(1'b0),
 .board_video_ce(ce),.board_hblank(hb),.board_vblank(vb),.board_hsync(hs),.board_vsync(vs),
 .board_video_hcount(h),.board_video_vcount(v),.board_video_r(r),.board_video_g(g),.board_video_b(b),
 .board_sound_l(pcm_l),.board_sound_r(pcm_r),.board_recoil1(recoil1),.board_recoil2(recoil2),
 .eeprom_host_q(nv_q),.eeprom_host_busy(nv_busy),.eeprom_wrote(nv_dirty),
 .download_sdram_addr(dl_addr),.download_sdram_wrl(dl_lo),.download_sdram_wrh(dl_hi),.download_sdram_req(dl_req),.download_sdram_din(dl_din),.download_sdram_ack(dl_ack),
 .a_rom_sdram_addr(a_addr),.a_rom_sdram_req(a_req),.sdram_dout1(a_data),.sdram_ack1(a_ack),
 .b_rom_sdram_addr(b_addr),.b_rom_sdram_req(b_req),.sdram_dout2(b_data),.sdram_ack2(b_ack),
 .gfx_sdram_addr(gfx_addr),.gfx_sdram_req(gfx_req),.gfx_sdram_len(gfx_len),.sdram_ack3(gfx_ack),
 .sdram_burst_dout(burst_data),.sdram_burst_valid(burst_valid),
  .sg_dbg_bg_build_miss(),.sg_dbg_sprite_line_overrun(),
 .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
 .board_reset_o(board_reset),.ram_backend_drained(ram_backend_drained),.ram_same_lane_conflict(ram_same_lane_conflict),.ram_peak_writes(ram_peak_writes));
reg vb_d;
always @(posedge clk_sys)if(game_reset)vb_d<=0;else vb_d<=vb;
spacegun_dual_reticles reticles(.clk(clk_sys),.reset(game_reset),.frame_pulse(vb&&!vb_d),
 .pixel_x(h),.pixel_y(v),.gun_x1(gx1),.gun_y1(gy1),.gun_x2(gx2),.gun_y2(gy2),
 .show_p1(reticle_mode==2||(reticle_mode==1&&p1_sel)),.show_p2(reticle_mode==2||(reticle_mode==1&&p2_sel)),
 .rgb_in({r,g,b}),.rgb_out(rgb_overlay));
spacegun_pocket_video #(.RGB555_TOKEN(1)) video(.sys_clk(clk_sys),.video_clk(video_clk),.reset(game_reset||!av_locked),
 .pix_ce(ce),.hblank(hb),.vblank(vb),.hcount(h),.vcount(v),.rgb_in(rgb_overlay),
 .video_rgb(video_rgb),.video_de(video_de),.video_skip(video_skip),.video_hs(video_hs),.video_vs(video_vs),.overflow(video_overflow));
spacegun_pocket_audio audio(.clk_sys(clk_sys),.audio_mclk(audio_mclk),.reset_n(!game_reset&&av_locked),
 .pcm_l(pcm_l),.pcm_r(pcm_r),.audio_lrck(audio_lrck),.audio_dac(audio_dac));
sdram #(.LINEAR_MAP(1'b1),.RT_PRIORITY(1'b0),.POCKET_FIXED_LENGTHS(1'b1),.POCKET_CL3_CAPTURE(1'b1),.POCKET_COLD_INIT(1'b1)) memory(
 .SDRAM_DQ(dram_dq),.SDRAM_A(dram_a),.SDRAM_DQML(dram_dqm[0]),.SDRAM_DQMH(dram_dqm[1]),.SDRAM_BA(dram_ba),
 .SDRAM_nCS(ignored_cs),.SDRAM_nWE(dram_we_n),.SDRAM_nRAS(dram_ras_n),.SDRAM_nCAS(dram_cas_n),.SDRAM_CLK(dram_clk),.SDRAM_CKE(dram_cke),
 .init(reset_loader),.clk(clk_sys),
 `ifdef SDRAM_PHASE_CAPTURE
 .clk_mem(clk_mem),.clk_cap(clk_cap),.clk_mid(clk_mid),
 `endif
 .addr0(dl_addr),.wrl0(dl_lo),.wrh0(dl_hi),.din0(dl_din),.dout0(),.req0(dl_req),.ack0(dl_ack),
 .addr1(a_addr),.wrl1(1'b0),.wrh1(1'b0),.din1(16'd0),.dout1(a_data),.req1(a_req),.ack1(a_ack),
 .addr2(b_addr),.wrl2(1'b0),.wrh2(1'b0),.din2(16'd0),.dout2(b_data),.req2(b_req),.ack2(b_ack),.len2(4'd1),
 .addr3(gfx_addr),.len3(gfx_len),.req3(gfx_req),.ack3(gfx_ack),
 .burst_dout(burst_data),.burst_dout_valid(burst_valid),.burst_owner(ignored_owner),.ready(mem_ready),.pocket_quiescent(sdram_quiescent));
endmodule
`default_nettype wire
