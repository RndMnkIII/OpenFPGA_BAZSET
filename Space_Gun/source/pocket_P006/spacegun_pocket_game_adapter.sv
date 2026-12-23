//
//  This program is free software; you can redistribute it and/or modify it
//  under the terms of the GNU General Public License as published by the Free
//  Software Foundation; either version 2 of the License, or (at your option)
//  any later version.
//
//  This program is distributed in the hope that it will be useful, but WITHOUT
//  ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or
//  FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License for
//  more details.
//
//  You should have received a copy of the GNU General Public License along
//  with this program; if not, write to the Free Software Foundation, Inc.,
//  51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.
//
// P001 candidate. Derived from SGV3_370 Space_Gun.sv (GPL-2.0-or-later).
// Platform-neutral arcade board + unchanged memory-client bridges.
// Not an APF top; physical controller/CDC and download completion remain external.
`default_nettype none
module spacegun_pocket_game_adapter #(parameter USE_EXTERNAL_CPU_RAM=1'b0, parameter USE_FLAT_ROM_DOWNLOAD=1'b0, parameter POCKET_SDRAM_QUIESCE=1'b0) (
 input wire clk_sys, pll_locked, core_reset, sdram_ready, rom_verified,
 input wire ioctl_download, ioctl_wr,
 input wire [26:0] ioctl_addr, input wire [7:0] ioctl_index, ioctl_dout,
 output wire ioctl_wait, download_idle, rom_byte_ready,
 input wire [7:0] dswa_game, dswb, io_in0, io_in2, gun_x1, gun_y1, gun_x2, gun_y2,
 input wire diag_clear_sys,
 output wire board_video_ce, board_hblank, board_vblank, board_hsync, board_vsync,
 output wire [8:0] board_video_hcount, board_video_vcount,
 output wire [7:0] board_video_r, board_video_g, board_video_b,
 output wire signed [15:0] board_sound_l, board_sound_r,
 output wire board_recoil1, board_recoil2,
 output wire [7:0] eeprom_host_q, output wire eeprom_host_busy, eeprom_wrote,
 output wire [24:1] download_sdram_addr, a_rom_sdram_addr, b_rom_sdram_addr, gfx_sdram_addr,
 output wire download_sdram_wrl, download_sdram_wrh, download_sdram_req,
 output wire [15:0] download_sdram_din,
 output wire a_rom_sdram_req, b_rom_sdram_req, gfx_sdram_req,
 output wire [3:0] gfx_sdram_len,
 input wire download_sdram_ack, sdram_ack1, sdram_ack2, sdram_ack3,
 input wire [15:0] sdram_dout1, sdram_dout2, sdram_burst_dout,
 input wire sdram_burst_valid,
 input wire sdram_quiescent,
 output wire sg_dbg_bg_build_miss, sg_dbg_sprite_line_overrun,
 output wire [16:0] sram_a,
 inout wire [15:0] sram_dq,
 output wire sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n,
 output wire board_reset_o,ram_backend_drained,ram_same_lane_conflict,
 output wire [3:0] ram_peak_writes
);
wire direct_video = 1'b0;
wire eeprom_host_load = ioctl_download && ioctl_index == 8'd1;
wire dl_main_wr, dl_sub_wr, dl_scn_wr, dl_sprite_wr, dl_map_wr, dl_adpcma_wr, dl_adpcmb_wr;
wire [26:0] dl_region_addr;
wire reset;
spacegun_download_router u_download_router (
	.ioctl_download(ioctl_download), .ioctl_wr(ioctl_wr && rom_byte_ready),
	.ioctl_index(ioctl_index[7:0]), .ioctl_addr(ioctl_addr),
	.main_wr(dl_main_wr), .sub_wr(dl_sub_wr), .scn_wr(dl_scn_wr),
	.sprite_wr(dl_sprite_wr), .map_wr(dl_map_wr), .adpcma_wr(dl_adpcma_wr),
	.adpcmb_wr(dl_adpcmb_wr), .region_addr(dl_region_addr)
);

wire [6:0] download_ready;

generate if(USE_FLAT_ROM_DOWNLOAD) begin:g_flat_rom
 spacegun_flat_rom_download_bridge u_flat(
  .clk(clk_sys),.reset(~pll_locked),
  .region_wr({dl_adpcmb_wr,dl_adpcma_wr,dl_map_wr,dl_sprite_wr,dl_scn_wr,dl_sub_wr,dl_main_wr}),
  .flat_byte_addr(ioctl_addr),.data(ioctl_dout),.ready(download_ready),
  .sdram_addr(download_sdram_addr),.sdram_wrl(download_sdram_wrl),.sdram_wrh(download_sdram_wrh),
  .sdram_din(download_sdram_din),.sdram_req(download_sdram_req),.sdram_ack(download_sdram_ack));
end else begin:g_legacy_rom
spacegun_rom_download_bridge u_rom_download (
	.clk(clk_sys), .reset(~pll_locked), .main_wr(dl_main_wr), .main_addr(dl_region_addr[18:0]),
	.z80_wr(dl_sub_wr), .z80_addr(dl_region_addr[17:0]), .tile_wr(dl_scn_wr),
	.tile_addr(dl_region_addr[18:0]), .sprite_wr(dl_sprite_wr), .sprite_addr(dl_region_addr[21:0]),
	.spritemap_wr(dl_map_wr), .spritemap_addr(dl_region_addr[18:0]),
	.adpcm_a_wr(dl_adpcma_wr), .adpcm_a_addr(dl_region_addr[18:0]),
	.adpcm_b_wr(dl_adpcmb_wr), .adpcm_b_addr(dl_region_addr[18:0]),
	.data(ioctl_dout), .ready(download_ready), .sdram_addr(download_sdram_addr),
	.sdram_wrl(download_sdram_wrl), .sdram_wrh(download_sdram_wrh),
	.sdram_din(download_sdram_din), .sdram_req(download_sdram_req),
	.sdram_ack(download_sdram_ack));
end endgenerate

wire selected_download_ready =
    (ioctl_addr < 27'h080000) ? download_ready[0] :
    (ioctl_addr < 27'h0c0000) ? download_ready[1] :
    (ioctl_addr < 27'h140000) ? download_ready[2] :
    (ioctl_addr < 27'h540000) ? download_ready[3] :
    (ioctl_addr < 27'h5c0000) ? download_ready[4] :
    (ioctl_addr < 27'h640000) ? download_ready[5] :
    (ioctl_addr < 27'h6c0000) ? download_ready[6] : 1'b1;
wire rom_reset = ~sdram_ready || eeprom_host_busy ||
    (ioctl_download && (ioctl_index[7:0] == 8'd0 || ioctl_index[7:0] == 8'd254)) || ~(&download_ready);
// Critical hardware boot interlock: MiSTer may start index-0 streaming as soon
// as the core is loaded. Do not accept byte zero until SDRAM has completed its
// JEDEC PRECHARGE/refresh/LOAD-MODE sequence, otherwise the 68000 reset vectors
// at the head of the stream can be discarded while the controller is in init.
assign ioctl_wait = ioctl_download && ioctl_index[7:0] == 8'd0 && (!sdram_ready || (ioctl_wr && !selected_download_ready));
assign download_idle = &download_ready;
assign rom_byte_ready = sdram_ready && selected_download_ready && ioctl_addr < 27'h6c0000 && ioctl_index == 8'd0;
wire base_reset = core_reset || !pll_locked || !rom_verified || rom_reset;
reg reset_wait=1'b1;
// Soft reset drains already accepted CPU RAM writes; never reset the queue
// for ordinary game resets. Do not reassert reset on normal backend activity.
always @(posedge clk_sys)begin
 if(base_reset)reset_wait<=1;
 else if(POCKET_SDRAM_QUIESCE ? ((!USE_EXTERNAL_CPU_RAM||ram_backend_drained)&&sdram_quiescent) : ram_backend_drained)reset_wait<=0;
end
// Pocket: hold clients in reset until controller and optional SRAM backend have retired old traffic.
// P077: registered, the unregistered cone was the worst clk_sys path in fit 1.
wire reset_next=base_reset||(POCKET_SDRAM_QUIESCE ? reset_wait : (USE_EXTERNAL_CPU_RAM&&reset_wait&&!ram_backend_drained));
reg reset_q=1'b1;
always @(posedge clk_sys) reset_q<=reset_next;
assign reset=reset_q;
assign board_reset_o=reset;
reg [2:0] cpu_phase;
always @(posedge clk_sys) begin
	if (reset) cpu_phase <= 3'd0;
	else       cpu_phase <= cpu_phase + 3'd1;
end
wire cpu_phi1 = (cpu_phase == 3'd7);
wire cpu_phi2 = (cpu_phase == 3'd3);
wire ram_a_req,ram_b_req,ram_a_accept,ram_b_accept,ram_a_done,ram_b_done,ram_a_active,ram_b_active;
wire[15:0] ram_a_addr,ram_b_addr,ram_a_wdata,ram_b_wdata,ram_a_rdata,ram_b_rdata;
wire[1:0] ram_a_mask,ram_b_mask;
generate if(USE_EXTERNAL_CPU_RAM) begin:g_sram
 // P077 fallback: SPACEGUN_SRAM_READ7 gives 72.9ns reads instead of 62.5ns.
`ifdef SPACEGUN_SRAM_READ7
 localparam integer SRAM_READ_CYCLES=7;
