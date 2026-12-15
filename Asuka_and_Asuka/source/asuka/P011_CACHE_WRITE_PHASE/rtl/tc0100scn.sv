// =============================================================================
// tc0100scn.sv
// Taito TC0100SCN — tilemap generator (Chase H.Q. first cut)
// =============================================================================
// Port of MAME src/mame/taito/tc0100scn.cpp (Nicola Salmoria), scoped down:
//   - Standard-width tilemaps only (two 64x64 BG layers + one 64x64 FG/text
//     layer). Chase H.Q. is a single-screen game, so the double-width
//     multiscreen mode (TC0100SCN_RAM_SIZE's extra 0x4000 bytes, control
//     bit 0x10) is NOT implemented -- MAME only needs that for multi-screen
//     games (cameltru and similar), never Chase H.Q.
//   - BG0/BG1 rowscroll implemented (per-scanline X scroll, matches the
//     $c000-c3ff/$c400-c7ff RAM regions in the doc).
//   - Colscroll ($e000-e0ff) NOT implemented -- per the MAME source comment
//     this is used only in a handful of specific effect scenes in OTHER
//     games (Growl boat/cavern, Ninja Kids boss fights, Gunfront clouds,
//     Galmedes starfield); nothing in Chase HQ's screen_update_chasehq call
//     depends on it. Column-scroll RAM reads as 0 (no vertical offset).
//   - FG0 uses its own RAM-resident 2bpp character set ($6000-6fff), same
//     as the real chip -- NOT ROM-fetched like BG0/BG1.
//
// Memory map (standard width, exactly matching tc0100scn.cpp's documented
// layout and the RAM decode in tc0100scn_base_device::ram_w):
//   0000-3fff BG0 tilemap (64x64, 2 words/tile: attr, code)
//   4000-5fff FG0 tilemap (64x64, 1 word/tile: attr+code packed)
//   6000-6fff FG0 character gfx data (256 chars x 16 bytes, RAM-resident)
//   8000-bfff BG1 tilemap (64x64, 2 words/tile)
//   c000-c3ff BG0 rowscroll (256 active entries used; upper half unused)
//   c400-c7ff BG1 rowscroll
//   (e000-e0ff BG1 colscroll -- decoded but not applied, see above)
//
// Control registers (8 words, exactly per tc0100scn.cpp ctrl_w):
//   00 BG0 scroll X   01 FG0 scroll X   02 FG0(text) scroll X (unused here)
//   03 BG0 scroll Y   04 FG0 scroll Y   05 FG0(text) scroll Y (unused here)
//   06 bit0=BG0 disable, bit1=BG1 disable, bit2=FG0 disable,
//      bit3=priority swap (BG0-BG1-FG0 -> BG1-BG0-FG0), bit4=double-width
//      (not implemented -- ignored)
//   07 bit0=flip screen (not implemented in this first cut)
//
// NOTE: control register indices/roles above are copied directly from the
// real chip; ctrl[1]/ctrl[2] and ctrl[4]/ctrl[5] map to FG0-scroll and
// text-tilemap-scroll respectively in the real device (two separate scroll
// pairs share the "FG0" name in the doc's shorthand at the top of this
// file -- ctrl[1]/ctrl[4] drive m_fgscrollx/y i.e. the BG1-layer-adjacent
// "FG0" tilemap in MAME's indexing, ctrl[2]/ctrl[5] drive the text
// tilemap). This module treats tilemap 1 (index 1, MAME's "FG0"/BG1-pair)
// as this core's BG1 layer and tilemap 2 as the text layer, matching
// get_bg_tile_info<..,1> / get_tx_tile_info in the MAME source.
// =============================================================================

