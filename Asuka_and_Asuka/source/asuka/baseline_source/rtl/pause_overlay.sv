//============================================================================
// pause_overlay.sv - paused panel
//
// Author: bazset (MiSTer FPGA Taito cores)
// USED BY (cores in this project):
//   - Rainbow Islands / Extra            (Taito C-System)   ROTATE = 0
//   - Twin Hawk / Daisenpu               (Taito X System)   ROTATE = 1
//
// Paints a bordered panel with the core name, the build version and the
// support link while the core is paused. The PCB has no pause; this is
// entirely a core feature, drawn over the game's picture at the video
// boundary so nothing about the game's own rendering changes. The freeze
// itself is done by gating clock enables in rbisland_top.sv (see the `pause`
// inputs on cpu68k_wrapper, z80_sound_wrapper, ym2151_wrapper and
// rbisland_cchip) -- "stop the machine, keep the picture", so video timing,
// ce_pix and the renderers all keep running and a CRT never loses lock.
//
// ---- Vertical cabinets ----------------------------------------------------
//
// Boards mounted rotated 270 degrees would read text sideways if it were laid
// out along the raster's X axis. With ROTATE = 1 the panel is laid out in a
// rotated coordinate pair instead:
//
//     u = vpos                       runs along the player's horizontal
//     v = (H_VISIBLE-1) - hpos       runs down the player's screen
//
// which is the 90 degree counter-clockwise mapping the display path applies.
// The usable width is then V_VISIBLE, not H_VISIBLE.
//
// RAINBOW ISLANDS IS HORIZONTAL, so this core instantiates ROTATE = 0 and the
// (u,v) pair collapses back to (hpos, vpos). The rotated path is kept rather
// than stripped so this file stays identical across the family -- it costs
// nothing, both branches fold away at elaboration.
//
// ---- V_FIRST --------------------------------------------------------------
//
// vpos on some cores counts from the top of the FRAME, so the panel would sit
// V_FIRST pixels off centre. rtl/video.sv in this core emits vpos counting
// from the top of the PICTURE (vblank is simply vc >= V_VISIBLE), so Rainbow
// Islands passes V_FIRST = 0. Do not copy Twin Hawk's 16 across.
//
// ---- Cell pitch -----------------------------------------------------------
//
// Every glyph in rtl/font8x8.hex occupies the leftmost 5 columns - bits 2:0 of
// every row are zero - so cells can be packed at a 6 pixel pitch and still
// keep one column of gap. 32 characters then need 192 pixels instead of the
// 256 an 8 pixel pitch would take. That is what makes the panel fit a rotated
// 224 pixel width; on this core it simply leaves more margin.
//
// ---- Why a font ROM and not the game's own tiles --------------------------
//
// The tile ROM does contain an alphabet, and reading it through the existing
// gfx path would cost no extra memory. It was rejected because it puts the
// overlay on the SDRAM critical path, in contention with the two tilemap
// layers and the sprite fetch. A 768-byte private ROM is one M10K block and
// contends with nothing. rtl/hs_toast.sv shares the same font file.
//
// ---- Pipeline alignment ---------------------------------------------------
//
// The font ROM read is REGISTERED (an asynchronous read will not infer block
// RAM -- the trap documented in doc/CORE_DEV_LESSONS.md section 8), so the
// overlay pixel emerges one clock after the position that produced it. The
// position-derived flags are registered on the same edge for exactly that
// reason; do not "simplify" one side to combinational.
//
// This module is THREE clk_sys stages deep, where the game's own palette
// lookup in rbisland_top.sv is one. The panel therefore lands two clk_sys
// later than the game pixel at the same coordinate. At 48 MHz against a
// 6.6715 MHz pixel clock one pixel is ~7.2 clk_sys, so that is under a third
// of a pixel and the panel does not visibly move. It is called out because
// the module this replaced was deliberately one stage deep to match exactly,
// and someone will otherwise re-derive that as a bug.
//============================================================================

