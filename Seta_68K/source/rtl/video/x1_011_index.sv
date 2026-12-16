// Palette address of a 6bpp tile-layer pixel. MAME's colortables
// (gundhara_palette, jjsquawk_palette, zingzip_palette, blandia_palette)
// reduce to arithmetic:
//
//     0x400 + ((((color & ~3) << 4) + pen) & 0x1ff)     PAL_MASKED
//     0x400 + (((color        << 4) + pen) & 0x1ff)     PAL_PLAIN
//     bank  + ((color << 4) | (pen & 0x0f))             PAL_BLAND0 (blandia mode 0)
//     bank  + pen                                       PAL_BLAND1 (blandia mode 1)
//
// MASKED and PLAIN are a 9-bit add that wraps. PAL_DIRECT (all 4bpp sets)
// passes the index through.

`default_nettype none

import seta_pal_pkg::*;

module x1_011_index #(
	parameter int LB_W = 11
) (
	input  wire  [2:0]      mode,
	input  wire [LB_W-1:0]  bank,      // 0x200 or 0x400
	input  wire [LB_W-1:0]  idx,       // 6bpp: {color[4:0], pen[5:0]}
	output wire [LB_W-1:0]  entry
);

	wire [4:0] color = idx[10:6];
	wire [5:0] pen   = idx[5:0];

	// The masked mode is three tile-color bits concatenated with the pen.
	// Plain mode adds only the two high pen bits to the five-bit color.
	wire [4:0] plain_hi = color + {3'd0, pen[5:4]};
	wire [8:0] sum = (mode == PAL_MASKED) ? {color[4:2], pen}
	                                                    : {plain_hi, pen[3:0]};

	wire [8:0] bland = (mode == PAL_BLAND1) ? {3'd0, pen} : {color, pen[3:0]};

	wire [8:0] off = (mode == PAL_BLAND0 || mode == PAL_BLAND1) ? bland : sum;

	// All seta_board_cfg palette banks are multiples of 512 (verified
	// over all 32 IDs). Preserve the 9-bit wrap without a second adder.
	assign entry = (mode == PAL_DIRECT) ? idx : {bank[LB_W-1:9], off};

endmodule

`default_nettype wire
