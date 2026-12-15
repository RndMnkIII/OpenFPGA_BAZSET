/* SPDX-FileCopyrightText: 2026 Jose Tejada Gomez
 * SPDX-License-Identifier: GPL-3.0-or-later
 * Date: 30-4-2022 */

module jtkick_video(
    input         rst,
    input         clk,
    input         clk_cpu,

    input         flip,
    input         pxl_cen,
    input            pause_active,
    input            english_translate,
    input [11:0]     vram_write_addr,
    input            vram_write_we,
    input [7:0]      vram_write_data,
    input         pxl2_cen,

    output        LHBL,
    output        LVBL, output pocket_vactive,
    output        HS,
    output        VS,
    output        v1,

    input  [ 7:0] main_addr,
    input  [ 7:0] main_dout,
    input         main_rnw,

    input  [ 8:0] scr1pos,
    output        scr1_cs,
    output [17:2] scr1_addr,
    input  [31:0] scr1_data,
    input         scr1_ok,


    input         oram_cs,
    output [ 7:0] obj_ram_dout,
    output [18:2] obj_addr,
    input  [31:0] obj_data,
    output        obj_cs,
    input         obj_ok,

    // Scroll VRAM
    output [11:0] vram_addr,
    input  [ 7:0] vram_dout,
    // Palette RAM
    output [ 9:0] pal_addr,
    input  [ 7:0] pal_dout,

    output [ 4:0] red,
    output [ 4:0] green,
    output [ 4:0] blue,

    input  [ 3:0] gfx_en,
    input  [ 7:0] debug_bus
);

wire [8:0] h;
wire [8:0] v, vrender;
// M77 has no Vigilante rear background.
wire [7:0] scr1_pxl, obj_pxl;

assign v1 = v[0];
m77_active_window pocket_crop(LVBL,v,pocket_vactive);

// Kickle Cubicle M77 raster, verified against MAME 0.289 metadata:
// 8MHz clock, 512 clocks per scanline, 284 lines, 384x256 active display.
// 55.017606 Hz. HS/VS edge placement provisional pending PCB confirmation.
jtframe_vtimer #(
 .HB_END(9'd64), .HB_START(9'd448),
 .HS_START(9'd472), .HS_END(9'd504), .HCNT_END(9'd511),
 .V_START(9'd0), .VB_START(9'd256),
 .VS_START(9'd264), .VS_END(9'd270), .VB_END(9'd283)
) u_vtimer(
    .clk        ( clk       ),
    .pxl_cen    ( pxl_cen   ),
    .vdump      ( v         ),
    .vrender    ( vrender   ),
    .vrender1   (           ),
    .H          ( h         ),
    .Hinit      (           ),
    .Vinit      (           ),
    .LHBL       ( LHBL      ),
    .LVBL       ( LVBL      ),
    .HS         ( HS        ),
    .VS         ( VS        )
);

jtkick_scr1 u_scr1 (
    .rst      ( rst         ),
    .clk      ( clk         ),
    .clk_cpu  ( clk_cpu     ),
    .pxl_cen  ( pxl_cen     ),
    // VRAM
    .scan_addr( vram_addr   ),
    .scan_dout( vram_dout   ),
    // video
    .flip     ( flip        ),
    .hs       ( HS          ),
    .h        ( h           ),
    .v        ( v           ),
    .scrpos   ( scr1pos     ),
    .rom_addr ( scr1_addr   ),
    .rom_data ( scr1_data   ),
    .rom_cs   ( scr1_cs     ),
    .rom_ok   ( scr1_ok     ),
    .pxl      ( scr1_pxl    ),
    .debug_bus( debug_bus   )
);

`ifndef NOOBJ
jtkick_obj u_obj (
    .rst        ( rst         ),
    .clk        ( clk         ),
    .clk_cpu    ( clk_cpu     ),
    .pxl_cen    ( pxl_cen     ),
    .flip       ( flip        ),
    .LHBL       ( LHBL        ),
    .main_addr  ( main_addr   ),
    .main_dout  ( main_dout   ),
    .oram_cs    ( oram_cs     ),
    .obj_ram_dout( obj_ram_dout ),
    .h          ( h           ),
    .v          ( vrender     ),
    .rom_addr   ( obj_addr    ),
    .rom_data   ( obj_data    ),
    .rom_cs     ( obj_cs      ),
    .rom_ok     ( obj_ok      ),
    .pxl        ( obj_pxl     ),
    .debug_bus  ( debug_bus   )
);
`else
    assign obj_ram_dout = 8'hff;
    assign obj_cs   = 0;
    assign obj_addr = 0;
    assign obj_pxl  = 0;
`endif

wire [4:0] rgb_native_r, rgb_native_g, rgb_native_b;
assign red=rgb_native_r; assign green=rgb_native_g; assign blue=rgb_native_b;
jtkick_colmix u_colmix (
    .rst      ( rst            ),
    .clk      ( clk            ),
    .pxl_cen  ( pxl_cen        ),
    .LHBL     ( LHBL           ),
    .LVBL     ( LVBL           ),
    .v        ( v              ),
    .scr1_pxl ( scr1_pxl       ),
    .obj_pxl  ( obj_pxl        ),
    // Palette RAM
    .pal_addr ( pal_addr       ),
    .pal_dout ( pal_dout       ),

    .red      ( rgb_native_r   ),
    .green    ( rgb_native_g   ),
    .blue     ( rgb_native_b   ),
    // Debig
    .gfx_en   ( gfx_en         ),
    .debug_bus( debug_bus      )
);


endmodule
