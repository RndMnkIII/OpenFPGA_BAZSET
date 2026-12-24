// =============================================================================
// tc0150rod.sv
// Taito TC0150ROD — road generator (Chase HQ first cut)
// =============================================================================
// MAME: src/mame/taito/tc0150rod.cpp
// Sub-CPU: 0x2000-byte RAM window (Chase HQ $800000)
//
// First cut goals:
//   - Dual-port line RAM
//   - Road A bank 0/1 select from control word
//   - Body pixels across the line (type=0, road_trans=0)
//   - Scanline double-buffer output
// Next: left/right edges, Road B merge, priority matrix
// =============================================================================

`timescale 1ns / 1ps

module tc0150rod #(
    parameter int H_VISIBLE   = 320,
    parameter int PALETTE_OFF = 8'hC0,
    parameter int Y_OFFS      = -1,
    parameter bit ROAD_TRANS  = 1'b0
)(
    input  logic        clk,
    input  logic        reset,

    input  logic        cs,
    input  logic        we,
    input  logic [1:0]  ds,
    input  logic [11:0] addr,
    input  logic [15:0] din,
    output logic [15:0] dout,

    output logic        rom_req,
    // 18 bits, not 17. MAME indexes the road ROM as
    //   m_roadgfx[(road_gfx_tilenum << 8) + (x_index >> 3)]
    // with road_gfx_tilenum 10 bits (&0x3ff) and x_index 11 bits
    // (&0x7ff), so the largest index is (0x3ff<<8)+0xff = 0x3ffff --
    // 18 bits, matching the 0x80000-byte (0x40000-word) region. At 17
    // bits the top half of the road ROM was unreachable and every
    // access with tile >= 0x200 silently aliased.
    output logic [17:0] rom_addr,
    input  logic [63:0] rom_data,   // 4 words/burst (was 16-bit, see cache note)
    input  logic        rom_ack,

    input  logic        hblank,
    input  logic        vblank,
    input  logic [8:0]  hcnt,
    input  logic [8:0]  vcnt,

    output logic [15:0] pix_pen,
    output logic [2:0]  pix_pri,
    output logic        pix_opaque
);

    initial if(H_VISIBLE>320) $fatal(1,"compact line width out of range");
    localparam int RAM_WORDS = 4096;

    typedef enum logic [3:0] {
        S_IDLE, S_CLEAR, S_LATCH, S_LATCH1, S_LATCH2, S_LATCH3,
        S_LATCH4, S_LATCH5, S_LATCH6, S_LATCH7, S_LATCH8, S_GEOM,
        S_BODY, S_EDGE, S_DONE
    } state_t;
    state_t state;
    logic hblank_d;
    logic [8:0] build_y, clear_x, x;
    // One-shot "x_index has been primed for this edge pass" flag.
    //
    // S_EDGE used to prime x_index in a mutually-exclusive branch of its main
    // if/else chain, guarded by (edge_side==1 && x==0) / (edge_side==2 &&
    // x==body_right_r). That branch does not advance x, and its own guard
    // stays true for as long as x does not advance, so the FSM re-entered it
    // every clock FOREVER. Confirmed in sim/tb_chasehq_video_integration.sv:
    // the road FSM sat in S_EDGE with x=0, edge_side=1 for entire frames,
    // issued zero ROM requests and never produced a single opaque pixel --
    // which is exactly why the road has never rendered in ANY simulation of
    // this core, and why it is missing on hardware.
    logic edge_primed;
    logic [15:0] ctrl;

    // Byte lanes kept in separate arrays: Quartus does not infer a
    // 16-bit RAM with byte-enabled writes (proven on 2026-08-20).
    (* ramstyle = "no_rw_check" *) logic [7:0] ram_lo [0:RAM_WORDS-1];
    (* ramstyle = "no_rw_check" *) logic [7:0] ram_hi [0:RAM_WORDS-1];


    // Port A = CPU, port B = the line-record fetch. S_LATCH used to read four
    // words in one cycle, and `ctrl` was a permanently-live fifth read of
    // ram[0xFFF] -- together with this CPU read that is six ports into one
    // array, so none of it could be block RAM.
    logic [11:0] ram_ab;
    logic [15:0] ram_qa, ram_qb;
    // MAME: A = y*4 + ((road_ctrl & 0x0300) << 2),
    //        B = y*4 +  (road_ctrl & 0x0c00).
    wire [11:0] line_y_w = {4'b0, 8'(build_y + 9'(Y_OFFS)), 2'b00};
    wire [11:0] line_base_a_w = ((ctrl & 16'h0300) << 2) + line_y_w;
    wire [11:0] line_base_b_w =  (ctrl & 16'h0c00)       + line_y_w;
    // Road priority is NOT a constant. tc0150rod.cpp:732 selects
    //   (y > priority_switch_line) ? high_priority : low_priority
    // per scanline, and screen_update_chasehq passes low=1, high=2
    // (taito_z_v.cpp:877). tc0150rod.cpp:250 defines
    //   priority_switch_line = (road_ctrl & 0x00ff) - y_offs
    // and Chase H.Q. calls draw() with y_offs = -1, so the switch line is
    // (ctrl & 0xff) + 1. MAME's per-line `y` is the same quantity this
    // module already forms as (build_y + Y_OFFS) for the roadram index.
    //
    // The body used to write a hardcoded 3'd2 on every line, which made
    // the DISTANT road high-priority too and wrongly blocked every
    // priority-1 sprite across the whole road instead of only the near
    // part. Fixed 2026-08-25.
    wire [8:0] road_line_w  = 9'(build_y + 9'(Y_OFFS));
    wire [8:0] prio_switch_w = 9'({1'b0, ctrl[7:0]}) + 9'd1;

    // ---- priority handed to the MIXER (fixed 2026-08-26) -----------------
    // MAME keeps TWO different priorities and this module was conflating them:
    //   * the per-pixel value in the scanline buffer's bits 12-14 exists ONLY
    //     to resolve road A vs road B, and is masked off (`& 0x8fff`) before
    //     the line is blitted;
    //   * the value written into the PRIORITY BITMAP -- the one sprites test
    //     against -- is a single per-LINE value:
    //         taitoic_drawscanline(..., priority_bitmap,
    //             (y > priority_switch_line) ? high_priority : low_priority, pmask)
    //     i.e. 2 below the switch line and 1 above it, for EVERY opaque road
    //     pixel, body and edge alike.
    // We were emitting the per-pixel value (edges hardcoded to 1) straight to
    // the mixer, so road-EDGE pixels claimed priority 1. A pri=1 sprite is
    // blocked only by priority >= 2, so every "under the road" sprite drew ON
    // TOP of the road edge. On capture frame 3800 that is sprites 6/7/8
    // (128x128, colour bank 0xc5, pri=1) painting over the entire left-hand
    // road kerb -- ~9500 wrong pixels, and the road edge looked "missing".
    // Recompute the line-level value from the DISPLAY line for the mixer, and
    // leave lb_pri alone for the A/B compare it is actually for.
    wire [8:0] disp_road_line = vcnt;
    wire [2:0] disp_road_pri  = (disp_road_line > prio_switch_w) ? 3'd2 : 3'd1;
    // Port A = CPU (write + read), port B = line-record fetch (read only).
    always @(posedge clk) begin
        if (cs && we && ds[0]) ram_lo[addr] <= din[7:0];
        ram_qa[7:0]  <= ram_lo[addr];
    end
    always @(posedge clk) begin
        if (cs && we && ds[1]) ram_hi[addr] <= din[15:8];
        ram_qa[15:8] <= ram_hi[addr];
    end
    always @(posedge clk) ram_qb[7:0]  <= ram_lo[ram_ab];
    always @(posedge clk) ram_qb[15:8] <= ram_hi[ram_ab];
    // Port B is idle between builds, so refresh ctrl there.
    always @(posedge clk) if (state == S_IDLE) ctrl <= ram_qb;
    assign dout = ram_qa;

    always_comb begin
        case (state)
            S_IDLE:   ram_ab = 12'hFFF;
            S_LATCH:  ram_ab = line_base_a_w;
            S_LATCH1: ram_ab = line_base_a_w + 12'd1;
            S_LATCH2: ram_ab = line_base_a_w + 12'd2;
            S_LATCH3: ram_ab = line_base_a_w + 12'd3;
            S_LATCH4: ram_ab = line_base_b_w;
            S_LATCH5: ram_ab = line_base_b_w + 12'd1;
            S_LATCH6: ram_ab = line_base_b_w + 12'd2;
            S_LATCH7: ram_ab = line_base_b_w + 12'd3;
            default:  ram_ab = 12'hFFF;
        endcase
    end

    // Flat, power-of-two depth indexed by {page, x} -- the exact shape
    // Superman's working x1_001.sv uses (lb_mem [0:1023], read as
    // lb_mem[{lb_page, hcnt}]). The old 2D [0:1][0:H_VISIBLE-1] form with
    // H_VISIBLE=320 is neither flat nor a power of two AND was read
    // combinationally, so Quartus refused to infer it ("uninferred due to
    // asynchronous read logic" in the 2026-08-20 map report) and built it
    // from logic instead.
    localparam int ROAD_LOOKAHEAD = 5;
    // Keep Road A and Road B in independent buffers.  The old in-place
    // merge asynchronously read the road line buffers while writing the same dynamic
    // address, preventing clean RAM inference and creating a 15 ns mux path.
    // {slot[2:0],x[8:0]} is exactly 4096 entries; merge registered outputs.
    // B02 palette C0..FF: six variable bank bits, two pixel bits, valid.
    // For other parameter values retain all eight bank bits.
    localparam int PEN_BANK_BITS = (PALETTE_OFF == 8'hC0) ? 6 : 8;
    localparam int PEN_PACK_BITS = PEN_BANK_BITS + 3;
    function automatic logic [PEN_PACK_BITS-1:0] pack_pen(input logic [15:0] pen);
        pack_pen = {1'b1, PEN_BANK_BITS'(pen[11:4]), pen[1:0]};
    endfunction
    function automatic logic [15:0] unpack_pen(input logic [PEN_PACK_BITS-1:0] packed_pen);
        logic [7:0] bank;
        bank = (PEN_BANK_BITS == 6) ? (8'hC0 | 8'(packed_pen[PEN_BANK_BITS+1:2])) :
               8'(packed_pen[PEN_BANK_BITS+1:2]);
        case (packed_pen[PEN_PACK_BITS-1])
            1'b0: unpack_pen = 16'd0;
            1'b1: unpack_pen = {4'b0,bank,2'b01,packed_pen[1:0]};
            default: unpack_pen = 'x;
        endcase
    endfunction
    (* ramstyle = "M10K, no_rw_check" *) logic [PEN_PACK_BITS-1:0] lb_pen_a_lo [0:2047], lb_pen_a_hi [0:511];
    logic [PEN_PACK_BITS-1:0] lb_pen_a_lo_q,lb_pen_a_hi_q;
    (* ramstyle = "M10K, no_rw_check" *) logic [PEN_PACK_BITS-1:0] lb_pen_b_lo [0:2047], lb_pen_b_hi [0:511];
    logic [PEN_PACK_BITS-1:0] lb_pen_b_lo_q,lb_pen_b_hi_q;
    logic [15:0] lb_pen_a_q, lb_pen_b_q;
    logic        lb_use_a_q, lb_use_b_q;
    logic [2:0] build_slot, display_slot;
    logic lb_hi_q, lb_read_valid_q;

    function automatic [8:0] road_ahead_y(input logic [8:0] y);
        integer t;
        begin
            t = y + ROAD_LOOKAHEAD;
            if (t >= 256) t = 16 + (t - 256);
            road_ahead_y = t[8:0];
        end
    endfunction

    // 4 bits: the split S_LATCH0..4 reads push this past 8 states.
    logic [15:0] w0, w1, w2, w3, w4, w5, w6, w7;
    logic road_sel;
    // B02: remove the MAME-style synthetic A/B road-priority ladder.
    // Factory schematic + the real B52-06.IC24 256x4 PROM prove the
    // TC0150ROD feeds both roads' 2-bit pens into this lookup and receives
    // the selected road/pen back. Across 193 captured Chase H.Q. road states
    // the record priority-control bits are clear, so the observed Chase H.Q.
    // case is exact and simple: A wins only when A_pen > B_pen; B wins ties.
    // Sprite-vs-road priority stays separate in disp_road_pri.
    logic [1:0] edge_side;
    logic [10:0] xoffset, x_index;

    // ---------------------------------------------------------------------
    // ROAD X MIRROR (tc0150rod.cpp, confirmed 2026-08-25)
    // Every one of MAME's three road draw loops writes the scanline buffer
    // BACKWARDS while the gfx-ROM x_index walks FORWARDS, and nothing ever
    // un-mirrors it (the A/B combine loop at :708 is a straight i->dst16++
    // copy and taitoic_drawscanline uses ROT0):
    //     body   :371  roada = roada_line + screen_width-1-begin;      *roada--
    //     l-edge :424  roada = roada_line + screen_width-1-left_edge;  *roada++
    //     r-edge :468  roada = roada_line + screen_width-1-right_edge; *roada--
    // All three map loop counter i -> buffer index screen_width-1-i, so ONE
    // uniform mirror of the write address reproduces all three exactly.
    // Our `x` is MAME's `i` (verified: all three x_index(x) mappings already
    // match MAME's x_index(i) once you account for our x traversing the left
    // edge in the opposite direction). So the write address -- and ONLY the
    // write address -- was the defect. Do not "fix" this by reversing
    // x_index instead; that changes which ROM byte each pixel reads.
    // ---------------------------------------------------------------------
    wire [8:0] xw = 9'(H_VISIBLE - 1) - x;
    logic [3:0]  colbank;
    // MAME tc0150rod.cpp uses `road_gfx_tilenum = word & 0x3ff`.
    // Bits 11:10 are not part of the road ROM tile number; allowing them
    // into the address selected the wrong 0x200-byte road graphic whenever
    // the control word carried those flags.
    logic [9:0]  tile_num;
    logic [1:0]  body_paloffs;
    logic [15:0] color_body;
    logic [15:0] body_ctrl_r, body_tile_r, body_clip_l_r, body_clip_r_r;
    logic signed [12:0] body_left_r, body_right_r;
    logic [9:0] body_begin_r, body_end_r;
    logic body_draw_r, background_only_r;
    logic [11:0] line_base;
    // One ROM word covers 8 pixels (pix2() selects a bit via x_index[2:0]),
    // but the fetch loop below used to req/ack a fresh word on every single
    // pixel -- 8x more ROM round trips than needed, and the dominant cost
    // behind this engine's per-scanline throughput overrun (found by reading
    // the actual fetch loop, not by guessing at a "needs pipelining"
    // redesign). Latch the word once per 8-pixel group instead.
    logic [15:0] row_data;
    logic        row_have;
    // ---- 64-BIT ROAD FETCH CACHE (2026-08-27) --------------------------
    // WHY: bazset found on HARDWARE that switching "Road Fetch" off fixes the
    // sound crackling outright. Measured in sim, the road is the single worst
    // bus citizen in the core:
    //     fetches/frame  road=24099  backgrounds=11079  sprites=10872
    // It moves about the same DATA as the backgrounds but takes >2x the trips,
    // because it fetched 16 bits at a time -- the smallest transaction in the
    // design -- while sprites use 64 and backgrounds 32. Every trip pays fixed
    // SDRAM addressing overhead, so ~a third of all bus traffic was the road
    // paying that overhead 24000 times a frame for 2 bytes each time. Starving
    // the audio sample fetches is exactly what that sounds like.
    //
    // The access pattern is perfectly sequential -- (tile<<8) + (x_index>>3),
    // advancing one word every 8 pixels straight across the line -- so a wider
    // burst wastes nothing: all 4 words fetched WILL be consumed.
    //
    // Fetch 4 words (64 bits = 32 pixels of 2bpp road) and serve the next
    // three from the cache. Expected ~4x fewer road fetches.
    // The ROM is read-only, so the address tag alone is sufficient; there is
    // nothing to invalidate against.
    logic [63:0] rcache_data;
    logic [17:2] rcache_tag;
    logic        rcache_valid;
    // word 0 of a burst lands in the HIGH half (adapter does acc<<16|word)
    function automatic [15:0] rcache_word(input [63:0] d, input [1:0] i);
        case (i)
            2'd0: rcache_word = d[63:48];
            2'd1: rcache_word = d[47:32];
            2'd2: rcache_word = d[31:16];
            default: rcache_word = d[15:0];
        endcase
    endfunction
    wire [17:0] road_want = (18'(body_tile_r[9:0]) << 8) + 18'(x_index[10:3]);
    wire [15:0] body_ctrl_w = road_sel ? w6 : w2;
    wire [15:0] body_tile_w = road_sel ? w7 : w3;
    wire [15:0] body_clip_l_w = road_sel ? w5 : w1;
    wire [15:0] body_clip_r_w = road_sel ? w4 : w0;

    function automatic signed [12:0] road_center(input logic [10:0] xo);
        integer t;
        begin
            // tc0150rod.cpp: 0x5ff - ((-xoffset + 0xa7) & 0x7ff)
            t = (-xo + 167) & 2047;
            road_center = 1535 - t;
        end
    endfunction
    function automatic [9:0] road_begin(input signed [12:0] left);
        begin road_begin = (left < 0) ? 10'd0 :
                           (left >= H_VISIBLE) ? 10'(H_VISIBLE) : left[9:0]; end
    endfunction
    function automatic [9:0] road_end(input signed [12:0] right);
        begin road_end = (right < 0) ? 10'd0 :
                         (right >= H_VISIBLE) ? 10'(H_VISIBLE) : right[9:0]; end
    endfunction
    // Select after geometry, so road_sel does not precede the arithmetic
    // chain. Both lanes use the original widths, wrap, and clip rules.
    wire signed [12:0] road_center_w [0:1];
    wire signed [12:0] road_left_w [0:1], road_right_w [0:1];
    wire [9:0] road_begin_w [0:1], road_end_w [0:1];
    wire [10:0] road_index_w [0:1];
    genvar road;
    generate for (road = 0; road < 2; road = road + 1) begin : geometry_lanes
        wire [15:0] lane_ctrl = road ? w6 : w2;
        wire [15:0] lane_clip_l = road ? w5 : w1;
        wire [15:0] lane_clip_r = road ? w4 : w0;
        assign road_center_w[road] = road_center(lane_ctrl[10:0]);
        assign road_left_w[road] = road_center_w[road] - $signed({3'b000,lane_clip_l[9:0]});
        assign road_right_w[road] = road_center_w[road] + 13'sd1 + $signed({3'b000,lane_clip_r[9:0]});
        assign road_begin_w[road] = road_begin(road_left_w[road] + 13'sd1);
        assign road_end_w[road] = road_end(road_right_w[road]);
        assign road_index_w[road] = (~lane_ctrl[10:0] + 11'd1 +
                                     11'd167 + road_begin_w[road]) & 11'h7ff;
    end endgenerate
    wire signed [12:0] body_center_w = road_center_w[road_sel];
    wire signed [12:0] body_left_w = road_left_w[road_sel];
    wire signed [12:0] body_right_w = road_right_w[road_sel];
    wire [9:0] body_begin_w = road_begin_w[road_sel];
    wire [9:0] body_end_w = road_end_w[road_sel];
    wire [10:0] body_index_w = road_index_w[road_sel];
    wire road_enabled_w = road_sel
        ? ((w4 != 0 || w5 != 0) && ctrl[11])
        : (w0 != 0 || w1 != 0);
    wire signed [12:0] left_source_w = 13'sd511 - body_left_r + $signed({4'b0,x});
    wire signed [12:0] right_source_w = 13'sd512 - body_right_r + $signed({4'b0,x});


    wire start_build = hblank & ~hblank_d & ~vblank;
    // ctrl is latched from port B in S_IDLE (declared above).

    function automatic logic [1:0] pix2(
        input logic [15:0] gw,
        input logic [2:0]  b
    );
        // tc0150rod.cpp: pixel = ((gfx_word >> (7 - (x%8) + 8)) & 1) * 2 +
        //                        ((gfx_word >> (7 - (x%8)))     & 1)
        // i.e. 2bpp with plane 1 in the high byte, plane 0 in the low byte,
        // and MSB-first bit order within each byte. {gw[8+b], gw[b]} read the
        // bits LSB-first, mirroring every road line horizontally.
        pix2 = {gw[15 - b], gw[7 - b]};
    endfunction

    always_ff @(posedge clk) begin
        if (reset) begin
            state    <= S_IDLE;
            hblank_d <= 1'b0;
            build_slot <= 3'd0;
            rom_req  <= 1'b0;
            rcache_valid <= 1'b0;
            edge_primed <= 1'b0;
        end else begin
            hblank_d <= hblank;
            rom_req  <= 1'b0;

            case (state)
            S_IDLE: begin
                if (start_build) begin
                    build_y <= road_ahead_y(vcnt);
                    build_slot <= (road_ahead_y(vcnt) - 9'd16) & 9'd7;
                    clear_x <= 9'd0;
                    state   <= S_CLEAR;
                end
            end

            S_CLEAR: begin
                begin if(!clear_x[8]) lb_pen_a_lo[{build_slot,clear_x[7:0]}] <= '0; else if(clear_x[7:6]==0) lb_pen_a_hi[{build_slot,clear_x[5:0]}] <= '0; end
                begin if(!clear_x[8]) lb_pen_b_lo[{build_slot,clear_x[7:0]}] <= '0; else if(clear_x[7:6]==0) lb_pen_b_hi[{build_slot,clear_x[5:0]}] <= '0; end
                if (clear_x == 9'(H_VISIBLE - 1))
                    state <= S_LATCH;
                else
                    clear_x <= clear_x + 9'd1;
            end

            S_LATCH: begin
                // Fetch Road A's four-word record first; the address mux
                // presents word 0 during this state.
                road_sel <= 1'b0;
                state <= S_LATCH1;
            end

            S_LATCH1: begin w0 <= ram_qb; state <= S_LATCH2; end
            S_LATCH2: begin w1 <= ram_qb; state <= S_LATCH3; end
            S_LATCH3: begin w2 <= ram_qb; state <= S_LATCH4; end
            S_LATCH4: begin
                w3    <= ram_qb;
                state <= S_LATCH5;
            end
            S_LATCH5: begin w4 <= ram_qb; state <= S_LATCH6; end
            S_LATCH6: begin w5 <= ram_qb; state <= S_LATCH7; end
            S_LATCH7: begin
                w6    <= ram_qb;
                state <= S_LATCH8;
            end
            S_LATCH8: begin
                w7    <= ram_qb;
                state <= S_GEOM;
            end

            // Break the long w0..w7 -> center/clip/index -> line-buffer write
            // path reported by TimeQuest. Geometry is constant for a road
            // record, so real hardware can register it once before pixels.
            S_GEOM: begin
                body_ctrl_r   <= body_ctrl_w;
                body_tile_r   <= body_tile_w;
                body_clip_l_r <= body_clip_l_w;
                body_clip_r_r <= body_clip_r_w;
                body_left_r   <= body_left_w;
                body_right_r  <= body_right_w;
                body_begin_r  <= body_begin_w;
                body_end_r    <= body_end_w;
                body_draw_r <= (body_tile_w[9:0] != 0) &&
                               (!road_sel || body_index_w[10]);
                background_only_r <= body_center_w > $signed(13'(H_VISIBLE - 2 + 512));
                // Prime before entering the fetch state. Initialising these
                // at x==0 in S_BODY let its fetch use the previous pass's
                // x_index (NBA updates are not visible until the next clock).
                // When begin==0 the stale burst was tagged as the new source
                // block; its cached words painted up to 32 wrong pixels at
                // the mirrored right edge of each affected scanline.
                body_paloffs <= body_ctrl_w[12:11];
                xoffset      <= body_ctrl_w[10:0];
                colbank      <= body_tile_w[15:12];
                tile_num     <= body_tile_w[9:0];
                x_index      <= body_index_w;
                color_body   <= {4'b0,
                                 8'(PALETTE_OFF + {body_tile_w[15:12], 2'b0} +
                                    {6'b0, body_ctrl_w[12:11]}), 4'b0} + 16'd4;
                row_have     <= 1'b0;
                x     <= 9'd0;
                if (!road_enabled_w) begin
                    // Road B is not active merely because its old RAM bank
                    // still contains records. ctrl[11] enables the top road.
                    if (!road_sel) begin road_sel <= 1'b1; state <= S_GEOM; end
                    else state <= S_DONE;
                end else state <= S_BODY;
            end

            S_BODY: begin
                if (x >= 9'(H_VISIBLE)) begin
                    edge_side <= 2'd1;
                    x <= 9'd0;
                    row_have <= 1'b0;
                    edge_primed <= 1'b0;
                    state <= S_EDGE;
                end else if (!body_draw_r || x < body_begin_r || x >= body_end_r) begin
                    // MAME draws the body only from left_edge+1 through
                    // right_edge-1; edge pixels are a separate pass.
                    x <= x + 9'd1;
                end else begin
                    if (!row_have) begin
                        // body half of tile starts +0x100 words into the
                        // 0x200 tile; one word here covers 8 pixels.
                        // No +0x100 here. All SIX m_roadgfx accesses in
                        // MAME's tc0150rod.cpp (lines 379/430/473/587/
                        // 637/680) use the identical expression
                        //   (road_gfx_tilenum << 8) + (x_index >> 3)
                        // with no offset: the tile stride is 0x100 words
                        // and x_index>>3 spans the whole 0..0xff of it,
                        // so the road body is reached through x_index
                        // itself, not by adding half a tile. The old
                        // '+0x100 into the 0x200 tile' model read 256
                        // words past the tile, i.e. into the NEXT tile's
                        // data, on this branch only (the branch below
                        // already matched MAME).
                        if (rcache_valid && rcache_tag == road_want[17:2]) begin
                            row_data <= rcache_word(rcache_data, road_want[1:0]);
                            row_have <= 1'b1;
                        end else begin
                            rom_addr <= 18'(road_want[17:2]);
                            rom_req  <= 1'b1;
                            if (rom_ack) begin
                                rcache_data  <= rom_data;
                                rcache_tag   <= road_want[17:2];
                                rcache_valid <= 1'b1;
                                row_data <= rcache_word(rom_data, road_want[1:0]);
                                row_have <= 1'b1;
                                rom_req  <= 1'b0;
                            end
                        end
                    end else begin
                        logic [1:0] p;
                        p = pix2(row_data, x_index[2:0]);
                        if (p != 2'b00 || !ROAD_TRANS) begin
                            // MAME: type 0 uses color=(bank<<4)+4, then adds
                            // the 2bpp road pixel.
                            // Road B replaces A only when its priority is
                            // strictly higher; equal-priority ties retain A.
                            if (!road_sel) begin
                                begin if(!xw[8]) lb_pen_a_lo[{build_slot,xw[7:0]}] <= pack_pen(color_body + 16'(p)); else if(xw[7:6]==0) lb_pen_a_hi[{build_slot,xw[5:0]}] <= pack_pen(color_body + 16'(p)); end
                            end else begin
                                begin if(!xw[8]) lb_pen_b_lo[{build_slot,xw[7:0]}] <= pack_pen(color_body + 16'(p)); else if(xw[7:6]==0) lb_pen_b_hi[{build_slot,xw[5:0]}] <= pack_pen(color_body + 16'(p)); end
                            end
                        end
                        x_index <= (x_index + 11'd1) & 11'h7FF;
                        x       <= x + 9'd1;
                        // x_index[2:0]==7 means this was the last pixel of
                        // the current word -- the next pixel starts a new
                        // 8-pixel group and needs a fresh fetch.
                        if (x_index[2:0] == 3'b111) row_have <= 1'b0;
                    end
                end
            end

            S_EDGE: begin
                // Edge pixels use the first half of the road tile. The
                // source index is equivalent to MAME's reverse left-edge
                // walk and forward right-edge walk.
                if (x >= 9'(H_VISIBLE)) begin
                    row_have <= 1'b0;
                    if (edge_side == 2'd1) begin
                        edge_side <= 2'd2;
                        x <= 9'd0;
                        edge_primed <= 1'b0;
                    end else if (!road_sel) begin
                        road_sel <= 1'b1;
                        edge_side <= 2'd1;
                        x <= 9'd0;
                        edge_primed <= 1'b0;
                        state <= S_GEOM;
                    end else state <= S_DONE;
                // SIGNEDNESS (fixed 2026-08-26). `x` is unsigned [8:0] while
                // body_left_r/body_right_r are signed [12:0], so both compares
                // were evaluated UNSIGNED. MAME clamps a negative right_edge
                // (tc0150rod.cpp:344, `if (right_edge < 0) { right_over =
                // -right_edge; right_edge = 0; }`) and still draws the pass,
                // but here a negative body_right_r read as a huge unsigned,
                // `x >= body_right_r` was false for every x, and the ENTIRE
                // edge pass was skipped. That is the missing road kerb on
                // curved sections -- capture frame 3800 renders the whole
                // left-hand white/red kerb as bare grass, ~9500 wrong pixels.
                // Same defect class as the sprite Y-clip fixed earlier today.
                end else if (edge_side == 2'd1 && background_only_r) begin
                    // A far offscreen road must not wrap its edge graphic
                    // back onto the viewport. MAME fills only the backdrop.
                    if (body_clip_l_r[15]) begin
                        if (!road_sel) begin
                            begin if(!xw[8]) lb_pen_a_lo[{build_slot,xw[7:0]}] <= pack_pen({4'b0,
                                8'(PALETTE_OFF + {body_tile_r[15:12],2'b0} +
                                   {6'b0,body_clip_l_r[12],1'b0}),4'b0} + 16'd4); else if(xw[7:6]==0) lb_pen_a_hi[{build_slot,xw[5:0]}] <= pack_pen({4'b0,
                                8'(PALETTE_OFF + {body_tile_r[15:12],2'b0} +
                                   {6'b0,body_clip_l_r[12],1'b0}),4'b0} + 16'd4); end
                        end else begin
                            begin if(!xw[8]) lb_pen_b_lo[{build_slot,xw[7:0]}] <= pack_pen({4'b0,
                                8'(PALETTE_OFF + {body_tile_r[15:12],2'b0} +
                                   {6'b0,body_clip_l_r[12],1'b0}),4'b0} + 16'd4); else if(xw[7:6]==0) lb_pen_b_hi[{build_slot,xw[5:0]}] <= pack_pen({4'b0,
                                8'(PALETTE_OFF + {body_tile_r[15:12],2'b0} +
                                   {6'b0,body_clip_l_r[12],1'b0}),4'b0} + 16'd4); end
                        end
                    end
                    x <= x + 9'd1;
                end else if (((edge_side == 2'd1) && body_left_r >= 0 &&
                              $signed({4'b0, x}) <= body_left_r &&
                              (!road_sel || left_source_w >= 0)) ||
                             ((edge_side == 2'd2) && body_right_r < H_VISIBLE &&
                              $signed({4'b0, x}) >= body_right_r &&
                              (!road_sel || right_source_w <= 13'sd1023))) begin
                    if (!edge_primed) begin
                        // Prime once per edge pass, then fall through to the
                        // fetch/draw path on subsequent clocks.
                        if (edge_side == 2'd1)
                            x_index <= left_source_w[10:0];
                        else
                            x_index <= (body_right_r < 0)
                                ? 11'(13'sd512 - body_right_r) : 11'd512;
                        row_have    <= 1'b0;
                        edge_primed <= 1'b1;
                    end else if (!row_have) begin
                        if (rcache_valid && rcache_tag == road_want[17:2]) begin
                            row_data <= rcache_word(rcache_data, road_want[1:0]);
                            row_have <= 1'b1;
                        end else begin
                            rom_addr <= 18'(road_want[17:2]);
                            rom_req  <= 1'b1;
                            if (rom_ack) begin
                                rcache_data  <= rom_data;
                                rcache_tag   <= road_want[17:2];
                                rcache_valid <= 1'b1;
                                row_data <= rcache_word(rom_data, road_want[1:0]);
                                row_have <= 1'b1;
                                rom_req  <= 1'b0;
                            end
                        end
                    end else begin
                        logic [1:0] p;
                        p = pix2(row_data, x_index[2:0]);
                        if (p != 2'b00 || ((edge_side == 2'd1) ?
                            body_clip_l_r[15] : body_clip_r_r[15])) begin
                            if (!road_sel) begin
                                begin if(!xw[8]) lb_pen_a_lo[{build_slot,xw[7:0]}] <= pack_pen({4'b0, 8'(PALETTE_OFF + {body_tile_r[15:12],2'b0} +
                                  ((edge_side==2'd1)?body_clip_l_r[12]:body_clip_r_r[12])*2),4'b0}+16'd4+16'(p)); else if(xw[7:6]==0) lb_pen_a_hi[{build_slot,xw[5:0]}] <= pack_pen({4'b0, 8'(PALETTE_OFF + {body_tile_r[15:12],2'b0} +
                                  ((edge_side==2'd1)?body_clip_l_r[12]:body_clip_r_r[12])*2),4'b0}+16'd4+16'(p)); end
                            end else begin
                                begin if(!xw[8]) lb_pen_b_lo[{build_slot,xw[7:0]}] <= pack_pen({4'b0, 8'(PALETTE_OFF + {body_tile_r[15:12],2'b0} +
                                  ((edge_side==2'd1)?body_clip_l_r[12]:body_clip_r_r[12])*2),4'b0}+16'd4+16'(p)); else if(xw[7:6]==0) lb_pen_b_hi[{build_slot,xw[5:0]}] <= pack_pen({4'b0, 8'(PALETTE_OFF + {body_tile_r[15:12],2'b0} +
                                  ((edge_side==2'd1)?body_clip_l_r[12]:body_clip_r_r[12])*2),4'b0}+16'd4+16'(p)); end
                            end
                        end
                        x_index <= (x_index + 11'd1) & 11'h7ff;
                        x <= x + 9'd1;
                        if (x_index[2:0] == 3'b111) row_have <= 1'b0;
                    end
                end else x <= x + 9'd1;
            end

            S_DONE: begin
                state   <= S_IDLE;
            end

            default: state <= S_IDLE;
            endcase
        end
    end

    // Registered line-buffer read (see the declaration note above). hcnt is
    // stable for PIX_DIV clk_sys cycles and the mixer samples at
    // video_ce_pix, so the one-clock latency settles well before use.
    always_ff @(posedge clk) begin
        if (reset) display_slot <= 3'd0;
        else display_slot <= (vcnt >= 9'd16) ? ((vcnt - 9'd16) & 9'd7) : 3'd0;
        lb_hi_q <= hcnt[8];
        lb_read_valid_q <= !reset && hcnt < 9'd320;
        lb_pen_a_lo_q <= lb_pen_a_lo[{display_slot,hcnt[7:0]}];
        lb_pen_a_hi_q <= lb_pen_a_hi[{display_slot,hcnt[5:0]}];
        lb_pen_b_lo_q <= lb_pen_b_lo[{display_slot,hcnt[7:0]}];
        lb_pen_b_hi_q <= lb_pen_b_hi[{display_slot,hcnt[5:0]}];
    end
    assign lb_pen_a_q = !lb_read_valid_q ? '0 : unpack_pen(lb_hi_q ? lb_pen_a_hi_q : lb_pen_a_lo_q);
    assign lb_pen_b_q = !lb_read_valid_q ? '0 : unpack_pen(lb_hi_q ? lb_pen_b_hi_q : lb_pen_b_lo_q);
    assign lb_use_a_q = !lb_read_valid_q ? '0 : lb_hi_q ? lb_pen_a_hi_q[PEN_PACK_BITS-1] : lb_pen_a_lo_q[PEN_PACK_BITS-1];
    assign lb_use_b_q = !lb_read_valid_q ? '0 : lb_hi_q ? lb_pen_b_hi_q[PEN_PACK_BITS-1] : lb_pen_b_lo_q[PEN_PACK_BITS-1];

    always_comb begin
        if (!hblank && hcnt < 9'(H_VISIBLE)) begin
            // Literal B52-06 zero-control behavior observed in every captured
            // Chase H.Q. road record. Palette bases are 4-aligned, so each
            // buffered pen's low two bits remain the original road pixel.
            //
            //   only A present -> A
            //   only B present -> B
            //   both present   -> A iff A_pen > B_pen, otherwise B
            //
            // Ties therefore select Road B, unlike MAME's software ladder.
            if (lb_use_b_q &&
                (!lb_use_a_q || lb_pen_b_q[1:0] >= lb_pen_a_q[1:0])) begin
                pix_opaque = 1'b1;
                pix_pen    = lb_pen_b_q;
                pix_pri    = disp_road_pri;
            end else begin
                pix_opaque = lb_use_a_q;
                pix_pen    = lb_pen_a_q;
                pix_pri    = disp_road_pri;
            end
        end else begin
            pix_opaque = 1'b0;
            pix_pen    = 16'd0;
            pix_pri    = 3'd0;
        end
    end

endmodule