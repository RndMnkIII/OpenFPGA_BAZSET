// Blood Warrior Pocket portable game boundary, derived from standalone b01.
module rally2_pocket_game(
 input wire clk_sys,clk_sdram,pll_locked,RESET,
 output wire wram_req,wram_write,
 output wire [16:0] wram_addr,
 output wire [15:0] wram_din,
 output wire [1:0] wram_be,
 input wire wram_busy,wram_ack,
 input wire [15:0] wram_q,
 input wire [15:0] joystick_0,joystick_1,
 input wire [1:0] buttons,
 input wire ioctl_download,ioctl_wr,
 input wire [26:0] ioctl_addr,input wire [15:0] ioctl_dout,
 output wire ioctl_wait,rom_loaded,game_ready,load_error,host_ready,
 output wire SDRAM_CKE,SDRAM_nCS,SDRAM_nRAS,SDRAM_nCAS,SDRAM_nWE,
 output wire [1:0] SDRAM_BA,output wire [12:0] SDRAM_A,
 output wire SDRAM_DQMH,SDRAM_DQML,input wire [15:0] SDRAM_DQ_IN,
 output wire [15:0] SDRAM_DQ_OUT,output wire SDRAM_DQ_OE,
 output wire video_ce,video_hs,video_vs,video_de,
 output wire [23:0] video_rgb,output wire [15:0] AUDIO_L,AUDIO_R
);
wire sys_epoch_reset,sdram_epoch_reset;
bw_pocket_epoch_reset local_sys_epoch(.clk(clk_sys),.raw_reset(!pll_locked),.local_reset(sys_epoch_reset));
bw_pocket_epoch_reset local_sdram_epoch(.clk(clk_sdram),.raw_reset(!pll_locked),.local_reset(sdram_epoch_reset));
wire rst_sys=sys_epoch_reset||RESET;
wire [63:0] status=64'd0;
wire [15:0] ioctl_index=16'd0;
wire [5:0] backup_addr=6'd0;
wire [15:0] backup_q,hs_q;
wire backup_dirty,backup_busy,hs_grant;
wire backup_we=1'b0,backup_dirty_clr=1'b0;
wire hs_req=1'b0,hs_hi=1'b0,hs_lo=1'b0,hs_busy=1'b0;
wire [14:0] hs_addr=15'd0;
wire [7:0] hs_data=8'd0;
localparam integer SDR_COL=10,SDR_AW=25,NPORTS=10;
wire mem_ready,ldr_wr_req,ldr_wr_ack;wire [SDR_AW:1] ldr_wr_addr;wire [15:0] ldr_wr_din;wire [1:0] ldr_wr_be;wire ldr_overflow;
// BONK147: keep the CPU, tile/sprite/audio renderer in reset until real ROM
// data survives an SDRAM readback across every selectable capture tap.
wire train_req,train_ack,train_done,train_failed;
wire [SDR_AW:1] train_addr;
wire [63:0] train_data;
wire [1:0] train_sel;
wire [3:0] train_pass_mask;
reg [255:0] train_expected;
// Four 8-byte probes: low ROM, 32MiB-8, 32MiB, final MCU burst.
localparam [4*SDR_AW-1:0] PROBES={25'h148fffc,25'h1000000,25'h0fffffc,25'h0000000};
wire [1:0] user_cap_sel=train_sel;
assign game_ready=rom_loaded&&train_done&&!train_failed&&!ldr_overflow;
assign load_error=ldr_overflow||train_failed;
// Stale fast-domain ready cannot authorize a new host admission if
// clk_sdram stopped throughout PLL loss. Both 48/96MHz domains are related.
wire mem_ready_epoch=mem_ready&&!sys_epoch_reset&&!sdram_epoch_reset;
assign host_ready=mem_ready_epoch;
always_ff @(posedge clk_sys) begin
  if(ioctl_download&&ioctl_wr) begin
    case(ioctl_addr[26:3])
      24'h000000:train_expected[{2'd0,ioctl_addr[2:1],4'b0}+:16]<=ioctl_dout;
      24'h3fffff:train_expected[{2'd1,ioctl_addr[2:1],4'b0}+:16]<=ioctl_dout;
      24'h400000:train_expected[{2'd2,ioctl_addr[2:1],4'b0}+:16]<=ioctl_dout;
      24'h523fff:train_expected[{2'd3,ioctl_addr[2:1],4'b0}+:16]<=ioctl_dout;
      default:;
    endcase
  end
