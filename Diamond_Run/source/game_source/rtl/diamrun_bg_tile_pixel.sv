// Diamond Run background tile 16x16 3bpp MAME tilelayout byte/bit decoder.
// Each of three planes is 0x8000 bytes. MAME orders planes [2,1,0],
// x offsets 0..7, 128..135 bits; row offsets y*8; char stride 256 bits.
// Native tilemap, priority, palette and raster timing are NOT implemented.
module diamrun_bg_tile_pixel (
    input wire [9:0] tile_index,
    input wire [3:0] x,y,
    output wire [16:0] plane0_addr,
    output wire [16:0] plane1_addr,
    output wire [16:0] plane2_addr,
    input wire [7:0] plane0_byte,plane1_byte,plane2_byte,
    output wire [2:0] pixel_index
);
    wire [16:0] within_plane={tile_index,5'b0}+{13'b0,y}+(x[3]?17'd16:17'd0);
    // x[3]=1 selects +16 bytes; source plane bits are indexed bit7 to bit0.
    // DR-B61 reverse pen significance: native MAME screenshots disprove B16 bit-index convention.
    assign plane0_addr=17'h10000+within_plane;
    assign plane1_addr=17'h08000+within_plane;
    assign plane2_addr=within_plane;
    assign pixel_index={plane0_byte[3'd7-x[2:0]],plane1_byte[3'd7-x[2:0]],plane2_byte[3'd7-x[2:0]]};
endmodule
