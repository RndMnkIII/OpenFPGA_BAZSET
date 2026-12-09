// SPDX-License-Identifier: GPL-3.0-only
// Original 1991 Berlin Wall, Kaneko BW-002/VU-002 sprite subsystem
// integrated from alphanu1 GPL-3.0-or-later B.Rap Boys V3 b05 Native.
// All sprite list/render semantics remain in preserved donor modules.
// Exact MAME 0.289 Berlin-specific settings:
//   1024 sprite records; 256x256 raster; visible Y16..239;
//   sprite set_offsets(0,-64), fliptype=0, two word/nibble reads;
//   0x100000 authentic sprite gfx ROM bytes; 0x20000 zero-fill tail;
//   8bit/64bit SDRAM feeder address starts at ROM0 offset 0x40000.
module berlinwall_vu002_game_sprites #(
 parameter integer SDR_AW=25
)(
 input wire clk_sys,reset,
 input wire frame_start,
 input wire snapshot_admit,
 output wire snapshot_parser_done,
 input wire [255:0] original_sprite_regs_flat,
 output wire [11:0] sprite_ram_video_word,
 input wire [15:0] sprite_ram_video_data,
 output wire [1:0] sprite_sdr_req,
 output wire [1:0][SDR_AW:1] sprite_sdr_addr,
 input wire [1:0] sprite_sdr_ack,
 input wire [1:0][63:0] sprite_sdr_data,
 input wire [7:0] display_x,display_y_total,
 output wire [13:0] sprite_pixel,
 output wire [1:0] sprite_priority,
 output wire drawing_busy,
 output wire [15:0] overruns
);
 wire [15:0] reg0=original_sprite_regs_flat[15:0];
 wire keep_sprites=~reg0[2];
 wire [SDR_AW:1] sprite_rom0_base=SDR_AW'(25'h40000>>1);
 kaneko_spr_sys #(
 .BMP_W(256),.BMP_H(224),.SPRITES(1024),
 .SDR_AW(SDR_AW),.ROM_FILLED_BYTES(24'h0c0000),.REQUIRE_SNAPSHOT(1))
 u_authentic_kaneko_vu002(
 .clk(clk_sys),.rst(reset),
 .frame_start(frame_start),.snapshot_admit(snapshot_admit),.snapshot_parser_done(snapshot_parser_done),.keep_sprites(keep_sprites),
 .skip_en(1'b1), // BW1138: exact geometric offscreen clip; prevents known 1,039,364 >820,313clk/frame stall
 .sprite_count(11'd1024),
 .sprite_xoffs(16'd0),.sprite_yoffs(16'hffc0), // -64 MAME
 .visarea_min_y(9'd16),.wide_screen(1'b0),.fliptype(1'b0),
 .clip_x0(10'd0),.clip_x1(10'd255),
 .clip_y0(10'd16),.clip_y1(10'd239),
 .ram_addr(sprite_ram_video_word),
 .ram_data(sprite_ram_video_data),.regs_flat(original_sprite_regs_flat),
 .rom_base(sprite_rom0_base),.rom_zero_upper_8m(1'b1),
 .sdr_req(sprite_sdr_req),.sdr_addr(sprite_sdr_addr),
 .sdr_ack(sprite_sdr_ack),.sdr_dout(sprite_sdr_data),
 .rd_x({2'b0,display_x}),.rd_y({2'b0,display_y_total}),
 .spr_pix(sprite_pixel),.spr_prio(sprite_priority),
 .busy(drawing_busy),.overrun(overruns));
endmodule