`timescale 1ns / 1ps

module tc0100scn #(
    parameter int H_VISIBLE = 320,
    parameter int Y_OFFS    = 0
)(
    input  logic        clk,
    input  logic        reset,

    // CPU-facing RAM window ($C00000-$C0FFFF on Chase HQ's main CPU)
    input  logic        ram_cs,
    input  logic        ram_we,
    input  logic [1:0]  ram_ds,
    input  logic [14:0] ram_addr,   // word address, 0-0x7FFF (0x10000 bytes)
    input  logic [15:0] ram_din,
    output logic [15:0] ram_dout,

    // CPU-facing control window ($C20000-$C2000F)
    input  logic        ctrl_cs,
    input  logic        ctrl_we,
    input  logic [1:0]  ctrl_ds,
    input  logic [2:0]  ctrl_addr,
    input  logic [15:0] ctrl_din,
    output logic [15:0] ctrl_dout,

    // BG0/BG1 tile gfx ROM (4bpp, 8x8, packed like x1_001-style tile ROMs)
    output logic        gfx_req,
    output logic        gfx_bank,      // 0 = BG0 gfx region, 1 = BG1 gfx region
    output logic [17:0] gfx_addr,      // {code[13:0], row[3:0]}
    input  logic [31:0] gfx_data,      // 8 pixels x 4bpp packed (2 words worth)
    input  logic        gfx_ack,

    input  logic        hblank,
    input  logic        vblank,
    input  logic [8:0]  hcnt,
    input  logic [8:0]  vcnt,

    // Per-layer pixel output for the top-level priority mixer. Caller
    // combines with TC0150ROD/sprites per the doc's layer paint order.
    // Widths/composition match tc0100scn.cpp's real tileinfo.set(gfx, code,
    // color, flip) -> MAME's gfx decoder computes the final palette index as
    // color*granularity + pixel (4bpp/16-color for BG, 2bpp/4-color for FG),
    // NOT the raw color attribute alone -- see fix note at the assignment
    // sites below. 16-bit width matches chasehq_sprites.sv/tc0150rod.sv's
    // existing {colorbits, pixel} pen convention for a consistent mixer input.
    output logic [15:0] bg0_pen,
    output logic        bg0_opaque,
    output logic [15:0] bg1_pen,
    output logic        bg1_opaque,
    output logic [9:0]  fg0_pen,
    output logic        fg0_opaque,

    output logic        bg0_disable,
    output logic        bg1_disable,
    output logic        fg0_disable,
    output logic        pri_swap
);

    // -------------------------------------------------------------------
    // RAM: 0x8000 words (0x10000 bytes), standard-width layout only.
    // -------------------------------------------------------------------
    // Exactly TWO registered ports, matching the pattern Superman's working
    // x1_001.sv uses for its VRAM (code_lo/code_hi: one CPU port, one video
    // port, both with `q <= mem[addr]`). The old code had FIVE independent
    // combinational read addresses into this array; no block RAM has five
    // ports, so Quartus built all 524,288 bits out of logic -- tc0100scn
    // alone reported 209,945 registers / 538,379 LUTs in the 2026-08-20 fit
    // report, and the whole design came to 1,240,415 registers.
    //
    // Port A = CPU. Port B is time-multiplexed across the fetch FSM, whose
    // reads were already in distinct states. The port-B ADDRESS stays
    // combinational and only the DATA is registered -- that is the
    // BRAM-inferrable direction, and it means each read costs exactly one
    // state (set address in state N, consume ram_qb in state N+1) with no
    // extra wait cycles.
    // Byte lanes kept in separate arrays: Quartus does not infer a
    // 16-bit RAM with byte-enabled writes (proven on 2026-08-20).
    (* ramstyle = "no_rw_check" *) logic [7:0] ram_lo [0:15'h7FFF];
    (* ramstyle = "no_rw_check" *) logic [7:0] ram_hi [0:15'h7FFF];
    logic [14:0] ram_ab;
    logic [15:0] ram_qa, ram_qb;

    // Standard-width TC0100SCN column scroll is only 64 words. Mirror CPU
    // writes so BG1 can apply it without serialized Port-B fetch states.
    logic [7:0] colscroll_lo [0:63];
    logic [7:0] colscroll_hi [0:63];

    // Port A = CPU (write + read), port B = fetch FSM (read only); one block
    // per byte lane per port.
    always @(posedge clk) begin
        if (ram_cs && ram_we && ram_ds[0]) begin
            ram_lo[ram_addr] <= ram_din[7:0];
            if (ram_addr[14:6] == 9'h1c0) colscroll_lo[ram_addr[5:0]] <= ram_din[7:0];
        end
        ram_qa[7:0]  <= ram_lo[ram_addr];
    end
    always @(posedge clk) begin
        if (ram_cs && ram_we && ram_ds[1]) begin
            ram_hi[ram_addr] <= ram_din[15:8];
            if (ram_addr[14:6] == 9'h1c0) colscroll_hi[ram_addr[5:0]] <= ram_din[15:8];
        end
        ram_qa[15:8] <= ram_hi[ram_addr];
    end
    always @(posedge clk) ram_qb[7:0]  <= ram_lo[ram_ab];
    always @(posedge clk) ram_qb[15:8] <= ram_hi[ram_ab];
    // The CPU sees its word one clock after presenting the address.
    assign ram_dout = ram_qa;

    // -------------------------------------------------------------------
    // Control registers
    // -------------------------------------------------------------------
    logic [15:0] ctrl [0:7];
    always_ff @(posedge clk) begin
        if (reset) begin
            for (int i = 0; i < 8; i++) ctrl[i] <= 16'h0000;
        end else if (ctrl_cs && ctrl_we) begin
            // 68000 byte writes must preserve the untouched lane, matching
            // MAME's COMBINE_DATA() behaviour for TC0100SCN control regs.
            if (ctrl_ds[0]) ctrl[ctrl_addr][7:0]  <= ctrl_din[7:0];
            if (ctrl_ds[1]) ctrl[ctrl_addr][15:8] <= ctrl_din[15:8];
        end
    end
    assign ctrl_dout  = ctrl[ctrl_addr];
    assign bg0_disable = ctrl[6][0];
    assign bg1_disable = ctrl[6][1];
    assign fg0_disable = ctrl[6][2];
    assign pri_swap     = ctrl[6][3];

    wire signed [15:0] bg0_scrollx = -$signed(ctrl[0]);
    wire signed [15:0] bg1_scrollx = -$signed(ctrl[1]);
    wire signed [15:0] bg0_scrolly = -$signed(ctrl[3]);
    wire signed [15:0] bg1_scrolly = -$signed(ctrl[4]);
    wire signed [15:0] tx_scrollx  = -$signed(ctrl[2]);
    wire signed [15:0] tx_scrolly  = -$signed(ctrl[5]);

    // -------------------------------------------------------------------
    // Scanline build FSM: fetch tile row for BG0/BG1/FG0 across the
    // visible line into a 16-line ring buffer. A complete line currently
    // takes about 5163 clocks while one raster line is 424 clocks, so a
    // two-page buffer always exposes stale data. The ring lets this serial
    // builder work roughly 12 lines ahead while preserving the MAME decode.
    // -------------------------------------------------------------------
    // Flat, power-of-two depth indexed by {page, x} -- the exact shape
    // Superman's working x1_001.sv uses (lb_mem [0:1023], read as
    // lb_mem[{lb_page, hcnt}]). The old 2D [0:1][0:H_VISIBLE-1] form with
    // H_VISIBLE=320 is neither flat nor a power of two AND was read
    // combinationally, so Quartus refused to infer it ("uninferred due to
    // asynchronous read logic" in the 2026-08-20 map report) and built it
    // from logic instead.
    // Pocket compact candidate: all writable line pixels are x=0..319.
    // Keep 16 slots and the original prefetch scheduler/debt semantics.
    // Planar banks: x=0..255 => 4096 entries; x=256..319 => 1024.
    // BG has only 12 meaningful pen bits, and opacity == low nibble != 0.
    // FG has 8 meaningful pen bits and a separate use bit; its pen is
    // deliberately retained on transparent pixels, matching the baseline.
    // Both banks use true registered reads; the read bank select is registered.
    (* ramstyle = "no_rw_check" *) logic [11:0] lb_bg0_lo [0:4095], lb_bg1_lo [0:4095];
    (* ramstyle = "no_rw_check" *) logic [11:0] lb_bg0_hi [0:1023], lb_bg1_hi [0:1023];
    (* ramstyle = "no_rw_check" *) logic [7:0] lb_fg0_lo [0:4095];
    (* ramstyle = "no_rw_check" *) logic [7:0] lb_fg0_hi [0:1023];
    (* ramstyle = "no_rw_check" *) logic lb_fg0_use_lo [0:4095], lb_fg0_use_hi [0:1023];
    logic [11:0] bg0_lo_q, bg0_hi_q, bg1_lo_q, bg1_hi_q;
    logic [7:0] fg0_lo_q, fg0_hi_q;
    logic fg0_use_lo_q, fg0_use_hi_q, lb_read_bank_q, lb_read_valid_q;
    wire [11:0] bg0_compact_q = lb_read_bank_q ? bg0_hi_q : bg0_lo_q;
    wire [11:0] bg1_compact_q = lb_read_bank_q ? bg1_hi_q : bg1_lo_q;
    wire [7:0] fg0_compact_q = lb_read_bank_q ? fg0_hi_q : fg0_lo_q;
    wire [15:0] lb_bg0_pen_q = lb_read_valid_q ? {4'b0,bg0_compact_q} : 16'hxxxx;
    wire [15:0] lb_bg1_pen_q = lb_read_valid_q ? {4'b0,bg1_compact_q} : 16'hxxxx;
    wire [9:0] lb_fg0_pen_q = lb_read_valid_q ? {fg0_compact_q[7:2],2'b00,fg0_compact_q[1:0]} : 10'bxxxxxxxxxx;
    wire lb_bg0_use_q = lb_read_valid_q ? (|bg0_compact_q[3:0]) : 1'bx;
    wire lb_bg1_use_q = lb_read_valid_q ? (|bg1_compact_q[3:0]) : 1'bx;
    wire lb_fg0_use_q = lb_read_valid_q ? (lb_read_bank_q ? fg0_use_hi_q : fg0_use_lo_q) : 1'bx;
    // This isolated candidate is only qualified for the 320-pixel mode.
    `ifndef SYNTHESIS
    initial if (H_VISIBLE != 320) $fatal(1, "compact SCN supports H_VISIBLE=320 only");
    `endif
    logic [3:0] display_line_slot, build_line_slot;
    logic lb_page;
    // 12 lines provide only 5088 clocks, less than the measured 5163-clock
    // worst case. Thirteen lines provide 5512 clocks and complete the slot
    // before its visible raster interval begins.
    localparam int LOOKAHEAD_LINES = 13;

    typedef enum logic [3:0] {
        ST_IDLE, ST_CLEAR, // kept as a stable hierarchical debug symbol; no clear pass is used
        ST_BG_SETUP, ST_BG_ROWSCROLL, ST_BG_FETCH, ST_BG_GFXWAIT,
        ST_BG_ATTR, ST_BG_CODE,
        ST_BG_GFXFETCH, ST_BG_PIX,
        ST_FG_SETUP, ST_FG_ATTR, ST_FG_PIX,
        ST_DONE
    } state_t;
    state_t state;
    logic   hblank_d;
    logic [8:0] build_y, clear_x;
    logic       layer_sel;      // 0 = BG0, 1 = BG1 (shared FSM, two passes)
    logic [8:0] px;
    logic [5:0] tile_col;
    logic [2:0] tile_subx;
    logic signed [9:0] src_x, src_y;
    // BG1 column-scroll is applied from the mirrored 64-word table below.
    logic [5:0] tile_row_idx;
    logic [2:0] tile_suby;
    logic [15:0] tile_attr, tile_code;
    logic [3:0] pix4;
    logic [31:0] row_bits;
    logic [31:0] bg0_pre_gfx_data;
    logic        bg0_pre_valid, bg0_pre_inflight;
    logic [17:0] bg0_pre_gfx_addr;
    logic [15:0] bg0_pre_code, bg0_pre_attr;
    logic [2:0]  bg0_pre_suby;
    // One gfx ROM word covers all 8 pixels of a tile column, but the old
    // fetch loop issued a fresh gfx_req/gfx_ack round trip on every single
    // pixel -- the same redundant-refetch bug found and fixed in
    // chasehq_sprites.sv (row match) and tc0150rod.sv (8x re-fetch). Cache
    // the row per tile column and only re-fetch when tile_col changes.
    logic [5:0] cached_tile_col;
    logic       cached_valid;
    // Rowscroll is one word per scanline, constant across the whole line --
    // the old code re-read it from RAM on every single pixel. Latch it once.
    // MAME subtracts the complete 16-bit rowscroll RAM word.  Keeping only
    // ram_qb[7:0] lost negative/high scroll values and selected the wrong
    // tile columns.  src_x ultimately wraps through bits [8:0], matching the
    // hardware's 512-pixel standard-width tilemap.
    logic signed [15:0] rowscroll_r;
    wire signed [15:0] bg_src_x_w = $signed({1'b0, px}) + 16'sd16 +
        (layer_sel ? bg1_scrollx : bg0_scrollx) - rowscroll_r;
    wire [5:0] bg_col_idx_w = bg_src_x_w[8:3];
    wire signed [15:0] bg1_colscroll_w =
        $signed({colscroll_hi[bg_col_idx_w], colscroll_lo[bg_col_idx_w]});
    wire signed [15:0] bg1_src_y_w = $signed(src_y) - bg1_colscroll_w;

    // FG0 is an 8x8 character layer.  The character row word is constant
    // for all eight pixels in a tile; cache it so the synchronous RAM port
    // is used once per tile, not once per pixel.
    logic       fg_cached_valid;
    logic [5:0] fg_cached_tile_col;
    logic [15:0] fg_cached_row;
    logic [15:0] fg_attr_r;
    // True for the one ST_FG_PIX that immediately follows ST_FG_ATTR, where
    // the character-row word is still live on ram_qb and has not yet been
    // committed to fg_cached_row.
    logic        fg_row_fresh;

`ifndef SYNTHESIS
    // Sticky simulation-only pipeline telemetry. Keep counters out of the
    // FPGA datapath; benches inspect them hierarchically.
    integer scn_line_start_count, scn_line_ready_count, scn_line_swap_count;
    integer scn_ready_late_count, scn_build_groups_count;
    integer scn_gfx_requests_count, scn_gfx_acks_count;
    integer scn_cache_hits_count, scn_cache_misses_count;
