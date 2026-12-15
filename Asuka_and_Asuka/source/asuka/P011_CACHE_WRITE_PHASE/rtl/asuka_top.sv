// Asuka & Asuka (Taito, 1988) game core.
module asuka_top(
 output wire [16:0] sram_a,
 inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 output wire storage_error,storage_loaded,

    input logic clk_sys, reset, reset_video, reset_dl,
    input logic [15:0] joystick_0, joystick_1,
    input logic coin1, coin2, start1, start2, service, tilt, pause,
    input logic [7:0] dswa, dswb,
    input logic ioctl_download, ioctl_wr,
    input logic [24:0] ioctl_addr,
    input logic [7:0] ioctl_dout, ioctl_index,
    input logic hs_save_req, ioctl_upload,
    output logic [7:0] ioctl_din,
    output logic ioctl_upload_req,
    output logic ioctl_wait,
    output logic hs_busy_save, hs_save_done, hs_save_refused,
    output logic [24:1] sdram_addr, output logic [15:0] sdram_din,
    input logic [15:0] sdram_dout, output logic sdram_wrl,sdram_wrh,sdram_req,
    input logic sdram_ack,
    output logic [24:1] gfx_addr, output logic [15:0] gfx_din,
    input logic [15:0] gfx_dout, output logic gfx_wrl,gfx_wrh,gfx_req,
    input logic gfx_ack,
    output logic [24:1] obj_addr, output logic [15:0] obj_din,
    input logic [15:0] obj_dout, output logic obj_wrl,obj_wrh,obj_req,
    input logic obj_ack,
    output logic sdram_lock2, output logic [3:0] sdram_len2,
    input logic [15:0] sdram_burst_dout2, input logic sdram_burst_valid2,
    input logic ce_pix,
    output logic [8:0] video_hpos, video_vpos,
    output logic HBlank,VBlank,HSync,VSync,
    output logic [7:0] R,G,B,
    output logic [15:0] audio_l,audio_r,
    output logic dbg_cpu_alive, dbg_unmapped,
    output logic [23:0] dbg_unmapped_addr
);
localparam [24:0] RGN_MAIN=25'h000000, RGN_SND=25'h100000;
localparam [24:0] RGN_GFX =25'h110000, RGN_OBJ=25'h190000;
localparam [24:0] RGN_MSM =25'h230000, RGN_END=25'h240000;
localparam [24:1] SDR_GFX=24'h100000, SDR_OBJ=24'h180000;
wire dl_rom = ioctl_download && (ioctl_index==8'd0);
wire dl_main=dl_rom && ioctl_addr<RGN_SND;
wire dl_gfx =dl_rom && ioctl_addr>=RGN_GFX && ioctl_addr<RGN_OBJ;
wire dl_obj =dl_rom && ioctl_addr>=RGN_OBJ && ioctl_addr<RGN_MSM;
wire dl_msm =dl_rom && ioctl_addr>=RGN_MSM && ioctl_addr<RGN_END;
wire [24:0] a_main=ioctl_addr-RGN_MAIN;
wire [24:0] a_gfx=ioctl_addr-RGN_GFX;
wire [24:0] a_obj=ioctl_addr-RGN_OBJ;
wire [24:0] a_msm=ioctl_addr-RGN_MSM;

wire [23:1] cpu_a;
wire [15:0] cpu_di,cpu_do;
wire cpu_as_n,cpu_rw,cpu_uds_n,cpu_lds_n,cpu_dtack_n;
logic vb_d;
always_ff @(posedge clk_sys) vb_d<=VBlank;
wire vb_irq=VBlank & ~vb_d;
wire cpu_ce_r,cpu_ce_f;
cpu68k_wrapper #(.CEN_DIV(6),.IRQ_LEVEL(5)) u_cpu(
 .clk_sys(clk_sys),.reset(reset),.cpu_a(cpu_a),.cpu_din(cpu_di),
 .cpu_dout(cpu_do),.cpu_as_n(cpu_as_n),.cpu_rw(cpu_rw),.cpu_uds_n(cpu_uds_n),
 .cpu_lds_n(cpu_lds_n),.cpu_dtack_n(cpu_dtack_n),.vblank_irq(vb_irq),
 .pause(pause),.cpu_ce_r(cpu_ce_r),.cpu_ce_f(cpu_ce_f));
