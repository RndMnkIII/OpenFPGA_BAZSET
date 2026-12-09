// SPDX-License-Identifier: GPL-3.0-only
// Production candidate Berlin Wall one-chip VIEW2 dual-layer **line buffers**.
// Original MAME 0.289 real registers/scroll/visible area: 256x256,
 // Y visible=16..239, view2[0].set_offset(91,-8,256,256).
// ALL source pixel computation and line-buffer RAM from unchanged proven
// alphanu1 B.Rap Boys native V3 donor kaneko_tmap_fetch/line.
// Uses physical synchronous bank-separated VIEW2 BRAM ports from
// berlinwall_banked_fpga_memory; tile ROM cache supplies 1byte+hit,
// future actual SDRAM cache is still to be connected and fitted.
module berlinwall_view2_production_lines(
 input wire clk_sys,reset,start_line,
 input wire [8:0] map_scanline,
 input wire [8:0] display_x,
 input wire [255:0] view2_reg_flat,
 output wire busy,
 output wire [9:0] tile_index0,tile_index1,
 input wire [31:0] tile_pair0,tile_pair1,
 output wire [10:0] scroll_index0,scroll_index1,
 input wire [15:0] scroll_word0,scroll_word1,
 output wire [24:0] rom0_byte_addr0,rom0_byte_addr1,
 input wire [7:0] tile_gfx_byte0,tile_gfx_byte1,
 input wire hit0,hit1,
 output wire [18:0] line_pixel0,line_pixel1
);
 wire[15:0]r0=view2_reg_flat[0+:16];
 wire[15:0]r1=view2_reg_flat[16+:16];
 wire[15:0]r2=view2_reg_flat[32+:16];
 wire[15:0]r3=view2_reg_flat[48+:16];
 wire[15:0]r4=view2_reg_flat[64+:16];
 wire[35:0]scr_addr_f;
 wire[39:0]vram_addr_f;
 wire[95:0]rom_addr_f;
 wire[3:0]out_solid;
 wire[11:0]cats;
 wire[23:0]colours;
 wire[15:0]pens;
 assign tile_index0=vram_addr_f[0+:10];
 assign tile_index1=vram_addr_f[10+:10];
 assign scroll_index0={2'd0,scr_addr_f[0+:9]};
 assign scroll_index1={2'd0,scr_addr_f[9+:9]};
 assign rom0_byte_addr0=25'h0160000+{6'd0,rom_addr_f[0+:19]};
 assign rom0_byte_addr1=25'h0160000+{6'd0,rom_addr_f[24+:19]};
 wire en0=!r4[12];
 wire en1=!r4[4];
 assign line_pixel0={out_solid[0],cats[0+:3],
       11'h400+{1'b0,colours[0+:6],pens[0+:4]},pens[0+:4]};
 assign line_pixel1={out_solid[1],cats[3+:3],
       11'h400+{1'b0,colours[6+:6],pens[4+:4]},pens[4+:4]};
 kaneko_tmap_line #(.H_VIS(256)) u_real_bram_line_buffers(
  .clk(clk_sys),.rst(reset),
  .start(start_line),.h_active(10'd256),
  .x_origin(9'd0),.y_origin(9'd16),
  .v_active(10'd224),.map_xdim(10'd256),.map_ydim(10'd256),
  .line_y(map_scanline),.busy(busy),
  .layer_en({2'b00,en1,en0}),
  .dx_f({22'd0,11'sd93,11'sd91}),
  .dy_f({22'd0,-11'sd8,-11'sd8}),
  .scroll_x_f({32'd0,r0,r2}),
  .scroll_y_f({32'd0,r1,r3}),
  .linescroll_en({2'b00,r4[3],r4[11]}),
  .global_flip_x({2'b00,r4[9],r4[9]}),
  .global_flip_y({2'b00,r4[8],r4[8]}),
  .scr_addr_f(scr_addr_f),
  .scr_data_f({32'd0,scroll_word1,scroll_word0}),
  .vram_addr_f(vram_addr_f),
  .vram_data_f({64'd0,tile_pair1,tile_pair0}),
  .rom_addr_f(rom_addr_f),
  .rom_data_f({16'd0,tile_gfx_byte1,tile_gfx_byte0}),
  .rom_ready({2'b11,hit1,hit0}),
  .rd_x(display_x),.out_solid(out_solid),
  .out_cat_f(cats),.out_colour_f(colours),.out_pix_f(pens)
 );
endmodule