`endif

    // Port-B address mux. Every entry is built from registers (or, for the
    // FG char fetch, from ram_qb which is valid in that state), so this is
    // a pure combinational select -- no RAM read feeds another RAM read.
    wire [5:0]  tcol_w     = src_x[8:3];
    wire [11:0] tile_idx_w = {tile_row_idx[5:0], tcol_w};
    wire [2:0]  tile_suby_mapped = tile_attr[15]
                                  ? (3'd7 - tile_suby) : tile_suby;
    wire [14:0] bg_base_w  = layer_sel ? 15'h4000 : 15'h0000;
    // FG0 source coordinates. The earlier fix here (build_y-16 only, no X
    // term) was checked against a hand-written reference renderer
    // (scripts/fg0_reference.py) instead of MAME's own rendered pixels, and
    // that reference made the identical no-offset assumption -- so the two
    // agreed with each other while both were wrong relative to real MAME
    // output. Caught 2026-08-25 by diffing against MAME's actual PNG
    // capture + live palette dump for the attract-mode HUD instead: a 2D
    // brute-force search over every (dx,dy) found dx=+16, dy=+8 as the only
    // alignment matching 98.7% of lit pixels (the residual ~1.3% is
    // palette/pen edge cases, not position).
    //
    // Root cause, from tc0100scn.cpp's video_start(): the text tilemap gets
    //   m_tilemap[2][0]->set_scrolldx(xd - 16, ...)   // xd=0 for Chase HQ
    //   m_tilemap[2][0]->set_scrolldy(yd, ...)        // yd = 8 - m_y_offset = 8
    // i.e. MAME's tilemap engine applies a constant -16/+8 offset to EVERY
    // FG0 tile lookup regardless of the (always-zero) scroll registers. BG0/
    // BG1 get the same constant baked into their own scroll math already
    // (bg_base_w / the CPU-programmed scrollx/scrolly), which is why those
    // layers were already pixel-correct -- FG0 has no scroll path at all
    // ("no scroll, no zoom" -- see module header) so this constant was never
    // applied anywhere for it.
    //
    // MAME's TC0100SCN uses scrolldx=-16 and scrolldy=+8.
    // The source coordinate is therefore screen_x+16 and screen_y-8.
    // This core builds the target line directly, so use build_y-8 for the
    // tilemap/rowscroll source line.
    // Normal (non-flipped) TC0100SCN text uses the SAME scrolldx as BG0/BG1:
    //   set_scrolldx(xd - 16, flipped_dx)
    // The extra -7 in MAME exists only in the FLIPPED text offset argument.
    // Earth Joker runs the TC0100SCN non-flipped, so source X is screen X + 16.
    // B4 incorrectly applied the flipped-only -7 here and shifted text by 7 px.
    // Text-layer control registers are live on the real chip. MAME applies
    // ctrl[2]/ctrl[5] in addition to the fixed TC0100SCN scrolldx/scrolldy.
    // The old core ignored both, which can desynchronise HUD/text effects.
    wire signed [15:0] fg_src_x_s = $signed({1'b0, px}) + 16'sd16 + tx_scrollx;
    wire signed [15:0] fg_src_y_s = $signed({1'b0, build_y}) + 16'sd8 + tx_scrolly;
    wire [9:0]  fg_src_x   = fg_src_x_s[9:0];
    wire [8:0]  fg_src_y   = fg_src_y_s[8:0];
    wire [14:0] fg_attr_w  = 15'h2000 + {3'b0, fg_src_y[8:3], fg_src_x[8:3]};
    always_comb begin
        case (state)
            // MAME renders Earth Joker in absolute screen Y=16..255 while
            // this core exposes that visible area as build_y=0..239. With
            // TC0100SCN scrolldy=+8, MAME's source row and rowscroll index
            // therefore use absolute_y-8 = core_y+8. The previous core used
            // build_y-8, accidentally treating build_y as MAME's absolute Y;
            // every tile/text row and rowscroll lookup was 16 lines early.
            ST_BG_SETUP:   ram_ab = (layer_sel ? 15'h6200 : 15'h6000)
                                    + {7'b0, 8'(build_y + 9'd8)};
            ST_BG_GFXWAIT: ram_ab = bg_base_w + {2'b0, tile_idx_w, 1'b0};
            // Port B is synchronous: ST_BG_ATTR consumes the attribute that
            // ST_BG_GFXWAIT presented on the previous clock.  Present the
            // paired code *during* ST_BG_ATTR so ram_qb contains it when
            // ST_BG_CODE executes.  The old schedule held the attribute for
            // this extra clock, making every tile code equal its attribute.
            ST_BG_ATTR:    ram_ab = bg_base_w + {2'b0, tile_idx_w, 1'b1};
            ST_BG_CODE:    ram_ab = bg_base_w + {2'b0, tile_idx_w, 1'b1};
            ST_FG_SETUP:   ram_ab = fg_attr_w;
            // charlayout in doc/mame/tc0100scn.cpp: 8x8, 2bpp, planes at bit
            // offsets {0,8}, y offsets {0*16..7*16}, 16 bytes per char. So one
            // 16-bit word per ROW, and the word index is char*8 + row. The old
            // form used char*2 + px[2:1] -- a HORIZONTAL index with no row
            // component at all, so every scanline of a character re-fetched
            // the same words and most strokes never rendered ("E" came out
            // looking like "C" on hardware, 2026-08-20).
            ST_FG_ATTR:    ram_ab = 15'h3000 + {4'b0, ram_qb[7:0], 3'b0}
                                    + {12'b0, (ram_qb[15]
                                               ? (3'd7 - fg_src_y[2:0])
                                               : fg_src_y[2:0])};
            default:       ram_ab = 15'd0;
        endcase
    end

    // One line-build request is due on every visible HBlank edge. The old
    // scheduler discarded the edge whenever the FSM was still busy. That
    // leaves one stale 16-line ring slot and appears as a horizontal strip.
    wire line_build_edge = hblank & ~hblank_d & ~vblank;
    wire line_boundary = !hblank && (hcnt == 9'd0);
    // Earth Joker has 240 visible lines. The shared Asuka implementation
    // used 224 here, which is correct for Asuka but wrong for this core and
    // causes the 16-line ring to wrap early, reusing stale line data at the
    // frame boundary. Keep the scheduler in the actual 0..239 raster domain.
    wire [8:0] build_target_y =
        ((vcnt + LOOKAHEAD_LINES) >= 9'd240)
          ? (vcnt + LOOKAHEAD_LINES - 9'd240)
          : (vcnt + LOOKAHEAD_LINES);

    logic [4:0] build_debt;
    logic [8:0] debt_y;
    wire launch_direct = line_build_edge && (state == ST_IDLE) && (build_debt == 5'd0);
    // A queued line is consumed whenever it is actually launched. ST_DONE
    // can chain directly into the next queued build, so it must consume the
    // queue head just like ST_IDLE; otherwise build_debt/debt_y never advance
    // and the same ring slot can be rebuilt forever after the first overrun.
    wire consume_debt  = (build_debt != 5'd0) &&
                         ((state == ST_IDLE) || (state == ST_DONE));
    wire queue_line    = line_build_edge && !launch_direct;

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= ST_IDLE; hblank_d <= 1'b0; lb_page <= 1'b0;
            display_line_slot <= 4'd0;
            build_line_slot <= 4'd13;
            build_debt <= 5'd0;
            debt_y <= 9'd13;
            gfx_req <= 1'b0;
            bg0_pre_gfx_data <= 32'd0;
            bg0_pre_valid <= 1'b0;
            bg0_pre_inflight <= 1'b0;
            bg0_pre_gfx_addr <= 18'd0;
            bg0_pre_code <= 16'd0;
            bg0_pre_attr <= 16'd0;
            bg0_pre_suby <= 3'd0;
`ifndef SYNTHESIS
            scn_line_start_count <= 0; scn_line_ready_count <= 0;
            scn_line_swap_count <= 0; scn_ready_late_count <= 0;
            scn_build_groups_count <= 0; scn_gfx_requests_count <= 0;
            scn_gfx_acks_count <= 0; scn_cache_hits_count <= 0;
            scn_cache_misses_count <= 0;