`else
 localparam integer SRAM_READ_CYCLES=6;
`endif
 spacegun_pocket_sram_engine #(.READ_CYCLES(SRAM_READ_CYCLES),.PHASE_SCHEDULE(1), .PREP_ADDR_WRITE(1)) engine(
  .clk(clk_sys),.cold_reset(!pll_locked),.bus_reset(reset),.write_epoch(cpu_phase==0||reset),
  .a_req(ram_a_req),.b_req(ram_b_req),.a_addr(ram_a_addr),.b_addr(ram_b_addr),.a_data(ram_a_wdata),.b_data(ram_b_wdata),
  .a_mask(ram_a_mask),.b_mask(ram_b_mask),.a_read_active(ram_a_active),.b_read_active(ram_b_active),
  .a_accept(ram_a_accept),.b_accept(ram_b_accept),.a_done(ram_a_done),.b_done(ram_b_done),.a_rdata(ram_a_rdata),.b_rdata(ram_b_rdata),
  .drained(ram_backend_drained),.same_lane_conflict(ram_same_lane_conflict),.peak_writes(ram_peak_writes),
  .sram_a(sram_a),.sram_dq(sram_dq),.sram_oe_n(sram_oe_n),.sram_we_n(sram_we_n),.sram_ub_n(sram_ub_n),.sram_lb_n(sram_lb_n));