logic as_d;
always_ff @(posedge clk_sys) begin
 as_d<=cpu_as_n;
 if(reset) dbg_cpu_alive<=0;
 else if(as_d&&!cpu_as_n) dbg_cpu_alive<=~dbg_cpu_alive;
end
wire rom_cs,work_cs,work_we,pcr_cs,pcr_we,spr_ctrl_cs;
wire snd_port_cs,snd_comm_cs,snd_we,snd_re,ioc_cs,ioc_we;
wire scn_ram_cs,scn_ram_we,scn_ctrl_cs,scn_ctrl_we,spr_ram_cs,spr_ram_we,nop_cs;
wire [2:0] ioc_addr;
wire [15:0] rom_dout,work_dout,pcr_dout,scn_ram_dout,scn_ctrl_dout;
logic [15:0] spr_ram_dout;
wire [7:0] snd_dout;
logic [7:0] ioc_dout;
wire [7:0] in0={2'b11,~joystick_0[5],~joystick_0[4],
                ~joystick_0[0],~joystick_0[1],~joystick_0[2],~joystick_0[3]};
wire [7:0] in1={2'b11,~joystick_1[5],~joystick_1[4],
                ~joystick_1[0],~joystick_1[1],~joystick_1[2],~joystick_1[3]};
wire [7:0] in2={~start2,~start1,2'b00,~coin2,~coin1,~service,~tilt};
always_comb begin
 case(ioc_addr)
  3'd0: ioc_dout=dswa;
  3'd1: ioc_dout=dswb;
  3'd2: ioc_dout=in0;
  3'd3: ioc_dout=in1;
  3'd7: ioc_dout=in2;
  default: ioc_dout=8'hff;
 endcase
end
asuka_bus_decoder u_decode(
 .clk(clk_sys),.reset(reset),.cpu_a(cpu_a),.cpu_as_n(cpu_as_n),.cpu_rw(cpu_rw),
 .cpu_uds_n(cpu_uds_n),.cpu_lds_n(cpu_lds_n),.cpu_dout(cpu_do),
 .cpu_din(cpu_di),.cpu_dtack_n(cpu_dtack_n),
 .rom_cs(rom_cs),.rom_dout(rom_dout),.rom_ready(rom_ready),
 .work_cs(work_cs),.work_we(work_we),.work_dout(work_dout),
 .pcr_cs(pcr_cs),.pcr_we(pcr_we),.pcr_dout(pcr_dout),.spr_ctrl_cs(spr_ctrl_cs),
 .sound_port_cs(snd_port_cs),.sound_comm_cs(snd_comm_cs),.sound_we(snd_we),
 .sound_re(snd_re),.sound_dout(snd_dout),
 .ioc_cs(ioc_cs),.ioc_we(ioc_we),.ioc_addr(ioc_addr),.ioc_dout(ioc_dout),
 .scn_ram_cs(scn_ram_cs),.scn_ram_we(scn_ram_we),.scn_ram_dout(scn_ram_dout),
 .scn_ctrl_cs(scn_ctrl_cs),.scn_ctrl_we(scn_ctrl_we),.scn_ctrl_dout(scn_ctrl_dout),
 .spr_ram_cs(spr_ram_cs),.spr_ram_we(spr_ram_we),.spr_ram_dout(spr_ram_dout),
 .nop_cs(nop_cs),.dbg_unmapped(dbg_unmapped),.dbg_unmapped_addr(dbg_unmapped_addr));

(* ramstyle = "no_rw_check" *) logic [7:0] work_hi[0:8191];
(* ramstyle = "no_rw_check" *) logic [7:0] work_lo[0:8191];
logic [15:0] work_q;
wire [12:0] hs_wram_addr;
wire [7:0] hs_wram_wdata;
wire hs_wram_wr_hi, hs_wram_wr_lo;
wire work_cpu_owns = work_cs && !cpu_as_n;
wire hs_grant = !work_cpu_owns;
wire [12:0] work_ram_addr = hs_grant ? hs_wram_addr : cpu_a[13:1];
wire work_ram_we_hi = hs_grant ? hs_wram_wr_hi : (work_we && !cpu_uds_n);
wire work_ram_we_lo = hs_grant ? hs_wram_wr_lo : (work_we && !cpu_lds_n);
wire [7:0] work_ram_d_hi = hs_grant ? hs_wram_wdata : cpu_do[15:8];
wire [7:0] work_ram_d_lo = hs_grant ? hs_wram_wdata : cpu_do[7:0];
always_ff @(posedge clk_sys) begin
 if(work_ram_we_hi) work_hi[work_ram_addr] <= work_ram_d_hi;
 if(work_ram_we_lo) work_lo[work_ram_addr] <= work_ram_d_lo;
 work_q <= {work_hi[work_ram_addr],work_lo[work_ram_addr]};
end
assign work_dout=work_q;
asuka_family_hiscore #(.B0_BASE(24'h103458),.B0_LEN(102),.B0_FIRST(8'h41),.B0_LAST(8'h01),.B1_BASE(24'h1033C4),.B1_LEN(4),.B1_FIRST(8'h00),.B1_LAST(8'h20)) u_hiscore(.clk(clk_sys),.reset(reset),.save_req(hs_save_req),.ioctl_download(ioctl_download),.ioctl_upload(ioctl_upload),.ioctl_wr(ioctl_wr),.ioctl_addr(ioctl_addr),.ioctl_dout(ioctl_dout),.ioctl_index(ioctl_index),.ioctl_din(ioctl_din),.ioctl_upload_req(ioctl_upload_req),.wram_grant(hs_grant),.wram_addr(hs_wram_addr),.wram_wdata(hs_wram_wdata),.wram_wr_hi(hs_wram_wr_hi),.wram_wr_lo(hs_wram_wr_lo),.wram_rdata(work_q),.busy_save(hs_busy_save),.save_done(hs_save_done),.save_refused(hs_save_refused),.restored());

wire rom_ready,main_busy;
sdram_arbiter #(.BASE(24'h000000),.AUX_BASE(24'h220000)) u_rom(
 .clk(clk_sys),.reset(reset_dl),.dl_en(dl_main),.dl_wr(ioctl_wr),
 .dl_addr(a_main),.dl_data(ioctl_dout),.dl_busy(main_busy),
 .cpu_sel(rom_cs),.cpu_addr(cpu_a),.cpu_ready(rom_ready),.cpu_dout(rom_dout),
 .aux_dl_en(dl_msm),.aux_dl_wr(ioctl_wr),.aux_dl_addr(a_msm),.aux_dl_data(ioctl_dout),
 .aux_rd_req(sample_req),.aux_rd_addr(sample_addr),.aux_rd_ready(sample_ready),.aux_rd_dout(sample_dout),
 .vram_req(1'b0),.vram_ack(),.vram_addr('0),.vram_din('0),.vram_dout(),
 .vram_wrl(1'b0),.vram_wrh(1'b0),
 .sdram_addr(sdram_addr),.sdram_wrl(sdram_wrl),.sdram_wrh(sdram_wrh),
 .sdram_din(sdram_din),.sdram_dout(sdram_dout),.sdram_req(sdram_req),.sdram_ack(sdram_ack));

wire sample_req, sample_ready;
wire [23:1] sample_addr;
wire [15:0] sample_dout;
wire signed [15:0] snd_l,snd_r;
wire snd_dl_busy;
 asuka_sound #(.SND_RGN_BASE(RGN_SND),.MSM_RGN_BASE(RGN_MSM)) u_sound(
  .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
  .reset_dl(reset_dl),.snd_dl_busy(snd_dl_busy),.storage_error(storage_error),.storage_loaded(storage_loaded),
 .clk_sys(clk_sys),.reset(reset),.pause(pause),.rom_loading(ioctl_download),
 .m_port_cs(snd_port_cs),.m_comm_cs(snd_comm_cs),.m_wr(snd_we),.m_rd(snd_re),
 .m_din(cpu_do[7:0]),.m_dout(snd_dout),
 .ioctl_rom(dl_rom),.ioctl_wr(ioctl_wr),.ioctl_addr(ioctl_addr),.ioctl_data(ioctl_dout),
 .sample_req(sample_req),.sample_addr(sample_addr),.sample_ready(sample_ready),.sample_dout(sample_dout),
 .audio_l(snd_l),.audio_r(snd_r));
