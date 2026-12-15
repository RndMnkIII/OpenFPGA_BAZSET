/* Pocket-facing synchronous board boundary, P001.
 * The upstream circuit is reused unchanged. APF CDC and memory adaptation
 * will be attached at this interface; not a complete Pocket top.
 */
module sega_pocket_external_board_boundary #(parameter integer WBML_CHEATS_ENABLE=0, MAME_DAC_RGB=0, WBML_HISCORE_ENABLE=0, WBML_JUKEBOX_ENABLE=0)(
    input wire clk_sys, reset, ready, pause,
    input wire [31:0] sysmode,
    input wire [7:0] inp0, inp1, inp2, dip0, dip1,
    input wire rom_write,
    input wire [24:0] rom_addr,
    input wire [7:0] rom_byte,
    input wire enhanced_stereo,
    input wire [128:0] cheat_code,
    input wire cheat_clear,cheat_enable,
    input wire music_allowed,jukebox_on,jukebox_pause,
    input wire [7:0] jukebox_id,
    output wire jukebox_busy,
    input wire score_pause_request,score_ram_write,score_mode_eligible,
    input wire [15:0] score_ram_addr,
    input wire [7:0] score_ram_wdata,
    output wire [7:0] score_ram_rdata,
    output wire score_ram_quiescent,
    output wire pixel_ce, hblank, vblank, hs, vs,
    output wire [23:0] rgb,
    output wire [15:0] audio_l, audio_r,
    output wire mux_clock,
        input tile_word_ready,tile_word_valid,
        input [15:0] tile_word_data,
        output tile_word_req,
        output [15:0] tile_word_addr,
        output tile_fetch_fault,
        input sprite_word_ready,sprite_word_valid,
        input [15:0] sprite_word_data,
        output sprite_word_req,
        output [15:0] sprite_word_addr,
        output sprite_fetch_fault
);
    wire board_reset = reset | !ready;
    wire [8:0] hp, vp;
    wire [11:0] px, raster;
    wire [15:0] mono, mix_l, mix_r;
    wire [7:0] psg0, psg1;
    wire [7:0] hs_read;
    wire score_granted;
    wire score_allowed = score_ram_addr==16'hc101 || (score_ram_addr>=16'hc179 && score_ram_addr<=16'hc180);
    assign score_ram_quiescent=WBML_HISCORE_ENABLE&&ready&&!reset&&score_granted;
    assign score_ram_rdata=score_ram_quiescent&&score_allowed?hs_read:8'd0;
    wire color_prom_active;
    wire [23:0] legacy_rgb,accurate_rgb;
    SEGASYSTEM1_POCKET_EXT #(.WBML_HISCORE_ENABLE(WBML_HISCORE_ENABLE),.WBML_JUKEBOX_ENABLE(WBML_JUKEBOX_ENABLE)) board(
    .tile_word_ready(tile_word_ready),.tile_word_valid(tile_word_valid),.tile_word_data(tile_word_data),
    .tile_word_req(tile_word_req),.tile_word_addr(tile_word_addr),.tile_fetch_fault(tile_fetch_fault),
    .sprite_word_ready(sprite_word_ready),.sprite_word_valid(sprite_word_valid),.sprite_word_data(sprite_word_data),
    .sprite_word_req(sprite_word_req),.sprite_word_addr(sprite_word_addr),.sprite_fetch_fault(sprite_fetch_fault),
      .clk40M(clk_sys), .reset(board_reset),
      .INP0(inp0), .INP1(inp1), .INP2(inp2), .DSW0(dip0), .DSW1(dip1),
      .system2(sysmode[0]), .debug_audio_unmute(1'b0),
      .choplift_vram_wait_fix(sysmode[7:0]==8'h41 && sysmode[23:16]==8'hC4 && sysmode[31:24]==8'h52),
      .rowscroll(sysmode[6]), .quirks(sysmode[15:8]), .mux_clock(mux_clock),
      .PH(hp), .PV(vp), .PCLK_EN(pixel_ce), .POUT(px),.color_prom_active(color_prom_active),
      .SOUT(mono), .PSG0_STEM(psg0), .PSG1_STEM(psg1),
      .ROMCL(clk_sys), .ROMAD(rom_addr), .ROMDT(rom_byte), .ROMEN(rom_write && !ready),
      .PAUSE_N(!(pause||(WBML_JUKEBOX_ENABLE&&jukebox_pause))), .HSAD(WBML_HISCORE_ENABLE&&(score_granted&&score_allowed)?score_ram_addr:16'd0), .HSDO(hs_read),
      .HSDI(WBML_HISCORE_ENABLE?score_ram_wdata:8'd0), .HSWE(score_ram_quiescent&&score_allowed&&score_ram_write),
      .SCORE_PAUSE_REQUEST(WBML_HISCORE_ENABLE&&ready&&score_pause_request),.SCORE_MODE_ELIGIBLE(WBML_HISCORE_ENABLE&&ready&&score_mode_eligible),.SCORE_RAM_QUIESCENT(score_granted),
      .music_allowed(WBML_JUKEBOX_ENABLE&&music_allowed),.jukebox_on(WBML_JUKEBOX_ENABLE&&jukebox_on),
      .jukebox_id(WBML_JUKEBOX_ENABLE?jukebox_id:8'd0),.jukebox_busy(jukebox_busy),
      .CHEAT_CODE(WBML_CHEATS_ENABLE?cheat_code:129'd0),
      .CHEAT_CLEAR(WBML_CHEATS_ENABLE?cheat_clear:1'b1),
      .CHEAT_ENABLE(WBML_CHEATS_ENABLE?cheat_enable:1'b0),
      .show_banks(1'b0), .flip_screen(1'b0), .test1(3'd0), .test2(3'd0), .test3(3'd0), .test4(3'd0)
    );
    HVGEN raster_timing(
      .HPOS(hp), .VPOS(vp), .CLK(clk_sys), .PCLK_EN(pixel_ce), .iRGB(px),
      .oRGB(raster), .HBLK(hblank), .VBLK(vblank), .HSYN(hs), .VSYN(vs),
      .H240(sysmode[2]), .HOFFS(4'sd0), .VOFFS(4'sd0)
    );
    assign legacy_rgb = {
      raster[3:0],raster[3:0],raster[7:4],raster[7:4],raster[11:8],raster[11:8]};
    generate if(MAME_DAC_RGB) begin: palette_dac_path
      pocket_palette_dac dac(raster,color_prom_active,accurate_rgb);
    end else begin: legacy_palette_path
      assign accurate_rgb=legacy_rgb;
    end endgenerate
    assign rgb=board_reset?24'd0:accurate_rgb;
    bz_sega_dual_psg_stereo mixer(
      .clk(clk_sys), .reset(board_reset), .enhanced_stereo(enhanced_stereo),
      .original_mono_pcm(mono), .psg_2mhz(psg0), .psg_4mhz(psg1),
      .audio_l(mix_l), .audio_r(mix_r)
    );
    assign audio_l = board_reset ? 16'd0 : mix_l;
    assign audio_r = board_reset ? 16'd0 : mix_r;
endmodule