`endif
        end else begin
            hblank_d <= hblank;
            gfx_req  <= 1'b0;

            // Queue/consume missed line builds. If enqueue and consume happen
            // together, the count is unchanged: the old head was serviced
            // while the new HBlank target became the new tail.
            case ({queue_line, consume_debt})
                2'b10: if (build_debt != 5'd31) build_debt <= build_debt + 5'd1;
                2'b01: build_debt <= build_debt - 5'd1;
                2'b11: build_debt <= build_debt;
                default: build_debt <= build_debt;
            endcase
            if (queue_line && (build_debt == 5'd0))
                debt_y <= build_target_y;
            else if (consume_debt)
                debt_y <= (debt_y == 9'd239) ? 9'd0 : debt_y + 9'd1;

            // Select the ring slot belonging to the new raster line only at
            // pixel zero. The builder is twelve lines ahead, so this slot is
            // normally already complete by the time it is displayed.
            if (line_boundary) begin
                display_line_slot <= vcnt[3:0];
                lb_page <= vcnt[0];
`ifndef SYNTHESIS
                scn_line_swap_count <= scn_line_swap_count + 1;
`endif
            end

`ifndef SYNTHESIS
            if (line_build_edge) begin
                scn_line_start_count <= scn_line_start_count + 1;
                if (!launch_direct)
                    scn_ready_late_count <= scn_ready_late_count + 1;
            end