assign audio_l=snd_l;
assign audio_r=snd_r;
wire [8:0] hpos,vpos;
video #(.H_FRONT_P(24),.H_SYNC_P(32),.H_BACK_P(56),
        .V_VISIBLE_P(240),.V_FRONT_P(7),.V_SYNC_P(3),.V_BACK_P(9)) u_video(
 .clk_sys(clk_sys),.ce_pix(ce_pix),.reset(reset_video),
 .HBlank(HBlank),.VBlank(VBlank),.HSync(HSync),.VSync(VSync),.hpos(hpos),.vpos(vpos));
assign video_hpos=hpos;
assign video_vpos=vpos;

wire gfx_dl_busy,scn_rd_req,scn_rd_ready;
wire [23:1] scn_rd_addr;
wire [15:0] scn_rd_dout;
wire scn_req,scn_ack,scn_bank;
wire [17:0] scn_gfx_addr;
wire [31:0] scn_gfx_data;
gfx_rom_loader #(.BASE(SDR_GFX),.SWAP_BELOW(25'h80000)) u_tiles(
 .clk(clk_sys),.reset(reset_dl),.dl_en(dl_gfx),.dl_wr(ioctl_wr),
 .dl_addr(a_gfx),.dl_data(ioctl_dout),.dl_busy(gfx_dl_busy),
 .rd_req(scn_rd_req),.rd_addr(scn_rd_addr),.rd_ready(scn_rd_ready),.rd_dout(scn_rd_dout),
 .rd_burst(1'b0),.rd_dout4(),.sdram_addr(gfx_addr),.sdram_wrl(gfx_wrl),
 .sdram_wrh(gfx_wrh),.sdram_din(gfx_din),.sdram_dout(gfx_dout),.sdram_req(gfx_req),
 .sdram_len(),.sdram_lock(),.sdram_ack(gfx_ack),
 .sdram_burst_dout(16'd0),.sdram_burst_valid(1'b0));
