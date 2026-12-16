// OPTIONAL P005 sound SRAM alternate; not active baseline.
// SPDX-License-Identifier: GPL-3.0-or-later
// Pocket interface adaptation of Meathax/rmonic79's pinned platform wiring.
// Original board/audio/video modules and notices remain in upstream.
// All ports are synchronous to clk_sys except none: CDC belongs in the APF adapter.
// ROM admission, length/integrity and final FIFO retirement belong in the APF adapter.
module zeroteam_pocket_native_p005(
    input wire clk_sys, clk_cpu, pll_locked, sdram_ready, host_reset, transport_epoch_reset,
    input wire asset_valid, rom_download, word_wr,
    input wire [26:0] word_address,
    input wire [15:0] word_data,
    output wire download_wait, download_busy,
    input wire sound_mem_reset,sound_online,
    output wire sound_req_valid,
    input wire sound_req_ready,
    output wire [16:0] sound_word_addr,
    input wire sound_rsp_valid,
    output wire sound_rsp_ready,
    input wire sound_rsp_error,sound_rsp_write,
    input wire [15:0] sound_rsp_data,
    output wire sound_program_fault,
    input wire [15:0] joy0, joy1, joy2, joy3, dsw, system_config,
    input wire menu_pause, flip_screen,
    output wire [23:0] sd_addr [0:3],
    output wire [15:0] sd_write_data,
    output wire [3:0] sd_req,
    input wire [3:0] sd_ack,
    input wire [15:0] sd_data [0:3],
    output wire sd_write,
    output wire [1:0] sd_len0,
    input wire sd_beat0,
    output wire [15:0] audio_l, audio_r,
    output wire audio_sample,
    output wire [23:0] video_rgb,
    output wire video_hs, video_vs, video_de, video_ce,
    output wire game_reset
);
wire reset, reset_audio, reset_video, sound_program_ready;
// While reset is asserted, the first tagged byte must be stable before
// the original full consecutive-ready hold can expire. Current-byte ready
// is NOT a runtime reset gate after the guard releases.
wire reset_cause = host_reset || transport_epoch_reset || !pll_locked || !sdram_ready ||
                   !asset_valid || rom_download || download_busy || word_wr ||
                   sound_program_fault || (reset && !sound_program_ready);
pocket_release_guard guard(.clk(clk_sys),.blocked(reset_cause),.reset(reset),.reset_audio(reset_audio),.reset_video(reset_video));
wire [7:0] p1,p2,p3,p4,coins;
wire [15:0] system_port;
wire [15:0] joy_all=joy0|joy1|joy2|joy3;
ZeroTeam_inputs inputs(
    .joy0(joy0),.joy1(joy1),.joy2(joy2),.joy3(joy3),
    .system_config(system_config),.service_credit(joy_all[13]),.service_test(joy_all[14]),
    .p1(p1),.p2(p2),.p3(p3),.p4(p4),.coin(coins),.system_port(system_port)
);
reg pause_toggle=0,old_pause=0;
always @(posedge clk_sys) begin
    old_pause<=joy_all[12];
    if(reset) pause_toggle<=0;
    else if(joy_all[12] && !old_pause) pause_toggle<=!pause_toggle;