`endif

            case (state)
            ST_IDLE: begin
                if (build_debt != 5'd0) begin
                    build_y   <= debt_y;
                    build_line_slot <= debt_y[3:0];
                    layer_sel <= 1'b0;
                    fg_cached_valid <= 1'b0;
                    fg_row_fresh <= 1'b0;
                    fg_attr_r <= 16'd0;
                    px        <= 9'd0;
                    state     <= ST_BG_SETUP;
                end else if (line_build_edge) begin
                    build_y   <= build_target_y;
                    build_line_slot <= build_target_y[3:0];
                    layer_sel <= 1'b0;
                    fg_cached_valid <= 1'b0;
                    fg_row_fresh <= 1'b0;
                    fg_attr_r <= 16'd0;
                    px        <= 9'd0;
                    state     <= ST_BG_SETUP;
                end
            end

            // BG0 (layer_sel=0) / BG1 (layer_sel=1) row-scrolled tile fetch.
            ST_BG_SETUP: begin
                src_y <= layer_sel
                         ? $signed({1'b0, build_y}) + bg1_scrolly + 16'sd8
                         : $signed({1'b0, build_y}) + bg0_scrolly + 16'sd8;
                cached_valid <= 1'b0;
                // ram_ab is presenting the rowscroll word this cycle.
                state <= ST_BG_ROWSCROLL;
            end

            // rowscroll: one word per screen line, RAM offset $c000/$c400
            ST_BG_ROWSCROLL: begin
                rowscroll_r <= $signed(ram_qb);
                state       <= ST_BG_FETCH;
            end

            ST_BG_FETCH: begin
                // MAME's TC0100SCN standard-width setup uses
                // scrolldx=-16/scrolldy=8.  In source-coordinate form that
                // is +16 on X and -8 on Y.
                src_x <= bg_src_x_w[9:0];
                if (layer_sel) begin
                    tile_row_idx <= bg1_src_y_w[8:3];
                    tile_suby    <= bg1_src_y_w[2:0];
                end else begin
                    tile_row_idx <= src_y[8:3];
                    tile_suby    <= src_y[2:0];
                end
                state <= ST_BG_GFXWAIT;
            end

            ST_BG_GFXWAIT: begin
                tile_col   <= tcol_w;
                tile_subx  <= src_x[2:0];
                if (cached_valid && tcol_w == cached_tile_col) begin
                    // Same tile column as the previous pixel -- row_bits
                    // and tile_attr are still valid, skip the ROM round trip.
                    state <= ST_BG_PIX;
`ifndef SYNTHESIS
                    scn_cache_hits_count <= scn_cache_hits_count + 1;
