// X1-012 tile layer, rendered a scanline ahead into a double line buffer.
// Reference: scripts/x1_012_model.py (MAME's video/x1_012.cpp).
//
// One 64x32 tilemap of 16x16 tiles (1024x512, wrapping). VRAM holds two
// tilemaps; vctrl[2] bit 3 selects which (the second at word 0x1000). Per tile:
//     code = vram[i] & 0x3fff, colour = vram[i + 0x800] & 0x1f,
//     bit 15 FLIPX, bit 14 FLIPY (TILE_FLIPXY transposes them)
//
// 4bpp (layout_tilemap): a tile row is four 16-bit chunks at w0, w0+8, w0+16,
// w0+24 of the tile's 64 words, w0 = (y >= 8 ? 32 : 0) + (y & 7); the chunk at
// w0+24 holds pixels 0..3. Pixel i of a chunk: pen[3] = chunk[15-i],
// pen[2] = chunk[11-i], pen[1] = chunk[7-i], pen[0] = chunk[3-i].
// 6bpp (layout_tilemap_6bpp): 192 bytes a tile, 3-byte chunks.
//
// vctrl[2] bit 4 (colour mode) is only exported; blandia's use of it and its
// palette effect are in seta_video.sv / x1_011_index.sv.
module x1_012 #(
	parameter int LB_W = 11,
	parameter bit GC_ENABLE = 1'b1,
	parameter bit SKIP_HIDDEN_LINES = 1'b0,
	parameter bit PRECALC_SCROLL_Y = 1'b0
) (
	input  wire         clk,
	input  wire         reset,

	// CPU (registered in)
	input  wire         vram_we,
	input  wire  [12:0] vram_addr,          // word address into 0x2000 words
	input  wire  [15:0] vram_wdata,
	input  wire         vram_uds, vram_lds,
	output logic [15:0] vram_rdata,
	// a CPU read of VRAM is waiting: the queue drains now, and vram_busy
	// holds the read until the last queued write has landed
	input  wire         vram_drain,
	output wire         vram_busy,

	input  wire         vctrl_we,
	input  wire   [1:0] vctrl_addr,
	input  wire  [15:0] vctrl_wdata,
	input  wire         vctrl_uds, vctrl_lds,
	output logic [15:0] vctrl_rdata,

	// vctrl[2] bit 4, latched at vblank
	output logic        cmode = 1'b0,

	input  wire signed [8:0] xoffs,         // set_xoffsets(flip, noflip)
	input  wire signed [8:0] xoffs_flip,
	input  wire         flipscr,
	input  wire   [8:0] vis_dimy,           // visible_area height, 240
	// flipped mirror size: 512 and 256
	input  wire   [9:0] xextent,
	input  wire   [8:0] yextent,
	input  wire [LB_W-1:0] colorbase,       // the GFXDECODE_ENTRY base
	// code %= elements(), not a mask
	input  wire  [15:0] code_limit,
	input  wire         bpp6,

	// bank select and scroll are latched at vblank_rise, as MAME draws the frame
	input  wire         vblank_rise,
	input  wire         line_start,
	// Visibility of the TARGET line, not current scan/de. Still swap on every line.
	input  wire         line_visible,
	input  wire   [8:0] line,
	input  wire  [15:0] line_budget,
	// tile row cache (Debug page)
	input  wire         cache_en,
	output logic        line_done,
	output logic        busy,

	output logic        rom_req,
	output logic [23:3] rom_addr,
	input  wire         rom_valid,
	input  wire  [63:0] rom_data,

	input  wire   [8:0] lb_addr,
	output logic [LB_W-1:0] lb_data,

	// per frame, latched at vblank: lines cut at the budget, rows served from the cache
	output logic [15:0] dbg_cut     = '0,
	output logic [15:0] dbg_hits    = '0,
	output logic [15:0] dbg_overrun = '0,
	// last granule received, for comparison with the ROM image
	output logic [23:3] dbg_last_addr = '0,
	output logic [63:0] dbg_last_data = '0,
	input wire [8:0] layer_ycorr, layer_ycorr_flip
);

	logic        v_we, v_uds, v_lds;
	logic [12:0] v_addr;
	logic [15:0] v_wdata;
	logic        c_we, c_uds, c_lds;
	logic  [1:0] c_addr;
	logic [15:0] c_wdata;

	always_ff @(posedge clk) begin
		v_we <= vram_we; v_addr <= vram_addr; v_wdata <= vram_wdata;
		v_uds <= vram_uds; v_lds <= vram_lds;
		c_we <= vctrl_we; c_addr <= vctrl_addr; c_wdata <= vctrl_wdata;
		c_uds <= vctrl_uds; c_lds <= vctrl_lds;
	end

	logic [12:0] eng_vaddr;
	logic [15:0] eng_vq;

	// CPU writes are queued and applied at vblank_rise, so a frame renders
	// from VRAM as it stood at vblank, with the scroll latched there: MAME
	// draws the frame at vblank from both. Written live, a tile a game writes
	// mid-frame for its new scroll shows under the old one for a frame
	// (Gundhara on hardware; docs/MAME_DIVERGENCE.md, "Tile VRAM writes are
	// queued to vblank").
	//
	// The queue holds VQ_DEPTH writes. Past that, the frame's remaining writes
	// go live: the queue drains continuously, in order, until the next vblank
	// (Blandia and Mobile Suit Gundam write thousands a frame). A CPU read
	// returns VRAM as applied, so a word written this frame reads back old
	// until vblank -- except to the CPU: a read drains the queue first
	// (vram_drain / vram_busy). Blandia tests its VRAM at boot, 12288 reads a
	// layer in MAME, and read back old words it stopped with a black screen.
	localparam int VQ_DEPTH = 128;
	logic [30:0] vq_mem [0:VQ_DEPTH-1];      // {uds, lds, addr, data}
	logic  [6:0] vq_head = '0, vq_tail = '0;
	logic  [7:0] vq_count = '0, vq_allow = '0;
	logic        vq_live = 1'b0;             // overflowed this frame: drain on arrival
	logic [30:0] vq_q;
	logic        vq_pop_d = 1'b0, vq_pop_dd = 1'b0;

	wire vq_push = v_we;
	wire vq_pop  = (vq_count != 8'd0) && (vq_live || vq_allow != 8'd0 || vram_drain);
	// a popped write lands a cycle after the pop, and vram_rdata sees it a
	// cycle after that
	assign vram_busy = (vq_count != 8'd0) || vq_pop_d || vq_pop_dd;

	always_ff @(posedge clk) begin
		if (vq_push) vq_mem[vq_tail] <= {v_uds, v_lds, v_addr, v_wdata};
		vq_q <= vq_mem[vq_head];
	end

	always_ff @(posedge clk) begin
		vq_pop_d  <= vq_pop;
		vq_pop_dd <= vq_pop_d;
		if (vq_push) vq_tail <= vq_tail + 7'd1;
		if (vq_pop)  vq_head <= vq_head + 7'd1;
		vq_count <= vq_count + {7'd0, vq_push} - {7'd0, vq_pop};
		if (vblank_rise) begin
			// what was written before this vblank is this frame's
			vq_allow <= vq_count + {7'd0, vq_push} - {7'd0, vq_pop};
			vq_live  <= 1'b0;
		end else begin
			if (vq_pop && vq_allow != 8'd0) vq_allow <= vq_allow - 8'd1;
			if (vq_push && vq_count >= 8'(VQ_DEPTH - 2)) vq_live <= 1'b1;
		end
	end

	wire [12:0] vq_addr = vq_q[28:16];
	// CPU reads wait until vram_busy clears, so the queued write and
	// CPU read may share one physical RAM port without changing DTACK data.
	wire [12:0] cpu_vaddr = vq_pop_d ? vq_addr : v_addr;
	// Explicit TDP: CPU queue/write/read share A, renderer always reads B.
	// Mixed-port OLD_DATA is mandatory. A write returns new data; CPU read
	// waits through vq_pop_dd, so the defined read cycle is never a write.
	seta_compact_tdp8 #(.AW(13)) vrlo(
	 .clk(clk),.a(cpu_vaddr),.da(vq_q[7:0]),.wa(vq_pop_d && vq_q[29]),.qa(vram_rdata[7:0]),
	 .b(eng_vaddr),.qb(eng_vq[7:0]));
	seta_compact_tdp8 #(.AW(13)) vrhi(
	 .clk(clk),.a(cpu_vaddr),.da(vq_q[15:8]),.wa(vq_pop_d && vq_q[30]),.qa(vram_rdata[15:8]),
	 .b(eng_vaddr),.qb(eng_vq[15:8]));

	// vctrl[0] scroll X, [1] scroll Y, [2] bank and colour mode
	logic [15:0] vctrl [0:2];
	always_ff @(posedge clk) begin
		if (c_we && c_addr < 2'd3) begin
			if (c_lds) vctrl[c_addr][7:0]  <= c_wdata[7:0];
			if (c_uds) vctrl[c_addr][15:8] <= c_wdata[15:8];
		end
		vctrl_rdata <= vctrl[c_addr < 2'd3 ? c_addr : 2'd0];
	end

	logic       bank_sel = 1'b0;
	logic [15:0] vctrl0_lat = '0, vctrl1_lat = '0;
	always_ff @(posedge clk) if (vblank_rise) begin
		bank_sel   <= vctrl[2][3];
		cmode      <= vctrl[2][4];
		vctrl0_lat <= vctrl[0];
		vctrl1_lat <= vctrl[1];
	end
	wire [12:0] bank_off = bank_sel ? 13'h1000 : 13'h0000;

	// update_scroll:
	//     x = vctrl[0] + 0x10 - xoffsets[flip]
	//     y = vctrl[1] - (256 - vis_dimy) / 2
	wire signed [8:0] xo = flipscr ? xoffs_flip : xoffs;
	wire [15:0] sx_base = vctrl0_lat + 16'h0010 - {{7{xo[8]}}, xo};
	// if (flip) { x = -x - 512; y = y - vis_dimy; }
	wire [15:0] scroll_x_raw = flipscr ? (16'd0 - sx_base - 16'd512) : sx_base;
	// Only bits [8:0] of the vertical scroll are latched. For a static
	// profile, split the visible-height arithmetic out of this path.
	wire [8:0] scroll_y_raw;
	generate if (PRECALC_SCROLL_Y) begin : g_prec_scroll_y
		wire [8:0] sy0 = vctrl1_lat[8:0] - layer_ycorr;
		wire [8:0] sy1 = vctrl1_lat[8:0] - layer_ycorr_flip;
		assign scroll_y_raw = flipscr ? sy1 : sy0;
	end else begin : g_compat_scroll_y
		wire [15:0] sy_base = vctrl1_lat - {7'd0, (9'd256 - vis_dimy) >> 1};
		wire [15:0] sy_full = flipscr ? (sy_base - {7'd0, vis_dimy}) : sy_base;
		assign scroll_y_raw = sy_full[8:0];
	end endgenerate

	logic [9:0] scroll_x;
	logic [8:0] scroll_y;
	logic [8:0] cur_line;
	logic       flip_l;                  // flipscr, latched per line
	logic [9:0] xe_m1;                   // xextent - 1, registered
	logic [8:0] ye_m1;
	always_ff @(posedge clk) begin
		xe_m1 <= xextent - 10'd1;
		ye_m1 <= yextent - 9'd1;
	end

	// Read the display bank and write the render bank of one dual-port RAM.
	logic [LB_W-1:0] lbuf [0:1023];
	logic render_bank = 1'b0;
	logic lb_we;
	logic [8:0] lb_waddr;
	logic [LB_W-1:0] lb_wdata;
	always_ff @(posedge clk) begin
		if(lb_we) lbuf[{render_bank,lb_waddr}] <= lb_wdata;
		lb_data <= lbuf[{~render_bank,lb_addr}];
	end

	typedef enum logic [3:0] {
		S_IDLE, S_LATCH, S_TILE, S_TILE2, S_ATTR, S_ATTR2, S_CACHE, S_CHECK,
		S_FETCH, S_WAIT, S_FETCH2, S_WAIT2, S_BLIT, S_NEXT, S_DONE, S_GCHECK
	} state_t;
	state_t state = S_IDLE;

	logic  [4:0] col;            // which of the tiles across this line
	logic  [9:0] px;             // first screen pixel of this tile column
	logic [13:0] tile_code;
	logic  [4:0] tile_color;
	logic        tile_fx, tile_fy;
	logic  [3:0] tile_row;
	logic  [1:0] chunk;
	logic [15:0] chunks [0:3];
	logic [15:0] line_cycles;

	// Map pixel for screen (x, y): (x + sx, y + sy); flipped,
	// (xextent - 1 - x + sx, yextent - 1 - y + sy), the tiles drawn reversed.
	wire  [8:0] map_y   = flip_l ? (ye_m1 + scroll_y - cur_line) : (cur_line + scroll_y);
	wire  [4:0] map_row = map_y[8:4];
	wire  [3:0] row_in  = map_y[3:0];

	wire  [9:0] map_x   = flip_l ? (xe_m1 + scroll_x - px) : (px + scroll_x);
	// flipped, the tile starts 15 - map_x[3:0] left of px
	wire  [3:0] align   = flip_l ? ~map_x[3:0] : map_x[3:0];
	wire        fx      = tile_fx ^ flip_l;
	wire  [5:0] map_col = map_x[9:4];
	wire [10:0] tile_ix = {map_row, map_col};      // TILEMAP_SCAN_ROWS

	wire  [3:0] eff_row_c = tile_fy ? (4'd15 - row_in) : row_in;
	logic [3:0] eff_row;

	wire  [5:0] w0      = {eff_row[3], 2'b00, eff_row[2:0]};
	wire  [5:0] w_sel   = {eff_row[3], chunk, eff_row[2:0]};
	// granule = (code * 64 + word) >> 2. One conditional subtract is the
	// modulo: every element count is over half the 14-bit code range
	// (zingzip's 10922 is not a power of two). Registered (timing).
	logic [15:0] tile_lim;
	wire  [15:0] tile_lim_c = (tile_code >= code_limit)
	                        ? (tile_code - code_limit) : tile_code;

	wire [21:0] word_ix = {2'b0,tile_lim[13:0],w_sel};

	// 6bpp byte offsets: tile*192 = tile*128 + tile*64, registered
	wire [13:0] code6   = tile_lim[13:0];
	(* preserve *) logic [20:0] addr6_first,addr6_second;
	// code * 24 granules; the last three granule-address bits are zero.
	// 96*h + 3*(y & 7)
	wire  [7:0] row_b6_c = {eff_row_c[3], 6'd0} + {1'b0, eff_row_c[3], 5'd0}
	                    + {3'd0, eff_row_c[2:0], 1'b0} + {5'd0, eff_row_c[2:0]};
	logic [7:0] row_b6;
	// Granule addresses are computed before the fetch state. A 24-byte
	// chunk steps exactly three granules, so its byte lane never changes.
	// Keep both possible granule addresses registered, including straddles.
	// row bytes are 0..21 or 96..117. Their upper granule bit is
	// exactly row_b6[6]; the low 3 granule bits are 0..2 or 4..6.
	// Encode the row carry in the low bit of a single 17-bit addition.
	wire [16:0] row_addr6_carry = {1'b0, code6, 1'b0, row_b6[6]}
	                                  + {2'b0, code6, 1'b1};
	wire [20:0] row_addr6 = {2'b0,row_addr6_carry[16:1],row_b6[5:3]};
	// The next granule never crosses the low three bits at chunk zero.
	wire [2:0] row_addr6_next_low = row_b6[5:3] + 3'd1;
	wire [20:0] row_addr6_second = {2'b0,row_addr6_carry[16:1],row_addr6_next_low};
	wire [2:0] sub6 = row_b6[2:0];
	wire        strad6   = sub6 > 3'd5;

	// ROM byte i of a granule
	function automatic [7:0] gbyte(input [63:0] g, input [2:0] i);
		gbyte = g[{i, 3'd0} +: 8];
	endfunction

	// six planes, MSB first
	function automatic [5:0] pen6(input [23:0] v, input [1:0] i);
		pen6 = { v[23 - {4'd0, i}],
		         v[23 - ({4'd0, i} + 5'd4)],
		         v[23 - ({4'd0, i} + 5'd8)],
		         v[23 - ({4'd0, i} + 5'd12)],
		         v[23 - ({4'd0, i} + 5'd16)],
		         v[23 - ({4'd0, i} + 5'd20)] };
	endfunction

	function automatic [3:0] pen_of(input [15:0] w, input [1:0] i);
		pen_of = { w[15 - {3'd0, i}],
		           w[15 - ({3'd0, i} + 3'd4)],
		           w[15 - ({3'd0, i} + 4'd8)],
		           w[15 - ({3'd0, i} + 4'd12)] };
	endfunction

	// Optional P059 experiment: cache immutable ROM granules within this layer.
	// Full granule address tag, folded index, 256 entries, synchronous RAM.
	// The current tile decoder remains exact; line restart/budget cutoff drains
	// an outstanding physical response before issuing another address.
	localparam int GC_N = 256;
	logic [84:0] gcache [0:GC_N-1];
	wire [GC_N-1:0] gc_valid;
	logic [84:0] gc_q;
	logic gc_hit, gc_second;
	// Read sixteen independent 16-to-1 groups in parallel, register them
	// together with high group select, and pick one in existing S_GCHECK.
	// This splits the 256-to-1 valid lookup across existing lookup/check
	// states; no new cycles or extra cache RAM.
	(* preserve *) logic [15:0] gc_q_group;
	(* preserve *) logic [3:0] gc_q_bank;
	wire gc_q_valid = gc_q_group[gc_q_bank];
	logic gc_pending = 1'b0, gc_stale = 1'b0;
	function automatic [7:0] gc_index(input [20:0] a);
		gc_index = a[7:0] ^ a[15:8] ^ {3'd0,a[20:16]};
	endfunction
	wire [20:0] fetch_addr = state == S_FETCH2 ? addr6_second :
	                        bpp6 ? addr6_first : {1'b0,word_ix[21:2]};
	wire gc_abort = line_start ||
	               (line_budget != 16'd0 && line_cycles >= line_budget &&
	                state != S_IDLE && state != S_DONE);
	wire [7:0] gc_read_index = gc_index(fetch_addr);
	wire [7:0] gc_write_index = gc_index(rom_addr);
	wire gc_lookup = GC_ENABLE && cache_en && !reset && !gc_abort && !gc_pending &&
	                 (state == S_FETCH || state == S_FETCH2);
	wire gc_fill = GC_ENABLE && cache_en && !reset && !gc_abort &&
	               gc_pending && !gc_stale && rom_valid;
	always_ff @(posedge clk) begin
		if (gc_lookup) begin
			gc_q <= gcache[gc_read_index];
			gc_q_bank <= gc_read_index[7:4];
		end
		if (gc_fill) gcache[gc_index(rom_addr)] <= {rom_addr,rom_data};
	end
	genvar gc_g;
	generate
		for(gc_g=0; gc_g<16; gc_g=gc_g+1) begin : gc_valid_mux
			// Local delayed clear keeps the long board reset network off
			// all 256 valid FFs. Reset returns the FSM to IDLE and cancels
			// pending ROM requests; therefore no lookup/fill can execute
			// between the board reset and this bank's registered clear.
			(* preserve, dont_merge *) logic gc_clear = 1'b1;
			logic [15:0] gc_bank_bits = '0;
			localparam logic [3:0] BANK = 4'(gc_g);
			assign gc_valid[gc_g*16 +: 16] = gc_bank_bits;
			wire [15:0] gc_bits = gc_valid[gc_g*16 +: 16];
			always_ff @(posedge clk) begin
				gc_clear <= reset;
				if (gc_clear) gc_bank_bits <= '0;
				else if (gc_fill && gc_write_index[7:4] == BANK)
					gc_bank_bits[gc_write_index[3:0]] <= 1'b1;
				if (gc_lookup) gc_q_group[gc_g] <= gc_bits[gc_read_index[3:0]];
			end
		end
	endgenerate
	wire gc_tag_hit = gc_q_valid && gc_q[84:64] == rom_addr;
	wire rx_valid = gc_hit || (rom_valid && gc_pending && !gc_stale);
	wire [63:0] rx_data = gc_hit ? gc_q[63:0] : rom_data;
	wire [15:0] rom_word = word_ix[1:0] == 2'd0 ? rx_data[15:0]  :
	                       word_ix[1:0] == 2'd1 ? rx_data[31:16] :
	                       word_ix[1:0] == 2'd2 ? rx_data[47:32] :
	                                              rx_data[63:48];

	logic [4:0] blit_px;         // 0..15 within the tile

	// 6bpp chunks, and the first granule of a straddling pair
	logic [23:0] chunks6 [0:3];
	logic [63:0] gran_lo;

	// Tile row cache: the four chunks of a row depend only on the reduced code
	// and the row, so a direct-mapped cache skips the fetches for repeated
	// tiles (tile engines share an SDRAM port with the sprites and would
	// otherwise run out of line time). Entries carry an epoch that advances on
	// every reset release, so a newly loaded game never hits an old entry.
	localparam int TC_N = 64;
	logic [129:0] tcache [0:TC_N-1];          // {epoch 16, code 14, row 4, chunks 96}
	logic [129:0] tc_q, tc_wdata;
	logic   [5:0] tc_raddr, tc_waddr;
	logic         tc_we;
	logic  [15:0] tc_epoch = 16'd1;
	logic         reset_q = 1'b0;
	logic         from_cache;
	logic  [15:0] cut_acc = '0, hit_acc = '0;
	wire    [5:0] tc_idx = tile_lim[5:0] ^ tile_lim[11:6] ^ {eff_row, 2'b00} ^ {3{tile_lim[13:12]}};
	// Payload only: S_ATTR2 consumes the preceding S_ATTR value. Reset,
	// budget cutoff or line restart aborts that consumer; a fresh S_ATTR
	// overwrites the value before the next valid S_ATTR2. Do not include
	// global abort/reset in this otherwise invisible payload clock enable.
	always_ff @(posedge clk) begin
		// Tile row is fixed at S_ATTR: line coordinates/flip latched at S_LATCH,
		// tile_fy from S_TILE2. Row/cache/address consumers start in S_ATTR2.
		// yextent is fixed to 256 by seta_video. No extra state or cycle.
		if (state == S_ATTR) begin
			tile_lim <= tile_lim_c;
			eff_row <= eff_row_c;
			row_b6 <= row_b6_c;
		end
	end
	always_ff @(posedge clk) begin
		if (tc_we) tcache[tc_waddr] <= tc_wdata;
		tc_q <= tcache[tc_raddr];
	end
	always_ff @(posedge clk) begin
		reset_q <= reset;
		if (reset_q && !reset) tc_epoch <= tc_epoch + 16'd1;
	end

	always_ff @(posedge clk) begin
		lb_we    <= 1'b0;
		rom_req  <= 1'b0;
		line_done <= 1'b0;
		tc_we    <= 1'b0;
		gc_hit   <= 1'b0;
		if (rom_valid && gc_pending) gc_pending <= 1'b0;
		if (gc_abort && gc_pending) gc_stale <= 1'b1;

		if (vblank_rise) begin
			dbg_cut  <= cut_acc;  cut_acc <= '0;
			dbg_hits <= hit_acc;  hit_acc <= '0;
		end

		if (reset) begin
			gc_pending  <= 1'b0;
			gc_stale    <= 1'b0;
			state       <= S_IDLE;
			render_bank <= 1'b0;
			line_cycles <= '0;
		end else if (line_start) begin
			if (state != S_IDLE) dbg_overrun <= dbg_overrun + 16'd1;
			render_bank <= ~render_bank;
			cur_line    <= line;
			scroll_x    <= scroll_x_raw[9:0];
			scroll_y    <= scroll_y_raw[8:0];
			flip_l      <= flipscr;
			line_cycles <= '0;
			col         <= 5'd0;
			px          <= 10'd0;
			// Always keep bank swap, prior-work abort and pending-response drain.
			// Only start a new rendering job when its target line is shown.
			if (SKIP_HIDDEN_LINES && !line_visible) state <= S_IDLE;
			else state       <= S_LATCH;
		end else begin
			if (state != S_IDLE) line_cycles <= line_cycles + 16'd1;

			if (line_budget != 16'd0 && line_cycles >= line_budget
			    && state != S_IDLE && state != S_DONE) begin
				cut_acc <= cut_acc + 16'd1;
				state   <= S_DONE;
			end else
			case (state)
			S_IDLE: ;

			S_LATCH: begin
				eng_vaddr <= bank_off + {2'd0, tile_ix};
				state     <= S_TILE;
			end

			S_TILE:  state <= S_TILE2;                // RAM latency
			S_TILE2: begin
				tile_code <= eng_vq[13:0];
				tile_fx   <= eng_vq[15];
				tile_fy   <= eng_vq[14];
				eng_vaddr <= bank_off + {2'd0, tile_ix} + 13'h800;
				state     <= S_ATTR;
			end

			S_ATTR: begin
				state    <= S_ATTR2;
			end
			S_ATTR2: begin
				tile_color <= eng_vq[4:0];
				addr6_first <= row_addr6;
				addr6_second <= row_addr6_second;
				chunk      <= 2'd0;
				tc_raddr   <= tc_idx;
				from_cache <= 1'b0;
				state      <= cache_en ? S_CACHE : S_FETCH;
			end

			S_CACHE: state <= S_CHECK;                // RAM latency

			S_CHECK: begin
				if (tc_q[129:114] == tc_epoch && tc_q[113:100] == tile_lim[13:0]
				    && tc_q[99:96] == eff_row) begin
					chunks6[0] <= tc_q[23:0];   chunks6[1] <= tc_q[47:24];
					chunks6[2] <= tc_q[71:48];  chunks6[3] <= tc_q[95:72];
					chunks[0]  <= tc_q[15:0];   chunks[1]  <= tc_q[31:16];
					chunks[2]  <= tc_q[47:32];  chunks[3]  <= tc_q[63:48];
					from_cache <= 1'b1;
					hit_acc    <= hit_acc + 16'd1;
					blit_px    <= 5'd0;
					state      <= S_BLIT;
				end else
					state <= S_FETCH;
			end

			// Suppress issue until any aborted outstanding response is drained.
			S_FETCH, S_FETCH2: if (!gc_pending) begin
				rom_addr <= fetch_addr;
				gc_second <= state == S_FETCH2;
				if (GC_ENABLE && cache_en) state <= S_GCHECK;
				else begin
					rom_req <= 1'b1;
					gc_pending <= 1'b1;
					gc_stale <= 1'b0;
					state <= state == S_FETCH2 ? S_WAIT2 : S_WAIT;
				end
			end

			S_GCHECK: begin
				if (cache_en && gc_tag_hit) gc_hit <= 1'b1;
				else begin
					rom_req <= 1'b1;
					gc_pending <= 1'b1;
					gc_stale <= 1'b0;
				end
				state <= gc_second ? S_WAIT2 : S_WAIT;
			end

			S_WAIT2: if (rx_valid) begin
				chunks6[chunk] <= sub6 == 3'd6
				    ? {gbyte(gran_lo, 3'd6), gbyte(gran_lo, 3'd7),
				       gbyte(rx_data, 3'd0)}
				    : {gbyte(gran_lo, 3'd7), gbyte(rx_data, 3'd0),
				       gbyte(rx_data, 3'd1)};
				if (chunk == 2'd3) begin
					blit_px <= 5'd0;
					state   <= S_BLIT;
				end else begin
					chunk <= chunk + 2'd1;
					addr6_first <= addr6_first + 21'd3;
					addr6_second <= addr6_second + 21'd3;
					state <= S_FETCH;
				end
			end

			S_WAIT: if (rx_valid) begin
				dbg_last_addr <= rom_addr;
				dbg_last_data <= rx_data;
				// word 0 in the low bits; SDRAM words are {odd, even}, the ROM big-endian
				chunks[chunk] <= { rom_word[7:0], rom_word[15:8] };
				if (bpp6) begin
					gran_lo <= rx_data;
					chunks6[chunk] <= {gbyte(rx_data, sub6),
					                   gbyte(rx_data, sub6 + 3'd1),
					                   gbyte(rx_data, sub6 + 3'd2)};
				end
				if (bpp6 && strad6) begin
					state <= S_FETCH2;
				end else if (chunk == 2'd3) begin
					blit_px <= 5'd0;
					state   <= S_BLIT;
				end else begin
					chunk <= chunk + 2'd1;
					addr6_first <= addr6_first + 21'd3;
					addr6_second <= addr6_second + 21'd3;
					state <= S_FETCH;
				end
			end

			// sixteen pixels, one per cycle
			S_BLIT: begin
				// an SDRAM row enters the cache on the first pixel
				if (blit_px == 5'd0 && cache_en && !from_cache) begin
					tc_we    <= 1'b1;
					tc_waddr <= tc_raddr;
					tc_wdata <= {tc_epoch, tile_lim[13:0], eff_row,
					             bpp6 ? {chunks6[3], chunks6[2], chunks6[1], chunks6[0]}
					                  : {32'd0, chunks[3], chunks[2], chunks[1], chunks[0]}};
				end
				lb_we    <= 1'b1;
				lb_waddr <= px[8:0] + {5'd0, blit_px[3:0]}
				            - {5'd0, align};        // align to the tile edge
				// flipped: source chunk j>>2, pixel 3 - (j & 3). 6bpp colour steps by 64.
				lb_wdata <= bpp6
				    ? colorbase + {tile_color, 6'd0}
				      + {5'd0, pen6(chunks6[fx ? blit_px[3:2]
				                                    : (2'd3 - blit_px[3:2])],
				                    fx ? (2'd3 - blit_px[1:0])
				                            : blit_px[1:0])}
				    : colorbase + {2'd0, tile_color, 4'd0}
				      + {7'd0, pen_of(chunks[fx ? blit_px[3:2]
				                                     : (2'd3 - blit_px[3:2])],
				                      fx ? (2'd3 - blit_px[1:0])
				                              : blit_px[1:0])};
				if (blit_px == 5'd15) state <= S_NEXT;
				else blit_px <= blit_px + 5'd1;
			end

			S_NEXT: begin
				if (col == 5'd24) state <= S_DONE;
				else begin
					col   <= col + 5'd1;
					px    <= px + 10'd16;
					state <= S_LATCH;
				end
			end

			S_DONE: begin
				line_done <= 1'b1;
				state     <= S_IDLE;
			end
			endcase
		end
	end

	assign busy = (state != S_IDLE);

endmodule


// Source-only P061 explicit single-clock M10K TDP. A CPU R/W, B read-only.
// Do not claim OLD_DATA same-port: Cyclone V cannot guarantee it.
// Deliberately model NEW_DATA A on writes so comparison cannot hide this.
module seta_compact_tdp8 #(parameter int AW=13)(
 input wire clk,input wire [AW-1:0] a,b,input wire [7:0] da,input wire wa,
 output wire [7:0] qa,qb
);
`ifdef SETA_QUARTUS_RAM
 altsyncram #(
  .operation_mode("BIDIR_DUAL_PORT"),.intended_device_family("Cyclone V"),.ram_block_type("M10K"),
  .width_a(8),.widthad_a(AW),.numwords_a(1<<AW),.width_byteena_a(1),
  .width_b(8),.widthad_b(AW),.numwords_b(1<<AW),.width_byteena_b(1),
  .address_reg_b("CLOCK0"),.indata_reg_b("CLOCK0"),.wrcontrol_wraddress_reg_b("CLOCK0"),
  .byteena_reg_b("CLOCK0"),.rdcontrol_reg_b("CLOCK0"),
  .outdata_reg_a("UNREGISTERED"),.outdata_reg_b("UNREGISTERED"),
  .read_during_write_mode_port_a("NEW_DATA_NO_NBE_READ"),
  .read_during_write_mode_port_b("NEW_DATA_NO_NBE_READ"),
  .read_during_write_mode_mixed_ports("OLD_DATA"),.power_up_uninitialized("FALSE"),.init_file("UNUSED")
 ) ram (.clock0(clk),.address_a(a),.address_b(b),.data_a(da),.data_b(8'b0),
  .wren_a(wa),.wren_b(1'b0),.rden_a(1'b1),.rden_b(1'b1),.q_a(qa),.q_b(qb));
`else
 logic [7:0] mem[0:(1<<AW)-1],aq,bq;
 always_ff @(posedge clk) begin
  if(wa) mem[a]<=da;
  aq<=wa?da:mem[a]; // match documented same-port new data in native branch
  bq<=mem[b];       // mixed-port old data (including a==b and wa)
 end
 assign qa=aq;assign qb=bq;
`endif
endmodule
