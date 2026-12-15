//============================================================================
// pc080sn_layer_renderer.sv - PC080SN tilemap pixel renderer (BG or FG)
//
// Shared by both PC080SN layers via parameters: TILE_BASE selects which
// half of tilemap RAM to read (0 for BG, 15'h4000 -- i.e. byte 0x8000 --
// for FG, confirmed from the RAM layout doc note), TRANSPARENT selects
// whether pixel value 0 is drawn (BG, opaque per TILEMAP_DRAW_OPAQUE in
// the reference driver) or treated as see-through (FG, drawn with
// default MAME tilemap transparency -- pen 0 -- since rbisland_state
// never overrides the transparent pen the way jumping_state does).
// Row-scroll is not implemented for either layer (see
// doc/rainbow_islands_notes.md). Tile format and attribute layout: see
// that same doc section for what's confirmed from source vs.
// reasonable-confidence assumption (flip bit mapping).
//
// Redesigned from a first attempt that had a real bug (see doc's
// "Renderer attempt" note): pixels are now written directly into the
// back line buffer by the fetch state machine at an explicitly computed
// index, with no separate hc-driven copy pass to race against fetch
// progress. Buffer swap happens once per line at hc==0; fetching for
// the *next* line starts immediately after that swap, giving the fetch
// the full ~3200-clk_sys-cycle line period as budget (comfortably more
// than the ~160 sequential steps 41 tiles x 4 steps/tile needs).
//============================================================================

module pc080sn_layer_renderer #(
	parameter [14:0] TILE_BASE   = 15'd0,
	// Word address of this layer's 256 entry row scroll table.
	// MAME pc080sn device_start:
	//     m_bgscroll_ram[0] = m_ram.get() + 0x4000 /2;   -> word 0x2000 (BG)
	//     m_bgscroll_ram[1] = m_ram.get() + 0xc000 /2;   -> word 0x6000 (FG)
	parameter [14:0] ROWSCROLL_BASE = 15'h2000,
	parameter        TRANSPARENT = 1'b0,
	parameter [9:0]  H_LAST      = 10'd423,  // = video.sv H_TOTAL-1 (424)
	// = video.sv V_TOTAL (263). Needed because this renderer fetches the
	// line AFTER the one on screen, and "the line after the last" is line 0,
	// not line V_TOTAL. Masking with 0x1ff instead wraps at 512 and makes the
	// first displayed line of every frame fetch tilemap row 32.
	parameter [9:0]  V_TOTAL     = 10'd263,

	// Two offsets that MAME applies and this renderer did not, both 16 px.
	//
	// X: pc080sn_device::device_start does
	//        set_scrolldx(-16 + m_x_offset, -16 - m_x_offset);
	//    even though rbisland configures no offsets of its own. Adding to
	//    eff_x_base moves the picture LEFT, which is the direction observed
	//    on hardware.
	//
	// Y: MAME's screen is 256 lines with visarea y = 16..239
	//        screen.set_visarea(0*8, 40*8-1, 2*8, 30*8-1);
	//    so its first VISIBLE line shows tilemap row 16. video.sv here makes
	//    vc 0 the first visible line, so without this the picture sits 16 px
	//    lower than it should. Adding to eff_y moves it UP.
	parameter [8:0]  X_OFFSET    = 9'd16,
	parameter [8:0]  Y_OFFSET    = 9'd16,
	// Extra vertical offset applied to the PICTURE ONLY, never to the row
	// scroll table index.
	//
	// Y_OFFSET is 16 because MAME's visible area starts at raster line 16
	// (set_visarea(0*8, 40*8-1, 2*8, 30*8-1)) and our vc counts from the
	// first visible line. The row-scroll index depends on that being 16 --
	// MAME indexes the table by raster line -- so Y_OFFSET must not be
	// changed to correct picture placement.
	//
	// Measured on hardware with the OSD alignment control: the BG layer
	// needed 15 lines UP from Y_OFFSET=16, i.e. a true picture offset of 1.
	// 497 is -15 modulo 512.
	parameter [8:0]  Y_PIC_ADJ   = 9'd0
)
(
	input         clk_sys,
	input         reset,

	input   [9:0] hc,        // raw horizontal counter from video.sv
	input   [9:0] vc,        // raw vertical counter from video.sv

	input   [8:0] scrollx,
	input   [8:0] scrolly,

	// Live vertical alignment nudge in scanlines (OSD-driven, 0-255).
	// Tie to 0 for layers that do not need it.
	input   [8:0] y_adjust,

	// VERTICAL SCROLL SIGN. 0 = eff_y uses (+scrolly), 1 = (-scrolly).
	//
	// Exposed rather than hard-coded because the sign has never been tested
	// by anything: every frame compared against MAME so far had all four
	// scroll registers at ZERO, so both signs behaved identically. The bug
	// only shows once the playfield actually scrolls.
	//
	// Evidence it is currently inverted: on hardware the picture moves the
	// wrong way when climbing, AND needed a constant +256 to line up. A sign
	// error produces an error of exactly 2*scrolly -- so 256 means scrolly
	// was 128 at that moment, not that 256 is the right constant. Fixing the
	// sign should let the alignment nudge return to ~0.
	input         y_scroll_neg,

	// Tilemap RAM second read port (combinational dual-port read; the
	// CPU-facing write port lives in rbisland_top.sv)
	output reg [14:0] tile_rd_addr,
	input      [15:0] tile_rd_dout,

	// Tile gfx ROM read port (see gfx_rom_loader.sv)
	output reg        gfx_rd_req,
	output reg [23:1] gfx_rd_addr,
	input             gfx_rd_ready,
	input      [15:0] gfx_rd_dout,

	// Palette index for the pixel at the current hc (0..319 valid range;
	// caller gates on HBlank/VBlank). pixel_valid is always 1 for the
	// opaque (BG) instance; for the transparent (FG) instance it's 0
	// wherever this layer's pixel value is 0 (see-through to BG).
	output            pixel_valid,
	output     [10:0] pixel_pal_addr,

	// Diagnostics: is the fetch FSM actually making progress?
	output            dbg_lb_we,     // a line-buffer write happened
	output            dbg_lb_we_nz,  // ...and it carried a NON-ZERO pixel
	output            dbg_px_nz,     // ...the PIXEL nibble was non-zero
	output            dbg_attr_nz,   // ...the ATTRIBUTE (colour bank) was non-zero
	output            dbg_code_nz,   // a non-zero TILE CODE was fetched
	output      [2:0] dbg_state      // current fetch state
);

