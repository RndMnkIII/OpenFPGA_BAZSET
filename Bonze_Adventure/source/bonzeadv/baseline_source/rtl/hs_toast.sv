//============================================================================
// hs_toast.sv - non-blocking high-score toast overlay.
//
// Draws a small one-line message in the corner of the picture while the
// high-score NVRAM path is loading or saving:
//
//     LOADING SCORES...      restore in progress
//     SAVING SCORES...       upload in progress
//
// NON-BLOCKING IS THE WHOLE POINT, and it is structural rather than a
// promise: this module touches ONLY the video output mux. It has no path to
// any CPU clock enable, so the game cannot be slowed or paused by it -- unlike
// rtl/pause_overlay.sv, which is drawn while the CPUs are deliberately frozen.
// Everything here is a pure function of hpos/vpos plus a hold timer.
//
// WHY NOT THE FRAMEWORK'S OSD MESSAGE. sys/hps_io.sv has info_req/info, but
// `info` is 8 BITS -- a message NUMBER handed to the HPS (returned on UIO
// command 'h36), not text. The core cannot supply a string, and sys_top.v does
// not reference the port at all. Rendering here is the only way to control
// what the message actually says.
//
// The technique is lifted from rtl/pause_overlay.sv, including two traps that
// file documents and that are repeated here because they are easy to
// reintroduce:
//
//   1. STRING PADDING. A Verilog string literal packs MSB-first, so a short
//      string is zero-padded on the LEFT. The text would shift right and the
//      leading cells would index glyph 0xE0. Every line below is padded with
//      spaces to EXACTLY COLS characters.
//   2. PIPELINE ALIGNMENT. font_rom is a registered read, so every
//      position-derived flag must be captured on the SAME clock edge as the
//      font row or the box and its text land a pixel apart.
//============================================================================

module hs_toast #(
	parameter [9:0] H_VISIBLE = 10'd320,
	parameter [9:0] V_VISIBLE = 10'd224,

	// Minimum time the message stays up once triggered, in clk_sys cycles.
	// A restore or a save can complete in well under a frame, which would
	// otherwise flash for a single frame and look like a glitch rather than a
	// notification. 48e6 = 1.0s at 48MHz.
	parameter integer HOLD_CLKS = 48000000
)
(
	input             clk_sys,

	input       [8:0] hpos,
	input       [8:0] vpos,

	// Levels from hiscore_nvram.sv. Either one starting is what arms the
	// hold timer; both are expected to be brief.
	input             busy_load,
	input             busy_save,

	// 1 = paint overlay_rgb instead of the game pixel at this position.
	output            overlay_on,
	output     [23:0] overlay_rgb
);

//------------------------------------------------------------------------
// Trigger and hold.
//
// SAVE WINS when both are somehow active: a save is the operation the user
// may have explicitly asked for, so it is the one they need confirmed.
//------------------------------------------------------------------------
localparam integer HOLD_W = $clog2(HOLD_CLKS + 1);

reg [HOLD_W-1:0] hold;
reg              is_save;

wire busy = busy_load | busy_save;

always @(posedge clk_sys) begin
	if (busy) begin
		hold    <= HOLD_CLKS[HOLD_W-1:0];
		// Latch WHICH message only when the timer is being (re)armed, so a
		// load that finishes while the toast is still up cannot flip the
		// text to the other message mid-display.
		is_save <= busy_save;
	end
	else if (hold != 0) hold <= hold - 1'b1;
end

wire showing = (hold != 0);

//------------------------------------------------------------------------
// Geometry. One line of 20 cells = 160 x 8 pixels, parked at the BOTTOM
// LEFT with a 2-pixel border and 4 pixels of padding.
//
// Bottom-left rather than centred: this is a status notification shown
// DURING play, so it must not sit over the action. Taito games in this
// family keep the score along the top, which is the other region to avoid.
//------------------------------------------------------------------------
localparam integer COLS   = 20;
localparam integer TEXT_W = COLS * 8;                       // 160
localparam integer TEXT_H = 8;
localparam integer PAD    = 4;
localparam integer BORDER = 2;

