// =============================================================================
// tc0100scn.sv
// Taito TC0100SCN â€” tilemap generator (Space Gun scoped implementation)
// =============================================================================
// Port of MAME src/mame/taito/tc0100scn.cpp (Nicola Salmoria), scoped down:
//   - Standard-width tilemaps only (two 64x64 BG layers + one 64x64 FG/text
//     layer). Space Gun is a single-screen game; its captured control state keeps
//     double-width disabled, so the multiscreen mode (extra RAM/control
//     bit 0x10) is intentionally not implemented here; MAME uses it for multi-screen
//     titles, while Space Gun captures do not exercise it.
//   - BG0/BG1 rowscroll implemented (per-scanline X scroll, matches the
//     $c000-c3ff/$c400-c7ff RAM regions in the doc).
//   - Colscroll ($e000-e0ff) NOT implemented -- per the MAME source comment
//     this is used only in a handful of specific effect scenes in OTHER
//     games (Growl boat/cavern, Ninja Kids boss fights, Gunfront clouds,
//     Galmedes starfield); Space Gun's captured colscroll RAM remains zero and
//     its observed scenes do not exercise it. Column-scroll is therefore omitted.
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
    parameter int X_OFFS    = 0,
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
    input  logic [1:0]  ctrl_ds,     // {upper,lower} byte enables; MAME COMBINE_DATA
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
    output logic        pri_swap,
    // Private test: sticky physical background build-start miss witness.
    output logic        diag_build_miss,
    input logic         diag_clear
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

    // Port A = CPU (write + read), port B = fetch FSM (read only); one block
    // per byte lane per port.
    always @(posedge clk) begin
        if (ram_cs && ram_we && ram_ds[0]) ram_lo[ram_addr] <= ram_din[7:0];
        ram_qa[7:0]  <= ram_lo[ram_addr];
    end
    always @(posedge clk) begin
        if (ram_cs && ram_we && ram_ds[1]) ram_hi[ram_addr] <= ram_din[15:8];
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
            if (ctrl_ds[1]) ctrl[ctrl_addr][15:8] <= ctrl_din[15:8];
            if (ctrl_ds[0]) ctrl[ctrl_addr][7:0]  <= ctrl_din[7:0];
        end
    end
    assign ctrl_dout  = ctrl[ctrl_addr];
    assign bg0_disable = ctrl[6][0];
    assign bg1_disable = ctrl[6][1];
    assign fg0_disable = ctrl[6][2];
    assign pri_swap     = ctrl[6][3];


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
    // Pocket candidate: exact H_VISIBLE=320 line rings are stored 256+64
    // in separate power-of-two synchronous banks, not 512 columns per slot.
    // Keep all 16 slots and 13-line lookahead. Resource counts are estimates
    // until actual target mapper confirms the physical M10K organization.
    logic [15:0] lb_bg0_pen_q, lb_bg1_pen_q;
    logic [9:0] lb_fg0_pen_q;
    logic       lb_bg0_use_q, lb_bg1_use_q, lb_fg0_use_q;
    logic [3:0] display_line_slot;
`ifndef SYNTHESIS
    logic [3:0] build_line_slot;
`endif
    logic lb_page;
    // 12 lines provide only 5088 clocks, less than the measured 5163-clock
    // worst case. Thirteen lines provide 5512 clocks and complete the slot
    // before its visible raster interval begins.
    localparam int LOOKAHEAD_LINES = 13;

    typedef enum logic [3:0] {
        ST_IDLE, ST_CLEAR, // kept as a stable hierarchical debug symbol; no clear pass is used
        ST_BG_SETUP, ST_BG_ROWSCROLL, ST_BG_FETCH, ST_BG_GFXWAIT,
        ST_BG_ATTR, ST_BG_CODE, ST_BG_CACHE_TEST, ST_BG_GFXFETCH, ST_BG_PIX,
        ST_FG_SETUP, ST_FG_ATTR, ST_FG_PIX,
        ST_DONE
    } state_t;
    state_t state;
    logic   hblank_d;
    logic [8:0] build_y, clear_x;
