//============================================================================
// pc080sn_bg_renderer.sv - PC080SN background tilemap pixel renderer
//
// BG LAYER ONLY. FG and sprites are not yet implemented. Row-scroll is
// not implemented (see doc/rainbow_islands_notes.md). Tile format and
// attribute layout: see that same doc section for what's confirmed from
// source vs. reasonable-confidence assumption (flip bit mapping).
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

module pc080sn_bg_renderer
(
	input         clk_sys,
	input         reset,

	input   [9:0] hc,        // raw horizontal counter from video.sv
	input   [9:0] vc,        // raw vertical counter from video.sv

	input   [8:0] scrollx,
	input   [8:0] scrolly,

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
	// caller gates on HBlank/VBlank)
	output     [10:0] pixel_pal_addr
);

localparam H_VISIBLE = 320;

// ---- Double line buffer: fetch writes to the back buffer, display
// reads the front buffer; disp_buf selects which is which. ----
reg [10:0] linebuf0 [0:319];
reg [10:0] linebuf1 [0:319];
reg        disp_buf;

assign pixel_pal_addr = disp_buf ? linebuf1[hc[8:0]] : linebuf0[hc[8:0]];

// ---- Fetch state machine ----
reg [5:0] tile_i;          // 0..40 (41 tiles to cover any sub-tile scroll offset)
reg [2:0] fstate;
localparam FS_IDLE      = 3'd0;
localparam FS_ATTR      = 3'd1;
localparam FS_CODE      = 3'd2;
localparam FS_GFX0_REQ  = 3'd3;
localparam FS_GFX0_WAIT = 3'd4;
localparam FS_GFX1_WAIT = 3'd5;
localparam FS_WRITE     = 3'd6;

reg        fetching;
reg [8:0]  eff_x_base, eff_y;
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
reg hc_was_405;
always @(posedge clk_sys) hc_was_405 <= (hc == 10'd405);
wire swap_now = (hc == 10'd405) && !hc_was_405;

reg gfx_rd_ready_d;
always @(posedge clk_sys) gfx_rd_ready_d <= gfx_rd_ready;
wire gfx_rd_ready_re = gfx_rd_ready & ~gfx_rd_ready_d;

integer k;
reg [3:0] px [0:7];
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
		eff_x_base   <= 9'd0;
		eff_y        <= 9'd0;
	end else begin
		if (swap_now) begin
			disp_buf <= ~disp_buf; // newly-fetched buffer becomes the front buffer
		end

		case (fstate)
			FS_IDLE: begin
				if (line_start && !fetching) begin
					eff_x_base <= scrollx & 9'h1ff;
					// vc has already incremented for the line that just
					// started being displayed; we're fetching the line
					// after that one, using the *pre-swap* scrolly value
					// (scrolly is a plain register, not double-buffered,
					// which matches real hardware -- a mid-frame scrolly
					// write takes effect on the next line fetched, same
					// as the real chip has no reason to buffer it either).
					eff_y    <= ({1'b0,vc[8:0]} + 10'd1 + {1'b0,scrolly}) & 10'h1ff;
					fetching <= 1'b1;
					tile_i   <= 6'd0;
					fstate   <= FS_ATTR;
				end
			end

			FS_ATTR: begin
				tile_x_start <= eff_x_base[8:3];
				subpixel     <= eff_x_base[2:0];
				tile_y       <= eff_y[8:3];
				row_r        <= eff_y[2:0];
				tile_rd_addr <= {tile_y, tcol, 1'b0};
				fstate       <= FS_CODE;
			end

			FS_CODE: begin
				attr_r       <= tile_rd_dout[8:0];
				xflip_r      <= tile_rd_dout[14]; // see header note on flip-bit mapping confidence
				yflip_r      <= tile_rd_dout[15];
				tile_rd_addr <= {tile_y, tcol, 1'b1};
				fstate       <= FS_GFX0_REQ;
			end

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
					px[0] = gfx_w0[15:12]; px[1] = gfx_w0[11:8];
					px[2] = gfx_w0[7:4];   px[3] = gfx_w0[3:0];
					px[4] = gfx_rd_dout[15:12]; px[5] = gfx_rd_dout[11:8];
					px[6] = gfx_rd_dout[7:4];   px[7] = gfx_rd_dout[3:0];
					fstate <= FS_WRITE;
				end
			end

			FS_WRITE: begin
				for (k = 0; k < 8; k = k + 1) begin
					dest_index = $signed({4'd0, tile_i, 3'd0}) + k - {7'd0, subpixel};
					if (dest_index >= 0 && dest_index < H_VISIBLE) begin
						if (disp_buf)
							linebuf0[dest_index[8:0]] <= {attr_r[6:0], xflip_r ? px[7-k] : px[k]};
						else
							linebuf1[dest_index[8:0]] <= {attr_r[6:0], xflip_r ? px[7-k] : px[k]};
					end
				end
				if (tile_i == 6'd40) begin
					fetching <= 1'b0;
					fstate   <= FS_IDLE;
				end else begin
					tile_i <= tile_i + 6'd1;
					fstate <= FS_ATTR;
				end
			end

			default: fstate <= FS_IDLE;
		endcase
	end
end

endmodule