localparam integer BOX_X0 = 8;
localparam integer BOX_X1 = BOX_X0 + TEXT_W + 2*PAD - 1;    // 175
localparam integer BOX_Y1 = V_VISIBLE - 8 - 1;
localparam integer BOX_Y0 = BOX_Y1 - (TEXT_H + 2*PAD) + 1;

localparam integer TEXT_X = BOX_X0 + PAD;
localparam integer TEXT_Y = BOX_Y0 + PAD;

//------------------------------------------------------------------------
// The two messages. EXACTLY 20 characters each -- see trap 1 in the header.
//                            1
//                  01234567890123456789
//------------------------------------------------------------------------
localparam [159:0] MSG_LOAD = "  LOADING SCORES... ";
localparam [159:0] MSG_SAVE = "  SAVING SCORES...  ";

//------------------------------------------------------------------------
// Font ROM. Same image pause_overlay.sv uses; the $readmemh path is
// relative to the Quartus project directory (SEARCH_PATH includes ./).
//------------------------------------------------------------------------
(* ramstyle = "M10K" *) reg [7:0] font_rom [0:767];
initial $readmemh("rtl/font8x8.hex", font_rom);

//------------------------------------------------------------------------
// Position decode, combinational off hpos/vpos.
//------------------------------------------------------------------------
wire [9:0] hx = {1'b0, hpos};
wire [9:0] vy = {1'b0, vpos};

wire in_box    = showing &&
                 (hx >= BOX_X0[9:0]) && (hx <= BOX_X1[9:0]) &&
                 (vy >= BOX_Y0[9:0]) && (vy <= BOX_Y1[9:0]);

wire in_border = in_box &&
                 ((hx <  BOX_X0[9:0] + BORDER) || (hx > BOX_X1[9:0] - BORDER) ||
                  (vy <  BOX_Y0[9:0] + BORDER) || (vy > BOX_Y1[9:0] - BORDER));

wire in_text   = in_box &&
                 (hx >= TEXT_X[9:0]) && (hx < TEXT_X[9:0] + TEXT_W) &&
                 (vy >= TEXT_Y[9:0]) && (vy < TEXT_Y[9:0] + TEXT_H);

wire [9:0] tx = hx - TEXT_X[9:0];
wire [9:0] ty = vy - TEXT_Y[9:0];

wire [4:0] col = tx[7:3];           // 0..19
wire [2:0] cx  = tx[2:0];
wire [2:0] cy  = ty[2:0];

// First character of a line is its MOST significant byte, so column c starts
// at bit 159 - c*8.
wire [7:0] ch = is_save ? MSG_SAVE[159 - {col, 3'b000} -: 8]
                        : MSG_LOAD[159 - {col, 3'b000} -: 8];

// (char - 0x20) * 8 + cy. Anything outside 0x20..0x7F becomes a space rather
// than wrapping into another glyph.
wire       ch_valid = (ch >= 8'h20) && (ch <= 8'h7F);
wire [6:0] ch_idx   = ch_valid ? (ch[6:0] - 7'h20) : 7'd0;
wire [9:0] font_a   = {ch_idx, cy};

//------------------------------------------------------------------------
// Registered stage -- see trap 2 in the header.
//------------------------------------------------------------------------
reg [7:0] font_row;
reg [2:0] cx_q;
reg       in_box_q, in_border_q, in_text_q;

always @(posedge clk_sys) begin
	font_row    <= font_rom[font_a];
	cx_q        <= cx;
	in_box_q    <= in_box;
	in_border_q <= in_border;
	in_text_q   <= in_text;
end

// bit7 of a font row is the LEFTMOST pixel (tools/build_font.py packs it that
// way), so column cx selects bit 7-cx.
wire pixel_on = in_text_q && font_row[3'd7 - cx_q];

//------------------------------------------------------------------------
// Output. Dark blue panel, white text, light blue border -- deliberately
// the same palette as the ROM-loading screen so it reads as core UI rather
// than as something the game drew.
//------------------------------------------------------------------------
assign overlay_on  = in_box_q;
assign overlay_rgb = pixel_on      ? 24'hFFFFFF :
                     in_border_q   ? 24'h4080FF :
                                     24'h000030;

endmodule
