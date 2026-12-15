//============================================================================
// hs_message.sv - high score save / restore notification
//
// Author: bazset (MiSTer FPGA Taito cores)
// USED BY (cores in this project):
//   - Twin Hawk / Daisenpu               (Taito X System)
//
// Paints a short message over the picture when the score table is restored,
// when a save is asked for, and when the saved bytes have actually left the
// core. Shares rtl/font8x8.hex with the pause panel.
//
// WHERE THE FILE GOES. The framework writes the bytes to
//   /media/fat/config/nvram/<mra name>.nvm
// so the message names that directory; the file itself is named after the
// .mra that was loaded.
//
// WAITING is a real state, not a stall. The framework only collects a save
// while its own menu is running, so a request made with the OSD closed sits
// pending until the OSD is next opened. Saying so is the difference between
// "nothing happened" and "press the OSD button".
//
// Laid out rotated for the same reason as the pause panel: the cabinet
// monitor is turned 270 degrees.
//============================================================================
//
//  Copyright (C) 2026 bazset
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License as published by the Free
//  Software Foundation, either version 3 of the License, or (at your option)
//  any later version.
//
//  This program is distributed in the hope that it will be useful, but WITHOUT
//  ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or
//  FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License for
//  more details.
//
//  You should have received a copy of the GNU General Public License along
//  with this program.  If not, see <https://www.gnu.org/licenses/>.
//
module hs_message #(
	parameter [9:0] H_VISIBLE = 10'd384,
	parameter [9:0] V_VISIBLE = 10'd224,
	parameter [9:0] V_FIRST   = 10'd16,
	parameter bit   ROTATE    = 1'b1,
	parameter [3:0] CELL_W    = 4'd6,
	// How long a completed message stays up. 96e6 = 1.0s at 96MHz; three
	// seconds is long enough to read a path without being in the way.
	parameter integer HOLD_CLKS = 288000000
)
(
	input             clk_sys,

	input       [8:0] hpos,
	input       [8:0] vpos,

	input             restored,     // level: a table was put back this run
	input             busy_save,    // level: asked to save, not collected yet
	input             save_done,    // pulse: the bytes have left the core
	input             save_refused, // pulse: asked before the table existed

	output            overlay_on,
	output     [23:0] overlay_rgb
);

//------------------------------------------------------------------------
// What to show, and for how long.
//------------------------------------------------------------------------
localparam [2:0] MSG_NONE = 3'd0;
localparam [2:0] MSG_LOAD = 3'd1;
localparam [2:0] MSG_WAIT = 3'd2;
localparam [2:0] MSG_SAVE = 3'd3;
localparam [2:0] MSG_FAIL = 3'd4;

reg [2:0]  msg;
reg [31:0] hold;
reg        restored_d, busy_d;

always @(posedge clk_sys) begin
	restored_d <= restored;
	busy_d     <= busy_save;

	if (save_done) begin
		msg  <= MSG_SAVE;
		hold <= HOLD_CLKS;
	end
	else if (save_refused) begin
		msg  <= MSG_FAIL;
		hold <= HOLD_CLKS;
	end
	else if (busy_save & ~busy_d) begin
		msg  <= MSG_WAIT;
		hold <= HOLD_CLKS;
	end
	else if (restored & ~restored_d) begin
		msg  <= MSG_LOAD;
		hold <= HOLD_CLKS;
	end
	// A pending save keeps its message up for as long as it is pending, so
	// the user is not told "waiting" for two seconds and then left guessing.
	else if ((msg == MSG_WAIT) && busy_save) hold <= HOLD_CLKS;
	else if (hold != 0) hold <= hold - 1'b1;
	else msg <= MSG_NONE;
end

wire visible = (msg != MSG_NONE);