bonze_scn_gfx_adapter u_scn_adapt(
 .clk(clk_sys),.reset(reset),.reset_dl(reset_dl),.gfx_req(scn_req),.gfx_addr(scn_gfx_addr),
 .gfx_data(scn_gfx_data),.gfx_ack(scn_ack),.rd_req(scn_rd_req),
 .rd_addr(scn_rd_addr),.rd_ready(scn_rd_ready),.rd_dout(scn_rd_dout));

wire [15:0] bg0_pen,bg1_pen;
wire [9:0] fg_pen;
wire bg0_opq,bg1_opq,fg_opq,bg0_dis,bg1_dis,fg_dis,pri_swap;
tc0100scn u_scn(
 .clk(clk_sys),.reset(reset),.ram_cs(scn_ram_cs),.ram_we(scn_ram_we),
 .ram_ds({~cpu_uds_n,~cpu_lds_n}),.ram_addr(cpu_a[15:1]),.ram_din(cpu_do),.ram_dout(scn_ram_dout),
 .ctrl_cs(scn_ctrl_cs),.ctrl_we(scn_ctrl_we),.ctrl_ds({~cpu_uds_n,~cpu_lds_n}),.ctrl_addr(cpu_a[3:1]),
 .ctrl_din(cpu_do),.ctrl_dout(scn_ctrl_dout),
 .gfx_req(scn_req),.gfx_bank(scn_bank),.gfx_addr(scn_gfx_addr),.gfx_data(scn_gfx_data),.gfx_ack(scn_ack),
 .hblank(HBlank),.vblank(VBlank),.hcnt(hpos),.vcnt(vpos),
 .bg0_pen(bg0_pen),.bg0_opaque(bg0_opq),.bg1_pen(bg1_pen),.bg1_opaque(bg1_opq),
 .fg0_pen(fg_pen),.fg0_opaque(fg_opq),.bg0_disable(bg0_dis),.bg1_disable(bg1_dis),
 .fg0_disable(fg_dis),.pri_swap(pri_swap));