`ifdef SYNTHESIS
    // Slot is used only on writes, after build_y captured the same target.
    wire [3:0] build_line_slot = build_y[3:0];
`endif
    logic       layer_sel;      // 0 = BG0, 1 = BG1 (shared FSM, two passes)
    logic [8:0] px;
    logic [5:0] tile_col;
    logic [2:0] tile_subx;
    logic signed [9:0] src_x, src_y;
    `ifdef SYNTHESIS
    // src_y changes only in BG_SETUP. Both slices are consumed only after FETCH.
    wire [5:0] tile_row_idx = src_y[8:3];
    wire [2:0] tile_suby = src_y[2:0];
`else
    logic [5:0] tile_row_idx;
    logic [2:0] tile_suby;
`endif
    logic [15:0] tile_attr;
    logic [31:0] row_bits;
`ifndef SYNTHESIS
    logic [15:0] tile_code;
    logic [31:0] bg0_pre_gfx_data;
    logic        bg0_pre_valid, bg0_pre_inflight;
    logic [17:0] bg0_pre_gfx_addr;
    logic [15:0] bg0_pre_code, bg0_pre_attr;
    logic [2:0]  bg0_pre_suby;
`endif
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

    // FG0 is an 8x8 character layer.  The character row word is constant
    // for all eight pixels in a tile; cache it so the synchronous RAM port
    // is used once per tile, not once per pixel.
    logic       fg_cached_valid;
    // BG and FG passes are disjoint. Each invalidates its tile cache
    // before the first pixel; use fresh FG row before writing shared state.
`ifdef SYNTHESIS
    wire [5:0] fg_cached_tile_col = cached_tile_col;
    wire [15:0] fg_cached_row = row_bits[15:0];
    wire [15:0] fg_attr_r = {1'b0,tile_attr[14],tile_attr[5:0],8'b0};
`else
    logic [5:0] fg_cached_tile_col;
    logic [15:0] fg_cached_row;
    logic [15:0] fg_attr_r;
`endif
    // True for the one ST_FG_PIX that immediately follows ST_FG_ATTR, where
    // the character-row word is still live on ram_qb and has not yet been
    // committed to fg_cached_row.
    logic        fg_row_fresh;