end else begin:g_internal
 assign sram_a=17'd0;assign sram_dq=16'hzzzz;
 assign sram_oe_n=1;assign sram_we_n=1;assign sram_ub_n=1;assign sram_lb_n=1;
 assign ram_a_accept=0;assign ram_b_accept=0;assign ram_a_done=0;assign ram_b_done=0;
 assign ram_a_rdata=0;assign ram_b_rdata=0;
 assign ram_backend_drained=1;assign ram_same_lane_conflict=0;assign ram_peak_writes=0;
end endgenerate

wire [23:1] a_eab, b_eab;
wire a_asn, a_uds_n, a_lds_n, a_rwn, a_vpa_n, a_dtack_n;
wire b_asn, b_uds_n, b_lds_n, b_rwn, b_vpa_n, b_dtack_n;
wire [2:0] a_fc, b_fc;
wire [15:0] a_din, a_dout, b_din, b_dout;
wire [7:0] dbg_a_iack_level, dbg_b_iack_level;
wire dbg_a_iack_stb, dbg_b_iack_stb;
wire [15:0] dbg_gfx_fetches;

wire raster_irq4;
wire a_rom_req, b_rom_req, a_rom_ack, b_rom_ack;
wire [26:0] a_rom_addr, b_rom_addr;
wire [15:0] a_rom_sdram_data, b_rom_sdram_data;
wire sprite_map_req, sprite_map_ack;
wire [26:0] sprite_map_addr;
wire [15:0] sprite_map_sdram_data;
wire [24:1] sprite_map_sdram_addr;
wire [3:0] sprite_map_sdram_len;
wire sprite_map_sdram_req;
wire scn_gfx_req, scn_gfx_ack;
wire [24:1] scn_gfx_addr;
// SGJOY315 â€” production SDRAM bus is 16bit little-endian in byte lanes.
// u_scn_gfx_read collects {word1,word0} so its 32-bit result holds
// byte indices [3,2,1,0] rather than the MAME/MiSTer MRA TC0100SCN
// word order [0,1,2,3] expected by rtl/tc0100scn.sv.
// This exact nibble order mismatch corrupted the logo/title/HUD at
// hardware even though local-ROM Verilog video replay was clean.
// No other memory client (map, sprite 4-beat, YM ADPCM) needs this fix.
wire [31:0] scn_gfx_sdram_raw32;
wire [31:0] scn_gfx_sdram_data = {
    scn_gfx_sdram_raw32[7:0],
    scn_gfx_sdram_raw32[15:8],
    scn_gfx_sdram_raw32[23:16],
    scn_gfx_sdram_raw32[31:24]
};
wire sprite_gfx_req, sprite_gfx_ack;
wire [26:0] sprite_gfx_addr;
wire [31:0] sprite_gfx_sdram_data;
wire sprite_gfx_pair_req, sprite_gfx_pair_ack;
wire [26:0] sprite_gfx_pair_addr;
wire [63:0] sprite_gfx_pair_data;
assign sprite_gfx_ack=sprite_gfx_pair_ack;
assign sprite_gfx_sdram_data=sprite_gfx_pair_data[31:0];
wire [31:0] sprite_map_burst_data;
wire [4:0] gfx_client_req, gfx_client_ack, gfx_client_grant;
wire [4:0][24:1] gfx_client_addr;
wire [4:0][3:0] gfx_client_len;
wire adpcma_req, adpcmb_req, adpcma_ack, adpcmb_ack;
wire adpcma_sdram_req, adpcmb_sdram_req;
wire [18:0] adpcma_addr, adpcmb_addr;
wire [24:1] adpcma_word_addr, adpcmb_word_addr;
wire [7:0] adpcma_sample_data, adpcmb_sample_data;
wire adpcma_sample_ready, adpcmb_sample_ready;
wire [31:0] adpcma_burst_data, adpcmb_burst_data;
spacegun_cpu_board #(.USE_SDRAM_ROM(1'b1), .USE_SDRAM_GFX(1'b1), .USE_SDRAM_SPRITEMAP(1'b1), .USE_SDRAM_SAMPLES(1'b1), .USE_SDRAM_SPRITE_GFX(1'b1),.USE_EXTERNAL_RAM(USE_EXTERNAL_CPU_RAM)) u_spacegun_board (
	.clk(clk_sys), .extReset(reset), .pwrUp(reset),
	.enPhi1(cpu_phi1), .enPhi2(cpu_phi2), .irq4_pulse(raster_irq4), .video_diag_clear(diag_clear_sys),
    .direct_video(direct_video),
	.io_dswa(dswa_game), .io_dswb(dswb), .io_in0(io_in0), .io_in2(io_in2),
	.gun_x1(gun_x1), .gun_y1(gun_y1), .gun_x2(gun_x2), .gun_y2(gun_y2),
	.a_eab(a_eab), .a_asn(a_asn), .a_uds_n(a_uds_n), .a_lds_n(a_lds_n),
	.a_rwn(a_rwn), .a_fc(a_fc), .a_din(a_din), .a_dout(a_dout),
	.a_vpa_n(a_vpa_n), .a_dtack_n(a_dtack_n),
	.b_eab(b_eab), .b_asn(b_asn), .b_uds_n(b_uds_n), .b_lds_n(b_lds_n),
	.b_rwn(b_rwn), .b_fc(b_fc), .b_din(b_din), .b_dout(b_dout),
	.b_vpa_n(b_vpa_n), .b_dtack_n(b_dtack_n),
	.dbg_a_iack_level(dbg_a_iack_level), .dbg_b_iack_level(dbg_b_iack_level),
	.dbg_a_iack_stb(dbg_a_iack_stb), .dbg_b_iack_stb(dbg_b_iack_stb),
    .dbg_bg_build_miss(sg_dbg_bg_build_miss),
    .dbg_sprite_line_overrun(sg_dbg_sprite_line_overrun),
	.dbg_gfx_fetches(dbg_gfx_fetches),
	.video_hcount_o(board_video_hcount), .video_vcount_o(board_video_vcount),
    .video_ce(board_video_ce), .video_hblank_o(board_hblank),
	.video_vblank_o(board_vblank), .video_hsync_o(board_hsync),
	.video_vsync_o(board_vsync), .video_r_o(board_video_r),
	.video_g_o(board_video_g), .video_b_o(board_video_b),
	.recoil1_o(board_recoil1), .recoil2_o(board_recoil2),
	.sound_l_o(board_sound_l), .sound_r_o(board_sound_r)
	,.a_rom_req(a_rom_req), .a_rom_addr(a_rom_addr), .a_rom_ack(a_rom_ack), .a_rom_sdram_data(a_rom_sdram_data)
	,.b_rom_req(b_rom_req), .b_rom_addr(b_rom_addr), .b_rom_ack(b_rom_ack), .b_rom_sdram_data(b_rom_sdram_data)
	,.sprite_map_req_o(sprite_map_req), .sprite_map_addr_o(sprite_map_addr),
	 .sprite_map_ack_i(sprite_map_ack), .sprite_map_sdram_data(sprite_map_sdram_data)
	,.scn_gfx_req_o(scn_gfx_req), .scn_gfx_addr_o(scn_gfx_addr),
	 .scn_gfx_ack_i(scn_gfx_ack), .scn_gfx_sdram_data(scn_gfx_sdram_data)
	,.sprite_gfx_req_o(sprite_gfx_req), .sprite_gfx_addr_o(sprite_gfx_addr),
	 .sprite_gfx_ack_i(sprite_gfx_ack), .sprite_gfx_sdram_data(sprite_gfx_sdram_data)
	,.sprite_gfx_pair_req_o(sprite_gfx_pair_req), .sprite_gfx_pair_addr_o(sprite_gfx_pair_addr),
	 .sprite_gfx_pair_ack_i(sprite_gfx_pair_ack), .sprite_gfx_pair_data_i(sprite_gfx_pair_data)
	,.adpcma_req_o(adpcma_req), .adpcma_addr_o(adpcma_addr), .adpcma_ack_i(adpcma_ack), .adpcma_ready_i(adpcma_sample_ready), .adpcma_sdram_data(adpcma_sample_data)
	,.adpcmb_req_o(adpcmb_req), .adpcmb_addr_o(adpcmb_addr), .adpcmb_ack_i(adpcmb_ack), .adpcmb_ready_i(adpcmb_sample_ready), .adpcmb_sdram_data(adpcmb_sample_data)
	,.eeprom_host_load(eeprom_host_load), .eeprom_host_we(ioctl_wr)
	,.eeprom_host_addr(ioctl_addr[6:0]), .eeprom_host_data(ioctl_dout)
	,.eeprom_host_q_o(eeprom_host_q), .eeprom_host_busy_o(eeprom_host_busy), .eeprom_wrote_o(eeprom_wrote),
 .a_ram_req_o(ram_a_req),.a_ram_addr_o(ram_a_addr),.a_ram_wdata_o(ram_a_wdata),.a_ram_mask_o(ram_a_mask),.a_ram_read_active_o(ram_a_active),
 .a_ram_accept_i(ram_a_accept),.a_ram_done_i(ram_a_done),.a_ram_rdata_i(ram_a_rdata),
 .b_ram_req_o(ram_b_req),.b_ram_addr_o(ram_b_addr),.b_ram_wdata_o(ram_b_wdata),.b_ram_mask_o(ram_b_mask),.b_ram_read_active_o(ram_b_active),
 .b_ram_accept_i(ram_b_accept),.b_ram_done_i(ram_b_done),.b_ram_rdata_i(ram_b_rdata)
);
spacegun_sdram_read16 #(.BASE(27'h000000)) u_a_rom_read (
	.clk(clk_sys), .reset(reset), .read_req(a_rom_req), .byte_addr(a_rom_addr),
	.read_data(a_rom_sdram_data), .read_ack(a_rom_ack), .sdram_addr(a_rom_sdram_addr),
	.sdram_req(a_rom_sdram_req), .sdram_dout(sdram_dout1), .sdram_ack(sdram_ack1));