wire obj_dl_busy,mem_obj_ready,cache_ready,cache_mem_req,cache_mem_burst;
wire [23:1] cache_mem_addr;
wire [15:0] mem_obj_dout;
wire [63:0] mem_obj_dout4,cache_dout4;
wire spr_fetch_req,spr_fetch_burst;
wire [23:1] spr_fetch_addr;
gfx_rom_loader #(.BASE(SDR_OBJ),.SWAP_BELOW(25'h80000)) u_sprites_rom(
 .clk(clk_sys),.reset(reset_dl),.dl_en(dl_obj),.dl_wr(ioctl_wr),
 .dl_addr(a_obj),.dl_data(ioctl_dout),.dl_busy(obj_dl_busy),
 .rd_req(cache_mem_req),.rd_addr(cache_mem_addr),.rd_ready(mem_obj_ready),.rd_dout(mem_obj_dout),
 .rd_burst(cache_mem_burst),.rd_dout4(mem_obj_dout4),
 .sdram_addr(obj_addr),.sdram_wrl(obj_wrl),.sdram_wrh(obj_wrh),.sdram_din(obj_din),
 .sdram_dout(obj_dout),.sdram_req(obj_req),.sdram_len(sdram_len2),.sdram_lock(sdram_lock2),
 .sdram_ack(obj_ack),.sdram_burst_dout(sdram_burst_dout2),.sdram_burst_valid(sdram_burst_valid2));
sprite_row_cache #(.ENABLE(1'b1),.BURST_ENABLE(1'b0)) u_spr_cache(
 .clk(clk_sys),.reset(reset_dl),.flush(reset|ioctl_download),.req(spr_fetch_req),.addr(spr_fetch_addr),
 .ready(cache_ready),.dout4(cache_dout4),.mem_req(cache_mem_req),.mem_addr(cache_mem_addr),
 .mem_burst(cache_mem_burst),.mem_ready(mem_obj_ready),.mem_dout(mem_obj_dout),
 .mem_dout4(mem_obj_dout4),.dbg_req_event(),.dbg_hit_event(),.dbg_miss_event(),
 .dbg_resp_event(),.dbg_publish_event(),.dbg_addr(),.dbg_data());