localparam H_VISIBLE = 320;

// ---- Double line buffer: fetch writes to the back buffer, display
// reads the front buffer; disp_buf selects which is which. ----
// Line buffers as BLOCK RAM, not register arrays. Previously these were
// four register arrays read combinationally, which cost ~7,700 flip-flops
// per renderer instance PLUS a 320:1 read mux per buffer and a 320-way
// address decoder per write -- a large part of the 213,825 logic cells
// Quartus reported (device holds ~41,910 ALMs).
//
// Three changes make them inferrable as M10K:
//   1. the pixel value and its "opaque" flag are packed into ONE 12-bit
//      word {valid, pal_addr[10:0]} instead of two parallel arrays,
//   2. exactly one write port (already true since writes were serialized),
//   3. a REGISTERED read (block RAM cannot do asynchronous reads).
// The registered read delays pixel output by one clk_sys cycle. That is
// 1/8th of a pixel at the 6MHz pixel rate, and every renderer instance
// shifts by the same amount, so the layers stay aligned with each other.
reg [11:0] linebuf0 [0:319];
reg [11:0] linebuf1 [0:319];
reg [11:0] q0, q1;
reg        disp_buf;

// Write port, driven by the fetch FSM below (registered, so the write
// lands one cycle after FS_WRITE computes it -- harmless, the fetch has
// ~3200 cycles of slack per line).
reg        lb_we;
reg [8:0]  lb_addr;
reg [11:0] lb_data;

always @(posedge clk_sys) begin
	if (lb_we &&  disp_buf) linebuf0[lb_addr] <= lb_data;
	q0 <= linebuf0[hc[8:0]];
end
always @(posedge clk_sys) begin
	if (lb_we && !disp_buf) linebuf1[lb_addr] <= lb_data;
	q1 <= linebuf1[hc[8:0]];
end

