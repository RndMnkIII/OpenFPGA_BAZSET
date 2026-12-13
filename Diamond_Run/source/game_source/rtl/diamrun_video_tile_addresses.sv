// Diamond Run MAME gng.cpp scan-address candidate; source-only.
// FG: TILEMAP_SCAN_ROWS 32x32, 8x8, no scroll.
// BG: TILEMAP_SCAN_COLS 32x32, 16x16, scroll registers 3B08..3B0B.
// Each VRAM has 1024 code bytes [0x000..0x3ff] followed by
// 1024 attribute bytes [+0x400]. No actual RAM/ROM pixel pipeline here.
module diamrun_video_tile_addresses (
    input wire [7:0] screen_x,
    input wire [7:0] screen_y,
    input wire [15:0] scroll_x,
    input wire [15:0] scroll_y,
    output wire [9:0] fg_tile_slot,
    output wire [9:0] bg_tile_slot,
    output wire [10:0] fg_code_offset,
    output wire [10:0] fg_attr_offset,
    output wire [10:0] bg_code_offset,
    output wire [10:0] bg_attr_offset,
    output wire [2:0] fg_pixel_x,
    output wire [2:0] fg_pixel_y,
    output wire [3:0] bg_pixel_x,
    output wire [3:0] bg_pixel_y,
    output wire [8:0] bg_world_x,
    output wire [8:0] bg_world_y
);
    assign fg_tile_slot = {screen_y[7:3],screen_x[7:3]};
    assign fg_code_offset = {1'b0,fg_tile_slot};
    assign fg_attr_offset = {1'b1,fg_tile_slot};
    assign fg_pixel_x = screen_x[2:0];
    assign fg_pixel_y = screen_y[2:0];
    // 512x512 background: modular arithmetic despite 16-bit register value.
    assign bg_world_x = {1'b0,screen_x} + scroll_x[8:0];
    assign bg_world_y = {1'b0,screen_y} + scroll_y[8:0];
    // Column-major: tile_x * 32 + tile_y.
    assign bg_tile_slot = {bg_world_x[8:4],bg_world_y[8:4]};
    assign bg_code_offset = {1'b0,bg_tile_slot};
    assign bg_attr_offset = {1'b1,bg_tile_slot};
    assign bg_pixel_x = bg_world_x[3:0];
    assign bg_pixel_y = bg_world_y[3:0];
endmodule