spacegun_sdram_read16 #(.BASE(27'h080000)) u_b_rom_read (
	.clk(clk_sys), .reset(reset), .read_req(b_rom_req), .byte_addr(b_rom_addr),
	.read_data(b_rom_sdram_data), .read_ack(b_rom_ack), .sdram_addr(b_rom_sdram_addr),
	.sdram_req(b_rom_sdram_req), .sdram_dout(sdram_dout2), .sdram_ack(sdram_ack2));
spacegun_sdram_burst_client #(.WORDS(1)) u_sprite_map_read (
	.clk(clk_sys), .reset(reset), .read_req(sprite_map_req), .read_addr(sprite_map_addr[24:1] + 24'h2a0000),
	.read_data(sprite_map_burst_data), .read_done(sprite_map_ack),
	.client_req(gfx_client_req[0]), .client_ack(gfx_client_ack[0]), .client_grant(gfx_client_grant[0]),
	.client_addr(gfx_client_addr[0]), .client_len(gfx_client_len[0]), .burst_data(sdram_burst_dout),
	.burst_valid(sdram_burst_valid));
	assign sprite_map_sdram_data = sprite_map_burst_data[15:0];
spacegun_sdram_burst_client #(.WORDS(2), .COMPACT_PAYLOAD(1)) u_scn_gfx_read (
	.clk(clk_sys), .reset(reset), .read_req(scn_gfx_req), .read_addr(scn_gfx_addr + 24'h060000),
	.read_data(scn_gfx_sdram_raw32), .read_done(scn_gfx_ack),
	.client_req(gfx_client_req[1]), .client_ack(gfx_client_ack[1]), .client_grant(gfx_client_grant[1]),
	.client_addr(gfx_client_addr[1]), .client_len(gfx_client_len[1]), .burst_data(sdram_burst_dout),
	.burst_valid(sdram_burst_valid));