end
kaneko_sdram_autotrain #(.AW(SDR_AW),.BURSTS(4),.USE_ADDR_TABLE(1'b1)) u_autotrain(
 .clk(clk_sys),.rst(sys_epoch_reset || !rom_loaded),.start(rom_loaded),
 .expected(train_expected),.probe_addrs(PROBES),.rd_req(train_req),.rd_addr(train_addr),
 .rd_ack(train_ack),.rd_data(train_data),.capture_sel(train_sel),
 .done(train_done),.failed(train_failed),.passing_phases(train_pass_mask)
);
wire cpu_req,cpu_ack;wire [SDR_AW:1] cpu_addr;wire [63:0] cpu_dout;
wire [1:0] aud_req,aud_ack;wire [1:0][SDR_AW:1] aud_addr;wire [1:0][63:0] aud_dout;
wire [3:0] tile_req,tile_ack;wire [3:0][SDR_AW:1] tile_addr;wire [3:0][63:0] tile_dout;
wire spr_req,spr_ack;wire [SDR_AW:1] spr_addr;wire [63:0] spr_dout;
wire toy_sreq,toy_sack;wire [SDR_AW:1] toy_saddr;wire [63:0] toy_sdout;
wire [NPORTS-1:0] f_req,f_ack,f_we;wire [NPORTS-1:0][SDR_AW:1] f_addr;wire [NPORTS-1:0][63:0] f_dout;wire [NPORTS-1:0][15:0] f_din;wire [NPORTS-1:0][1:0] f_be;
wire f_wr_req,f_wr_ack;wire [SDR_AW:1] f_wr_addr;wire [15:0] f_wr_din;wire [1:0] f_wr_be;
kaneko_sdram_x2 #(.NP(NPORTS),.AW(SDR_AW), .CONTROLLER_ACK_ONLY_DATA(1'b1),.HALF_PHASE_READ_PORTS(10'b0000001100)) u_x2(.clk_fast(clk_sdram),.s_req(((game_ready?{toy_sreq,spr_req,tile_req,aud_req,cpu_req,1'b0}:10'b0) | {9'b0,(rom_loaded&&train_req)}) & {10{mem_ready_epoch}}),.s_addr({toy_saddr,spr_addr,tile_addr,aud_addr[1],aud_addr[0],cpu_addr,train_addr}),
 .s_we(10'b0),.s_din({10{16'd0}}),.s_be({10{2'b11}}),.s_ack({toy_sack,spr_ack,tile_ack,aud_ack,cpu_ack,train_ack}),.s_dout({toy_sdout,spr_dout,tile_dout,aud_dout,cpu_dout,train_data}),
 .s_wr_req(ldr_wr_req&&mem_ready_epoch),.s_wr_addr(ldr_wr_addr),.s_wr_din(ldr_wr_din),.s_wr_be(ldr_wr_be),.s_wr_ack(ldr_wr_ack),
 .f_req(f_req),.f_addr(f_addr),.f_ack(f_ack),.f_dout(f_dout),.f_we(f_we),.f_din(f_din),.f_be(f_be),.f_wr_req(f_wr_req),.f_wr_addr(f_wr_addr),.f_wr_din(f_wr_din),.f_wr_be(f_wr_be),.f_wr_ack(f_wr_ack));
kaneko_sdram #(.COL_BITS(SDR_COL),.NP(NPORTS),.T_REFI(700),.URGENT(10'b0111110010),.AUDIO_CRIT(10'b0000001100),.BOOST(10'b0011110000),.SHARED_ACK_DATA(1'b1)) u_sdram(.clk(clk_sdram),.rst_n(!sdram_epoch_reset),.ready(mem_ready),
 .rd_lat_sel(user_cap_sel),.deadline_boost(line_busy),.gp2_p0_fair_mode(1'b0),
 .sd_cke(SDRAM_CKE),.sd_cs_n(SDRAM_nCS),.sd_ras_n(SDRAM_nRAS),.sd_cas_n(SDRAM_nCAS),.sd_we_n(SDRAM_nWE),.sd_ba(SDRAM_BA),.sd_a(SDRAM_A),.sd_dqm({SDRAM_DQMH,SDRAM_DQML}),.sd_dq_o(SDRAM_DQ_OUT),.sd_dq_oe(SDRAM_DQ_OE),.sd_dq_i(SDRAM_DQ_IN),
 .wr_req(f_wr_req),.wr_addr(f_wr_addr),.wr_din(f_wr_din),.wr_be(f_wr_be),.wr_ack(f_wr_ack),.p_req(f_req),.p_addr(f_addr),.p_din(f_din),.p_be(f_be),.p_we(f_we),.p_ack(f_ack),.p_dout(f_dout));
// Blood Warrior candidate MRA: 0x000000..0x291FFFF (41.125MiB).
// Do not release the CPU after a partial/corrupt HPS ROM transfer.
kaneko_rom_loader #(.SDR_AW(SDR_AW),.EXPECTED_ROM_BYTES(32'h0292_0000),.ORDERED_SINGLE_STREAM(1'b1)) u_loader(.clk(clk_sys),.rst(sys_epoch_reset),.mem_ready(mem_ready_epoch),.ioctl_download(ioctl_download),.ioctl_index(ioctl_index),.ioctl_wr(ioctl_wr),.ioctl_addr(ioctl_addr),.ioctl_dout(ioctl_dout),.ioctl_wait(ioctl_wait),
 .sdr_wr_req(ldr_wr_req),.sdr_wr_addr(ldr_wr_addr),.sdr_wr_din(ldr_wr_din),.sdr_wr_be(ldr_wr_be),.sdr_wr_ack(ldr_wr_ack),.rom_loaded(rom_loaded),.overflow(ldr_overflow));
reg [2:0] pixdiv;always @(posedge clk_sys)begin if(rst_sys)pixdiv<=3'd0;else pixdiv<=pixdiv+1'b1;end wire ce_pix=(pixdiv==0);wire [9:0] hcnt,vcnt;wire [8:0] sx,sy;wire hs,vs,hb,vb,de,vbr;
kaneko_video_timing #(.V_TOTAL(260),.V_SYNC_START(248)) u_timing(.clk(clk_sys),.rst(rst_sys),.ce_pix(ce_pix),.h_vis(10'd320),.v_vis(10'd240),.v_start(10'd0),.h_sync_start(10'd336),.h_start(9'd0),.hcnt(hcnt),.vcnt(vcnt),.screen_x(sx),.screen_y(sy),.hsync(hs),.vsync(vs),.hblank(hb),.vblank(vb),.de(de),.vblank_rise(vbr));
// BONK-166: J1's first five labels map to host bits 4..8; B.Rap uses same contract.
wire start1=joystick_0[6]|joystick_0[11],coin1_raw=joystick_0[7];
wire start2=joystick_1[6]|joystick_1[11],coin2_raw=joystick_1[7];
wire pause_button=joystick_0[8]|joystick_1[8];
// Proven B.Rap behavior: pause toggles once per rising edge, not while held.
reg pause_button_d,pause;
always @(posedge clk_sys) begin
 if(rst_sys) begin pause_button_d<=1'b0; pause<=1'b0; end
 else begin pause_button_d<=pause_button; if(pause_button&&!pause_button_d) pause<=~pause; end
end
// MAME Bonk: both coin inputs are PORT_IMPULSE(2). Hold each rising event for two frames.
reg coin1_d,coin2_d;reg [1:0] coin1_frames,coin2_frames;wire frame_tick=ce_pix&&(hcnt==0)&&(vcnt==0);
always @(posedge clk_sys)begin coin1_d<=coin1_raw;coin2_d<=coin2_raw;if(rst_sys)begin coin1_d<=0;coin2_d<=0;coin1_frames<=0;coin2_frames<=0;end else begin if(coin1_raw&&!coin1_d)coin1_frames<=2;else if(frame_tick&&coin1_frames!=0)coin1_frames<=coin1_frames-1'b1;if(coin2_raw&&!coin2_d)coin2_frames<=2;else if(frame_tick&&coin2_frames!=0)coin2_frames<=coin2_frames-1'b1;end end
wire coin1=(coin1_frames!=0),coin2=(coin2_frames!=0);
// MAME P1/P2 bits 8..15: U,D,L,R,B1,B2,B3,B4 active-low.
// Keep optional B3/B4 on J1 entries six/seven (bits 9/10), not Start/Coin.
localparam [2:0] game_id=3'd4;
wire [15:0] r2_dsw=16'hff00;
wire [7:0] r2_wheel_paddle=8'h80,r2_wheel_dial=8'h55;
wire [15:0] p1={2'b11,~joystick_0[5],~joystick_0[4],~joystick_0[0],~joystick_0[1],~joystick_0[2],~joystick_0[3],8'h00};
wire [15:0] p2={2'b11,~joystick_1[5],~joystick_1[4],~joystick_1[0],~joystick_1[1],~joystick_1[2],~joystick_1[3],8'h00};
wire [15:0] extra={1'b1,~joystick_0[9],6'h3f,8'h00};
wire [15:0] sys={2'b11,1'b1,1'b1,~coin2,~coin1,~start2,~start1,8'h00};
wire rst_por=sys_epoch_reset;
wire [15:0] backup_data=16'd0;
wire [19:0] bus_cycles;wire unmapped;wire [23:1] unmapped_addr;wire display_enable;wire oki0_we,oki1_we,b0we,b1we;wire [7:0] oki_din,oki_q0,oki_q1;wire [3:0] bank;wire signed [15:0] audio_mono;
wire [31:0] c0t0q,c0t1q,c1t0q,c1t1q;wire [15:0] c0s0q,c0s1q,c1s0q,c1s1q,vsprq,vpalq;wire [255:0] v2flat0,v2flat1,sprflat;
wire [9:0] c0t0a,c0t1a,c1t0a,c1t1a;wire [10:0] c0s0a,c0s1a,c1s0a,c1s1a;wire [14:0] vpala;wire [11:0] vspra;
wire [2559:0] machine_debug;
wire cpu_sprite_write_accepted;
wire [11:0] cpu_sprite_write_addr;
wire [15:0] cpu_sprite_write_data;
wire [1:0] cpu_sprite_write_be;
wire toyrom_req,toyrom_ready;wire [15:0] toyrom_addr;wire [7:0] toyrom_data;

kaneko_rally2_pocket_machine #(.SDR_AW(SDR_AW)) u_machine(.clk(clk_sys),.rst(rst_sys|~game_ready),.pause(pause),.vcnt(vcnt),.rom_req(cpu_req),.rom_addr(cpu_addr),.rom_ack(cpu_ack),.rom_dout(cpu_dout),
 .in_p1(p1),.in_p2(p2),.in_system(sys),.in_extra(extra),.r2_wheel_paddle(r2_wheel_paddle),.r2_wheel_dial(r2_wheel_dial),
 .dsw((game_id==3'd4)?r2_dsw:(game_id==3'd0)?16'hfe00:16'hff00),.game_id(game_id),.oki0_q(oki_q0),.oki1_q(oki_q1),.oki0_we(oki0_we),.oki1_we(oki1_we),.oki_din(oki_din),.oki_bank0_we(b0we),.oki_bank1_we(b1we),.oki_bank_data(bank),.display_enable(display_enable),.bus_cycles(bus_cycles),.unmapped_hit(unmapped),.unmapped_addr(unmapped_addr),
 .c0_t0_addr(c0t0a),.c0_t1_addr(c0t1a),.c1_t0_addr(c1t0a),.c1_t1_addr(c1t1a),.c0_t0_q(c0t0q),.c0_t1_q(c0t1q),.c1_t0_q(c1t0q),.c1_t1_q(c1t1q),
 .c0_s0_addr(c0s0a),.c0_s1_addr(c0s1a),.c1_s0_addr(c1s0a),.c1_s1_addr(c1s1a),.c0_s0_q(c0s0q),.c0_s1_q(c0s1q),.c1_s0_q(c1s0q),.c1_s1_q(c1s1q),
 .video_spr_addr(vspra),.video_spr_q(vsprq),
 .cpu_sprite_write_accepted(cpu_sprite_write_accepted),.cpu_sprite_write_addr(cpu_sprite_write_addr),
 .cpu_sprite_write_data(cpu_sprite_write_data),.cpu_sprite_write_be(cpu_sprite_write_be),
 .video_pal_addr(vpala),.video_pal_q(vpalq),.v2r0_flat(v2flat0),.v2r1_flat(v2flat1),.sprreg_flat(sprflat),
 .toyrom_req(toyrom_req),.toyrom_addr(toyrom_addr),.toyrom_ready(toyrom_ready),.toyrom_data(toyrom_data),
 .backup_addr(backup_addr),.backup_din(backup_data),.backup_we(backup_we),.backup_q(backup_q),.backup_dirty(backup_dirty),.backup_busy(backup_busy),.backup_dirty_clr(backup_dirty_clr),
 .wram_req(wram_req),.wram_write(wram_write),.wram_addr(wram_addr),.wram_din(wram_din),.wram_be(wram_be),.wram_busy(wram_busy),.wram_ack(wram_ack),.wram_q(wram_q),
 .hs_req(hs_req),.hs_addr(hs_addr),.hs_data(hs_data),.hs_hi(hs_hi),.hs_lo(hs_lo),.hs_busy(hs_busy),.hs_grant(hs_grant),.hs_q(hs_q),.debug_machine(machine_debug));
// Toybox raw MCU data at byte 0x2300000 (upper bank starts 0x2310000).
// Command04 source is the original encrypted MCU upper ROM, loaded directly
// into M10K at byte 0x2910000. Protection reads stay in the 48 MHz domain.
wire [0:0][23:0] toy_req_addr={{8'd0,(toyrom_addr^16'h0001)}};wire [0:0][SDR_AW:1] toy_base={25'h1488000};
wire [0:0][7:0] toy_q;wire [0:0] toy_ready_v,toy_req_v,toy_ack_v={toy_sack};
wire [0:0][SDR_AW:1] toy_addr_v;wire [0:0][63:0] toy_dout_v={toy_sdout};
kaneko_tilerom #(.NREQ(1),.SDR_AW(SDR_AW),.LINES(2)) u_toyrom(.clk(clk_sys),.rst(rst_sys|~game_ready),.req_addr(toy_req_addr),.base_addr(toy_base),
 .req_data(toy_q),.port_ready(toy_ready_v),.sdr_req(toy_req_v),.sdr_addr(toy_addr_v),.sdr_ack(toy_ack_v),.sdr_dout(toy_dout_v));
