// Copyright (c) 2026 BAZSET. Original tilemap address arithmetic.
// Pixel coordinates are screen raster coordinates, including 16-line V crop.
// MAME Toki text 32x32 of 8x8, two scrolling BG/FG 32x32 of 16x16.
// Latency, line scroll and PCB DMA are still pending independent confirmation.
module toki_tilemap_address(
    input  wire [7:0] x_screen,
    input  wire [7:0] y_raster,
    input  wire [8:0] bg_scroll_x,bg_scroll_y,
    input  wire [8:0] fg_scroll_x,fg_scroll_y,
    output wire [9:0] bg_tile_addr,fg_tile_addr,text_tile_addr,
    output wire [3:0] bg_local_x,bg_local_y,fg_local_x,fg_local_y,
    output wire [2:0] text_local_x,text_local_y
);
    wire [8:0] bx={1'b0,x_screen}+bg_scroll_x;
    wire [8:0] by={1'b0,y_raster}+bg_scroll_y;
    wire [8:0] fx={1'b0,x_screen}+fg_scroll_x;
    wire [8:0] fy={1'b0,y_raster}+fg_scroll_y;
    assign bg_tile_addr={by[8:4],bx[8:4]};
    assign fg_tile_addr={fy[8:4],fx[8:4]};
    assign text_tile_addr={y_raster[7:3],x_screen[7:3]};
    assign bg_local_x=bx[3:0];
    assign bg_local_y=by[3:0];
    assign fg_local_x=fx[3:0];
    assign fg_local_y=fy[3:0];
    assign text_local_x=x_screen[2:0];
    assign text_local_y=y_raster[2:0];
endmodule