`endif
                end else begin
                    // ram_ab is presenting the attr word this cycle.
                    cached_tile_col <= tcol_w;
                    state <= ST_BG_ATTR;
`ifndef SYNTHESIS
                    scn_cache_misses_count <= scn_cache_misses_count + 1;
`endif
                end
            end

            ST_BG_ATTR: begin
                tile_attr <= ram_qb;   // ram_ab now presents the code word
                state     <= ST_BG_CODE;
            end

            ST_BG_CODE: begin
                tile_code <= ram_qb;
                gfx_bank  <= layer_sel;
                if (!layer_sel && bg0_pre_valid &&
                    bg0_pre_code == ram_qb && bg0_pre_suby == tile_suby_mapped) begin
                    row_bits       <= bg0_pre_gfx_data;
                    tile_attr      <= bg0_pre_attr;
                    bg0_pre_valid  <= 1'b0;
                    cached_valid   <= 1'b1;
                    state          <= ST_BG_PIX;
                end else if (!bg0_pre_inflight && !bg0_pre_valid) begin
                    gfx_addr  <= {1'b0, ram_qb[13:0], tile_suby_mapped};
                    gfx_req   <= 1'b1;
`ifndef SYNTHESIS
                    scn_gfx_requests_count <= scn_gfx_requests_count + 1;
`endif
                    if (!layer_sel) begin
                        bg0_pre_gfx_addr <= {1'b0, ram_qb[13:0], tile_suby_mapped};
                        bg0_pre_code     <= ram_qb;
                        bg0_pre_attr     <= tile_attr;
                        bg0_pre_suby     <= tile_suby_mapped;
                        bg0_pre_inflight <= 1'b1;
                    end
                    state     <= ST_BG_GFXFETCH;
                end
            end

            ST_BG_GFXFETCH: begin
                gfx_req <= 1'b1;
                if (gfx_ack) begin
                    row_bits     <= gfx_data;
                    if (!layer_sel) begin
                        bg0_pre_gfx_data <= gfx_data;
                        bg0_pre_valid    <= 1'b0;
                        bg0_pre_inflight <= 1'b0;
                    end
                    cached_valid <= 1'b1;
                    gfx_req      <= 1'b0;
                    state        <= ST_BG_PIX;
`ifndef SYNTHESIS
                    scn_gfx_acks_count <= scn_gfx_acks_count + 1;
`endif
                end
            end

            ST_BG_PIX: begin
`ifndef SYNTHESIS
                scn_build_groups_count <= scn_build_groups_count + 1;