spacegun_sample_cache #(.BASE_WORD(24'h2e0000)) u_adpcma_cache (
	.clk(clk_sys), .reset(reset), .sample_req(adpcma_req), .byte_addr(adpcma_addr),
	.sample_data(adpcma_sample_data), .sample_ready(adpcma_sample_ready),
	.sdram_req(adpcma_sdram_req), .sdram_addr(adpcma_word_addr),
	.sdram_done(adpcma_ack), .sdram_word(adpcma_burst_data[15:0]));
spacegun_sample_cache #(.BASE_WORD(24'h320000)) u_adpcmb_cache (
	.clk(clk_sys), .reset(reset), .sample_req(adpcmb_req), .byte_addr(adpcmb_addr),
	.sample_data(adpcmb_sample_data), .sample_ready(adpcmb_sample_ready),
	.sdram_req(adpcmb_sdram_req), .sdram_addr(adpcmb_word_addr),
	.sdram_done(adpcmb_ack), .sdram_word(adpcmb_burst_data[15:0]));
spacegun_sdram_burst_client #(.WORDS(1)) u_adpcma_read (
	.clk(clk_sys), .reset(reset), .read_req(adpcma_sdram_req), .read_addr(adpcma_word_addr),
	.read_data(adpcma_burst_data), .read_done(adpcma_ack),
	.client_req(gfx_client_req[2]), .client_ack(gfx_client_ack[2]), .client_grant(gfx_client_grant[2]),
	.client_addr(gfx_client_addr[2]), .client_len(gfx_client_len[2]), .burst_data(sdram_burst_dout),
	.burst_valid(sdram_burst_valid));