`ifdef SYNTHESIS
    assign diag_build_miss = 1'b0;
`endif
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
    // SGJOY64: cache 64 immutable original TC0100SCN graphics-ROM row words
    // using exact full-address tags. CPU tilemap RAM is NOT cached; the ROM
    // never changes. MAME F1200 replay requested 6400 rows with only 53
    // distinct addresses across 80 lines. Hits avoid SDRAM transactions.
    localparam integer GFX_ROW_CACHE_BITS = 13;
    localparam integer GFX_ROW_CACHE_N = 1 << GFX_ROW_CACHE_BITS;
    logic gfx_row_cache_clear_busy;
    logic [GFX_ROW_CACHE_BITS-1:0] gfx_row_cache_clear_addr;
    wire gfx_row_cache_write = !reset && !gfx_row_cache_clear_busy &&
            (state == ST_BG_GFXFETCH) && gfx_ack;
    always_ff @(posedge clk) begin
        if (reset) begin
            gfx_row_cache_clear_busy <= 1'b1;
            gfx_row_cache_clear_addr <= '0;
        end else if (gfx_row_cache_clear_busy) begin
            gfx_row_cache_clear_addr <= gfx_row_cache_clear_addr + 1'b1;
            if (gfx_row_cache_clear_addr == GFX_ROW_CACHE_N-1)
                gfx_row_cache_clear_busy <= 1'b0;
        end
    end
    wire [17:0] gfx_row_key = {1'b0, ram_qb[13:0], tile_suby_mapped};
    // SGV3-040: 13-bit full-address hash, actual 160-clock five-client
    // original MAME ROM+audio cache access provenance tested with full tags.
    // No added storage or DSPs: only fixed XOR/shift address wiring.
    function automatic [GFX_ROW_CACHE_BITS-1:0] gfx_bg_hash(input logic [17:0] a);
        logic [GFX_ROW_CACHE_BITS-1:0] hi;
        begin
            hi = {8'b0,a[17:13]};
            gfx_bg_hash = a[12:0] ^ (hi << 8);
        end
    endfunction
    wire [GFX_ROW_CACHE_BITS-1:0] gfx_row_idx = gfx_bg_hash(gfx_row_key);
    // SGJOY108 exact Quartus TimeQuest timing fix. Original SGJOY64
    // critical physical path was TC0100SCN BRAM ram_qb portB ->
    // COMBINATIONAL 64-row gfx tag mux -> gfx_row_hit comparator ->
    // row_bits (slow-corner sys96 WNS -0.613 ns).
    // Register ROM word, FULL 18-bit tag, valid and exact key during the
    // already existing ST_BG_CODE cycle. Compare in a new ST_BG_CACHE_TEST
    // stage, keeping all SRAM/FPGA pipeline timing fully synchronous.
    // 4-bit enum has 15 states after this change (still fits).
    logic [31:0] gfx_row_cache_data_q;
    logic [17:13] gfx_row_cache_tag_q;
`ifndef SYNTHESIS
    logic [GFX_ROW_CACHE_BITS-1:0] gfx_row_cache_rd_index_q;
`endif
    logic gfx_row_cache_valid_q;
    logic [17:0] gfx_row_key_q;
    // The key is latched in BG_CODE and stable through CACHE_TEST and
    // GFXFETCH. Only the request/fill/owned-bus interval consumes gfx_addr.
    // Alias the existing register, preserving debug idle address separately.
`ifdef SYNTHESIS
    assign gfx_addr = gfx_row_key_q;
`endif
    // SGJOY420 M10K inference: dedicated synchronous ROM-row cache read port.
    // ST_BG_CODE updates key at this edge, next ST_BG_CACHE_TEST consumes q.
    // The RAM read is unconditional to infer hard synchronous dual-port RAM.
    // Same synchronous read/valid-clear/fill schedule; q of invalid rows is
    // irrelevant. Constant zero key bit17 never consumes tag memory.
    wire [3:0] banked_tag_q;
    assign gfx_row_cache_tag_q={1'b0,banked_tag_q};
    spacegun_tile_rom_cache_banked packed_cache (
        .clk(clk), .rd_idx(gfx_row_idx), .fill_idx(gfx_bg_hash(gfx_addr)),
        .clear_idx(gfx_row_cache_clear_addr), .clear(gfx_row_cache_clear_busy),
        .fill(gfx_row_cache_write), .fill_data(gfx_data), .fill_tag(gfx_addr[16:13]),
        .rd_data(gfx_row_cache_data_q), .rd_tag(banked_tag_q), .rd_valid(gfx_row_cache_valid_q)
    );
`ifndef SYNTHESIS
    always_ff @(posedge clk) gfx_row_cache_rd_index_q<=gfx_row_idx;
`endif
`ifndef SYNTHESIS
    always @(posedge clk) if(gfx_row_cache_write && gfx_addr[17]!==1'b0)
        $fatal(1, "tile cache tag bit17 nonzero");
    always @(posedge clk) if(!reset && gfx_row_cache_clear_busy && state==ST_BG_GFXFETCH && gfx_ack)
        $fatal(1, "tile fill during valid clear");
`endif
    wire gfx_row_hit_q = gfx_row_cache_valid_q &&
                         (gfx_row_cache_tag_q == gfx_row_key_q[17:13])
`ifndef SYNTHESIS
                         && (gfx_row_cache_rd_index_q == gfx_bg_hash(gfx_row_key_q))
`endif
                         ; // CODE and read-index capture occur on the same edge.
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
    // screen_x = tile_x - 16  =>  tile_x = screen_x + 16 = px + 16
    // screen_y = tile_y - 8   =>  tile_y = screen_y + 8  = (build_y-16) + 8
    // Text source coordinate follows MAME's set_scrolldx plus ctrl[2] scroll.
    // For Space Gun X_OFFS=4 and ctrl[2]=4 cancel, leaving px+16.
    // BG and FG consume the X coordinate in disjoint FSM states. Select
    // the live CPU scroll register before the shared modulo-1024 subtract.
    // Full ctrl[] registers remain CPU-visible; upper bits cannot affect
    // the 10-bit coordinates or the 512-pixel tilemap wrap.
    localparam logic [9:0] X_BASE_BIAS = 10'(16 + X_OFFS);
    wire [9:0] x_base = {1'b0, px} + X_BASE_BIAS;
    wire fg_x_active = (state == ST_FG_SETUP) || (state == ST_FG_ATTR) ||
                       (state == ST_FG_PIX);
    wire [9:0] x_scroll = fg_x_active ? ctrl[2][9:0] :
                           (layer_sel ? ctrl[1][9:0] : ctrl[0][9:0]);
    wire [9:0] scrolled_x = x_base - x_scroll;
    // Only consumed in FG states; on BG_FETCH scrolled_x selects BG scroll.
    wire [9:0] fg_src_x = scrolled_x;
    wire [9:0] y_base = {1'b0, build_y} - 10'd8;
    wire [9:0] y_scroll = layer_sel ? ctrl[4][9:0] : ctrl[3][9:0];
    wire [8:0] fg_src_y = y_base[8:0];
    wire [14:0] fg_attr_w = {3'b010, fg_src_y[8:3], fg_src_x[8:3]};

    // SG Pocket P001: the producer, state/position timing, and registered
    // consumer timing stay unchanged. Extract the exact baseline pixel formulas.
    wire [3:0] ring_bg_pix = row_bits[{(3'(tile_attr[14]
                              ? tile_subx : (3'd7 - tile_subx))), 2'b00} +: 4];
    wire [15:0] ring_fg_row = fg_row_fresh ? ram_qb : fg_cached_row;
    wire [2:0] ring_fg_x = fg_attr_r[14] ? (3'd7 - fg_src_x[2:0]) : fg_src_x[2:0];
    wire [1:0] ring_fg_pix = {ring_fg_row[4'd15-{1'b0,ring_fg_x}],
                              ring_fg_row[4'd7-{1'b0,ring_fg_x}]};
    spacegun_tile_ring #(.H_VISIBLE(H_VISIBLE)) u_pocket_tile_ring (
        .clk(clk), .bg_we(!reset && state == ST_BG_PIX && px < 9'(H_VISIBLE)),
        .bg_layer(layer_sel), .fg_we(!reset && state == ST_FG_PIX && px < 9'(H_VISIBLE)),
        .wr_slot(build_line_slot), .wr_x(px),
        .bg_wpen({tile_attr[7:0], ring_bg_pix}),
        .fg_wpen({fg_attr_r[13:8], ring_fg_pix}),
        .rd_slot(display_line_slot), .rd_x(hcnt),
        .bg0_pen(lb_bg0_pen_q), .bg0_opaque(lb_bg0_use_q),
        .bg1_pen(lb_bg1_pen_q), .bg1_opaque(lb_bg1_use_q),
        .fg0_pen(lb_fg0_pen_q), .fg0_opaque(lb_fg0_use_q)
    );
    always_comb begin
        case (state)
            // ROWSCROLL INDEX (fixed 2026-08-26): build_y - 8, not build_y.
            // MAME tc0100scn tilemap_update assigns per-row scroll as
            //     set_scrollx((j + m_bgscrolly) & 0x1ff,
            //                 m_bgscrollx - m_bgscroll_ram[j])
            // i.e. RAM index j maps to TILEMAP row (j + scrolly). The tilemap
            // row shown on screen line s is (s + scrolly + dy) where dy is
            // set_scrolldy(8) for these layers -- the same +8 this file
            // already applies to FG0 (fg_src_y = build_y - 8, source =
            // screen_y + 8). Solving for j: j = screen_y + 8, and with
            // build_y = screen_y + 16 that is j = build_y - 8.
            // Indexing by build_y read the rowscroll value belonging to a
            // line 8 rows away. On attract frame 2000 line build_y=116 that
            // picked up 190 instead of 378 -- a 188-pixel X error, which
            // walked src_x into BG1 tile columns 59-63. Those columns are
            // unpopulated in the tilemap (blank wrap region), so the layer
            // came back as an empty tile and the mixer emitted palette index
            // 0: the black rectangle in the sky ("BG HOLE"). A "hold last
            // backdrop pen" stop-gap was tried for this on 2026-08-25 and
            // reverted -- this is the actual root cause.
            ST_BG_SETUP:   ram_ab = {5'b11000, layer_sel, 1'b0, fg_src_y[7:0]};
            ST_BG_GFXWAIT: ram_ab = {layer_sel, 1'b0, tile_idx_w, 1'b0};
            // Port B is synchronous: ST_BG_ATTR consumes the attribute that
            // ST_BG_GFXWAIT presented on the previous clock.  Present the
            // paired code *during* ST_BG_ATTR so ram_qb contains it when
            // ST_BG_CODE executes.  The old schedule held the attribute for
            // this extra clock, making every tile code equal its attribute.
            ST_BG_ATTR, ST_BG_CODE:
                           ram_ab = {layer_sel, 1'b0, tile_idx_w, 1'b1};
            ST_FG_SETUP:   ram_ab = fg_attr_w;
            // charlayout in doc/mame/tc0100scn.cpp: 8x8, 2bpp, planes at bit
            // offsets {0,8}, y offsets {0*16..7*16}, 16 bytes per char. So one
            // 16-bit word per ROW, and the word index is char*8 + row. The old
            // form used char*2 + px[2:1] -- a HORIZONTAL index with no row
            // component at all, so every scanline of a character re-fetched
            // the same words and most strokes never rendered ("E" came out
            // looking like "C" on hardware, 2026-08-20).
            ST_FG_ATTR:    ram_ab = {4'b0110, ram_qb[7:0],
                                      (ram_qb[15] ? (3'd7 - fg_src_y[2:0])
                                                  : fg_src_y[2:0])};
            default:       ram_ab = 15'd0;
        endcase
    end

    wire hblank_build_event = hblank & ~hblank_d & ~vblank;
    wire start_build = hblank_build_event && (state == ST_IDLE) && !gfx_row_cache_clear_busy;
    // hcnt may be horizontally flipped by the caller.  Use the hblank falling edge
    // as the true raster-line start; testing hcnt==0 switches the ring slot at
    // the LAST visible pixel when orientation flip-X is active (one-line latency).
    wire line_boundary = hblank_d & ~hblank;
    wire [9:0] lookahead_sum = {1'b0, vcnt} + 10'(LOOKAHEAD_LINES);
    wire [8:0] build_target_y = (lookahead_sum >= 10'd256)
          ? 9'(lookahead_sum - 10'd240)
          : lookahead_sum[8:0];

    always_ff @(posedge clk) begin
        if (reset) begin
`ifndef SYNTHESIS
            diag_build_miss <= 1'b0;
`endif
            state <= ST_IDLE; hblank_d <= 1'b0; lb_page <= 1'b0;
            // SGV3-008 synchronous cache-valid scrub replaces FF array clear
            display_line_slot <= 4'd0;
`ifndef SYNTHESIS
            build_line_slot <= 4'd13;
`endif
            gfx_req <= 1'b0;
`ifndef SYNTHESIS
            bg0_pre_gfx_data <= 32'd0;
            bg0_pre_valid <= 1'b0;
            bg0_pre_inflight <= 1'b0;
            bg0_pre_gfx_addr <= 18'd0;
            bg0_pre_code <= 16'd0;
            bg0_pre_attr <= 16'd0;
            bg0_pre_suby <= 3'd0;
`endif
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
`ifndef SYNTHESIS
            if(diag_clear)
                diag_build_miss <= 1'b0;
            else if(hblank_build_event && state != ST_IDLE)
                diag_build_miss <= 1'b1;
`endif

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
            if (hblank_build_event && state != ST_IDLE)
                // SGJOY18: count a missed actual line-start event even while
                // the video FSM is busy; the old conditional only checked
                // state!=IDLE inside start_build, where state==IDLE by
                // construction, and silently reported zero missed lines.
                scn_ready_late_count <= scn_ready_late_count + 1;
            if (start_build)
                scn_line_start_count <= scn_line_start_count + 1;
`endif

            case (state)
            ST_IDLE: if (start_build) begin
                build_y   <= build_target_y;
`ifndef SYNTHESIS
                build_line_slot <= build_target_y[3:0];
`endif
                layer_sel <= 1'b0;
            fg_cached_valid <= 1'b0;
            fg_row_fresh <= 1'b0;
`ifndef SYNTHESIS
            fg_attr_r <= 16'd0;
`endif
                px        <= 9'd0;
                state     <= ST_BG_SETUP;
            end

            // BG0 (layer_sel=0) / BG1 (layer_sel=1) row-scrolled tile fetch.
            ST_BG_SETUP: begin
                src_y <= y_base - y_scroll;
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
                // is +16 on X and -8 on Y.  The MAME POST replay proves
                // these offsets exactly: without them the correct glyphs
                // land 16 pixels right and 8 pixels high.
                src_x <= scrolled_x - rowscroll_r[9:0];
`ifndef SYNTHESIS
                tile_row_idx <= src_y[8:3];
                tile_suby    <= src_y[2:0];
`endif
                state        <= ST_BG_GFXWAIT;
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
`ifndef SYNTHESIS
                tile_code <= ram_qb;
`endif
                gfx_bank  <= layer_sel;
`ifndef SYNTHESIS
                if (!layer_sel && bg0_pre_valid &&
                    bg0_pre_code == ram_qb && bg0_pre_suby == tile_suby_mapped) begin
                    // Original BG0 prefetched word exact: no new cycle
                    // required for already available ROM row data.
                    row_bits       <= bg0_pre_gfx_data;
                    tile_attr      <= bg0_pre_attr;
                    bg0_pre_valid  <= 1'b0;
                    cached_valid   <= 1'b1;
                    state          <= ST_BG_PIX;
                end else begin
`endif
                    // The code ROM word is valid on ram_qb THIS cycle.
                    // Capture the cache data, tag and valid from matching
                    // synchronous port in same edge; no async tag mux ->
                    // cache-hit comparator -> 32bit row_bits path.
                    gfx_row_key_q <= gfx_row_key;
                    state <= ST_BG_CACHE_TEST;
`ifndef SYNTHESIS
                end
`endif
            end

            ST_BG_CACHE_TEST: begin
                if (gfx_row_hit_q) begin
                    row_bits <= gfx_row_cache_data_q;
                    cached_valid <= 1'b1;
                    state <= ST_BG_PIX;
`ifdef SYNTHESIS
                end else begin
`else
                end else if (!bg0_pre_inflight && !bg0_pre_valid) begin
`endif
`ifndef SYNTHESIS
                    gfx_addr <= gfx_row_key_q;
`endif
                    gfx_req <= 1'b1;
`ifndef SYNTHESIS
                    if (!layer_sel) begin
                        bg0_pre_gfx_addr <= gfx_row_key_q;
                        bg0_pre_code <= tile_code;
                        bg0_pre_attr <= tile_attr;
                        bg0_pre_suby <= tile_suby_mapped;
                        bg0_pre_inflight <= 1'b1;
                    end
`endif
                    state <= ST_BG_GFXFETCH;
                end
            end

            ST_BG_GFXFETCH: begin
                gfx_req <= 1'b1;
`ifndef SYNTHESIS
                scn_gfx_requests_count <= scn_gfx_requests_count + 1;
`endif
                if (gfx_ack) begin
                    // Store the precisely fetched original gfx ROM word.
                    // packed_cache commits the same fill on this edge.
                    // SGV3-008 valid RAM now written in its own synchronous port
                    row_bits     <= gfx_data;
`ifndef SYNTHESIS
                    if (!layer_sel) begin
                        bg0_pre_gfx_data <= gfx_data;
                        bg0_pre_valid    <= 1'b0;
                        bg0_pre_inflight <= 1'b0;
                    end
`endif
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
                // Pixel ring writes use the same state edge and pen formula
                // through u_pocket_tile_ring. BG obscurity is reconstructed
                // from the exact stored nibble; pen-zero palette is retained.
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
                    px    <= px + 9'd1;
                    // SGJOY18 throughput fix: an 8-pixel tile's row_bits, attr
                    // and code remain valid for every pixel within that tile.
                    // Bypass the three-cycle BG_FETCH/BG_GFXWAIT loop on the
                    // seven interior pixels, avoiding unnecessary RAM lookups.
                    // The original tile-boundary prefetch/FSM is unchanged.
                    if (tile_subx != 3'd7) begin
                        tile_subx <= tile_subx + 3'd1;
`ifndef SYNTHESIS
                        src_x <= src_x + 10'sd1;
`endif
                        state <= ST_BG_PIX;
`ifndef SYNTHESIS
                    end else if (!layer_sel && tile_subx == 3'd7 && bg0_pre_valid) begin
                        row_bits      <= bg0_pre_gfx_data;
                        tile_attr     <= bg0_pre_attr;
                        tile_code     <= bg0_pre_code;
                        bg0_pre_valid <= 1'b0;
                        tile_subx     <= 3'd0;
                        state         <= ST_BG_PIX;
                    end else if (!layer_sel && tile_subx == 3'd7 && bg0_pre_inflight) begin
                        tile_subx <= 3'd0;
                        state     <= ST_BG_GFXFETCH;
`endif
                    end else begin
                        state <= ST_BG_FETCH;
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
`ifndef SYNTHESIS
                gfx_addr  <= {7'b0, ram_qb[7:0], fg_src_y[2:0]}; // unused for FG0 -- see ST_FG_PIX, reads RAM directly instead
`endif
                // ram_qb IS the tilemap attribute word in this state, which is
                // why the char-row address above is built from it. Capturing it
                // into fg_cached_row therefore stored the ATTRIBUTE as if it
                // were the character bitmap -- the text layer rendered attribute
                // bits as pixels. The real row word arrives next state.
`ifdef SYNTHESIS
                tile_attr[14] <= ram_qb[14];
                tile_attr[5:0] <= ram_qb[13:8];
                cached_tile_col <= fg_src_x[8:3];
`else
                fg_attr_r          <= ram_qb;
                fg_cached_tile_col <= fg_src_x[8:3];
`endif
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
                // Original fresh row is consumed for this pixel by the
                // ring input formula and captured for the remaining pixels.
                if (fg_row_fresh) begin
`ifdef SYNTHESIS
                    row_bits[15:0] <= ram_qb;
`else
                    fg_cached_row <= ram_qb;
`endif
                    fg_row_fresh  <= 1'b0;
                end
                // Ring stores the 6-bit color and 2-bit nonzero char pen;
                // for a transparent pixel only opacity is written, exactly
                // preserving stale pen data as in the baseline.
                if (px == 9'(H_VISIBLE-1)) state <= ST_DONE;
                else begin
                    px <= px + 9'd1;
                    // SGV3-092: the old pixel and next pixel share an 8-pixel
                    // FG character until source-X low bits are 7. The char
                    // row is already in fg_cached_row (registered when
                    // fg_row_fresh was asserted). No extra RAM fetch/setup
                    // is needed inside a character. The exact boundary
                    // still fetches the next tile attribute and char row.
                    if (fg_src_x[2:0] == 3'd7) state <= ST_FG_SETUP;
                    else state <= ST_FG_PIX;
                end
            end

            ST_DONE: begin
`ifndef SYNTHESIS
                scn_line_ready_count <= scn_line_ready_count + 1;
`endif
                state <= ST_IDLE;
            end
            default: state <= ST_IDLE;
            endcase
        end
    end

    // Registered line-buffer read. hcnt holds still for PIX_DIV clk_sys
    // cycles and the mixer samples at video_ce_pix (pix_div == PIX_DIV-1),
    // so a one-clock read latency has settled long before the pixel is
    // consumed -- no address pre-offset needed.
    // u_pocket_tile_ring supplies the same one-edge registered pixel data.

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

`timescale 1ns / 1ps
// Pocket-only TC0100SCN line ring. Read and write ports remain on sys clk.
module spacegun_tile_ring #(
    parameter int H_VISIBLE=320
)(
    input  logic clk,
    input  logic bg_we, bg_layer, fg_we,
    input  logic [3:0] wr_slot,
    input  logic [8:0] wr_x,
    input  logic [11:0] bg_wpen,
    input  logic [7:0] fg_wpen,
    input  logic [3:0] rd_slot,
    input  logic [8:0] rd_x,
    output logic [15:0] bg0_pen, bg1_pen,
    output logic bg0_opaque, bg1_opaque,
    output logic [9:0] fg0_pen,
    output logic fg0_opaque
);
    // Wider users, if any, preserve all 512 columns by widening the tail;
    // Space Gun uses 320 and therefore the 4K + 1K banks.
    localparam int TAIL_BITS = H_VISIBLE <= 320 ? 6 : 8;
    localparam int TAIL_N = 16*(1<<TAIL_BITS);
    (* ramstyle = "M10K" *) logic [11:0] bg0_tail [0:TAIL_N-1];
    (* ramstyle = "M10K" *) logic [11:0] bg1_tail [0:TAIL_N-1];
    (* ramstyle = "M10K" *) logic [7:0] fg0_head [0:4095];
    (* ramstyle = "M10K" *) logic [7:0] fg0_tail [0:TAIL_N-1];
    // Preserve asymmetry: FG pen only writes opaque pixels, but its use
    // bit updates every pixel. Keep original 8Kx1 valid RAM (one M10K);
    // splitting this tiny plane would consume a second physical block.
    (* ramstyle = "M10K" *) logic fg0_use [0:8191];
    logic [11:0] bg0_head_q, bg0_tail_q, bg1_head_q, bg1_tail_q;
    logic [7:0] fg0_head_q, fg0_tail_q;
    logic fg0_use_q, rd_tail_q;
    wire [11:0] wh = {wr_slot,wr_x[7:0]};
    wire [11:0] rh = {rd_slot,rd_x[7:0]};
    wire [TAIL_BITS+3:0] wt = {wr_slot,wr_x[TAIL_BITS-1:0]};
    wire [TAIL_BITS+3:0] rt = {rd_slot,rd_x[TAIL_BITS-1:0]};
    spacegun_tile_bg_head_packed bg0_bank(.clk(clk),.we(bg_we&&!bg_layer&&!wr_x[8]),
        .wr_idx(wh),.rd_idx(rh),.wr_pen(bg_wpen),.rd_pen(bg0_head_q));
    spacegun_tile_bg_head_packed bg1_bank(.clk(clk),.we(bg_we&&bg_layer&&!wr_x[8]),
        .wr_idx(wh),.rd_idx(rh),.wr_pen(bg_wpen),.rd_pen(bg1_head_q));
    always_ff @(posedge clk) begin
        if (bg_we && !bg_layer && wr_x[8]) bg0_tail[wt] <= bg_wpen;
        if (bg_we &&  bg_layer && wr_x[8]) bg1_tail[wt] <= bg_wpen;
        if (fg_we) begin
            fg0_use[{wr_slot,wr_x}] <= |fg_wpen[1:0];
            if (|fg_wpen[1:0]) begin
                if (wr_x[8]) fg0_tail[wt] <= fg_wpen;
                else         fg0_head[wh] <= fg_wpen;
            end
        end
        bg0_tail_q <= bg0_tail[rt];
        bg1_tail_q <= bg1_tail[rt];
        fg0_head_q <= fg0_head[rh];
        fg0_tail_q <= fg0_tail[rt];
        fg0_use_q <= fg0_use[{rd_slot,rd_x}];
        rd_tail_q <= rd_x[8];
    end
    // The read-bank select is registered alongside the read data. No extra
    // cycle relative to original RAM; only valid active-pixel X is meaningful.
    wire [11:0] bg0_q = rd_tail_q ? bg0_tail_q : bg0_head_q;
    wire [11:0] bg1_q = rd_tail_q ? bg1_tail_q : bg1_head_q;
    wire [7:0] fg0_q = rd_tail_q ? fg0_tail_q : fg0_head_q;
    assign bg0_pen = {4'b0,bg0_q};
    assign bg1_pen = {4'b0,bg1_q};
    assign bg0_opaque = |bg0_q[3:0];
    assign bg1_opaque = |bg1_q[3:0];
    assign fg0_pen = {fg0_q[7:2],2'b0,fg0_q[1:0]};
    assign fg0_opaque = fg0_use_q;
endmodule

// Optional exact no-capacity-change memory geometries; synthesis/STA not qualified.
module spacegun_tile_rom_cache_banked(
    input wire clk,
    input wire [12:0] rd_idx, fill_idx, clear_idx,
    input wire clear, fill,
    input wire [31:0] fill_data,
    input wire [3:0] fill_tag,
    output wire [31:0] rd_data,
    output wire [3:0] rd_tag,
    output wire rd_valid
);
    // Valid-only clear: stale invalid data/tag is never consumed by
    // ST_BG_CACHE_TEST. Keep capacity, old-data read edge, and clear-over-fill.
    // The 36-bit payload never passes through a reset-zero data mux.
    wire [12:0] valid_wi=clear?clear_idx:fill_idx;
    wire valid_we=clear||fill;
    wire payload_we=fill&&!clear;
    wire [35:0] payload_wd={fill_tag,fill_data};
    (* ramstyle = "M10K" *) reg [34:0] mem[0:8191];
    (* ramstyle = "M10K" *) reg meta0[0:8191];
    (* ramstyle = "M10K" *) reg meta1[0:8191];
    reg [34:0] q;
    reg m0_q,m1_q;
    always @(posedge clk) begin
        q<=mem[rd_idx];
        m0_q<=meta0[rd_idx];m1_q<=meta1[rd_idx];
        if(payload_we) begin
            mem[fill_idx]<=payload_wd[34:0];
            meta0[fill_idx]<=payload_wd[35];
        end
        if(valid_we) meta1[valid_wi]<=!clear;
    end
    assign {rd_valid,rd_tag,rd_data}={m1_q,m0_q,q};
endmodule

module spacegun_tile_bg_head_packed(
    input wire clk,
    input wire we,
    input wire [11:0] wr_idx,rd_idx,wr_pen,
    output wire [11:0] rd_pen
);
    // ALM-for-M10K alternative: exact 4096x12 synchronous old-data memory.
    (* ramstyle = "M10K" *) reg [11:0] mem[0:4095];
    reg [11:0] q;
    always @(posedge clk) begin
        q<=mem[rd_idx];
        if(we)mem[wr_idx]<=wr_pen;
    end
    assign rd_pen=q;
endmodule