`endif
                // gfx_8x8x4_packed_msb (tc0100scn.cpp gfxinfo_default):
                // plane offsets STEP4(0,1), x offsets STEP8(0,4) -- i.e. each
                // pixel is one packed nibble and pixel 0 is the HIGH nibble
                // of byte 0, so in this big-endian 32-bit row word pixel x
                // lives at bits [31-4x -: 4]. The old {tile_subx,2'b00} form
                // read pixel 0 from the LOW nibble, mirroring every tile;
                // the standalone testbench's synthetic ROM could not catch
                // this because its pattern was nibble-symmetric.
                pix4 = row_bits[{(3'(tile_attr[14]
                                  ? tile_subx : (3'd7 - tile_subx))), 2'b00} +: 4];
                if (pix4 != 4'd0) begin
                    // Real chip: final palette index is color*16 + pixel
                    // (tc0100scn.cpp get_bg_tile_info passes `color = attr &
                    // 0xff` into tileinfo.set(), and MAME's gfx decoder does
                    // colorbase + color*granularity + pen). Storing just
                    // tile_attr alone (as this did before) would render
                    // every pixel of a tile as the same flat color instead
                    // of the actual decoded graphic -- fixed to combine both.
                    if (layer_sel) begin
                        if (px[8])
                            lb_bg1_hi[{build_line_slot, px[5:0]}] <= {tile_attr[7:0], pix4};
                        else
                            lb_bg1_lo[{build_line_slot, px[7:0]}] <= {tile_attr[7:0], pix4};
                    end else begin
                        if (px[8])
                            lb_bg0_hi[{build_line_slot, px[5:0]}] <= {tile_attr[7:0], pix4};
                        else
                            lb_bg0_lo[{build_line_slot, px[7:0]}] <= {tile_attr[7:0], pix4};
                    end
                end else begin
                    // Store the pen even for pen-0 (transparent) pixels.
                    // MAME draws the BOTTOM BG layer with TILEMAP_DRAW_OPAQUE
                    // (screen_update_chasehq), which paints its pen-0 pixels
                    // too, using palette entry colour*16+0 -- that is what
                    // fills the sky. Only `use` marks transparency, and it is
                    // the TOP layer that honours it. Leaving the pen stale
                    // here meant the mixer had no valid bottom-layer colour
                    // to fall back on and emitted black, which showed up as a
                    // solid black rectangle in the sky behind GAME OVER on
                    // frame 2000 (found 2026-08-25).
                    // REVERTED 2026-08-26: a "hold last backdrop pen" stop-gap
                    // lived here to paper over the BG scroll hole (see BG HOLE
                    // in codex_changes.md). Confirmed on real hardware to bleed
                    // a stale colour into other unrelated dark regions (e.g. the
                    // TAITO logo's black backdrop shifted colour between attract
                    // screens). Reverted to the original transparent behaviour
                    // -- the black-rectangle hole is back and tracked as a known
                    // bug pending a real fix to the SCN scroll arithmetic, not a
                    // pen-holding patch.
                    if (layer_sel) begin
                        if (px[8])
                            lb_bg1_hi[{build_line_slot, px[5:0]}] <= {tile_attr[7:0], 4'd0};
                        else
                            lb_bg1_lo[{build_line_slot, px[7:0]}] <= {tile_attr[7:0], 4'd0};
                    end else begin
                        if (px[8])
                            lb_bg0_hi[{build_line_slot, px[5:0]}] <= {tile_attr[7:0], 4'd0};
                        else
                            lb_bg0_lo[{build_line_slot, px[7:0]}] <= {tile_attr[7:0], 4'd0};
                    end
                end
                if (px == 9'(H_VISIBLE-1)) begin
                    if (!layer_sel) begin
                        layer_sel <= 1'b1;
                        px        <= 9'd0;
                        state     <= ST_BG_SETUP;
                    end else begin
                        px    <= 9'd0;
                        state <= ST_FG_SETUP;
                    end
                end else begin
                    px <= px + 9'd1;
                    // FASTLINE: one fetched tile row supplies up to 8 pixels.
                    // Stay in ST_BG_PIX until the source tile boundary instead
                    // of re-running FETCH/GFXWAIT for every cached pixel.
                    if (tile_subx != 3'd7) begin
                        tile_subx <= tile_subx + 3'd1;
                        src_x     <= src_x + 10'sd1;
                        state     <= ST_BG_PIX;
                    end else begin
                        cached_valid <= 1'b0;
                        tile_subx    <= 3'd0;
                        state        <= ST_BG_FETCH;
                    end
                end
            end

            // FG0/text layer: no scroll, no zoom, RAM-resident 2bpp chars.
            // ram_ab is presenting the FG attr word this cycle.
            // One FG character row supplies eight horizontal pixels.  On a
            // cache hit, keep the registered row and go straight to decode.
            ST_FG_SETUP: begin
                if (fg_cached_valid && fg_src_x[8:3] == fg_cached_tile_col) begin
                    fg_row_fresh <= 1'b0;
                    state <= ST_FG_PIX;
                end else begin
                    // Port B is SYNCHRONOUS: this state only PRESENTS the
                    // attribute address (ram_ab = fg_attr_w). Capturing ram_qb
                    // here latched whatever the previous state addressed --
                    // ST_FG_PIX leaves ram_ab at the `default: 0` arm, so
                    // fg_attr_r was being loaded with ram[0]. The attribute is
                    // consumed one state later, in ST_FG_ATTR.
                    state <= ST_FG_ATTR;
                end
            end

            ST_FG_ATTR: begin
                // 2bpp char from RAM $6000-6fff, 16 bytes/char = 8 words/char.
                // ram_ab now presents the char word (built from ram_qb[7:0]).
                gfx_bank  <= 1'b0;
                gfx_addr  <= {7'b0, ram_qb[7:0], fg_src_y[2:0]}; // unused for FG0 -- see ST_FG_PIX, reads RAM directly instead
                // ram_qb IS the tilemap attribute word in this state, which is
                // why the char-row address above is built from it. Capturing it
                // into fg_cached_row therefore stored the ATTRIBUTE as if it
                // were the character bitmap -- the text layer rendered attribute
                // bits as pixels. The real row word arrives next state.
                fg_attr_r          <= ram_qb;
                fg_cached_tile_col <= fg_src_x[8:3];
                fg_cached_valid    <= 1'b1;
                fg_row_fresh       <= 1'b1;
                state     <= ST_FG_PIX;
            end

            ST_FG_PIX: begin
                // First-cut limitation: FG0 characters are RAM-resident
                // (fetched via the ram[] array directly, not the gfx_req/
                // ack ROM path used by BG0/BG1) -- read directly here
                // rather than routing through gfx_req, since it's the
                // same clock-cycle-available memory. Marked opaque only
                // for nonzero pixels, matching MAME's transparent_pen(0).
                // 2 bits per pixel taken from the two planes: plane 0 is the
                // high byte, plane 1 the low byte, MSB = leftmost pixel, and
                // MAME's decode makes the first-listed plane the pen MSB.
                // The old code read a 4-bit nibble and only ever touched
                // [15:12] and [7:4], so half the char data was unreachable.
                automatic logic [2:0] xb;
                automatic logic [1:0] p;
                automatic logic [15:0] row_w;
                // First pixel of a freshly fetched tile: the row word is live on
                // ram_qb right now. Later pixels of the same tile column come
                // from the cache.
                row_w = fg_row_fresh ? ram_qb : fg_cached_row;
                if (fg_row_fresh) begin
                    fg_cached_row <= ram_qb;
                    fg_row_fresh  <= 1'b0;
                end
                xb     = fg_attr_r[14] ? (3'd7 - fg_src_x[2:0]) : fg_src_x[2:0];
                // Keep both packed-vector indices explicitly 4-bit. Quartus 17
                // otherwise narrows 15-xb enough to warn that bits 8..15 are
                // not fully addressable, risking the wrong text bitplane data.
                // Quartus 17 still warns on variable packed-vector indices here
                // even when the index is explicitly 4-bit.  Select the same
                // two plane bits explicitly; xb already includes horizontal flip.
                case (xb)
                    3'd0: p = {row_w[15], row_w[7]};
                    3'd1: p = {row_w[14], row_w[6]};
                    3'd2: p = {row_w[13], row_w[5]};
                    3'd3: p = {row_w[12], row_w[4]};
                    3'd4: p = {row_w[11], row_w[3]};
                    3'd5: p = {row_w[10], row_w[2]};
                    3'd6: p = {row_w[9],  row_w[1]};
                    default: p = {row_w[8], row_w[0]};
                endcase
                if (p != 2'd0) begin
                    // granularity 4 for 2bpp: color (attr[13:8]) * 4 + pen,
                    // which is exactly the 8 bits lb_fg0_pen holds.
                    //
                    // Palette index granularity bug (2026-08-25): MAME's
                    // tc0100scn_base_device::device_start() does
                    //   txt0->set_granularity(bg_gfx->granularity());
                    // i.e. the FG0/text gfx element INHERITS its granularity
                    // from BG0's 4bpp tile decode (gfx_8x8x4_packed_msb),
                    // which is 16 -- not the 2bpp-native value of 4. So the
                    // real palette index is color*16 + pen, not color*4 +
                    // pen. Color group 0 gives the same answer under both
                    // formulas (which is why plain white HUD text like
                    // "TIME"/"DISTANCE" rendered fine), but any non-zero
                    // color group landed on the wrong palette entry --
                    // usually black. Confirmed against a live MAME capture:
                    // the yellow "HIGH SCORE" text uses attribute color=3,
                    // and MAME's own palette has color 3 pen 1 (index
                    // 3*16+1=49) as (247,247,0) yellow, while index
                    // 3*4+1=13 (the old formula) is (0,0,0) black -- exactly
                    // the "yellow writing isn't visible" symptom reported
                    // 2026-08-25.
                    if (px[8]) begin
                        lb_fg0_use_hi[{build_line_slot, px[5:0]}] <= 1'b1;
                        lb_fg0_hi[{build_line_slot, px[5:0]}] <= {fg_attr_r[13:8],p};
                    end else begin
                        lb_fg0_use_lo[{build_line_slot, px[7:0]}] <= 1'b1;
                        lb_fg0_lo[{build_line_slot, px[7:0]}] <= {fg_attr_r[13:8],p};
                    end
                end else begin
                    if (px[8]) lb_fg0_use_hi[{build_line_slot, px[5:0]}] <= 1'b0;
                    else       lb_fg0_use_lo[{build_line_slot, px[7:0]}] <= 1'b0;
                end
                if (px == 9'(H_VISIBLE-1)) state <= ST_DONE;
                else begin
                    px <= px + 9'd1;
                    // FASTLINE: cached FG character row emits one pixel/clock.
                    state <= (fg_src_x[2:0] == 3'd7) ? ST_FG_SETUP : ST_FG_PIX;
                end
            end

            ST_DONE: begin
`ifndef SYNTHESIS
                scn_line_ready_count <= scn_line_ready_count + 1;
`endif
                if (build_debt != 5'd0) begin
                    build_y   <= debt_y;
                    build_line_slot <= debt_y[3:0];
                    layer_sel <= 1'b0;
                    fg_cached_valid <= 1'b0;
                    fg_row_fresh <= 1'b0;
                    fg_attr_r <= 16'd0;
                    px        <= 9'd0;
                    state     <= ST_BG_SETUP;
                end else begin
                    state <= ST_IDLE;
                end
            end
            default: state <= ST_IDLE;
            endcase
        end
    end

    // Registered line-buffer read. hcnt holds still for PIX_DIV clk_sys
    // cycles and the mixer samples at video_ce_pix (pix_div == PIX_DIV-1),
    // so a one-clock read latency has settled long before the pixel is
    // consumed -- no address pre-offset needed.
    always_ff @(posedge clk) begin
        bg0_lo_q <= lb_bg0_lo[{display_line_slot,hcnt[7:0]}];
        bg0_hi_q <= lb_bg0_hi[{display_line_slot,hcnt[5:0]}];
        bg1_lo_q <= lb_bg1_lo[{display_line_slot,hcnt[7:0]}];
        bg1_hi_q <= lb_bg1_hi[{display_line_slot,hcnt[5:0]}];
        fg0_lo_q <= lb_fg0_lo[{display_line_slot,hcnt[7:0]}];
        fg0_hi_q <= lb_fg0_hi[{display_line_slot,hcnt[5:0]}];
        fg0_use_lo_q <= lb_fg0_use_lo[{display_line_slot,hcnt[7:0]}];
        fg0_use_hi_q <= lb_fg0_use_hi[{display_line_slot,hcnt[5:0]}];
        lb_read_bank_q <= hcnt[8];
        // Unwritten x>=320 in baseline has undefined data. Never alias it
        // into visible bank data on the first clock following hblank.
        lb_read_valid_q <= hcnt < 9'd320;
    end

    always_comb begin
        if (!hblank && hcnt < 9'(H_VISIBLE)) begin
            bg0_opaque = lb_bg0_use_q; bg0_pen = lb_bg0_pen_q;
            bg1_opaque = lb_bg1_use_q; bg1_pen = lb_bg1_pen_q;
            fg0_opaque = lb_fg0_use_q; fg0_pen = lb_fg0_pen_q;
        end else begin
            bg0_opaque = 1'b0; bg0_pen = 16'd0;
            bg1_opaque = 1'b0; bg1_pen = 16'd0;
            fg0_opaque = 1'b0; fg0_pen = 10'd0;
        end
    end

endmodule
