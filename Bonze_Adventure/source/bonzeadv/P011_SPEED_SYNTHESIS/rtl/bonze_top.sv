module bonze_top(
 output wire [16:0] sram_a,
 inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 output wire storage_error,storage_loaded,

    input logic clk_sys, reset, reset_video, reset_dl,
    input logic [15:0] joystick_0, joystick_1,
    input logic coin1, coin2, start1, start2, service, tilt, pause,
    input logic [1:0] autofire_mode,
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
localparam [24:0] RGN_PCM =25'h210000, RGN_CCHIP=25'h290000, RGN_END=25'h293000;
localparam [24:1] SDR_GFX=24'h100000, SDR_OBJ=24'h180000, SDR_PCM=24'h080000;
wire dl_rom = ioctl_download && (ioctl_index==8'd0);
wire dl_main=dl_rom && ioctl_addr<RGN_SND;
wire dl_snd =dl_rom && ioctl_addr>=RGN_SND && ioctl_addr<RGN_GFX;
wire dl_gfx =dl_rom && ioctl_addr>=RGN_GFX && ioctl_addr<RGN_OBJ;
wire dl_obj =dl_rom && ioctl_addr>=RGN_OBJ && ioctl_addr<RGN_PCM;
wire dl_pcm =dl_rom && ioctl_addr>=RGN_PCM && ioctl_addr<RGN_CCHIP;
wire dl_cc  =dl_rom && ioctl_addr>=RGN_CCHIP && ioctl_addr<RGN_END;
wire [24:0] a_main=ioctl_addr-RGN_MAIN, a_gfx=ioctl_addr-RGN_GFX;
wire [24:0] a_obj=ioctl_addr-RGN_OBJ, a_pcm=ioctl_addr-RGN_PCM;
wire [24:0] a_cc=ioctl_addr-RGN_CCHIP;
wire [24:0] main_dl_addr = (a_main>=25'h080000) ? {a_main[24:1],~a_main[0]} : a_main;

wire [23:1] cpu_a;
wire [15:0] cpu_di,cpu_do;
wire cpu_as_n,cpu_rw,cpu_uds_n,cpu_lds_n,cpu_dtack_n;
logic vb_d;
always_ff @(posedge clk_sys) vb_d<=VBlank;
wire vb_irq=VBlank & ~vb_d;
wire cpu_ce_r,cpu_ce_f;
cpu68k_wrapper #(.CEN_DIV(6)) u_cpu(.clk_sys(clk_sys),.reset(reset),.cpu_a(cpu_a),.cpu_din(cpu_di),
 .cpu_dout(cpu_do),.cpu_as_n(cpu_as_n),.cpu_rw(cpu_rw),.cpu_uds_n(cpu_uds_n),
 .cpu_lds_n(cpu_lds_n),.cpu_dtack_n(cpu_dtack_n),.vblank_irq(vb_irq),.pause(pause),
 .cpu_ce_r(cpu_ce_r),.cpu_ce_f(cpu_ce_f));
logic as_d; always_ff @(posedge clk_sys) begin as_d<=cpu_as_n; if(reset) dbg_cpu_alive<=0; else if(as_d&&!cpu_as_n) dbg_cpu_alive<=~dbg_cpu_alive; end
wire rom_cs,work_cs,work_we,pcr_cs,pcr_we,spr_ctrl_cs,dswa_cs,dswb_cs;
wire snd_port_cs,snd_comm_cs,snd_we,snd_re,cc_mem_cs,cc_asic_cs,cc_we;
wire scn_ram_cs,scn_ram_we,scn_ctrl_cs,scn_ctrl_we,spr_ram_cs,spr_ram_we;
wire watchdog_cs,nop_cs,cc_dtack_n;
wire [15:0] rom_dout,work_dout,pcr_dout,scn_ram_dout,scn_ctrl_dout;
logic [15:0] spr_ram_dout;
wire [7:0] snd_dout,cc_dout;

bonze_bus_decoder u_decode(.clk(clk_sys),.reset(reset),.cpu_a(cpu_a),.cpu_as_n(cpu_as_n),
 .cpu_rw(cpu_rw),.cpu_uds_n(cpu_uds_n),.cpu_lds_n(cpu_lds_n),.cpu_dout(cpu_do),
 .cpu_din(cpu_di),.cpu_dtack_n(cpu_dtack_n),.rom_cs(rom_cs),.rom_dout(rom_dout),.rom_ready(rom_ready),
 .work_cs(work_cs),.work_we(work_we),.work_dout(work_dout),.pcr_cs(pcr_cs),.pcr_we(pcr_we),.pcr_dout(pcr_dout),
 .spr_ctrl_cs(spr_ctrl_cs),.dswa_cs(dswa_cs),.dswb_cs(dswb_cs),.dswa(dswa),.dswb(dswb),
 .sound_port_cs(snd_port_cs),.sound_comm_cs(snd_comm_cs),.sound_we(snd_we),.sound_re(snd_re),.sound_dout(snd_dout),
 .cchip_mem_cs(cc_mem_cs),.cchip_asic_cs(cc_asic_cs),.cchip_we(cc_we),.cchip_dout(cc_dout),.cchip_dtack_n(cc_dtack_n),
 .scn_ram_cs(scn_ram_cs),.scn_ram_we(scn_ram_we),.scn_ram_dout(scn_ram_dout),
 .scn_ctrl_cs(scn_ctrl_cs),.scn_ctrl_we(scn_ctrl_we),.scn_ctrl_dout(scn_ctrl_dout),
 .spr_ram_cs(spr_ram_cs),.spr_ram_we(spr_ram_we),.spr_ram_dout(spr_ram_dout),
 .watchdog_cs(watchdog_cs),.nop_cs(nop_cs),.dbg_unmapped(dbg_unmapped),.dbg_unmapped_addr(dbg_unmapped_addr));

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

// A manual save should be allowed once the game has actually touched either
// persisted score-table block, even if one of hiscore.dat's boot signatures
// has since changed during gameplay. Track real 68000 writes to those ranges.
wire [23:0] work_even_addr = {cpu_a,1'b0};
wire [23:0] work_odd_addr  = {cpu_a,1'b1};
wire hs_even_hit = ((work_even_addr >= 24'h10D554) && (work_even_addr <= 24'h10D585)) ||
                   ((work_even_addr >= 24'h10D52A) && (work_even_addr <= 24'h10D52D));
wire hs_odd_hit  = ((work_odd_addr  >= 24'h10D554) && (work_odd_addr  <= 24'h10D585)) ||
                   ((work_odd_addr  >= 24'h10D52A) && (work_odd_addr  <= 24'h10D52D));
wire hs_score_write = work_cs && work_we &&
                      ((!cpu_uds_n && hs_even_hit) || (!cpu_lds_n && hs_odd_hit));
logic hs_score_activity;
always_ff @(posedge clk_sys) begin
 if (reset) hs_score_activity <= 1'b0;
 else if (hs_score_write) hs_score_activity <= 1'b1;
end

bonze_hiscore #(
 .WORK_RAM_BASE(24'h10C000),
 .B0_BASE(24'h10D554), .B0_LEN(50), .B0_FIRST(8'h00), .B0_LAST(8'h2A),
 .B1_BASE(24'h10D52A), .B1_LEN(4),  .B1_FIRST(8'h00), .B1_LAST(8'h00),
 .EXTRA_CHECK_EN(1'b1), .EXTRA_CHECK_ADDR(24'h10D52B), .EXTRA_CHECK_VAL(8'h05)
) u_hiscore(
 .clk(clk_sys), .reset(reset), .save_req(hs_save_req), .score_activity(hs_score_activity),
 .ioctl_download(ioctl_download), .ioctl_upload(ioctl_upload), .ioctl_wr(ioctl_wr),
 .ioctl_addr(ioctl_addr), .ioctl_dout(ioctl_dout), .ioctl_index(ioctl_index),
 .ioctl_din(ioctl_din), .ioctl_upload_req(ioctl_upload_req),
 .wram_grant(hs_grant), .wram_addr(hs_wram_addr), .wram_wdata(hs_wram_wdata),
 .wram_wr_hi(hs_wram_wr_hi), .wram_wr_lo(hs_wram_wr_lo), .wram_rdata(work_q),
 .busy_save(hs_busy_save), .save_done(hs_save_done), .save_refused(hs_save_refused), .restored()
);
wire rom_ready,main_busy,sample_req,sample_ready;
wire [23:1] sample_addr;
wire [15:0] sample_dout;
sdram_arbiter #(.BASE(24'h000000),.AUX_BASE(SDR_PCM)) u_rom(
 .clk(clk_sys),.reset(reset_dl),.dl_en(dl_main),.dl_wr(ioctl_wr),.dl_addr(main_dl_addr),.dl_data(ioctl_dout),.dl_busy(main_busy),
 .cpu_sel(rom_cs),.cpu_addr(cpu_a),.cpu_ready(rom_ready),.cpu_dout(rom_dout),
 .aux_dl_en(dl_pcm),.aux_dl_wr(ioctl_wr),.aux_dl_addr(a_pcm),.aux_dl_data(ioctl_dout),
 .aux_rd_req(sample_req),.aux_rd_addr(sample_addr),.aux_rd_ready(sample_ready),.aux_rd_dout(sample_dout),
 .vram_req(1'b0),.vram_ack(),.vram_addr('0),.vram_din('0),.vram_dout(),.vram_wrl(1'b0),.vram_wrh(1'b0),
 .sdram_addr(sdram_addr),.sdram_wrl(sdram_wrl),.sdram_wrh(sdram_wrh),.sdram_din(sdram_din),
 .sdram_dout(sdram_dout),.sdram_req(sdram_req),.sdram_ack(sdram_ack));

// Optional frame-based autofire on arcade Button 1 (MiSTer button A / bit 4).
// The game itself still runs at the original frame cadence; only the sampled
// fire input is pulsed. Jump and all directions remain untouched.
logic af_vb_d;
logic [2:0] af_cnt_p1, af_cnt_p2;
wire af_vb_rise = VBlank & ~af_vb_d;
wire [2:0] af_last = (autofire_mode == 2'd1) ? 3'd3 :
                     (autofire_mode == 2'd2) ? 3'd5 : 3'd7;
wire af_gate_p1 = (autofire_mode == 2'd0) ? 1'b1 :
                  (autofire_mode == 2'd1) ? (af_cnt_p1 < 3'd2) :
                  (autofire_mode == 2'd2) ? (af_cnt_p1 < 3'd3) : (af_cnt_p1 < 3'd4);
wire af_gate_p2 = (autofire_mode == 2'd0) ? 1'b1 :
                  (autofire_mode == 2'd1) ? (af_cnt_p2 < 3'd2) :
                  (autofire_mode == 2'd2) ? (af_cnt_p2 < 3'd3) : (af_cnt_p2 < 3'd4);
always_ff @(posedge clk_sys) begin
 if (reset) af_vb_d <= 1'b0;
 else       af_vb_d <= VBlank;
 if (reset || autofire_mode == 2'd0) begin
  af_cnt_p1 <= 3'd0;
  af_cnt_p2 <= 3'd0;
 end else begin
  if (!joystick_0[4]) af_cnt_p1 <= 3'd0;
  else if (af_vb_rise) af_cnt_p1 <= (af_cnt_p1 >= af_last) ? 3'd0 : af_cnt_p1 + 3'd1;
  if (!joystick_1[4]) af_cnt_p2 <= 3'd0;
  else if (af_vb_rise) af_cnt_p2 <= (af_cnt_p2 >= af_last) ? 3'd0 : af_cnt_p2 + 3'd1;
 end
end
wire p1_fire = joystick_0[4] & af_gate_p1;
wire p2_fire = joystick_1[4] & af_gate_p2;
wire [5:0] p1={joystick_0[5],p1_fire,joystick_0[0],joystick_0[1],joystick_0[2],joystick_0[3]};
wire [5:0] p2={joystick_1[5],p2_fire,joystick_1[0],joystick_1[1],joystick_1[2],joystick_1[3]};
bonze_cchip u_cchip(.clk_sys(clk_sys),.reset(reset),.pause(pause),.mem_cs(cc_mem_cs),.asic_cs(cc_asic_cs),
 .wr(cc_we),.addr(cpu_a[10:1]),.din(cpu_do[7:0]),.dout(cc_dout),.dtack_n(cc_dtack_n),.ext_irq(vb_irq),
 .dl_en(dl_cc),.ioctl_wr(ioctl_wr),.dl_addr(a_cc),.ioctl_dout(ioctl_dout),
 .service(service),.start1(start1),.start2(start2),.coin1(coin1),.coin2(coin2),.tilt(tilt),.p1(p1),.p2(p2));

wire signed [15:0] snd_l,snd_r;
wire snd_dl_busy;
 bonze_sound #(.SND_RGN_BASE(RGN_SND)) u_sound(
 .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n),
 .reset_dl(reset_dl),.snd_dl_busy(snd_dl_busy),.storage_error(storage_error),.storage_loaded(storage_loaded),.clk_sys(clk_sys),.reset(reset),.pause(pause),.rom_loading(ioctl_download),
 .m_port_cs(snd_port_cs),.m_comm_cs(snd_comm_cs),.m_wr(snd_we),.m_rd(snd_re),.m_din(cpu_do[7:0]),.m_dout(snd_dout),
 .ioctl_rom(dl_rom),.ioctl_wr(ioctl_wr),.ioctl_addr(ioctl_addr),.ioctl_data(ioctl_dout),
 .sample_req(sample_req),.sample_addr(sample_addr),.sample_ready(sample_ready),.sample_dout(sample_dout),.audio_l(snd_l),.audio_r(snd_r));
assign audio_l=snd_l; assign audio_r=snd_r;
wire [8:0] hpos,vpos;
video #(.H_FRONT_P(24),.H_SYNC_P(32),.H_BACK_P(56),
        .V_VISIBLE_START_P(24),.V_VISIBLE_P(224),.V_FRONT_P(7),.V_SYNC_P(3),.V_BACK_P(25)) u_video(
 .clk_sys(clk_sys),.ce_pix(ce_pix),.reset(reset_video),
 .HBlank(HBlank),.VBlank(VBlank),.HSync(HSync),.VSync(VSync),.hpos(hpos),.vpos(vpos));
assign video_hpos = hpos;
assign video_vpos = vpos;
// Rotate the raw 0..258 raster so renderers still see the traditional
// 0..223 visible range followed by 224..258 blanking. Raw line 24 is
// visible line 0, matching MAME's Bonze visarea (24..247).
wire [8:0] render_vpos = (vpos >= 9'd24) ? (vpos - 9'd24) : (vpos + 9'd235);

wire gfx_dl_busy,scn_rd_req,scn_rd_ready;
wire [23:1] scn_rd_addr;
wire [15:0] scn_rd_dout;
wire scn_req,scn_ack,scn_bank;
wire [17:0] scn_gfx_addr;
wire [31:0] scn_gfx_data;
gfx_rom_loader #(.BASE(SDR_GFX),.SWAP_BELOW(25'h80000)) u_tiles(
 .clk(clk_sys),.reset(reset_dl),.dl_en(dl_gfx),.dl_wr(ioctl_wr),.dl_addr(a_gfx),.dl_data(ioctl_dout),.dl_busy(gfx_dl_busy),
 .rd_req(scn_rd_req),.rd_addr(scn_rd_addr),.rd_ready(scn_rd_ready),.rd_dout(scn_rd_dout),.rd_burst(1'b0),.rd_dout4(),
 .sdram_addr(gfx_addr),.sdram_wrl(gfx_wrl),.sdram_wrh(gfx_wrh),.sdram_din(gfx_din),.sdram_dout(gfx_dout),
 .sdram_req(gfx_req),.sdram_len(),.sdram_lock(),.sdram_ack(gfx_ack),.sdram_burst_dout(16'd0),.sdram_burst_valid(1'b0));
bonze_scn_gfx_adapter u_scn_adapt(
 .clk(clk_sys),.reset(reset),.reset_dl(reset_dl),.gfx_req(scn_req),.gfx_addr(scn_gfx_addr),
 .gfx_data(scn_gfx_data),.gfx_ack(scn_ack),
 .rd_req(scn_rd_req),.rd_addr(scn_rd_addr),.rd_ready(scn_rd_ready),.rd_dout(scn_rd_dout));

wire [15:0] bg0_pen,bg1_pen; wire [9:0] fg_pen;
wire bg0_opq,bg1_opq,fg_opq,bg0_dis,bg1_dis,fg_dis,pri_swap;
// Bonze MAME visarea starts at raw Y=24. render_vpos is normalized 0..223,
// so restore +24 only for TC0100SCN source-coordinate lookups.
tc0100scn #(.Y_OFFS(24)) u_scn(.clk(clk_sys),.reset(reset),.ram_cs(scn_ram_cs),.ram_we(scn_ram_we),
 .ram_ds({~cpu_uds_n,~cpu_lds_n}),.ram_addr(cpu_a[15:1]),.ram_din(cpu_do),.ram_dout(scn_ram_dout),
 .ctrl_cs(scn_ctrl_cs),.ctrl_we(scn_ctrl_we),.ctrl_addr(cpu_a[3:1]),.ctrl_din(cpu_do),.ctrl_dout(scn_ctrl_dout),
 .gfx_req(scn_req),.gfx_bank(scn_bank),.gfx_addr(scn_gfx_addr),.gfx_data(scn_gfx_data),.gfx_ack(scn_ack),
 .hblank(HBlank),.vblank(VBlank),.hcnt(hpos),.vcnt(render_vpos),.bg0_pen(bg0_pen),.bg0_opaque(bg0_opq),
 .bg1_pen(bg1_pen),.bg1_opaque(bg1_opq),.fg0_pen(fg_pen),.fg0_opaque(fg_opq),
 .bg0_disable(bg0_dis),.bg1_disable(bg1_dis),.fg0_disable(fg_dis),.pri_swap(pri_swap));
wire obj_dl_busy,mem_obj_req,mem_obj_ready,cache_ready,cache_mem_req,cache_mem_burst;
wire [23:1] mem_obj_addr,cache_mem_addr;
wire [15:0] mem_obj_dout;
wire [63:0] mem_obj_dout4,cache_dout4;
gfx_rom_loader #(.BASE(SDR_OBJ),.SWAP_BELOW(25'h80000)) u_sprites_rom(
 .clk(clk_sys),.reset(reset_dl),.dl_en(dl_obj),.dl_wr(ioctl_wr),.dl_addr(a_obj),.dl_data(ioctl_dout),.dl_busy(obj_dl_busy),
 .rd_req(cache_mem_req),.rd_addr(cache_mem_addr),.rd_ready(mem_obj_ready),.rd_dout(mem_obj_dout),
 .rd_burst(cache_mem_burst),.rd_dout4(mem_obj_dout4),.sdram_addr(obj_addr),.sdram_wrl(obj_wrl),.sdram_wrh(obj_wrh),
 .sdram_din(obj_din),.sdram_dout(obj_dout),.sdram_req(obj_req),.sdram_len(sdram_len2),.sdram_lock(sdram_lock2),
 .sdram_ack(obj_ack),.sdram_burst_dout(sdram_burst_dout2),.sdram_burst_valid(sdram_burst_valid2));

wire spr_fetch_req,spr_fetch_burst; wire [23:1] spr_fetch_addr;
sprite_row_cache #(.ENABLE(1'b1),.BURST_ENABLE(1'b0)) u_spr_cache(
 .clk(clk_sys),.reset(reset_dl),.flush(reset|ioctl_download),.req(spr_fetch_req),.addr(spr_fetch_addr),
 .ready(cache_ready),.dout4(cache_dout4),.mem_req(cache_mem_req),.mem_addr(cache_mem_addr),.mem_burst(cache_mem_burst),
 .mem_ready(mem_obj_ready),.mem_dout(mem_obj_dout),.mem_dout4(mem_obj_dout4),
 .dbg_req_event(),.dbg_hit_event(),.dbg_miss_event(),.dbg_resp_event(),.dbg_publish_event(),.dbg_addr(),.dbg_data());

logic [7:0] spr_hi[0:8191],spr_lo[0:8191]; logic [15:0] spr_q;
wire [12:0] spr_rd_addr;
logic pc090oj_ctrl_flip;
always_ff @(posedge clk_sys) begin
 if(reset) pc090oj_ctrl_flip <= 1'b0;
 if(spr_ram_cs&&spr_ram_we&&!cpu_uds_n) spr_hi[cpu_a[13:1]]<=cpu_do[15:8];
 if(spr_ram_cs&&spr_ram_we&&!cpu_lds_n) begin
  spr_lo[cpu_a[13:1]]<=cpu_do[7:0];
  if(cpu_a[13:1] == 13'h0dff) pc090oj_ctrl_flip <= cpu_do[0];
 end
 spr_ram_dout <= {spr_hi[cpu_a[13:1]],spr_lo[cpu_a[13:1]]};
 spr_q <= {spr_hi[spr_rd_addr],spr_lo[spr_rd_addr]};
end
logic [15:0] sprite_ctrl;
always_ff @(posedge clk_sys) begin
 if(reset) sprite_ctrl<=0;
 else if(spr_ctrl_cs && !cpu_rw) sprite_ctrl<=cpu_do;
end
wire spr_pix_valid; wire [12:0] spr_pix;
// MAME PC0900J applies +8 in raw screen space; subtracting Bonze's 24-line
// visible origin makes normalized display mapping require target offset 16.
pc090oj_renderer #(.H_LAST(10'd431),.V_LAST(9'd258),.Y_OFFSET(9'd16),
                    .COLBANK_W(8),.PREFETCH_ENABLE(1'b0)) u_pc090oj(
 .clk_sys(clk_sys),.reset(reset),.hc({1'b0,hpos}),.vc({1'b0,render_vpos}),
 .sprite_ctrl(sprite_ctrl),.ctrl_flip(pc090oj_ctrl_flip),.sp_rd_addr(spr_rd_addr),.sp_rd_dout(spr_q),
 .gfx_rd_req(spr_fetch_req),.gfx_rd_addr(spr_fetch_addr),.gfx_rd_ready(cache_ready),
 .gfx_rd_dout(cache_dout4[63:48]),.gfx_rd_burst(spr_fetch_burst),.gfx_rd_dout4(cache_dout4),
 .pixel_valid(spr_pix_valid),.pixel_pal_addr(spr_pix),
 .dbg_row_event(),.dbg_commit_event(),.dbg_row_words(),.dbg_row_meta(),.dbg_commit_x(),.dbg_commit_pen());

wire [11:0] bottom_pen = pri_swap ? (bg1_dis?12'd0:bg1_pen[11:0]) : (bg0_dis?12'd0:bg0_pen[11:0]);
wire [11:0] top_pen    = pri_swap ? bg0_pen[11:0] : bg1_pen[11:0];
wire top_opq = pri_swap ? (bg0_opq && !bg0_dis) : (bg1_opq && !bg1_dis);
wire [11:0] bg_pen = top_opq ? top_pen : bottom_pen;
// Fixed priority: sprites over both BG layers; text/FG remains above sprites.
wire [11:0] mix_pen = (fg_opq && !fg_dis) ? {2'b00,fg_pen} :
                       spr_pix_valid ? spr_pix[11:0] : bg_pen;
wire [4:0] pal_r,pal_g,pal_b;
tc0110pcr u_pcr(.clk(clk_sys),.reset(reset),.cs(pcr_cs),.we(pcr_we),.addr_sel(cpu_a[2:1]),
 .din(cpu_do),.dout(pcr_dout),.pen_addr(mix_pen),.pen_r(pal_r),.pen_g(pal_g),.pen_b(pal_b));
always_comb begin
 if(HBlank||VBlank) begin R=0; G=0; B=0; end
 else begin
    R={pal_r,pal_r[4:2]}; G={pal_g,pal_g[4:2]}; B={pal_b,pal_b[4:2]};
 end
end
assign ioctl_wait=ioctl_download&&(main_busy|gfx_dl_busy|obj_dl_busy|snd_dl_busy);
endmodule