end
wire cpu_idle,cop_busy;
wire pause_request=pause_toggle || menu_pause;
wire cpu_park=pause_request && cpu_idle;
wire paused=cpu_park && !cop_busy;
wire main_req,cop_req,main_valid,cop_valid,gfx_req,gfx_valid;
wire [23:0] main_address,cop_address,gfx_address;
wire [15:0] main_data,cop_data;
wire [31:0] gfx_data;
wire [2:0] gfx_kind;
wire sprite_rom_req,sprite_rom_valid,sprite_rom_half;
wire [23:0] sprite_rom_address;
wire [31:0] sprite_rom_data;
wire [17:0] oki_address;
wire [7:0] oki_data;
wire oki_valid;
ZeroTeam_rom_bridge roms (
    .clk(clk_sys),.reset(transport_epoch_reset),.ready(sdram_ready),.download(rom_download),
    .word_wr(word_wr),.word_address(word_address),.word_data(word_data),
    .download_wait(download_wait),.download_busy(download_busy),.gfx_req(gfx_req),.gfx_address(gfx_address),
    .gfx_kind(gfx_kind),.gfx_data(gfx_data),.gfx_valid(gfx_valid),
    .spr_req(sprite_rom_req),.spr_address(sprite_rom_address),.spr_data(sprite_rom_data),
    .spr_valid(sprite_rom_valid),.spr_half(sprite_rom_half),
    .len0(sd_len0),.beat0(sd_beat0),
    .main_req(main_req),.main_address(main_address),.main_data(main_data),.main_valid(main_valid),
    .cop_req(cop_req),.cop_address(cop_address),.cop_data(cop_data),.cop_valid(cop_valid),
    .oki_address(oki_address),.oki_data(oki_data),.oki_valid(oki_valid),
    .addr0(sd_addr[0]),.addr1(sd_addr[1]),.addr2(sd_addr[2]),.addr3(sd_addr[3]),
    .din0(sd_write_data),.we0(sd_write),.req0(sd_req[0]),.req1(sd_req[1]),
    .req2(sd_req[2]),.req3(sd_req[3]),.ack0(sd_ack[0]),.ack1(sd_ack[1]),
    .ack2(sd_ack[2]),.ack3(sd_ack[3]),.dout0(sd_data[0]),.dout1(sd_data[1]),
    .dout2(sd_data[2]),.dout3(sd_data[3])
);
wire [10:0] bg_address,mg_address,fg_address,tx_address,spr_address,pal_address;
wire [15:0] bg_data,mg_data,fg_data,tx_data,spr_data,pal_data;
wire [15:0] bg_x,bg_y,mg_x,mg_y,fg_x,fg_y;
wire bg_enable,mg_enable,fg_enable,tx_enable,spr_enable,crtc_flip;
wire snd_cs,snd_wr,snd_rd;
wire [4:1] snd_address;
wire [15:0] snd_write_data,snd_read_data;
wire native_ce,native_hb,native_vb,native_hs,native_vs,native_de;
wire [7:0] game_r,game_g,game_b;
wire pixel_strobe,pixel_display;
ssbus_if ss_workram(),ss_txt(),ss_scroll(),ss_spr(),ss_cpu(),ss_bank();
ssbus_if ss_copa(),ss_copr(),ss_bg(),ss_fg(),ss_pal(),ss_crtc();
`define ZERO_IDLE_STATE(s) assign s.data=0;assign s.addr=0;assign s.select=0;assign s.write=0;assign s.read=0;assign s.query=0;
`ZERO_IDLE_STATE(ss_workram) `ZERO_IDLE_STATE(ss_txt) `ZERO_IDLE_STATE(ss_scroll)
`ZERO_IDLE_STATE(ss_spr) `ZERO_IDLE_STATE(ss_cpu) `ZERO_IDLE_STATE(ss_bank)
`ZERO_IDLE_STATE(ss_copa) `ZERO_IDLE_STATE(ss_copr) `ZERO_IDLE_STATE(ss_bg)
`ZERO_IDLE_STATE(ss_fg) `ZERO_IDLE_STATE(ss_pal) `ZERO_IDLE_STATE(ss_crtc)
`undef ZERO_IDLE_STATE
Raiden2_main_top #(.SS_IDX_SPR(7),.SS_IDX_CPU(8),.SS_IDX_BANK(3),
    .SS_IDX_COPA(11),.SS_IDX_COPR(15),.HS_ENABLED(0),.IRQ_HALF_CAPTURE(1)) board (
    .clk(clk_sys),.clk_cpu(clk_cpu),.reset(reset),.board_dx(1'b0),.clk_sel(3'd0),
    .pause(pause_request),.cpu_idle(cpu_idle),.cop_busy_out(cop_busy),
    .hs_access(1'b0),
    .hs_write(1'b0),.hs_address(17'd0),.hs_data_in(8'd0),.hs_data_out(),
    .p1_input(p1),.p2_input(p2),.p3_input(p3),.p4_input(p4),
    .dsw_input(dsw),.dsw2_input(16'hffff),.system_input(system_port),
    .main_rom_rdata(main_data),.main_rom_ready(main_valid),
    .main_rom_addr(main_address),.main_rom_req(main_req),
    .cop_rom_rdata(cop_data),.cop_rom_ready(cop_valid),
    .cop_rom_addr(cop_address),.cop_rom_req(cop_req),
    .vblank_in(native_vb),.ioctl_download(rom_download),
    .snd_cs(snd_cs),.snd_addr(snd_address),.snd_wr(snd_wr),.snd_rd(snd_rd),
    .snd_wdata(snd_write_data),.snd_rdata(snd_read_data),
    .text_vram_addr(tx_address),.text_vram_data(tx_data),
    .spr_vram_addr(spr_address),.spr_vram_data(spr_data),
    .bg_vram_addr(bg_address),.bg_vram_data(bg_data),
    .mg_vram_addr(mg_address),.mg_vram_data(mg_data),
    .fg_vram_addr(fg_address),.fg_vram_data(fg_data),
    .pal_vram_addr(pal_address),.pal_vram_data(pal_data),
    .crtc_layer_en_bg(bg_enable),.crtc_layer_en_mg(mg_enable),
    .crtc_layer_en_fg(fg_enable),.crtc_layer_en_text(tx_enable),.crtc_layer_en_spr(spr_enable),
    .crtc_flip_screen(crtc_flip),.crtc_scroll_bg_x(bg_x),.crtc_scroll_bg_y(bg_y),
    .crtc_scroll_mg_x(mg_x),.crtc_scroll_mg_y(mg_y),
    .crtc_scroll_fg_x(fg_x),.crtc_scroll_fg_y(fg_y),.main_shared_rdata(16'hffff),
    .ss_bg(ss_bg),.ss_fg(ss_fg),.ss_pal(ss_pal),.ss_crtc(ss_crtc),
    .ss_workram(ss_workram),.ss_txt(ss_txt),.ss_scroll(ss_scroll),.ss_spr(ss_spr),
    .ss_cpu(ss_cpu),.ss_bank(ss_bank),.ss_copa(ss_copa),.ss_copr(ss_copr),.ss_cpu_reload(1'b0)
);
ZeroTeam_audio_p005_extmem #(.ROM_BASE(27'h560000),.EXT_WORD_BASE(17'h18000),.EXTERNAL_PROGRAM_ROM(1)) audio (
    .clk(clk_sys),.reset(reset_audio),.pause(paused),
    .ioctl_download(rom_download),.ioctl_wr(word_wr),.ioctl_addr(word_address),.ioctl_dout(word_data),
    .snd_cs(snd_cs),.snd_addr(snd_address[3:1]),.snd_wr(snd_wr),.snd_rd(snd_rd),
    .snd_wdata(snd_write_data),.snd_rdata(snd_read_data),.coin_input(coins),
    .oki_rom_addr(oki_address),.oki_rom_data(oki_data),.oki_rom_ok(oki_valid),
    .out_l(audio_l),.out_r(audio_r),.out_sample(audio_sample),
    .ext_mem_reset(sound_mem_reset),.ext_mem_online(sound_online),
    .ext_req_valid(sound_req_valid),.ext_req_ready(sound_req_ready),.ext_req_word_addr(sound_word_addr),
    .ext_rsp_valid(sound_rsp_valid),.ext_rsp_ready(sound_rsp_ready),
    .ext_rsp_error(sound_rsp_error),.ext_rsp_write(sound_rsp_write),.ext_rsp_data(sound_rsp_data),
    .ext_program_ready(sound_program_ready),.ext_program_fault(sound_program_fault)
);
ZeroTeam_video #(.SEPARATE_TIMING_RESET(1)) video (
    .clk(clk_sys),.reset(reset_video),.timing_reset(transport_epoch_reset),
    .layer_enable({spr_enable,tx_enable,fg_enable,mg_enable,bg_enable}),
    .flip_screen(crtc_flip ^ flip_screen),
    .bg_x(bg_x),.bg_y(bg_y),.mg_x(mg_x),.mg_y(mg_y),.fg_x(fg_x),.fg_y(fg_y),
    .tx_x(16'd0),.tx_y(16'd0),.bg_address(bg_address),.mg_address(mg_address),
    .fg_address(fg_address),.tx_address(tx_address),.spr_address(spr_address),.pal_address(pal_address),
    .bg_data(bg_data),.mg_data(mg_data),.fg_data(fg_data),.tx_data(tx_data),.spr_data(spr_data),.pal_data(pal_data),
    .rom_request(gfx_req),.rom_address(gfx_address),.rom_kind(gfx_kind),.rom_data(gfx_data),.rom_valid(gfx_valid),
    .sprite_rom_request(sprite_rom_req),.sprite_rom_address(sprite_rom_address),
    .sprite_rom_data(sprite_rom_data),.sprite_rom_valid(sprite_rom_valid),.sprite_rom_half(sprite_rom_half),
    .ce_pixel(native_ce),.display_enable(native_de),.hblank(native_hb),.vblank(native_vb),
    .hsync(native_hs),.vsync(native_vs),.r(game_r),.g(game_g),.b(game_b),
    .pixel_strobe(pixel_strobe),.pixel_display(pixel_display)
);
// RGB completes late in its native pixel period. Sample the completed RGB and
// its DE together, with sync/vertical blank delayed by the same whole pixel.
reg sync_h=0,sync_v=0,sync_vb=1,sync_hb=1;
reg [7:0] px_r=0,px_g=0,px_b=0;
reg px_hs=0,px_vs=0,px_hb=1,px_vb=1,px_ce=0;
always @(posedge clk_sys) begin
    px_ce<=native_ce;
    if(native_ce) begin
        px_r<=reset?8'd0:game_r;px_g<=reset?8'd0:game_g;px_b<=reset?8'd0:game_b;
        // HBlank must keep describing every line, including vertical blank: sys
        // arcade_video samples VBlank only on a falling HBlank edge, so an HBlank
        // folded with DE never reports VBlank and forced-scandoubler output
        // produced no frames (sim/run_video_chain.sh: 0 frames old, 8 new).
        px_hb<=reset || (sync_vb ? sync_hb : !pixel_display);px_vb<=sync_vb;
        px_hs<=sync_h;px_vs<=sync_v;
    end
    // The raster counters advance on native_ce, but the mixer captures
    // that NEW pixel one clk later. Align sync metadata to the same edge.
    // px_ce is native_ce delayed by one clock; RGB/DE output latency stays unchanged.
    if(px_ce) begin
        sync_h<=native_hs;sync_v<=native_vs;sync_vb<=native_vb;sync_hb<=native_hb;
    end
end
assign video_rgb={px_r,px_g,px_b};
assign video_hs=px_hs;
assign video_vs=px_vs;
assign video_de=!px_hb && !px_vb;
assign video_ce=px_ce;
assign game_reset=reset;
endmodule