//------------------------------------------------------------------------
// Rotated coordinate pair, same mapping as the pause panel.
//------------------------------------------------------------------------
wire [9:0] vv = {1'b0, vpos} - V_FIRST;
wire [9:0] u  = ROTATE ? vv : {1'b0, hpos};
wire [9:0] v  = ROTATE ? ((H_VISIBLE - 10'd1) - {1'b0, hpos}) : vv;

localparam [9:0] U_SIZE = ROTATE ? V_VISIBLE : H_VISIBLE;
localparam [9:0] V_SIZE = ROTATE ? H_VISIBLE : V_VISIBLE;

localparam integer COLS   = 32;
localparam integer ROWS   = 4;
localparam integer TEXT_W = COLS * CELL_W;
localparam integer TEXT_H = ROWS * 8;
localparam integer TEXT_X = (U_SIZE - TEXT_W) / 2;
// Sits in the lower third rather than the middle, so it does not cover the
// same place the pause panel does.
localparam integer TEXT_Y = ((V_SIZE * 3) / 4) - (TEXT_H / 2);
localparam integer PAD    = 6;
localparam integer BOX_X0 = TEXT_X - PAD;
localparam integer BOX_X1 = TEXT_X + TEXT_W + PAD - 1;
localparam integer BOX_Y0 = TEXT_Y - PAD;
localparam integer BOX_Y1 = TEXT_Y + TEXT_H + PAD - 1;
localparam integer BORDER = 2;

//                              1         2         3
//                    0123456789012345678901234567890 1
localparam [255:0] S0 = "      HIGH SCORES SAVED         ";
localparam [255:0] S1 = "            TO                  ";
localparam [255:0] S2 = "/media/fat/config/nvram/        ";
// The font has no angle brackets - they came out as blanks, which made the
// path read as though it were missing its filename.
localparam [255:0] S3 = "   (SAME NAME AS THE .MRA)      ";

localparam [255:0] W0 = "     SAVE REQUESTED             ";
localparam [255:0] W1 = "                                ";
localparam [255:0] W2 = "  OPEN THE OSD TO COMPLETE IT   ";
localparam [255:0] W3 = "                                ";

localparam [255:0] F0 = "        CANNOT SAVE YET         ";
localparam [255:0] F1 = "                                ";
localparam [255:0] F2 = " THE GAME HAS NOT BUILT ITS     ";
localparam [255:0] F3 = " SCORE TABLE - PLAY A GAME FIRST";

localparam [255:0] L0 = "     HIGH SCORES RESTORED       ";
localparam [255:0] L1 = "                                ";
localparam [255:0] L2 = "/media/fat/config/nvram/        ";
localparam [255:0] L3 = "                                ";

(* ramstyle = "M10K" *) reg [7:0] font_rom [0:767];
initial $readmemh("rtl/font8x8.hex", font_rom);

wire in_box    = visible &&
                 (u >= BOX_X0) && (u <= BOX_X1) &&
                 (v >= BOX_Y0) && (v <= BOX_Y1);

wire in_border = in_box &&
                 ((u <  BOX_X0 + BORDER) || (u > BOX_X1 - BORDER) ||
                  (v <  BOX_Y0 + BORDER) || (v > BOX_Y1 - BORDER));

wire in_text   = in_box &&
                 (u >= TEXT_X) && (u < TEXT_X + TEXT_W) &&
                 (v >= TEXT_Y) && (v < TEXT_Y + TEXT_H);

wire [9:0] tx = u - TEXT_X[9:0];
wire [9:0] ty = v - TEXT_Y[9:0];

//------------------------------------------------------------------------
// PIPELINED for the same reason as the pause panel: position -> divide by a
// non-power-of-two cell pitch -> 32:1 mux over a 256-bit line -> font ROM
// address does not close timing in one reach. Three stages, which at 96MHz
// is a quarter of a pixel of latency.
//------------------------------------------------------------------------
reg [9:0] tx1, ty1;
reg       in_box1, in_border1, in_text1;

always @(posedge clk_sys) begin
	tx1        <= tx;
	ty1        <= ty;
	in_box1    <= in_box;
	in_border1 <= in_border;
	in_text1   <= in_text;
end

// Stage 2 splits the text-relative X into a cell column and a column within
// that cell. The cell pitch is not a power of two, so written as arithmetic
// this is a divide and a multiply-back, and it is the slowest reach in the
// module. The text is only TEXT_W pixels wide, so the whole mapping fits in a
// 256 entry table instead; the read is registered, which is what the stage
// boundary already was.
localparam integer CW = CELL_W;

(* ramstyle = "M10K" *) reg [7:0] cell_lut [0:255];
integer ci;
initial begin
	for (ci = 0; ci < 256; ci = ci + 1)
		cell_lut[ci] = { 5'((ci / CW) > 31 ? 31 : (ci / CW)), 3'(ci % CW) };
end

// Outside the text window tx1 is meaningless (it underflows), so the index is
// forced to zero rather than allowed to alias somewhere in the table.
wire [7:0] cell_idx = in_text1 ? tx1[7:0] : 8'd0;

reg [7:0] cell_q;
wire [4:0] col_q = cell_q[7:3];
wire [2:0] cx_r  = cell_q[2:0];

reg [2:0] cy_r;
reg [1:0] row_r;
reg       in_box2, in_border2, in_text2;

always @(posedge clk_sys) begin
	cell_q     <= cell_lut[cell_idx];
	row_r      <= ty1[4:3];
	cy_r       <= ty1[2:0];
	in_box2    <= in_box1;
	in_border2 <= in_border1;
	in_text2   <= in_text1;
end

reg [255:0] line_sel;
always @(*) begin
	case ({msg, row_r})
		{MSG_SAVE, 2'd0}: line_sel = S0;
		{MSG_SAVE, 2'd1}: line_sel = S1;
		{MSG_SAVE, 2'd2}: line_sel = S2;
		{MSG_SAVE, 2'd3}: line_sel = S3;
		{MSG_WAIT, 2'd0}: line_sel = W0;
		{MSG_WAIT, 2'd1}: line_sel = W1;
		{MSG_WAIT, 2'd2}: line_sel = W2;
		{MSG_WAIT, 2'd3}: line_sel = W3;
		{MSG_LOAD, 2'd0}: line_sel = L0;
		{MSG_LOAD, 2'd1}: line_sel = L1;
		{MSG_LOAD, 2'd2}: line_sel = L2;
		{MSG_LOAD, 2'd3}: line_sel = L3;
		{MSG_FAIL, 2'd0}: line_sel = F0;
		{MSG_FAIL, 2'd1}: line_sel = F1;
		{MSG_FAIL, 2'd2}: line_sel = F2;
		default:          line_sel = F3;
	endcase
end

wire [7:0] ch       = line_sel[255 - {col_q, 3'b000} -: 8];
wire       ch_valid = (ch >= 8'h20) && (ch <= 8'h7F);
wire [6:0] ch_idx   = ch_valid ? (ch[6:0] - 7'h20) : 7'd0;
wire [9:0] font_a   = {ch_idx, cy_r};

reg [7:0] font_row;
reg [2:0] cx_q;
reg       in_box_q, in_border_q, in_text_q;
reg [1:0] row_q;

always @(posedge clk_sys) begin
	font_row    <= font_rom[font_a];
	cx_q        <= cx_r;
	in_box_q    <= in_box2;
	in_border_q <= in_border2;
	in_text_q   <= in_text2;
	row_q       <= row_r;
end

wire pixel_on = in_text_q && font_row[3'd7 - cx_q];

localparam [23:0] C_FILL   = 24'h081820;
localparam [23:0] C_BORDER = 24'h60FF90;
localparam [23:0] C_TITLE  = 24'hFFE060;
localparam [23:0] C_TEXT   = 24'hFFFFFF;

assign overlay_on  = in_box_q;
assign overlay_rgb = in_border_q   ? C_BORDER :
                     !pixel_on     ? C_FILL   :
                     (row_q == 2'd0) ? C_TITLE : C_TEXT;

endmodule