assign toyrom_data=toy_q[0];assign toyrom_ready=toyrom_req&toy_ready_v[0];assign toy_sreq=toy_req_v[0];assign toy_saddr=toy_addr_v[0];
// Four VIEW2 layers. MAME GTMR/Bonk sets both VIEW2 chips to dx=0x33, dy=0.
wire [15:0] c0r0=v2flat0[0+:16],c0r1=v2flat0[16+:16],c0r2=v2flat0[32+:16],c0r3=v2flat0[48+:16],c0r4=v2flat0[64+:16];
wire [15:0] c1r0=v2flat1[0+:16],c1r1=v2flat1[16+:16],c1r2=v2flat1[32+:16],c1r3=v2flat1[48+:16],c1r4=v2flat1[64+:16];
wire [3:0] lay_en_live={~c1r4[4],~c1r4[12],~c0r4[4],~c0r4[12]};
wire [3:0] lay_ls_live={c1r4[3],c1r4[11],c0r4[3],c0r4[11]};
wire [3:0] lay_fx_live={c1r4[9],c1r4[9],c0r4[9],c0r4[9]};
wire [3:0] lay_fy_live={c1r4[8],c1r4[8],c0r4[8],c0r4[8]};
wire [63:0] lay_sx_live={c1r0,c1r2,c0r0,c0r2},lay_sy_live={c1r1,c1r3,c0r1,c0r3};
reg vb_d;reg [3:0] lay_en,lay_ls,lay_fx,lay_fy;reg [63:0] lay_sx,lay_sy;
always @(posedge clk_sys)begin vb_d<=vb;if(rst_sys)begin lay_en<=0;lay_ls<=0;lay_fx<=0;lay_fy<=0;lay_sx<=0;lay_sy<=0;end else if(vb_d&&!vb)begin lay_en<=lay_en_live;lay_ls<=lay_ls_live;lay_fx<=lay_fx_live;lay_fy<=lay_fy_live;lay_sx<=lay_sx_live;lay_sy<=lay_sy_live;end end
// MAME VIEW2 set_scrolldx: layer 0 uses dx, layer 1 uses dx+2 on each chip.
wire [43:0] lay_dx={11'sh035,11'sh033,11'sh035,11'sh033};wire [43:0] lay_dy=44'd0;
wire line_start=ce_pix&&(hcnt==0);wire line_busy;reg [15:0] tile_overrun;always @(posedge clk_sys)begin if(rst_sys)tile_overrun<=0;else if(line_start&&line_busy)tile_overrun<=tile_overrun+1'b1;end
wire [35:0] ln_scr_addr;wire [63:0] ln_scr_data;wire [39:0] ln_vram_addr;wire [127:0] ln_vram_data;
wire [95:0] trom_addr;wire [31:0] trom_data;wire [3:0] trom_ready;wire [3:0] mix_solid;wire [11:0] mix_cat;wire [23:0] mix_colour;wire [15:0] mix_pix;
// BONK-115: 256-entry-per-layer verified Level1 cache improves shared-SDRAM
// deadline margin versus 64/128 entries. Exact native 3072-clock cadence
// Simulation A/B: 307200/307200 pixels, 0 late lines with up to 111-cycle
// modeled serialized service. Actual MiSTer SDRAM and Quartus FIT still OPEN.
kaneko_tilerom_sync_tags #(.NREQ(4),.SDR_AW(SDR_AW),.LINES(256)) u_trom(.clk(clk_sys),.rst(rst_sys|~game_ready),.req_addr(trom_addr),
 .base_addr((game_id==3'd4)?{25'hDA0000,25'hDA0000,25'hB80000,25'hB80000}:{25'h180000,25'h180000,25'h080000,25'h080000}),.req_data(trom_data),.port_ready(trom_ready),.sdr_req(tile_req),.sdr_addr(tile_addr),.sdr_ack(tile_ack),.sdr_dout(tile_dout));
kaneko_tmap_line #(.H_VIS(320)) u_line(.clk(clk_sys),.rst(rst_sys|~game_ready),.rally2_phase_shift(game_id==3'd4),.start(line_start),.h_active(10'd320),.x_origin(9'd0),.y_origin(9'd0),.v_active(10'd240),.map_xdim(10'd320),.map_ydim(10'd240),.line_y((vcnt==10'd259)?9'd0:(vcnt[8:0]+1'b1)),.busy(line_busy),
 .layer_en(lay_en),.dx_f(lay_dx),.dy_f(lay_dy),.scroll_x_f(lay_sx),.scroll_y_f(lay_sy),.linescroll_en(lay_ls),.global_flip_x(lay_fx),.global_flip_y(lay_fy),
 .scr_addr_f(ln_scr_addr),.scr_data_f(ln_scr_data),.vram_addr_f(ln_vram_addr),.vram_data_f(ln_vram_data),.rom_addr_f(trom_addr),.rom_data_f(trom_data),.rom_ready(trom_ready),
 .rd_x(sx),.out_solid(mix_solid),.out_cat_f(mix_cat),.out_colour_f(mix_colour),.out_pix_f(mix_pix));
assign c0t0a=ln_vram_addr[0+:10];assign c0t1a=ln_vram_addr[10+:10];assign c1t0a=ln_vram_addr[20+:10];assign c1t1a=ln_vram_addr[30+:10];
assign ln_vram_data={c1t1q,c1t0q,c0t1q,c0t0q};
assign c0s0a={2'b00,ln_scr_addr[0+:9]};assign c0s1a={2'b00,ln_scr_addr[9+:9]};assign c1s0a={2'b00,ln_scr_addr[18+:9]};assign c1s1a={2'b00,ln_scr_addr[27+:9]};
assign ln_scr_data={c1s1q,c1s0q,c0s1q,c0s0q};
// MAME still snapshots sprite RAM at 224. Parse the newly promoted
// stable snapshot only in vertical blanking: 240 is after the 0..239
// visible rows and leaves 20 scanlines for the 1024-entry parser.
// Previously restarting the parser at 224 temporarily invalidated the
// visible bottom-row lists (native RED: one row overrun near y227).
wire spr_frame_start=ce_pix&&(hcnt==10'd0)&&(vcnt==10'd224);
wire spr_parse_start=ce_pix&&(hcnt==10'd0)&&(vcnt==10'd240);
wire [11:0] kc_ram_addr,snap_live_addr;
wire [15:0] kc_ram_data,snap_legacy_data,r2_sprite_snapshot_data;
wire snap_busy,r2_sprite_snapshot_busy,kc_busy;
assign kc_ram_data=(game_id==3'd4)?r2_sprite_snapshot_data:snap_legacy_data;wire [15:0] kc_overrun;wire [13:0] kc_pix;wire [1:0] kc_prio;
assign vspra=snap_live_addr;
kaneko_bonk_spr_buffer u_sprbuf(.clk(clk_sys),.rst(rst_sys|~game_ready),.frame_start(spr_frame_start),.live_addr(snap_live_addr),.live_data(vsprq),
 .render_addr(kc_ram_addr),.render_data(snap_legacy_data),.busy(snap_busy));
// Rally2-only coherent live sprite shadow. No clock, CPU CE or SDRAM
// changes. All other game IDs retain the original tested Bonk buffer.
// DO NOT release before actual FPGA M10K inference, full game MAME RGB,
// original PCB phase and fully constrained all-corner physical TimeQuest.
kaneko_rally2_coherent_sprite u_r2_sprite_snapshot(
 // Original MAME soft reset retains sprite RAM and bank identity until
 // the original CPU clears it; only ROM-unready/PLL loss is cold reset.
 .clk(clk_sys),.rst(rst_por|~game_ready),.warm_rst(rst_sys|~game_ready),
 .frame_start(spr_frame_start),
 .cpu_we(cpu_sprite_write_accepted&&(game_id==3'd4)),
 .cpu_addr(cpu_sprite_write_addr),.cpu_data(cpu_sprite_write_data),
 .cpu_be(cpu_sprite_write_be),.render_addr(kc_ram_addr),
 .render_data(r2_sprite_snapshot_data),.busy(r2_sprite_snapshot_busy));
kaneko_kc002_line_sys #(.SPRITES(1024),.SDR_AW(SDR_AW)) u_kc002(
 .clk(clk_sys),.rst(rst_sys|~game_ready),.frame_start(spr_parse_start),.line_start(line_start),.current_y(vcnt),
 .sprite_count(11'd1024),.is_rally2(game_id==3'd4),.sprite_xoffs(16'd0),.sprite_yoffs(16'd0),.visarea_min_y(9'd0),.wide_screen(1'b1),.fliptype(1'b0),
 .clip_x0(10'd0),.clip_x1(10'd319),.clip_y0(10'd0),.clip_y1(10'd239),.ram_addr(kc_ram_addr),.ram_data(kc_ram_data),.regs_flat(sprflat),
 .rom_base(25'h280000),.sdr_req(spr_req),.sdr_addr(spr_addr),.sdr_ack(spr_ack),.sdr_dout(spr_dout),
 .rd_x(sx),.spr_pix(kc_pix),.spr_prio(kc_prio),.busy(kc_busy),.overrun(kc_overrun));
wire [14:0] tile_pen;kaneko_bonk_mixer u_mix(.layer_solid(mix_solid),.layer_cat_f(mix_cat),.layer_colour_f(mix_colour),.layer_pix_f(mix_pix),.spr_pix(kc_pix),.spr_prio(kc_prio),.pen(tile_pen),.prio_out(),.sprite_won());
assign vpala=tile_pen;
kaneko_bonk_audio #(.SDR_AW(SDR_AW),.BASE0(25'h1180000),.BASE1(25'h1300000)) u_audio(
 .clk(clk_sys),.rst(rst_sys|~game_ready),.wr0(oki0_we),.wr1(oki1_we),.din(oki_din),.bank0_we(b0we),.bank1_we(b1we),.bank_data(bank),
 .q0(oki_q0),.q1(oki_q1),.mono(audio_mono),.pcm_ce(audio_pcm_ce),.sdr_req(aud_req),.sdr_addr(aud_addr),.sdr_ack(aud_ack),.sdr_dout(aud_dout));
wire audio_pcm_ce;wire signed [15:0] audio_left,audio_right;
kaneko_rally2_stereo u_rally2_stereo(.clk(clk_sys),.rst(rst_sys|~game_ready),.pcm_ce(audio_pcm_ce),.enable(status[61]),.mono(audio_mono),.audio_l(audio_left),.audio_r(audio_right));
assign AUDIO_L=audio_left;assign AUDIO_R=audio_right;
reg [1:0] ce_d,de_d,hs_d,vs_d;always @(posedge clk_sys)begin if(rst_sys)begin ce_d<=0;de_d<=0;hs_d<=0;vs_d<=0;end else begin ce_d<={ce_d[0],ce_pix};de_d<={de_d[0],de};hs_d<={hs_d[0],hs};vs_d<={vs_d[0],vs};end end
assign video_ce=ce_d[1];
wire [4:0] pg=vpalq[14:10],pr=vpalq[9:5],pb=vpalq[4:0];
assign video_rgb=display_enable?{pr,pr[4:2],pg,pg[4:2],pb,pb[4:2]}:24'd0;
assign video_hs=hs_d[1];
assign video_vs=vs_d[1];
assign video_de=de_d[1];
endmodule