spacegun_sdram_burst_client #(.WORDS(1)) u_adpcmb_read (
	.clk(clk_sys), .reset(reset), .read_req(adpcmb_sdram_req), .read_addr(adpcmb_word_addr),
	.read_data(adpcmb_burst_data), .read_done(adpcmb_ack),
	.client_req(gfx_client_req[3]), .client_ack(gfx_client_ack[3]), .client_grant(gfx_client_grant[3]),
	.client_addr(gfx_client_addr[3]), .client_len(gfx_client_len[3]), .burst_data(sdram_burst_dout),
	.burst_valid(sdram_burst_valid));
spacegun_sdram_burst64_client #(.COMPACT_PAYLOAD(1)) u_sprite_gfx_read (
	.clk(clk_sys), .reset(reset), .read_req(sprite_gfx_pair_req), .read_addr(sprite_gfx_pair_addr[24:1] + 24'ha0000),
	.read_data(sprite_gfx_pair_data), .read_done(sprite_gfx_pair_ack),
	.client_req(gfx_client_req[4]), .client_ack(gfx_client_ack[4]), .client_grant(gfx_client_grant[4]),
	.client_addr(gfx_client_addr[4]), .client_len(gfx_client_len[4]), .burst_data(sdram_burst_dout),
	.burst_valid(sdram_burst_valid));
spacegun_sdram_burst16_arbiter #(.CLIENTS(5)) u_gfx_arbiter (
	.clk(clk_sys), .reset(reset), .client_req(gfx_client_req), .client_ack(gfx_client_ack),
	.client_grant(gfx_client_grant), .client_addr(gfx_client_addr), .client_len(gfx_client_len),
	.sdram_addr(gfx_sdram_addr), .sdram_len(gfx_sdram_len), .sdram_req(gfx_sdram_req), .sdram_ack(sdram_ack3));
reg board_vblank_d;
always @(posedge clk_sys) begin
	if (reset) board_vblank_d <= 1'b0;
	else       board_vblank_d <= board_vblank;
end
// MAME HOLD_LINE semantics: one request at the rising edge of vblank.
// The board then holds IRQ4 pending until each 68000 completes IACK.
assign raster_irq4 = board_vblank & ~board_vblank_d;
endmodule
`default_nettype wire