logic [7:0] spr_hi[0:8191],spr_lo[0:8191];
logic [7:0] spr_buf_hi[0:1023],spr_buf_lo[0:1023];
logic [15:0] spr_q;
wire [12:0] spr_rd_addr;
logic pc090oj_ctrl_flip;
logic [9:0] copy_idx;
logic copying;
always_ff @(posedge clk_sys) begin
 if(reset) begin pc090oj_ctrl_flip<=0; copying<=0; copy_idx<=0; end
 if(spr_ram_cs&&spr_ram_we&&!cpu_uds_n) spr_hi[cpu_a[13:1]]<=cpu_do[15:8];
 if(spr_ram_cs&&spr_ram_we&&!cpu_lds_n) begin
  spr_lo[cpu_a[13:1]]<=cpu_do[7:0];
  if(cpu_a[13:1]==13'h0dff) pc090oj_ctrl_flip<=cpu_do[0];
 end
 spr_ram_dout<={spr_hi[cpu_a[13:1]],spr_lo[cpu_a[13:1]]};
 spr_q<={spr_buf_hi[spr_rd_addr[9:0]],spr_buf_lo[spr_rd_addr[9:0]]};
 if(vb_irq) begin copying<=1'b1; copy_idx<=10'd0; end
 else if(copying) begin
  spr_buf_hi[copy_idx]<=spr_hi[copy_idx];
  spr_buf_lo[copy_idx]<=spr_lo[copy_idx];
  if(copy_idx==10'd1023) copying<=1'b0;
  else copy_idx<=copy_idx+10'd1;
 end
end
logic [15:0] sprite_ctrl;
always_ff @(posedge clk_sys) begin
 if(reset) sprite_ctrl<=0;
 else if(spr_ctrl_cs && !cpu_rw) begin
  if(!cpu_uds_n) sprite_ctrl[15:8]<=cpu_do[15:8];
  if(!cpu_lds_n) sprite_ctrl[7:0] <=cpu_do[7:0];
 end
end
wire spr_pix_valid;
wire [12:0] spr_pix;
pc090oj_renderer #(.H_LAST(10'd431),.V_LAST(9'd258),.Y_OFFSET(9'd8),
                    .COLBANK_W(8),.PREFETCH_ENABLE(1'b0)) u_pc090oj(
 .clk_sys(clk_sys),.reset(reset),.hc({1'b0,hpos}),.vc({1'b0,vpos}),
 .sprite_ctrl(sprite_ctrl),.ctrl_flip(pc090oj_ctrl_flip),
 .sp_rd_addr(spr_rd_addr),.sp_rd_dout(spr_q),
 .gfx_rd_req(spr_fetch_req),.gfx_rd_addr(spr_fetch_addr),.gfx_rd_ready(cache_ready),
 .gfx_rd_dout(cache_dout4[63:48]),.gfx_rd_burst(spr_fetch_burst),.gfx_rd_dout4(cache_dout4),
 .pixel_valid(spr_pix_valid),.pixel_pal_addr(spr_pix),
 .dbg_row_event(),.dbg_commit_event(),.dbg_row_words(),.dbg_row_meta(),
 .dbg_commit_x(),.dbg_commit_pen());
wire [11:0] bottom_pen = pri_swap ? (bg1_dis ? 12'd0 : bg1_pen[11:0])
                                      : (bg0_dis ? 12'd0 : bg0_pen[11:0]);
wire [11:0] top_pen = pri_swap ? bg0_pen[11:0] : bg1_pen[11:0];
wire top_opq = pri_swap ? (bg0_opq && !bg0_dis) : (bg1_opq && !bg1_dis);
wire [11:0] bg_pen = top_opq ? top_pen : bottom_pen;
logic [11:0] spr_or_bg;
always_comb begin
 if(sprite_ctrl[0] && top_opq) spr_or_bg = top_pen;
 else if(spr_pix_valid)        spr_or_bg = spr_pix[11:0];
 else                          spr_or_bg = bg_pen;
end
wire [11:0] mix_pen = (fg_opq && !fg_dis) ? {2'b00,fg_pen} : spr_or_bg;
wire [4:0] pal_r,pal_g,pal_b;
tc0110pcr u_pcr(
 .clk(clk_sys),.reset(reset),.cs(pcr_cs),.we(pcr_we),.addr_sel(cpu_a[3:1]),
 .din(cpu_do),.dout(pcr_dout),.pen_addr(mix_pen),
 .pen_r(pal_r),.pen_g(pal_g),.pen_b(pal_b));
always_comb begin
 if(HBlank||VBlank) begin R=0; G=0; B=0; end
 else begin
  R={pal_r,pal_r[4:2]};
  G={pal_g,pal_g[4:2]};
  B={pal_b,pal_b[4:2]};
 end
end
assign ioctl_wait=ioctl_download&&(main_busy|gfx_dl_busy|obj_dl_busy|snd_dl_busy);
endmodule