assign pixel_pal_addr = disp_buf ? q1[10:0] : q0[10:0];
assign dbg_lb_we = lb_we;
assign dbg_lb_we_nz = lb_we && (lb_data[10:0] != 11'd0);
// Split the write data into its two sources so a zero pixel can be traced
// to either the gfx-ROM nibble decode or the tilemap attribute fetch.
assign dbg_px_nz   = lb_we && (lb_data[3:0]  != 4'd0);
assign dbg_attr_nz = lb_we && (lb_data[10:4] != 7'd0);
assign pixel_valid    = TRANSPARENT ? (disp_buf ? q1[11] : q0[11]) : 1'b1;

// ---- Fetch state machine ----
reg [5:0] tile_i;          // 0..40 (41 tiles to cover any sub-tile scroll offset)
// FOUR bits, not three. The two wait states below are now genuinely in the
// flow, which needs 9 states, and the old 3-bit encoding had already run out
// of room: FS_CODE_W and FS_WRITE were both 3'd6.
reg [3:0] fstate;
localparam FS_IDLE      = 4'd0;
localparam FS_ATTR      = 4'd1;
localparam FS_CODE      = 4'd3;
// Wait states covering the 1-cycle latency of the now-REGISTERED
// tilemap read port (see rbisland_top.sv -- the combinational version
// forced 2048 LABs of LUT-RAM and was why the design didn't fit).
// Costs 2 extra cycles per tile: 41 tiles x 2 = 82 of the ~3248
// clk_sys cycles in a line, so the fetch budget is unaffected.
localparam FS_ATTR_W    = 4'd2;
localparam FS_CODE_W    = 4'd4;
localparam FS_GFX0_REQ  = 4'd5;
localparam FS_GFX0_WAIT = 4'd6;
localparam FS_GFX1_WAIT = 4'd7;
localparam FS_WRITE     = 4'd8;
// Row scroll fetch, one tilemap read at the start of every line.
localparam FS_RS        = 4'd9;
localparam FS_RS_W      = 4'd10;

// Moved down from the other dbg_ assigns above: these read fstate and
// FS_GFX0_REQ, and SystemVerilog wants them declared first. Behaviour is
// unchanged; continuous assignments are concurrent wherever they sit.
assign dbg_code_nz = (fstate == FS_GFX0_REQ) && (tile_rd_dout[13:0] != 14'd0);
assign dbg_state   = fstate[2:0];   // fstate is 4 bits now; port stays 3

reg        fetching;
reg [8:0]  eff_x_base, eff_y;
// Which entry of the row scroll table this line uses. MAME indexes it by
// SCREEN row (its loop variable j), and this renderer fetches the line after
// the one currently displayed, so that is vc+1 taken modulo the 256 entry
// table.
// The line this fetch is FOR: the one after the line currently displayed,
// wrapped at the real frame length rather than at a power of two.
wire [9:0] next_line = (vc == V_TOTAL - 10'd1) ? 10'd0 : (vc + 10'd1);

// ROW SCROLL TABLE INDEX. Verified against MAME pc080sn_device::tilemap_update():
//
//   for (int j = 0; j < 256; j++)
//       m_tilemap[0]->set_scrollx((j + m_bgscrolly[0]) & 0x1ff,
//                                 m_bgscrollx[0] - m_bgscroll_ram[0][j]);
//
// so tilemap row R takes table entry j where R = (j + scrolly), i.e.
// j = R - scrolly. Our eff_y (= the tilemap row) is vc + scrolly + Y_OFFSET,
// which gives j = vc + Y_OFFSET -- NOT vc.
//
// The Y_OFFSET term is there because our vc counts from the first VISIBLE
// line while MAME indexes by raster line, and this game's visible area
// starts at raster line 16 (set_visarea(0*8, 40*8-1, 2*8, 30*8-1)). The
// device itself contributes no Y shift: set_scrolldy(m_y_offset, ...) with
// m_y_offset == 0 for Rainbow Islands.
//
// Without the +Y_OFFSET every scanline would use the row scroll value
// belonging to a line 16 rows away.
wire [8:0] rs_raster = next_line[8:0] + Y_OFFSET;   // both 9 bits
wire [7:0] rs_line   = rs_raster[7:0];

// Live vertical alignment nudge (OSD). Deliberately NOT folded into rs_raster
// above: the row-scroll index has a source-verified formula and must not move
// while the picture is being aligned by eye.
// REGISTERED, not a wire. Combinationally feeding Y_OFFSET + y_adjust into
// the eff_y adder -- which already sums next_line + scrolly -- makes a chain
// of three 9-bit adds that becomes the critical path and fails timing.
//
// y_adjust comes from an OSD menu, so a cycle of latency on it is
// meaningless -- but it breaks the path cleanly.
// Y_PIC_ADJ is a CONSTANT. It was briefly gated on (scrolly != 0) to satisfy
// two static measurements -- world map correct at Y_OFFSET, gameplay correct
// at Y_OFFSET-15 -- and that was a mistake.
//
// scrolly is a 9-bit value that wraps, and it passes through zero repeatedly
// while the player climbs. Gating on it therefore snapped the whole layer 15
// lines every time it crossed 0, which showed up on hardware as the
// background glitching while moving up. The gate satisfied two frozen frames
// and broke every moving one.
//
// A constant keeps motion smooth, which matters far more than the map screen
// being 15 lines out. The map discrepancy is left visible ON PURPOSE: it is
// the symptom that leads to the real bug, and hiding it behind a conditional
// only made it harder to see.
//
// The real fix needs MAME's actual gameplay scrolly values compared against
// ours. The capture harness exists (RB_COIN in tools/mame/dump_state.lua);
// it has not yet been run to a scrolling frame.
reg [8:0] y_total_off;
always @(posedge clk_sys) y_total_off <= Y_OFFSET + Y_PIC_ADJ + y_adjust;

reg [5:0]  tile_x_start, tile_y;
reg [2:0]  subpixel;
reg [8:0]  attr_r;   // color bank (bits 6:0 used, see header note on 9- vs 7-bit)
reg        xflip_r, yflip_r;
reg [13:0] code_r;
reg [15:0] gfx_w0;
reg [3:0]  row_r;

wire        first_tile = (tile_i == 6'd0);

wire [5:0]  cur_tile_x_start = first_tile ? eff_x_base[8:3] : tile_x_start;
wire [5:0]  cur_tile_y       = first_tile ? eff_y[8:3]      : tile_y;
wire [5:0]  tcol       = (cur_tile_x_start + tile_i) & 6'h3f;
wire [11:0] tile_index = {cur_tile_y, tcol}; // tile_y*64 + tcol (64-wide tilemap)

reg hc_was_zero;
always @(posedge clk_sys) hc_was_zero <= (hc == 10'd0);
wire line_start = (hc == 10'd0) && !hc_was_zero;

// Swap one cycle *before* hc wraps to 0, so disp_buf has already
// settled to its new value by the time hc==0 is used to address the
// buffer -- swapping exactly at hc==0 left a real 1-pixel bug where
// column 0 of every line briefly read the pre-swap buffer (found via
// sim/tb_pc080sn_bg_renderer.sv).
// H_LAST must track video.sv's H_TOTAL-1. It was hardcoded to 405,
// which silently became wrong when H_TOTAL changed from 406 to 390 to
// fix the refresh rate -- a parameter now, so the coupling is explicit.
reg hc_was_last;
always @(posedge clk_sys) hc_was_last <= (hc == H_LAST);
wire swap_now = (hc == H_LAST) && !hc_was_last;

reg gfx_rd_ready_d;
always @(posedge clk_sys) gfx_rd_ready_d <= gfx_rd_ready;
wire gfx_rd_ready_re = gfx_rd_ready & ~gfx_rd_ready_d;

reg [3:0] px [0:7];

// wr_k serializes the per-tile pixel writes: ONE line-buffer write per
// cycle instead of all 8 at once. The parallel version cost roughly
// 8 address comparators + an 8:1 input mux for EVERY one of the 320
// buffer locations, and Quartus reported 428,346 logic cells for the
// whole design (~4x the DE10-nano's capacity), with the three renderer
// instances dominating. Serializing costs 8 cycles per tile instead of
// 1 -- 41 tiles x ~12 cycles is still only ~500 of the ~3200 clk_sys
// cycles available per line, so the fetch budget is unaffected.
reg [2:0] wr_k;
reg [3:0] wr_px;
reg signed [9:0] dest_index;

always @(posedge clk_sys) begin
	if (reset) begin
		fstate     <= FS_IDLE;
		fetching   <= 1'b0;
		disp_buf   <= 1'b0;
		gfx_rd_req <= 1'b0;
		tile_rd_addr <= 15'd0;
		tile_x_start <= 6'd0;
		tile_y       <= 6'd0;
		subpixel     <= 3'd0;
		row_r        <= 4'd0;
		attr_r       <= 9'd0;
		code_r       <= 14'd0;
		xflip_r      <= 1'b0;
		yflip_r      <= 1'b0;
		gfx_w0       <= 16'd0;
		gfx_rd_addr  <= 23'd0;
		wr_k         <= 3'd0;
		lb_we        <= 1'b0;
		eff_x_base   <= 9'd0;
		eff_y        <= 9'd0;
	end else begin
		lb_we <= 1'b0;   // default; FS_WRITE re-asserts it for one cycle
		if (swap_now) begin
			disp_buf <= ~disp_buf; // newly-fetched buffer becomes the front buffer
		end

		case (fstate)
			// ---- ROW SCROLL ------------------------------------------------
			// MAME's pc080sn applies a PER LINE horizontal offset, and does so
			// unconditionally for standard (non dblwidth) tilemaps:
			//
			//   for (int j = 0; j < 256; j++)
			//       m_tilemap[0]->set_scrollx((j + m_bgscrolly[0]) & 0x1ff,
			//                                 m_bgscrollx[0] - m_bgscroll_ram[0][j]);
			//
			// with m_bgscroll_ram[0] = m_ram + 0x4000/2 (word 0x2000) and
			// m_bgscroll_ram[1] = m_ram + 0xc000/2 (word 0x6000).
			//
			// Working the signs through: MAME stores m_bgscrollx = -data and
			// its tilemap SUBTRACTS the scroll, so
			//     tilemap_x = screen_x + data + bgscroll_ram[line]
			// i.e. the row word is ADDED to the register value, exactly like
			// the register itself already is here. Without this the whole
			// layer takes one offset and any per line effect is lost.
			FS_IDLE: begin
				if (line_start && !fetching) begin
					// Fetch this line's row scroll word before anything else.
					tile_rd_addr <= ROWSCROLL_BASE + {7'd0, rs_line};
					// vc has already incremented for the line that just
					// started being displayed; we're fetching the line
					// after that one, using the *pre-swap* scrolly value
					// (scrolly is a plain register, not double-buffered,
					// which matches real hardware -- a mid-frame scrolly
					// write takes effect on the next line fetched, same
					// as the real chip has no reason to buffer it either).
					// y_total_off = Y_OFFSET + y_adjust (OSD nudge).
					// scrolly is added or SUBTRACTED per y_scroll_neg.
					eff_y    <= ({1'b0, next_line[8:0]}
					             + (y_scroll_neg ? -{1'b0, scrolly}
					                             :  {1'b0, scrolly})
					             + {1'b0, y_total_off}) & 10'h1ff;
					fetching <= 1'b1;
					tile_i   <= 6'd0;
					fstate   <= FS_RS_W;
				end
			end

			FS_RS_W: fstate <= FS_RS;   // registered tilemap read latency

			FS_RS: begin
				eff_x_base <= (scrollx + tile_rd_dout[8:0] + X_OFFSET) & 9'h1ff;
				fstate     <= FS_ATTR;
			end

			// The tilemap read port is REGISTERED in rbisland_top.sv
			//     bg_tile_rd_dout <= tilemap_mem_bg[bg_tile_rd_addr];
			// so data for an address presented in cycle N is only valid in
			// cycle N+2, not N+1. FS_ATTR_W and FS_CODE_W provide that cycle.
			//
			// Without them every tile was drawn with a STALE attribute and
			// with the ATTRIBUTE word used as its tile CODE, because each read
			// happened one state too early. Sprites were unaffected (separate
			// renderer), which is why the level and text scrambled on hardware
			// while sprites stayed recognisable.
			//
			// The two wait states were already declared in this file but never
			// wired into the flow, and FS_CODE_W collided with FS_WRITE.
			FS_ATTR: begin
				tile_x_start <= eff_x_base[8:3];
				subpixel     <= eff_x_base[2:0];
				tile_y       <= eff_y[8:3];
				row_r        <= eff_y[2:0];
				// tile_index, not {tile_y, tcol}. tile_y is assigned in THIS
				// block, so reading it here yields the previous line's value
				// on the first tile of every line. tile_index is built from
				// cur_tile_y/cur_tile_x_start, which already handle that --
				// it was computed and then never used, which is the source of
				// the "tile_index assigned a value but never read" warning.
				tile_rd_addr <= {tile_index, 1'b0} + TILE_BASE;
				fstate       <= FS_ATTR_W;
			end

			FS_ATTR_W: fstate <= FS_CODE;   // registered read latency

			FS_CODE: begin
				attr_r       <= tile_rd_dout[8:0];
				// VERIFIED 2026-08-04 against pc080sn.cpp get_tile_info:
				//   TILE_FLIPYX((attr & 0xc000) >> 14)
				// TILE_FLIPX is bit 0 of that shifted value (= attr bit 14)
				// and TILE_FLIPY is bit 1 (= attr bit 15). No longer a guess.
				xflip_r      <= tile_rd_dout[14];
				yflip_r      <= tile_rd_dout[15];
				tile_rd_addr <= {tile_index, 1'b1} + TILE_BASE;
				fstate       <= FS_CODE_W;
			end

			FS_CODE_W: fstate <= FS_GFX0_REQ;   // registered read latency

			FS_GFX0_REQ: begin
				code_r <= tile_rd_dout[13:0];
				// word address into the tile ROM: code*16 + row*2 (+0/+1
				// for word0/word1 of that row's 4 bytes)
				gfx_rd_addr <= {tile_rd_dout[13:0], 4'd0} +
				               {20'd0, (yflip_r ? (4'd7 - row_r) : row_r)} * 24'd2;
				gfx_rd_req  <= ~gfx_rd_req;
				fstate      <= FS_GFX0_WAIT;
			end

			// gfx_rd_ready is gfx_rom_loader's plain idle/complete level,
			// not a toggle matching gfx_rd_req -- and a level check here
			// risks catching a stale "still ready from the previous
			// request" value before gfx_rom_loader has even registered
			// this new one (real bug found via sim/tb_pc080sn_bg_renderer.sv,
			// see doc/rainbow_islands_notes.md). Rising-edge detection is
			// robust to that: it only fires once, exactly when THIS
			// request's completion actually happens, regardless of
			// whatever level ready was sitting at before.
			FS_GFX0_WAIT: begin
				if (gfx_rd_ready_re) begin
					gfx_w0      <= gfx_rd_dout;
					gfx_rd_addr <= gfx_rd_addr + 24'd1;
					gfx_rd_req  <= ~gfx_rd_req;
					fstate      <= FS_GFX1_WAIT;
				end
			end

			FS_GFX1_WAIT: begin
				if (gfx_rd_ready_re) begin
					// Loader stores MAME-region bytes high-byte first, including
					// the ROM_LOAD16_WORD_SWAP correction at download. Consume
					// gfx_8x8x4_packed_msb in that region's sequential nibble order.
					px[0] = gfx_w0[15:12]; px[1] = gfx_w0[11:8];
					px[2] = gfx_w0[7:4];   px[3] = gfx_w0[3:0];
					px[4] = gfx_rd_dout[15:12]; px[5] = gfx_rd_dout[11:8];
					px[6] = gfx_rd_dout[7:4];   px[7] = gfx_rd_dout[3:0];
					fstate <= FS_WRITE;
				end
			end

			FS_WRITE: begin
				wr_px = xflip_r ? px[3'd7 - wr_k] : px[wr_k];
				dest_index = $signed({4'd0, tile_i, 3'd0}) + $signed({7'd0, wr_k}) - $signed({7'd0, subpixel});
				if (dest_index >= 0 && dest_index < H_VISIBLE) begin
					lb_we   <= 1'b1;
					lb_addr <= dest_index[8:0];
					lb_data <= {(TRANSPARENT ? (wr_px != 4'd0) : 1'b1), attr_r[6:0], wr_px};
				end
				if (wr_k != 3'd7) begin
					wr_k <= wr_k + 3'd1;
				end else begin
					wr_k <= 3'd0;
					if (tile_i == 6'd40) begin
						fetching <= 1'b0;
						fstate   <= FS_IDLE;
					end else begin
						tile_i <= tile_i + 6'd1;
						fstate <= FS_ATTR;
					end
				end
			end

			default: fstate <= FS_IDLE;
		endcase
	end
end

endmodule