// Rbisland.sv already includes this for the OSD version string. Including it
// twice is harmless but noisy, so the guard keeps the module self-contained
// for anyone instantiating it elsewhere without paying for a redefinition.
`ifndef BUILD_DATE
`include "build_id.v"
`endif

module pause_overlay #(
	parameter [9:0] H_VISIBLE = 10'd320,
	parameter [9:0] V_VISIBLE = 10'd224,
	// First VISIBLE line, when vpos counts from the top of the frame rather
	// than the top of the picture. Zero on this core -- see header.
	parameter [9:0] V_FIRST   = 10'd0,
	parameter bit   ROTATE    = 1'b0,
	parameter [3:0] CELL_W    = 4'd6
)
(
	input             clk_sys,

	input       [8:0] hpos,
	input       [8:0] vpos,

	input             pause,
	// For a vertical core, select the opposite pre-rotation when the final
	// screen_rotate direction is CCW. This keeps the panel upright for BOTH
	// CW and CCW display rotation while leaving Rotation=Off deliberately sideways.
	input             rotate_opposite,

	// 1 = paint overlay_rgb instead of the game pixel at this position.
	output            overlay_on,
	output     [23:0] overlay_rgb
);

//------------------------------------------------------------------------
// Rotated coordinate pair. Everything below works in (u,v).
//------------------------------------------------------------------------
wire [9:0] vv = {1'b0, vpos} - V_FIRST;
// Default ROTATE mapping is the historical CCW pre-rotation. When the final
// framebuffer rotation is itself CCW, use the opposite (CW) pre-rotation so
// the two transforms cancel instead of turning the pause panel by 180 degrees.
wire [9:0] u  = ROTATE ? (rotate_opposite ? ((V_VISIBLE - 10'd1) - vv) : vv)
                       : {1'b0, hpos};
wire [9:0] v  = ROTATE ? (rotate_opposite ? {1'b0, hpos}
                                          : ((H_VISIBLE - 10'd1) - {1'b0, hpos}))
                       : vv;

localparam [9:0] U_SIZE = ROTATE ? V_VISIBLE : H_VISIBLE;
localparam [9:0] V_SIZE = ROTATE ? H_VISIBLE : V_VISIBLE;

//------------------------------------------------------------------------
// Geometry: 32 columns x 8 rows of 6x8 cells, centred, with padding and a
// 2 pixel border.
//
// On Rainbow Islands (320x224, ROTATE = 0) that works out to:
//   text 192x64 at (64, 80), box (56,72)-(263,151)
//------------------------------------------------------------------------
localparam integer COLS   = 32;
localparam integer ROWS   = 8;
localparam integer TEXT_W = COLS * CELL_W;             // 192
localparam integer TEXT_H = ROWS * 8;                  // 64
localparam integer TEXT_X = (U_SIZE - TEXT_W) / 2;
localparam integer TEXT_Y = (V_SIZE - TEXT_H) / 2;
localparam integer PAD    = 8;
localparam integer BOX_X0 = TEXT_X - PAD;
localparam integer BOX_X1 = TEXT_X + TEXT_W + PAD - 1;
localparam integer BOX_Y0 = TEXT_Y - PAD;
localparam integer BOX_Y1 = TEXT_Y + TEXT_H + PAD - 1;
localparam integer BORDER = 2;

//------------------------------------------------------------------------
// The message. Each line is EXACTLY 32 characters.
//
// A Verilog string literal packs MSB-first, so a short string is zero padded
// on the LEFT - the text would shift right and the leading cells would index
// past the end of the font. An OVER-long one is worse: the concatenation is
// truncated from the TOP, silently eating leading characters. Count them.
//
// BUILD_DATE is written by sys/build_id.tcl on every compile as YYMMDD.NN,
// always nine characters, so the panel names the exact RBF that is running
// and the line never changes length. That fixed width is the whole reason
// the sequence number is zero padded.
//                              1         2         3
//                    0123456789012345678901234567890 1
localparam [255:0] L0 = "             PAUSED             ";
localparam [255:0] L1 = "                                ";
localparam [255:0] L2 = "         ASUKA & ASUKA          ";
localparam [255:0] L3 = "       MiSTer FPGA CORE         ";
localparam [255:0] L4 = {"      VERSION AA-", `BUILD_DATE, "      "};
localparam [255:0] L5 = "                                ";
localparam [255:0] L6 = "https://www.patreon.com/c/bazset";
localparam [255:0] L7 = "                                ";

//------------------------------------------------------------------------
// Font ROM. The $readmemh path is relative to the Quartus project directory.
//------------------------------------------------------------------------
(* ramstyle = "M10K" *) reg [7:0] font_rom [0:767];
initial $readmemh("rtl/font8x8.hex", font_rom);

//------------------------------------------------------------------------
// Position decode, all combinational off (u,v).
//------------------------------------------------------------------------
wire in_box    = pause &&
                 (u >= BOX_X0) && (u <= BOX_X1) &&
                 (v >= BOX_Y0) && (v <= BOX_Y1);

wire in_border = in_box &&
                 ((u <  BOX_X0 + BORDER) || (u > BOX_X1 - BORDER) ||
                  (v <  BOX_Y0 + BORDER) || (v > BOX_Y1 - BORDER));

wire in_text   = in_box &&
                 (u >= TEXT_X) && (u < TEXT_X + TEXT_W) &&
                 (v >= TEXT_Y) && (v < TEXT_Y + TEXT_H);

wire [9:0] tx = u - TEXT_X[9:0];    // 0..191 while in_text
wire [9:0] ty = v - TEXT_Y[9:0];    // 0..63  while in_text

