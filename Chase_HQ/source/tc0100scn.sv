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
//   - BG1 column scroll ($e000-e0ff) implemented. MAME's TC0100SCN
//     tilemap_draw_fg() applies this table on every BG1 draw, one signed
//     vertical offset per 8 source pixels. Omitting it loses any scene that
//     programs the table, including transition/distortion effects.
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
//   e000-e0ff BG1 colscroll (signed vertical offset per 8 source pixels)
//
// Control registers (8 words, exactly per tc0100scn.cpp ctrl_w):
//   00 BG0 scroll X   01 BG1 scroll X   02 FG0(text) scroll X
//   03 BG0 scroll Y   04 BG1 scroll Y   05 FG0(text) scroll Y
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
    initial if(H_VISIBLE>320) $fatal(1,"compact line width out of range");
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
            ctrl[ctrl_addr] <= ctrl_din;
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

    // -------------------------------------------------------------------
    // Scanline build FSM: fetch tile row for BG0/BG1/FG0 across the
    // visible line into a ring buffer. At 96 MHz a native raster line is
    // 6101 clocks (424 pixel enables), not 424 clocks. Stream cached tile
    // rows one pixel per clock so shared-SDRAM stalls fit that line budget.
    // Build two raster lines ahead, including the pre-display vblank lines.
    // -------------------------------------------------------------------
    // Flat, power-of-two depth indexed by {page, x} -- the exact shape
    // Superman's working x1_001.sv uses (lb_mem [0:1023], read as
    // lb_mem[{lb_page, hcnt}]). The old 2D [0:1][0:H_VISIBLE-1] form with
    // H_VISIBLE=320 is neither flat nor a power of two AND was read
    // combinationally, so Quartus refused to infer it ("uninferred due to
    // asynchronous read logic" in the 2026-08-20 map report) and built it
    // from logic instead.
    (* ramstyle = "M10K, no_rw_check" *) logic [15:0] lb_bg0_pen_lo [0:4095], lb_bg0_pen_hi [0:1023];
    logic [15:0] lb_bg0_pen_lo_q,lb_bg0_pen_hi_q;
    (* ramstyle = "M10K, no_rw_check" *) logic [15:0] lb_bg1_pen_lo [0:4095], lb_bg1_pen_hi [0:1023];
    logic [15:0] lb_bg1_pen_lo_q,lb_bg1_pen_hi_q;
    (* ramstyle = "M10K, no_rw_check" *) logic [9:0] lb_fg0_pen_lo [0:4095], lb_fg0_pen_hi [0:1023];
    logic [9:0] lb_fg0_pen_lo_q,lb_fg0_pen_hi_q;
    (* ramstyle = "M10K, no_rw_check" *) logic lb_fg0_use_lo [0:4095], lb_fg0_use_hi [0:1023];
    logic lb_fg0_use_lo_q,lb_fg0_use_hi_q;
    logic [15:0] lb_bg0_pen_q, lb_bg1_pen_q;
    logic [9:0] lb_fg0_pen_q;
    logic       lb_bg0_use_q, lb_bg1_use_q, lb_fg0_use_q;
    logic lb_hi_q, lb_read_valid_q;
    logic [3:0] display_line_slot, build_line_slot;
    logic lb_page;
    localparam int LOOKAHEAD_LINES = 2;
    logic [8:0] scn_slot_tag [0:15];
    logic       scn_slot_valid [0:15];
    logic       display_line_valid;
    logic       vblank_d;
    logic       build_crossed_vblank; // suppress publication of old-frame work

    typedef enum logic [3:0] {
        ST_IDLE, ST_CLEAR, // kept as a stable hierarchical debug symbol; no clear pass is used
        ST_BG_SETUP, ST_BG_ROWSCROLL, ST_BG_FETCH, ST_BG_COLSCROLL,
        ST_BG_GFXWAIT, ST_BG_ATTR, ST_BG_CODE, ST_BG_GFXFETCH, ST_BG_PIX,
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
    // BG1 column-scroll cache. Standard-width mode wraps source X at 512,
    // so only indices 0..63 are reachable even though the physical table
    // reserves 128 words for the double-width mode.
    logic signed [15:0] colscroll_r;
    logic [5:0]         colscroll_idx;
    logic               colscroll_valid;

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
    integer scn_hblank_missed_count, scn_stale_display_count;
    integer scn_build_cycles_cur, scn_build_cycles_max;
`endif

    // Port-B address mux. Every entry is built from registers (or, for the
    // FG char fetch, from ram_qb which is valid in that state), so this is
    // a pure combinational select -- no RAM read feeds another RAM read.
    wire [5:0]  tcol_w     = src_x[8:3];
    wire [11:0] tile_idx_w = {tile_row_idx[5:0], tcol_w};
    wire [2:0]  tile_suby_mapped = tile_attr[15]
                                  ? (3'd7 - tile_suby) : tile_suby;
    // Source X before the 512-pixel standard-width wrap. Bits [8:3]
    // are MAME's column-scroll index after standard-width wrapping.
    wire signed [15:0] bg_src_x_calc =
        $signed({7'b0, px}) + 16'sd16 +
        (layer_sel ? bg1_scrollx : bg0_scrollx) - rowscroll_r;
    wire [5:0] col_idx_calc = bg_src_x_calc[8:3];
    wire [14:0] bg_base_w  = layer_sel ? 15'h4000 : 15'h0000;
    // FG0/text source coordinates.
    //
    // MAME tc0100scn.cpp applies BOTH the chip's fixed text offsets and the
    // CPU-programmed text scroll registers:
    //   ctrl[2] -> tilemap[2] scroll X = -data
    //   ctrl[5] -> tilemap[2] scroll Y = -data
    //   fixed Chase H.Q. offsets: source X +16, source Y +8
    //
    // The old core intentionally omitted ctrl[2]/ctrl[5] and assumed they
    // were always zero. Chase H.Q.'s attract transition proves otherwise:
    // at frame ~1460 the game writes ctrl[5]=0x0100, fills text-map rows
    // 32..52 with dynamic character 0x1f, then rewrites that RAM-resident
    // character every two frames to create the arcade dissolve mask over
    // the enemy cars. Ignoring ctrl[5] leaves those mask tiles in the hidden
    // half of the 64x64 text map, so the transition disappears.
    //
    // Standard-width text map is 512x512; 9-bit arithmetic deliberately
    // wraps exactly like MAME's tilemap engine.
    wire [8:0]  fg_src_x   = px + 9'd16 - ctrl[2][8:0];
    wire [8:0]  fg_src_y   = build_y - 9'd8 - ctrl[5][8:0];
    wire [14:0] fg_attr_w  = 15'h2000 + {3'b0, fg_src_y[8:3], fg_src_x[8:3]};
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
            ST_BG_SETUP:   ram_ab = (layer_sel ? 15'h6200 : 15'h6000)
                                    + {7'b0, 8'(build_y - 9'd8)};
            // BG1 column-scroll word for the source column being entered.
            // The read is harmless on a cache hit; ST_BG_FETCH skips the
            // consume state when the cached index still matches.
            ST_BG_FETCH:   ram_ab = layer_sel
                                    ? (15'h7000 + {9'b0, col_idx_calc})
                                    : 15'd0;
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

    wire hblank_rise = hblank & ~hblank_d;
    wire active_line_start = ~hblank & hblank_d;
    wire line_boundary = !hblank && (hcnt == 9'd0);
    wire [8:0] build_target_y =
        ((vcnt + 9'(LOOKAHEAD_LINES)) >= 9'd262)
          ? (vcnt + 9'(LOOKAHEAD_LINES) - 9'd262)
          : (vcnt + 9'(LOOKAHEAD_LINES));
    // Schedule by the destination's visibility. In particular vcnt=14/15
    // must build visible lines 16/17 after the vblank CPU updates. Wrapping
    // within the 240 visible rows prebuilt the top rows in the OLD frame.
    wire build_opportunity = hblank_rise &&
                             build_target_y >= 9'd16 && build_target_y < 9'd256;
    wire start_build = build_opportunity && (state == ST_IDLE);

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= ST_IDLE; hblank_d <= 1'b0; lb_page <= 1'b0;
            display_line_slot <= 4'd0;
            build_line_slot <= 4'd2;
            vblank_d <= 1'b1;
            build_crossed_vblank <= 1'b0;
            display_line_valid <= 1'b0;
            for (integer si = 0; si < 16; si++) begin
                scn_slot_tag[si] <= 9'd0;
                scn_slot_valid[si] <= 1'b0;
            end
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
            scn_hblank_missed_count <= 0; scn_stale_display_count <= 0;
            scn_build_cycles_cur <= 0; scn_build_cycles_max <= 0;
`endif
        end else begin
            hblank_d <= hblank;
            vblank_d <= vblank;
            gfx_req  <= 1'b0;

            // A completed slot is valid only for this frame. Never expose
            // uninitialized, partially rebuilt or previous-frame scanlines.
            if (vblank && !vblank_d) begin
                if (state != ST_IDLE) build_crossed_vblank <= 1'b1;
                for (integer si = 0; si < 16; si++)
                    scn_slot_valid[si] <= 1'b0;
            end

            // Select the ring slot belonging to the new raster line only at
            // pixel zero, after all three layers have completed that line.
            if (line_boundary) begin
                display_line_slot <= vcnt[3:0];
                lb_page <= vcnt[0];
                display_line_valid <= scn_slot_valid[vcnt[3:0]] &&
                                      scn_slot_tag[vcnt[3:0]] == vcnt;
`ifndef SYNTHESIS
                scn_line_swap_count <= scn_line_swap_count + 1;
`endif
            end

`ifndef SYNTHESIS
            // Count the raw hblank opportunity before the ST_IDLE gate.
            if (build_opportunity && state != ST_IDLE) begin
                scn_hblank_missed_count <= scn_hblank_missed_count + 1;
                scn_ready_late_count <= scn_ready_late_count + 1;
            end
            if (state != ST_IDLE)
                scn_build_cycles_cur <= scn_build_cycles_cur + 1;
            if (active_line_start && !vblank && scn_line_ready_count > 16) begin
                if (!scn_slot_valid[vcnt[3:0]] || scn_slot_tag[vcnt[3:0]] != vcnt)
                    scn_stale_display_count <= scn_stale_display_count + 1;
            end
            if (start_build) begin
                scn_line_start_count <= scn_line_start_count + 1;
                scn_build_cycles_cur <= 0;
            end
`endif

            case (state)
            ST_IDLE: if (start_build) begin
                build_crossed_vblank <= 1'b0;
                build_y   <= build_target_y;
                build_line_slot <= build_target_y[3:0];
                scn_slot_valid[build_target_y[3:0]] <= 1'b0;
                layer_sel <= 1'b0;
            fg_cached_valid <= 1'b0;
            fg_row_fresh <= 1'b0;
            fg_attr_r <= 16'd0;
                px        <= 9'd0;
                state     <= ST_BG_SETUP;
            end

            // BG0 (layer_sel=0) / BG1 (layer_sel=1) row-scrolled tile fetch.
            ST_BG_SETUP: begin
                src_y <= layer_sel
                         ? $signed({1'b0, build_y}) + bg1_scrolly - 16'sd8
                         : $signed({1'b0, build_y}) + bg0_scrolly - 16'sd8;
                cached_valid    <= 1'b0;
                colscroll_valid <= 1'b0;
                // ram_ab is presenting the rowscroll word this cycle.
                state <= ST_BG_ROWSCROLL;
            end

            // rowscroll: one word per screen line, RAM offset $c000/$c400
            ST_BG_ROWSCROLL: begin
                rowscroll_r <= $signed(ram_qb);
                state       <= ST_BG_FETCH;
            end

            ST_BG_FETCH: begin
                automatic logic signed [15:0] sy_col;
                // MAME's TC0100SCN standard-width setup uses
                // scrolldx=-16/scrolldy=8.  In source-coordinate form that
                // is +16 on X and -8 on Y.
                src_x <= bg_src_x_calc[9:0];
                if (layer_sel) begin
                    if (colscroll_valid && colscroll_idx == col_idx_calc) begin
                        sy_col       = $signed(src_y) - colscroll_r;
                        tile_row_idx <= sy_col[8:3];
                        tile_suby    <= sy_col[2:0];
                        state        <= ST_BG_GFXWAIT;
                    end else begin
                        // ram_ab presents $e000/2 + source-column this cycle.
                        colscroll_idx <= col_idx_calc;
                        state         <= ST_BG_COLSCROLL;
                    end
                end else begin
                    tile_row_idx <= src_y[8:3];
                    tile_suby    <= src_y[2:0];
                    state        <= ST_BG_GFXWAIT;
                end
            end

            ST_BG_COLSCROLL: begin
                automatic logic signed [15:0] sy_col;
                // MAME tilemap_draw_fg(): source_y -= signed colscroll[word].
                // ram_qb is the word presented during ST_BG_FETCH.
                colscroll_r     <= $signed(ram_qb);
                colscroll_valid <= 1'b1;
                sy_col          = $signed(src_y) - $signed(ram_qb);
                tile_row_idx    <= sy_col[8:3];
                tile_suby       <= sy_col[2:0];
                state           <= ST_BG_GFXWAIT;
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
`ifndef SYNTHESIS
                scn_gfx_requests_count <= scn_gfx_requests_count + 1;
`endif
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
                // Always store color*16+pixel, including pixel zero. MAME
                // draws the bottom BG opaque, so zero still selects this
                // tile's palette bank. Only the top BG tests transparency.
                // Completed-line/tag gating below supplies pen 0 for invalid
                // lines; no previous tile or frame's backdrop is retained.
                if (layer_sel) begin
                    begin if(!px[8]) lb_bg1_pen_lo[{build_line_slot,px[7:0]}] <= {4'b0, tile_attr[7:0], pix4}; else if(px[7:6]==0) lb_bg1_pen_hi[{build_line_slot,px[5:0]}] <= {4'b0, tile_attr[7:0], pix4}; end
                end else begin
                    begin if(!px[8]) lb_bg0_pen_lo[{build_line_slot,px[7:0]}] <= {4'b0, tile_attr[7:0], pix4}; else if(px[7:6]==0) lb_bg0_pen_hi[{build_line_slot,px[5:0]}] <= {4'b0, tile_attr[7:0], pix4}; end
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
                    px    <= px + 9'd1;
                    if (!layer_sel && tile_subx == 3'd7 && bg0_pre_valid) begin
                        row_bits      <= bg0_pre_gfx_data;
                        tile_attr     <= bg0_pre_attr;
                        tile_code     <= bg0_pre_code;
                        bg0_pre_valid <= 1'b0;
                        tile_subx     <= 3'd0;
                        state         <= ST_BG_PIX;
                    end else if (!layer_sel && tile_subx == 3'd7 && bg0_pre_inflight) begin
                        tile_subx <= 3'd0;
                        state     <= ST_BG_GFXFETCH;
                    end else if (tile_subx != 3'd7) begin
                        // Source X advances within this cached 8-pixel row.
                        // Its attribute, vertical flip and BG1 column scroll
                        // are constant; do not re-run FETCH/GFXWAIT per pixel.
                        tile_subx <= tile_subx + 3'd1;
                        state <= ST_BG_PIX;
                    end else begin
                        state <= ST_BG_FETCH;
                    end
                end
            end

            // FG0/text layer: programmable X/Y scroll, no zoom, RAM-resident 2bpp chars.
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
                xb = fg_attr_r[14] ? (3'd7 - fg_src_x[2:0]) : fg_src_x[2:0];
                p  = {row_w[15 - xb], row_w[7 - xb]};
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
                    begin if(!px[8]) lb_fg0_use_lo[{build_line_slot,px[7:0]}] <= 1'b1; else if(px[7:6]==0) lb_fg0_use_hi[{build_line_slot,px[5:0]}] <= 1'b1; end
                    begin if(!px[8]) lb_fg0_pen_lo[{build_line_slot,px[7:0]}] <= {fg_attr_r[13:8], 2'b0, p}; else if(px[7:6]==0) lb_fg0_pen_hi[{build_line_slot,px[5:0]}] <= {fg_attr_r[13:8], 2'b0, p}; end
                end else begin if(!px[8]) lb_fg0_use_lo[{build_line_slot,px[7:0]}] <= 1'b0; else if(px[7:6]==0) lb_fg0_use_hi[{build_line_slot,px[5:0]}] <= 1'b0; end
                if (px == 9'(H_VISIBLE-1)) state <= ST_DONE;
                else begin
                    px <= px + 9'd1;
                    if (fg_src_x[2:0] == 3'd7) state <= ST_FG_SETUP;
                    else state <= ST_FG_PIX;
                end
            end

            ST_DONE: begin
                scn_slot_tag[build_line_slot] <= build_y;
                scn_slot_valid[build_line_slot] <= !build_crossed_vblank && !(vblank && !vblank_d);
`ifndef SYNTHESIS
                scn_line_ready_count <= scn_line_ready_count + 1;
                if (scn_build_cycles_cur > scn_build_cycles_max)
                    scn_build_cycles_max <= scn_build_cycles_cur;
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
    always_ff @(posedge clk) begin
        lb_hi_q <= hcnt[8];
        lb_read_valid_q <= hcnt < 9'd320;
        lb_bg0_pen_lo_q <= lb_bg0_pen_lo[{display_line_slot,hcnt[7:0]}];
        lb_bg0_pen_hi_q <= lb_bg0_pen_hi[{display_line_slot,hcnt[5:0]}];
        lb_bg1_pen_lo_q <= lb_bg1_pen_lo[{display_line_slot,hcnt[7:0]}];
        lb_bg1_pen_hi_q <= lb_bg1_pen_hi[{display_line_slot,hcnt[5:0]}];
        lb_fg0_pen_lo_q <= lb_fg0_pen_lo[{display_line_slot,hcnt[7:0]}];
        lb_fg0_pen_hi_q <= lb_fg0_pen_hi[{display_line_slot,hcnt[5:0]}];
        lb_fg0_use_lo_q <= lb_fg0_use_lo[{display_line_slot,hcnt[7:0]}];
        lb_fg0_use_hi_q <= lb_fg0_use_hi[{display_line_slot,hcnt[5:0]}];
    end
    assign lb_bg0_pen_q = !lb_read_valid_q ? '0 : lb_hi_q ? lb_bg0_pen_hi_q : lb_bg0_pen_lo_q;
    assign lb_bg0_use_q = !lb_read_valid_q ? '0 : (lb_bg0_pen_q[3:0] != 4'd0);
    assign lb_bg1_pen_q = !lb_read_valid_q ? '0 : lb_hi_q ? lb_bg1_pen_hi_q : lb_bg1_pen_lo_q;
    assign lb_bg1_use_q = !lb_read_valid_q ? '0 : (lb_bg1_pen_q[3:0] != 4'd0);
    assign lb_fg0_pen_q = !lb_read_valid_q ? '0 : lb_hi_q ? lb_fg0_pen_hi_q : lb_fg0_pen_lo_q;
    assign lb_fg0_use_q = !lb_read_valid_q ? '0 : lb_hi_q ? lb_fg0_use_hi_q : lb_fg0_use_lo_q;

    always_comb begin
        if (!hblank && hcnt < 9'(H_VISIBLE) && display_line_valid) begin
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