//------------------------------------------------------------------------
// PIPELINED, and it has to be. Cell pitch is not a power of two, so the
// column comes from a divide, and the character then comes from a 32:1 mux
// across a 256-bit line constant. Position -> divide -> mux -> font ROM
// address in one combinational reach was the critical path of the whole
// core at -8.5ns; split across three stages it is nothing.
//------------------------------------------------------------------------

// ---- stage 1: window flags and text-relative position ----
reg [9:0] tx1, ty1;
reg       in_box1, in_border1, in_text1;

always @(posedge clk_sys) begin
	tx1       <= tx;
	ty1       <= ty;
	in_box1   <= in_box;
	in_border1<= in_border;
	in_text1  <= in_text;
end

// ---- stage 2: cell coordinates ----
// The cell pitch is not a power of two, so splitting tx into a column and an
// offset within that column is a divide plus a multiply-back - the slowest
// reach in the module even after the stage boundary was added. The text is
// only TEXT_W pixels wide, so the whole mapping is a 256 entry table instead.
// The table read IS the stage boundary, so no latency is added.
localparam integer CW = CELL_W;

(* ramstyle = "M10K" *) reg [7:0] cell_lut [0:255];
integer ci;
initial begin
	for (ci = 0; ci < 256; ci = ci + 1)
		cell_lut[ci] = { 5'((ci / CW) > 31 ? 31 : (ci / CW)), 3'(ci % CW) };
end

// tx1 underflows outside the text window, so the index is forced to zero
// there rather than allowed to alias somewhere in the table.
wire [7:0] cell_idx = in_text1 ? tx1[7:0] : 8'd0;

reg [7:0] cell_q;
wire [4:0] col_q = cell_q[7:3];
wire [2:0] cx_r  = cell_q[2:0];

reg [2:0] row_r, cy_r;
reg       in_box2, in_border2, in_text2;

always @(posedge clk_sys) begin
	cell_q    <= cell_lut[cell_idx];
	row_r     <= ty1[5:3];
	cy_r      <= ty1[2:0];
	in_box2   <= in_box1;
	in_border2<= in_border1;
	in_text2  <= in_text1;
end

// ---- stage 3: character lookup and font ROM ----
// The first character of a line is its MOST significant byte, so column c
// starts at bit 255 - c*8.
reg [7:0] ch;
always @(*) begin
	case (row_r)
		3'd0:    ch = L0[255 - {col_q, 3'b000} -: 8];
		3'd1:    ch = L1[255 - {col_q, 3'b000} -: 8];
		3'd2:    ch = L2[255 - {col_q, 3'b000} -: 8];
		3'd3:    ch = L3[255 - {col_q, 3'b000} -: 8];
		3'd4:    ch = L4[255 - {col_q, 3'b000} -: 8];
		3'd5:    ch = L5[255 - {col_q, 3'b000} -: 8];
		3'd6:    ch = L6[255 - {col_q, 3'b000} -: 8];
		default: ch = L7[255 - {col_q, 3'b000} -: 8];
	endcase
end

// Font ROM address: (char - 0x20) * 8 + cy. Anything outside the stored
// 0x20..0x7F range is forced to a space rather than allowed to wrap into
// another glyph.
wire        ch_valid = (ch >= 8'h20) && (ch <= 8'h7F);
wire  [6:0] ch_idx   = ch_valid ? (ch[6:0] - 7'h20) : 7'd0;
wire  [9:0] font_a   = {ch_idx, cy_r};

// Font row and every flag that travels with it are captured on the SAME
// edge so they stay aligned.
reg [7:0] font_row;
reg [2:0] cx_q;
reg       in_box_q, in_border_q, in_text_q;
reg [2:0] row_q;

always @(posedge clk_sys) begin
	font_row    <= font_rom[font_a];
	cx_q        <= cx_r;
	in_box_q    <= in_box2;
	in_border_q <= in_border2;
	in_text_q   <= in_text2;
	row_q       <= row_r;
end

// bit7 of a font row is the LEFTMOST pixel, so column cx selects bit 7-cx.
wire pixel_on = in_text_q && font_row[3'd7 - cx_q];

//------------------------------------------------------------------------
// Colours.
//------------------------------------------------------------------------
localparam [23:0] C_FILL   = 24'h101028;  // near-black blue panel
localparam [23:0] C_BORDER = 24'hF0F0F0;  // bright edge, reads as a panel
localparam [23:0] C_TITLE  = 24'hFFE060;  // "PAUSED"
localparam [23:0] C_TEXT   = 24'hFFFFFF;  // game / core name
localparam [23:0] C_LINK   = 24'h80D0FF;  // the support link

assign overlay_on  = in_box_q;
assign overlay_rgb = in_border_q ? C_BORDER :
                     !pixel_on   ? C_FILL   :
                     (row_q == 3'd0) ? C_TITLE :
                     (row_q == 3'd6) ? C_LINK  :
                                       C_TEXT;

endmodule
