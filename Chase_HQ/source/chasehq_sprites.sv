// =============================================================================
// chasehq_sprites.sv
// Taito Z / Chase H.Q. â€” spritemap + zoomed 16Ã—16 aggregate sprites
// =============================================================================
// Port of MAME chasehq_draw_sprites_16x16 (taito_z_v.cpp).
// Scanline builder: during hblank, walk spriteram highâ†’low, expand chunks,
// nearest-neighbor zoom into a double-buffered line.
//
// Size class (after zoomx+1):
//   bit6 â†’ 128Ã—128, 8Ã—8, map=tilenum<<6,        gfx bank 0
//   bit5 â†’  64Ã—128, 4Ã—8, map=(tilenum<<5)+0x20000, bank 1
//   else â†’  32Ã—128, 2Ã—8, map=(tilenum<<4)+0x30000, bank 1
// =============================================================================

`timescale 1ns / 1ps

module chasehq_sprites #(
    parameter int H_VISIBLE = 320,
    parameter int Y_OFFS    = 7,
    // 256 sprite entries x 4 words = 1024 words, matching the real
    // spriteram window $D00000-$D007FF (0x800 bytes) per the schematics doc.
    // A prior default of 512 (128 entries) let spr_i index past the array
    // bound for entries 128-255, reading X and stalling the scanline FSM
    // in ST_ROW forever -- found via chasehq_sprites_tb.sv's golden-PPM run.
    parameter int SPR_WORDS = 1024
)(
    input  logic        clk,
    input  logic        reset,

    input  logic        hblank,
    input  logic        vblank,
    input  logic [8:0]  hcnt,
    input  logic [8:0]  vcnt,

    input  logic        spr_cs,
    input  logic        spr_we,
    input  logic [1:0]  spr_ds,
    // 256 entries x 4 words = 1024 words = 11-bit word address, matching
    // spriteram $D00000-$D007FF. A prior 9-bit port (max 511) could never
    // write words 512-1023, so internal reads for spr_i>=128 always saw X.
    // 10 bits, not 11: sprram is SPR_WORDS=1024 deep, so an 11-bit index is
    // the same declared-width-vs-depth mismatch that stopped main_rom and
    // snd_rom inferring as BRAM (see codex_changes.md 2026-08-20). The extra
    // bit was always 0 inside the $D00000-$D007FF window, so this is a
    // width correction with no functional change.
    input  logic [9:0]  spr_addr,
    input  logic [15:0] spr_din,
    output logic [15:0] spr_dout,

    // b02 physical vertical-zoom lookup (B52-50.IC66). The HPS ROM stream
    // writes the non-flipped 0x0000-0x3fff half during load; runtime reads
    // are synchronous so Quartus can keep the 16Kx7 table in M10K RAM.
    input  logic        zoom_dl_wr,
    input  logic [13:0] zoom_dl_addr,
    input  logic [7:0]  zoom_dl_data,

    output logic        map_req,
    output logic [17:0] map_addr,
    input  logic [15:0] map_data,
    input  logic        map_ack,

    output logic        gfx_req,
    output logic        gfx_bank,
    output logic [17:0] gfx_addr,   // {code[13:0], row[3:0]}
    input  logic [63:0] gfx_data,   // 16 Ã— 4bpp
    input  logic        gfx_ack,

    // ---- sprite bug-hunt telemetry (2026-08-26) ---------------------------
    // Live sprite counts PER SIZE CLASS, taken from our OWN sprite RAM. The
    // user reports big near sprites (Porsche/enemy/traffic) vanish while small
    // distant ones survive, and Chase HQ picks the class from zoomx. So:
    //   dbg_big == 0 while dbg_small > 0  -> our CPU stopped writing them
    //   dbg_big  > 0 but nothing on screen -> the RENDERER is dropping them
    // Counted during the vblank snapshot pass, which already reads every word
    // through a registered port -- no extra RAM port (adding one is what wrecked
    // timing in build 260826.04).
    output logic [7:0]  dbg_big, dbg_mid, dbg_small,
    output logic [15:0] dbg_chunks, dbg_builds,
    output logic [15:0] dbg_over,   // per-FRAME over-budget lines
    // Splits "big sprites vanish, small ones survive" into its two possible
    // causes: FF = chunks whose spritemap word came back 0xFFFF (no tile), and
    // B0 = chunks that actually PUT PIXELS DOWN from gfx bank 0, which is the
    // 128x128 near-sprite path (Porsche, enemy car, close traffic).
    output logic [15:0] dbg_mapff, dbg_bank0,
    // Sprite-RAM writes that landed WHILE the frame snapshot was copying.
    // The snapshot starts on the vblank rising edge, which is exactly when
    // a 68000 vblank IRQ would begin rebuilding the sprite list -- so a
    // non-zero RACE means we are latching a half-rewritten list.
    output logic [15:0] dbg_race,
    // Sprite-RAM writes that happened during ACTIVE DISPLAY. Together with
    // dbg_race this pins the CPU's sprite-write window against the snapshot
    // window, so moving the snapshot becomes a measured change and not a
    // guess about when the 68000's vblank handler runs.
    output logic [15:0] dbg_wract,
    // Lines cut short by the /VSTOP-style budget, per frame.
    output logic [15:0] dbg_bstop,
    // Compact sticky lifecycle code for the known Porsche entry (MAME capture: 70).
    // 0=not reached, 1=descriptor, 2=tile accepted, 3=map returned,
    // 4=graphics returned, 5=line-buffer write, 6=tile rejected.
    output logic [15:0] dbg_p70,
    input  logic [7:0]  dbg_target,
    input  logic        dbg_target_hide,
    output logic [15:0] dbg_tgt_state,
    output logic [15:0] dbg_tgt_tile,
    output logic [15:0] dbg_tgt_xy,
    output logic [15:0] dbg_tgt_gen,
    output logic [15:0] dbg_tgt_wr,
    // saturation page (2026-08-27): memory stall, worst line, chunks,
    // spritemap wait, prefetch hits -- all peak-hold on the worst line.
    output logic [15:0] dbg_sat_stall,
    output logic [15:0] dbg_sat_wline,
    output logic [15:0] dbg_sat_chunk,
    output logic [15:0] dbg_sat_map,
    output logic [15:0] dbg_sat_pfhit,
    // ---- RUNTIME DEBUG SWITCHES (2026-08-27) --------------------------
    // Turn suspect behaviour OFF while playing and watch whether sprites
    // become stable. Each bit tests one theory ON HARDWARE, which is the
    // only place the game actually runs.
    //   [0] no_rasterstop : never abandon a line -> tests "runs out of time"
    //   [1] no_guard      : never drop a line-buffer write -> tests the
    //                       ownership guard (risk: tearing may return)
    //   [2] no_skip       : disable the early-clip / blank-row shortcuts ->
    //                       tests whether an optimisation is eating chunks
    input  logic [2:0]  dbg_sw,
    output logic [15:0] dbg_wr, dbg_skips, dbg_collide,
    output logic signed [9:0] dbg_minahead,

    output logic [15:0] pix_pen,
    output logic        pix_pri,
    output logic        pix_opaque,
    output logic        pix_target
    ,output logic [7:0] pix_owner
    ,input  logic [8:0] dbg_cursor_x, dbg_cursor_y
    ,output logic [7:0] dbg_owner_cursor
    ,output logic [7:0] dbg_auto_target
    ,output logic [15:0] dbg_auto_count
    ,input  logic trace_save
    ,input  logic trace_ce_pix
    ,input  logic trace_mix_accept
    ,input  logic trace_mix_block
    ,output logic trace_busy
    ,output logic trace_done
    ,input  logic ioctl_upload
    ,input  logic [24:0] ioctl_addr
    ,input  logic [7:0] ioctl_index
    ,output logic [7:0] ioctl_din
    ,output logic ioctl_upload_req
);

    // B52-50.IC66 is a real 64Kx8 lookup ROM on the Chase H.Q. video PCB.
    // Schematic wiring proves its useful normal-direction address is
    // {VZ[6:0],VC[6:0]} (16K entries); A14 supplies vertical direction and
    // A15 is not needed by the game path. Its low seven data bits are the
    // full 0..127 source-row address. A flipped sprite is exactly 127-src,
    // so storing one direction saves half the BRAM without changing behavior.
    // Compact exact IC66 storage: only clipped visible VC values are consumed.
    // Two independent combinational constant readers; no runtime multiply.
    function automatic logic [13:0] yzoom_row_end(input logic [6:0] z);
        case (z)
            7'd0: yzoom_row_end = 14'd3;
            7'd1: yzoom_row_end = 14'd7;
            7'd2: yzoom_row_end = 14'd11;
            7'd3: yzoom_row_end = 14'd15;
            7'd4: yzoom_row_end = 14'd20;
            7'd5: yzoom_row_end = 14'd26;
            7'd6: yzoom_row_end = 14'd33;
            7'd7: yzoom_row_end = 14'd41;
            7'd8: yzoom_row_end = 14'd50;
            7'd9: yzoom_row_end = 14'd60;
            7'd10: yzoom_row_end = 14'd71;
            7'd11: yzoom_row_end = 14'd83;
            7'd12: yzoom_row_end = 14'd96;
            7'd13: yzoom_row_end = 14'd110;
            7'd14: yzoom_row_end = 14'd125;
            7'd15: yzoom_row_end = 14'd141;
            7'd16: yzoom_row_end = 14'd158;
            7'd17: yzoom_row_end = 14'd176;
            7'd18: yzoom_row_end = 14'd195;
            7'd19: yzoom_row_end = 14'd215;
            7'd20: yzoom_row_end = 14'd236;
            7'd21: yzoom_row_end = 14'd258;
            7'd22: yzoom_row_end = 14'd281;
            7'd23: yzoom_row_end = 14'd305;
            7'd24: yzoom_row_end = 14'd330;
            7'd25: yzoom_row_end = 14'd356;
            7'd26: yzoom_row_end = 14'd383;
            7'd27: yzoom_row_end = 14'd411;
            7'd28: yzoom_row_end = 14'd440;
            7'd29: yzoom_row_end = 14'd470;
            7'd30: yzoom_row_end = 14'd501;
            7'd31: yzoom_row_end = 14'd533;
            7'd32: yzoom_row_end = 14'd566;
            7'd33: yzoom_row_end = 14'd600;
            7'd34: yzoom_row_end = 14'd635;
            7'd35: yzoom_row_end = 14'd671;
            7'd36: yzoom_row_end = 14'd708;
            7'd37: yzoom_row_end = 14'd746;
            7'd38: yzoom_row_end = 14'd785;
            7'd39: yzoom_row_end = 14'd825;
            7'd40: yzoom_row_end = 14'd866;
            7'd41: yzoom_row_end = 14'd908;
            7'd42: yzoom_row_end = 14'd951;
            7'd43: yzoom_row_end = 14'd995;
            7'd44: yzoom_row_end = 14'd1040;
            7'd45: yzoom_row_end = 14'd1086;
            7'd46: yzoom_row_end = 14'd1133;
            7'd47: yzoom_row_end = 14'd1181;
            7'd48: yzoom_row_end = 14'd1230;
            7'd49: yzoom_row_end = 14'd1280;
            7'd50: yzoom_row_end = 14'd1331;
            7'd51: yzoom_row_end = 14'd1383;
            7'd52: yzoom_row_end = 14'd1436;
            7'd53: yzoom_row_end = 14'd1490;
            7'd54: yzoom_row_end = 14'd1545;
            7'd55: yzoom_row_end = 14'd1601;
            7'd56: yzoom_row_end = 14'd1658;
            7'd57: yzoom_row_end = 14'd1716;
            7'd58: yzoom_row_end = 14'd1775;
            7'd59: yzoom_row_end = 14'd1835;
            7'd60: yzoom_row_end = 14'd1896;
            7'd61: yzoom_row_end = 14'd1958;
            7'd62: yzoom_row_end = 14'd2021;
            7'd63: yzoom_row_end = 14'd2085;
            7'd64: yzoom_row_end = 14'd2150;
            7'd65: yzoom_row_end = 14'd2216;
            7'd66: yzoom_row_end = 14'd2283;
            7'd67: yzoom_row_end = 14'd2351;
            7'd68: yzoom_row_end = 14'd2420;
            7'd69: yzoom_row_end = 14'd2490;
            7'd70: yzoom_row_end = 14'd2561;
            7'd71: yzoom_row_end = 14'd2633;
            7'd72: yzoom_row_end = 14'd2706;
            7'd73: yzoom_row_end = 14'd2780;
            7'd74: yzoom_row_end = 14'd2855;
            7'd75: yzoom_row_end = 14'd2931;
            7'd76: yzoom_row_end = 14'd3008;
            7'd77: yzoom_row_end = 14'd3086;
            7'd78: yzoom_row_end = 14'd3165;
            7'd79: yzoom_row_end = 14'd3245;
            7'd80: yzoom_row_end = 14'd3326;
            7'd81: yzoom_row_end = 14'd3408;
            7'd82: yzoom_row_end = 14'd3491;
            7'd83: yzoom_row_end = 14'd3575;
            7'd84: yzoom_row_end = 14'd3660;
            7'd85: yzoom_row_end = 14'd3746;
            7'd86: yzoom_row_end = 14'd3833;
            7'd87: yzoom_row_end = 14'd3921;
            7'd88: yzoom_row_end = 14'd4010;
            7'd89: yzoom_row_end = 14'd4100;
            7'd90: yzoom_row_end = 14'd4191;
            7'd91: yzoom_row_end = 14'd4283;
            7'd92: yzoom_row_end = 14'd4376;
            7'd93: yzoom_row_end = 14'd4470;
            7'd94: yzoom_row_end = 14'd4565;
            7'd95: yzoom_row_end = 14'd4661;
            7'd96: yzoom_row_end = 14'd4758;
            7'd97: yzoom_row_end = 14'd4856;
            7'd98: yzoom_row_end = 14'd4955;
            7'd99: yzoom_row_end = 14'd5055;
            7'd100: yzoom_row_end = 14'd5156;
            7'd101: yzoom_row_end = 14'd5258;
            7'd102: yzoom_row_end = 14'd5361;
            7'd103: yzoom_row_end = 14'd5465;
            7'd104: yzoom_row_end = 14'd5570;
            7'd105: yzoom_row_end = 14'd5676;
            7'd106: yzoom_row_end = 14'd5783;
            7'd107: yzoom_row_end = 14'd5891;
            7'd108: yzoom_row_end = 14'd6000;
            7'd109: yzoom_row_end = 14'd6110;
            7'd110: yzoom_row_end = 14'd6221;
            7'd111: yzoom_row_end = 14'd6333;
            7'd112: yzoom_row_end = 14'd6446;
            7'd113: yzoom_row_end = 14'd6560;
            7'd114: yzoom_row_end = 14'd6675;
            7'd115: yzoom_row_end = 14'd6791;
            7'd116: yzoom_row_end = 14'd6908;
            7'd117: yzoom_row_end = 14'd7026;
            7'd118: yzoom_row_end = 14'd7145;
            7'd119: yzoom_row_end = 14'd7265;
            7'd120: yzoom_row_end = 14'd7386;
            7'd121: yzoom_row_end = 14'd7508;
            7'd122: yzoom_row_end = 14'd7631;
            7'd123: yzoom_row_end = 14'd7755;
            7'd124: yzoom_row_end = 14'd7880;
            7'd125: yzoom_row_end = 14'd8006;
            7'd126: yzoom_row_end = 14'd8133;
            7'd127: yzoom_row_end = 14'd8261;
            default: yzoom_row_end = 14'd0;
        endcase
    endfunction
    function automatic logic yzoom_kept(input logic [13:0] addr);
        logic [7:0] height;
        height=(addr[13:7]<7'd3)?8'd4:({1'b0,addr[13:7]}+8'd1);
        yzoom_kept=({1'b0,~addr[6:0]}<height);
    endfunction
    (* ramstyle = "M10K, no_rw_check" *) logic [6:0] yzoom_main [0:8191];
    (* ramstyle = "M10K, no_rw_check" *) logic [6:0] yzoom_tail [0:69];
    logic [13:0] yzoom_rd_addr;
    wire [13:0] yzoom_write_idx = yzoom_row_end(zoom_dl_addr[13:7]) - {7'b0,~zoom_dl_addr[6:0]};
    wire [13:0] yzoom_read_idx = yzoom_row_end(yzoom_rd_addr[13:7]) - {7'b0,~yzoom_rd_addr[6:0]};
    wire yzoom_write_kept=yzoom_kept(zoom_dl_addr);
    wire yzoom_read_kept=yzoom_kept(yzoom_rd_addr);
    logic [6:0] yzoom_main_q,yzoom_tail_q;
    logic yzoom_bank_q,yzoom_valid_q;
    wire [6:0] yzoom_q = !yzoom_valid_q ? 7'hxx : yzoom_bank_q ? yzoom_tail_q : yzoom_main_q;
    logic yzoom_loaded=1'b0;
    always_ff @(posedge clk) begin
        if(zoom_dl_wr) begin
            yzoom_loaded <= 1'b1;
            if(yzoom_write_kept) begin
                if(yzoom_write_idx[13]) yzoom_tail[yzoom_write_idx[6:0]] <= zoom_dl_data[6:0];
                else yzoom_main[yzoom_write_idx[12:0]] <= zoom_dl_data[6:0];
            end
        end
        yzoom_main_q <= yzoom_main[yzoom_read_idx[12:0]];
        yzoom_tail_q <= yzoom_tail[yzoom_read_idx[6:0]];
        yzoom_bank_q <= yzoom_read_idx[13];
        yzoom_valid_q <= yzoom_read_kept;
    end

    // Byte lanes kept in separate arrays: Quartus does not infer a
    // 16-bit RAM with byte-enabled writes (proven on 2026-08-20).
    (* ramstyle = "no_rw_check" *) logic [7:0] sprram_lo [0:SPR_WORDS-1];
    (* ramstyle = "no_rw_check" *) logic [7:0] sprram_hi [0:SPR_WORDS-1];
    // FRAME-CONSISTENT SNAPSHOT (2026-08-26). MAME renders a whole frame from
    // ONE state: chasehq_draw_sprites_16x16 is called once from screen_update.
    // This core builds a scanline at a time and used to read the live CPU-
    // written RAM on every one of the 240 lines, so a sprite entry rewritten by
    // the 68000 partway down the frame drew with one geometry above that point
    // and another below it.
    //
    // PROVEN, not assumed. sim/tb_chasehq_video_integration.sv gained
    // +TEARTAG/+TEARY, which swaps in a LATER frame's real captured sprite RAM
    // partway down the visible area -- exactly what the CPU does on hardware.
    // With frame 2000 swapped to frame 2020 at line 120 and NO RTL change, the
    // single rendered frame split cleanly in two:
    //     vs frame 2000 PNG: rows 0-97   wrong (rows 98-239 match 2000)
    //     vs frame 2020 PNG: rows 117-239 wrong (rows 0-116 match 2020)
    // i.e. one frame containing two sprite states with a horizontal boundary --
    // the reported "horizontal lines of transparency through sprites", and a
    // full disappearance when an entry moves far. It never showed up in
    // simulation before because the bench had no CPUs, so sprite RAM was static
    // and every frame scored 97-98%.
    //
    // The builder now reads a shadow copied once per frame during vblank.
    (* ramstyle = "no_rw_check" *) logic [7:0] sprshadow_lo [0:SPR_WORDS-1];
    (* ramstyle = "no_rw_check" *) logic [7:0] sprshadow_hi [0:SPR_WORDS-1];
    logic spr_active_s [0:255];

    // A sprite entry is only useful when its tile word has been written.
    // Tracking that write avoids reloading 256 empty entries on every
    // scanline; the previous full scan was measured at 831 clocks against a
    // 424-clock raster-line budget.
    logic spr_active [0:255];

    // 5 bits: the list had exactly filled [3:0], and ST_XCHK makes 17.
    typedef enum logic [4:0] {
        ST_IDLE, ST_CLEAR, ST_LOADCHK, ST_LOAD, ST_LOAD1, ST_LOAD2, ST_LOAD3, ST_LOAD4,
        ST_SETUP, ST_NEXTK, ST_POS, ST_XCHK, ST_ROWFIND, ST_MAPWAIT, ST_ZOOM, ST_ZOOM2, ST_PIX,
        ST_DONE, ST_YSCAN, ST_CHKPRIME
    } state_t;
    state_t state;
    logic hblank_d;
    logic [8:0] build_y, clear_x, spr_i;
    // Registered copy of spr_active[spr_i]. Reading the 256-entry array
    // ASYNCHRONOUSLY inside ST_LOAD put a 256:1 mux (plus Quartus's
    // read-during-write bypass off the sprite-RAM write port) directly in
    // spr_i's own next-state path, and that feedback loop was every one of
    // the 20 worst setup paths at -2.079 ns on 2026-08-25. ST_LOADCHK gives
    // this flop one clock to settle, which costs at most 256 clocks per
    // line against a 6,101-clock scanline budget (measured use: 577).
    logic spr_act_q;
    // Registered ST_LOAD1 Y-clip result. Computing sy_adj (a 13-bit signed
    // chain off the sprite-RAM read data) and branching on it into spr_i in
    // the SAME cycle was the -2.366 ns critical path on 2026-08-25: every
    // one of the 20 worst setup paths ran sprram_lo -> sy_adj -> spr_i.
    // Deciding one state later costs a single clock per clipped sprite and
    // needs no extra state, so the one-word-per-state fetch schedule that
    // ST_LOAD1..ST_LOAD4 rely on is unchanged.
    logic yclip_q;
    // sy_adj/h0 held between ST_LOAD1 and ST_LOAD2. Registering only the
    // FINAL comparison (2026-08-25, -1.046 ns) still left the whole
    // sy0 -> +/-512 -> +Y_OFFS+128 -> -(1+zoomy) -> compare chain in one
    // clock. Split it: ST_LOAD1 does the arithmetic, ST_LOAD2 does the two
    // range compares, ST_LOAD3 acts. Word schedule is untouched -- the skip
    // just lands one state later again, before word 3 is consumed.
    logic signed [12:0] sy_adj_q;
    logic [7:0]         h0_q;

    // B52-50/51 hardware has a four-line minimum vertical output window.
    // Chase H.Q. commonly uses zoomY=3 (height 4), so the clamp is normally
    // invisible, but keeping it here makes zoom 0..2 match the PCB too.
    function automatic [7:0] b52_y_height(input logic [6:0] z);
        b52_y_height = (z < 7'd3) ? 8'd4 : ({1'b0, z} + 8'd1);
    endfunction

    // ===== PER-FRAME SPRITE Y-RANGE TABLE (2026-08-27) ===================
    // sy_adj_q and h0_q are derived from sprite WORD 0 ALONE (y + zoomy).
    // Nothing in that math involves build_y, so the answer is IDENTICAL on
    // all 240 scanlines of a frame -- yet ST_LOADCHK..ST_LOAD3 rebuilt it
    // from scratch for all 256 entries on EVERY line, at 5 clocks per
    // rejected sprite. Measured cost: scan=1396 clk of an 8725-clk worst
    // line against a 6101-clk budget, i.e. 16% of the line spent
    // re-deriving a constant ~61,000 times a frame.
    //
    // Real sprite hardware bins objects into lines in ONE pass. So do this:
    // build the table once per frame in ST_YSCAN, then ST_LOADCHK rejects a
    // sprite in ONE clock instead of five.
    //
    // SAFETY: this is a pure PRE-FILTER, not a replacement. ST_LOAD1..LOAD3
    // still compute yclip_q exactly as before and still have the final say,
    // so a table entry can only ever skip a sprite that ST_LOAD3 would have
    // rejected anyway. It is the same arithmetic on the same bits.
    // Reading sprshadow_hi (the per-frame SNAPSHOT, not live sprite RAM)
    // is what makes a per-frame table safe: the CPU cannot change word 0
    // underneath it mid-frame.
    logic signed [12:0] ytop_t [0:255];   // first scanline this sprite covers
    logic [7:0]         hgt_t  [0:255];   // height in scanlines (zoomy+1)
    logic [7:0]         ys_i;             // ST_YSCAN walk index
    logic               ys_ph;            // 0 = drive address, 1 = latch data
    logic               yscan_pending;    // snapshot finished, table is stale
    logic               snap_busy_d;
    logic signed [12:0] ytop_q;           // registered table outputs
    logic [7:0]         hgt_q;

    always_ff @(posedge clk) begin

    end
    // Port A = CPU, port B = the load FSM. ST_LOAD used to read FOUR words
    // in a single cycle (plus this CPU read) -- five ports into one array,
    // which no BRAM provides, so it was built from logic. The four reads are
    // now one per state. NOTE spr_i is 9 bits but sprram is 1024 deep, so the
    // index must be spr_i[7:0]; the old {spr_i,2'b00} formed an 11-bit index
    // into a 2^10 array, which by itself also defeats inference.
    logic [9:0]  spr_ab;
    logic [15:0] spr_qa, spr_qb;
    // The 68000 presents an asynchronous bus transaction.  AS/DS can remain
    // asserted for several clk_sys edges, so treating spr_cs && spr_we as a
    // write enable makes one CPU write look like many writes and allows a
    // changing bus value to be sampled more than once.  Qualify each asserted
    // transaction once: capture the first stable bus sample, commit it on the
    // following edge, and do not re-arm until the bus has been released.
    logic        spr_wr_seen, spr_wr_pending;
    logic [9:0]  spr_wr_addr_q;
    logic [15:0] spr_wr_data_q;
    logic [1:0]  spr_wr_ds_q;
    wire         spr_wr_level = spr_cs && spr_we && (spr_ds != 2'b00);
    // Port A = CPU (write + read), port B = load FSM (read only).
    always @(posedge clk) begin
        if (reset) begin
            for (int ai = 0; ai < 256; ai = ai + 1)
                spr_active[ai] <= 1'b0;
            spr_wr_seen    <= 1'b0;
            spr_wr_pending <= 1'b0;
        end
        // Complete a previously captured transaction before looking for a new
        // one.  If DS is released on this edge, the pending write still lands;
        // the transaction is then re-armed for the next bus cycle.
        if (spr_wr_pending) begin
            if (spr_wr_ds_q[0]) sprram_lo[spr_wr_addr_q] <= spr_wr_data_q[7:0];
            if (spr_wr_ds_q[1]) sprram_hi[spr_wr_addr_q] <= spr_wr_data_q[15:8];
            spr_active[spr_wr_addr_q[9:2]] <= 1'b1;
            dbg_wr <= dbg_wr + 16'd1;
            spr_wr_pending <= 1'b0;
        end
        if (!spr_wr_level) begin
            spr_wr_seen <= 1'b0;
        end else if (!spr_wr_seen) begin
            spr_wr_addr_q    <= spr_addr;
            spr_wr_data_q    <= spr_din;
            spr_wr_ds_q      <= spr_ds;
            spr_wr_seen      <= 1'b1;
            spr_wr_pending   <= 1'b1;
        end
        // STICKY-FALSE BUG (fixed 2026-08-26). This used to be
        //     if (... && spr_addr[1:0]==2'b11) spr_active[e] <= (din[7:0]!=0);
        // i.e. the "is this entry live?" cache could be CLEARED by a write of a
        // zero tile low byte, and could only ever be re-SET by another write to
        // word 3's low byte. If the game then repositioned that sprite by
        // writing only words 0-2 (x/y/zoom) -- which it is free to do, since the
        // tile has not changed -- the entry stayed marked dead FOREVER and the
        // builder skipped it without ever reading it. Hardware symptom: every
        // road sprite vanishes abruptly and never returns.
        //
        // MAME has no such cache: chasehq_draw_sprites_16x16 walks all 256
        // entries every frame and rejects on the ACTUAL tile value. ST_SETUP
        // already does that same `tilenum_r == 0` rejection here, so the flag
        // only needs to mean "this entry has ever been written" -- set it on ANY
        // write to the entry and never clear it. That can only ever ADD work,
        // never drop a sprite.
        //
        // This is also exactly why simulation never showed the bug: the video
        // bench's loader only ever SETS this flag, so in sim every sprite was
        // always considered live.
        spr_qa[7:0]  <= sprram_lo[spr_addr];
        spr_act_q    <= spr_active_s[spr_i[7:0]];
    end
    always @(posedge clk) begin
        spr_qa[15:8] <= sprram_hi[spr_addr];
    end

    // Pocket release: selected-sprite telemetry and target finder absent.
    assign dbg_auto_target = 8'hff;
    assign dbg_auto_count = 16'd0;
    assign dbg_p70 = 16'd0;
    assign dbg_tgt_state = 16'd0;
    assign dbg_tgt_tile = 16'd0;
    assign dbg_tgt_xy = 16'd0;
    assign dbg_tgt_gen = 16'd0;
    assign dbg_tgt_wr = 16'd0;
    assign dbg_owner_cursor = 8'hff;

    // ---- once-per-frame snapshot into the shadow ---------------------------
    // Copies all SPR_WORDS words during vblank, one per clock. That is 1024
    // clocks out of roughly 134,000 in the blanking interval, so it is free --
    // and it runs BEFORE the builder is allowed to start (ST_IDLE is gated on
    // snap_busy), so the ring pre-fill and every visible line of the frame see
    // one single state.
    logic [10:0] snap_i, snap_i_d;
    logic [15:0] snap_q;
    logic        snap_busy, snap_wr;
    logic        vblank_dd;
    // PIPELINED, and it has to be. The first version wrote
    //     sprshadow_lo[snap_i] <= sprram_lo[snap_i];
    // in one cycle, which is an ASYNCHRONOUS read of sprram feeding a write --
    // exactly the pattern this file's own comments warn about. Quartus then
    // refused to infer sprram/sprshadow as BRAM and built 1024-deep arrays out
    // of logic, turning state -> spr_ab -> spr_qb into a giant mux: worst-case
    // setup slack went from -0.252 ns to -2.355 ns. Read into a register on one
    // cycle, write on the next, so each array keeps exactly two ports.
    always @(posedge clk) begin
        snap_q   <= {sprram_hi[snap_i[9:0]], sprram_lo[snap_i[9:0]]};
        snap_i_d <= snap_i;
        snap_wr  <= snap_busy;
    end
    logic [6:0] cls_zoomx;
    logic [7:0] big_acc, mid_acc, small_acc;
    always @(posedge clk) begin
        if (snap_wr) begin
            sprshadow_lo[snap_i_d[9:0]] <= snap_q[7:0];
            sprshadow_hi[snap_i_d[9:0]] <= snap_q[15:8];
            // word1 carries zoomx[6:0]; word3 carries tilenum[10:0]
            if (snap_i_d[1:0] == 2'd1) cls_zoomx <= snap_q[6:0];
            if (snap_i_d[1:0] == 2'd3 && (snap_q[10:0] != 11'd0)) begin
                if      (cls_zoomx >= 7'h40) big_acc   <= big_acc   + 8'd1;
                else if (cls_zoomx >= 7'h20) mid_acc   <= mid_acc   + 8'd1;
                else                         small_acc <= small_acc + 8'd1;
            end
            if (snap_i_d == 11'(SPR_WORDS-1)) begin
                dbg_big <= big_acc; dbg_mid <= mid_acc; dbg_small <= small_acc;
                big_acc <= 8'd0; mid_acc <= 8'd0; small_acc <= 8'd0;
            end
        end
    end
    always_comb begin
        dbg_skips    = dbg_skip_l;
        dbg_collide  = dbg_coll_l;
        dbg_minahead = dbg_ahead_l;
    end
    always @(posedge clk) begin
        if (reset) begin
            snap_busy <= 1'b1;      // take a snapshot before the first frame
            snap_i    <= 11'd0;
            vblank_dd <= 1'b1;
            // spr_active_s is reset HERE and nowhere else. Driving it from the
            // CPU block's reset loop as well gave it two drivers: Verilator
            // accepted that (MULTIDRIVEN is suppressed in this project's build
            // flags) but Quartus rejected the design with 26x "Can't resolve
            // multiple constant drivers".
            for (int si = 0; si < 256; si = si + 1)
                spr_active_s[si] <= 1'b0;
        end else begin
            vblank_dd <= vblank;
            // Start the snapshot at the FALLING edge of the top vblank.
            // The CPU's vblank handler begins at the rising edge and updates
            // sprite RAM during the blanking interval.  Starting there let
            // the snapshot race the CPU and could capture a mixed descriptor.
            // Waiting until vblank ends gives the CPU's update window time to
            // settle before copying the list into the renderer shadow RAM.
            if (!vblank && vblank_dd) begin
                snap_busy <= 1'b1;
                snap_i    <= 11'd0;
            end else if (snap_busy) begin
                if (snap_i[1:0] == 2'd3)
                    spr_active_s[snap_i[9:2]] <= spr_active[snap_i[9:2]];
                if (snap_i == 11'(SPR_WORDS-1)) snap_busy <= 1'b0;
                else snap_i <= snap_i + 11'd1;
            end
        end
    end

    // The builder reads the SHADOW; the CPU port keeps reading the live RAM so
    // a read-back returns what the CPU just wrote.
    always @(posedge clk) spr_qb[7:0]  <= sprshadow_lo[spr_ab];
    always @(posedge clk) spr_qb[15:8] <= sprshadow_hi[spr_ab];
    assign spr_dout = spr_qa;

    always_comb begin
        case (state)
            ST_LOAD:  spr_ab = {spr_i[7:0], 2'b00};
            ST_LOAD1: spr_ab = {spr_i[7:0], 2'b01};
            ST_LOAD2: spr_ab = {spr_i[7:0], 2'b10};
            ST_LOAD3: spr_ab = {spr_i[7:0], 2'b11};
            // Word 0 only -- y and zoomy are all the range table needs.
            ST_YSCAN: spr_ab = {ys_i, 2'b00};
            default:  spr_ab = 10'd0;
        endcase
    end

    // Flat, power-of-two depth indexed by {page, x} -- the exact shape
    // Superman's working x1_001.sv uses (lb_mem [0:1023], read as
    // lb_mem[{lb_page, hcnt}]). The old 2D [0:1][0:H_VISIBLE-1] form with
    // H_VISIBLE=320 is neither flat nor a power of two AND was read
    // combinationally, so Quartus refused to infer it ("uninferred due to
    // asynchronous read logic" in the 2026-08-20 map report) and built it
    // from logic instead.
    // 12 lines of lookahead into a 16-slot ring (was 3 into 4).
    //
    // Measured with sim/tb_chasehq_video_integration.sv against the real SDRAM
    // controller, real burst mux and real adapters, on MAME's captured
    // 76-sprite "GAME OVER" frame:
    //     654 line builds, average 3587 clk_sys, max 7347, budget 6101
    //     -> only 66 of 654 lines (10%) exceed one scanline
    // The engine comfortably keeps up ON AVERAGE and only needs enough slack to
    // absorb bursts of heavy lines. With just 3 lines of lookahead a short run
    // of over-budget lines exhausted the ring and the display caught up with
    // the builder, so those lines showed stale content -- the horizontal-line
    // corruption reported from hardware.
    //
    // 16 slots x 9 address bits = 13 bits, so the lb_use/lb_pen/lb_pri arrays
    // grow from 4096 to 8192 entries (~15 extra M10K, comfortably affordable).
    // DEEPENED 2026-08-26: 24 lines of lookahead into a 32-slot ring.
    // Measured on MAME capture frame 2600 (the traffic scene the user
    // reported): with 12/16 the builder hit min_ahead=-2 (BEHIND the
    // raster), skipped 48 lines outright and logged 639,091 cycles where
    // build_slot == display_slot -- i.e. ST_CLEAR was wiping the very slot
    // the display was reading. That is precisely the reported "sprites
    // vanish when cars come on screen", and the partial rebuilds are the
    // "lines through them". Frames 2000 and 3200 stayed clean, which is why
    // a single-frame bench never caught it.
    // Critically, average build cost on 2600 is 4276 clk vs a 6101 budget --
    // the engine keeps up ON AVERAGE and only loses to BURSTS, so banking
    // more credit is the correct structural fix rather than cycle-shaving.
    // The builder can never bank more lead than SPR_LOOKAHEAD, so raising it
    // is what lets cheap lines pay for expensive ones.
    // A/B switch used to PROVE the early X-clip changes no pixel: build once
    // with 1 and once with 0 and diff video_penidx.csv. Keep it -- it is the
    // only cheap way to re-verify this optimisation after any future edit.
    localparam bit EARLY_XCLIP    = 1'b1;
    localparam bit ZERO_ROW_SKIP  = 1'b1;
    // MAP PREFETCH (2026-08-26) -- HARDWARE-ACCURACY change.
    //
    // On the real board (schematics sheet 7 / sheet 10, see
    // docs/Chase HQ Schematics/SCHEMATIC_TRANSCRIPTION.md) the object address
    // generator runs continuously off VOCK0 WHILE the LS194 shift registers
    // are clocking out the previous chunk's pixels. Address generation and
    // pixel output are concurrent pipeline stages.
    //
    // This engine instead did it strictly serially:
    //   request spritemap -> wait ~10 clk -> request gfx -> wait ~12 clk -> draw
    // Measured on capture frame 2380, worst line = 5589 clk of a 6101 budget:
    //   mapwait=1446 (26%)  gfxwait=1766 (32%)  pix=608 (11%)  chunks=148
    // i.e. 57% of the worst line is spent WAITING, not drawing.
    //
    // ST_PIX is ~28 clk (gfx wait + 16 pixel clocks), so a ~10 clk spritemap
    // round trip for the NEXT column hides inside it completely. That removes
    // mapwait from the per-chunk critical loop.
    localparam bit MAP_PREFETCH   = 1'b1;
`ifdef SPR_LOOKAHEAD_60
    localparam int SPR_LOOKAHEAD = 60;
`else
    localparam int SPR_LOOKAHEAD = 56;
`endif
    (* ramstyle = "M10K, no_rw_check" *) logic [15:0] lb_pen_lo [0:16383], lb_pen_hi [0:4095];
    logic [15:0] lb_pen_lo_q,lb_pen_hi_q;
    (* ramstyle = "M10K, no_rw_check" *) logic lb_pri_lo [0:16383], lb_pri_hi [0:4095];
    logic lb_pri_lo_q,lb_pri_hi_q;
    (* ramstyle = "M10K, no_rw_check" *) logic lb_use_lo [0:16383], lb_use_hi [0:4095];
    logic lb_use_lo_q,lb_use_hi_q;
    logic [15:0] lb_pen_q;
    logic        lb_pri_q, lb_use_q;

`ifdef SPRITE_WRITE_PIPE
    // Optional hardware-timing experiment: separate the pixel decision from
    // the physical line-buffer write.  The normal build leaves this disabled.
    logic        lb_wr_pending;
    logic [14:0] lb_wr_addr;
    logic        lb_wr_use_we, lb_wr_use_val;
    logic        lb_wr_pen_we;
    logic [15:0] lb_wr_pen_val;
    logic        lb_wr_pri_we;
    logic        lb_wr_pri_val;
`endif

    // Flight-recorder event pulses.  These are observation-only and never
    // feed the renderer or any request/ack path.
    initial if(H_VISIBLE>320) $fatal(1,"compact line width out of range");
    logic [5:0] build_slot, display_slot;
    logic lb_hi_q, lb_read_valid_q;
    // Compatibility probe for the existing focused testbench; the renderer
    // now has four slots, so this exposes the display slot's low bit.
    wire lb_page = display_slot[0];

    function automatic [8:0] spr_ahead_y(input logic [8:0] y);
        integer t;
        begin
            t = y + SPR_LOOKAHEAD;
            if (t >= 256) t = 16 + (t - 256);
            spr_ahead_y = t[8:0];
        end
    endfunction

    // ---- chunk ROW scan (2026-08-26) -------------------------------------
    // MAME: "at most ONE ROW of 8 can intersect a given scanline". We used to
    // walk all 64 chunks and Y-clip each one, costing 3 clocks per rejected
    // chunk. Measured on capture frame 3800 (132 sprites, the traffic/collision
    // density the user reports): 4864 chunk iterations on the worst line but
    // only 832 chunks actually drawn -- ~4000 wasted iterations, ~12000 clocks,
    // against a 6101-clock budget. Find the row ONCE, then walk only its
    // columns.
    // rowtop(j) = (j*(zoomy+1))>>3. Accumulating (zoomy+1) per step gives that
    // with an adder instead of a 3x8 multiplier in the scan path.
    logic [2:0]  j_scan;
    logic [10:0] rowacc;
`ifdef SPR_FAST_YSCAN
    // Experiment only: preload the next Y-table entry on the same edge that
    // increments spr_i, removing the otherwise empty ST_CHKPRIME bubble.
    wire [7:0] fast_next_i = spr_i[7:0] + 8'd1;
    wire signed [12:0] fast_next_ytop = ytop_t[fast_next_i];
    wire [7:0] fast_next_hgt = hgt_t[fast_next_i];
`endif
    // Declared here rather than with the other per-sprite latches below,
    // because zy8_w (immediately underneath) now reads zoomy1.
    logic [7:0] zoomx1, zoomy1;
    // zoomy+1, 1..128. Read from the REGISTER zoomy1 (latched in ST_SETUP),
    // not recomputed from zoomy_r. ---------------------------------------
    // Build 260827.08 failed setup at -0.558 on the game clock with the path
    //   zoomy_r[3] -> Add5(+1) -> Add6(rowacc+) -> Add8(zyv_w) -> LessThan28
    //                -> always17 -> k_r[2] -> Mult2~8|ena[0]
    // i.e. THREE chained carry adders, a compare and an FSM decode in one
    // 10.416 ns clock. Add5 is that "+1" and cost 1.478 ns (0.275 IC + 1.203
    // CELL) all by itself -- for a value that cannot change during the row
    // walk. zoomy_r is latched in ST_LOAD1, zoomy1 in ST_SETUP, and
    // ST_ROWFIND is only ever entered from ST_SETUP (the sole `state <=
    // ST_ROWFIND`, alongside `rowacc <= 0`), so zoomy1 is already stable on
    // the first ST_ROWFIND clock and for every iteration after it.
    // zoomy1 was previously declared and assigned but never read -- dead
    // code that happened to hold exactly the value this path was rebuilding.
    // Costs ZERO extra clocks; the path now starts at a register.
    wire  [10:0] zy8_w    = {3'b0, zoomy1};               // zoomy+1, 1..128
    wire  [10:0] rowtop_w = rowacc >> 3;
    wire  [10:0] rownxt_w = (rowacc + zy8_w) >> 3;
    wire signed [12:0] cury_w = sy_r + $signed({2'b0, rowtop_w});
    wire signed [12:0] zyv_w  = $signed({2'b0, rownxt_w}) - $signed({2'b0, rowtop_w});

    logic [6:0] zoomy_r, zoomx_r;
    // SIGNED and 13-bit wide, matching curx_r/cury_r. Previously these were
    // unsigned [8:0], which made the off-screen-left/top adjustment below a
    // provable no-op: subtracting 9'h200 from a 9-bit register leaves the
    // value unchanged (V-512 mod 512 == V), so a sprite meant to sit at, say,
    // x=-16 stayed at x=496 and was then ZERO-extended by {4'b0, sx_r} into
    // curx_r. Any sprite positioned partly off the left/top edge therefore
    // landed far off the right/bottom instead.
    logic signed [12:0] sy_r, sx_r;
    logic       pri_r, flipy_r, flipx_r;
    // ---- PIPELINED VERTICAL-ZOOM DIVIDE (2026-08-27) -------------------
    // div16() is a 15-iteration threshold search: fifteen (k*den) products
    // and comparators plus a priority encode. It sat in ONE clock together
    // with the zy_r -> yspan mux feeding it and the flipy 15-srow subtract
    // behind it. That single chain has now blocked THREE builds --
    // .13 (-0.609), 260827.02 (-0.797) and 260827.05 (-0.685) -- every
    // failing path reading zy_r[*] -> src_row[*]. It has no margin and
    // passes or fails on placement luck (.03 scraped +0.042).
    //
    // Split it: ST_ZOOM registers the operands, ST_ZOOMD does the divide
    // flop-to-flop with the flipy mirror, ST_ZOOM2 issues the fetch from the
    // registered src_row as before. Costs one clock per drawn chunk and
    // permanently removes the chronic timing risk from this module.
    // ATTEMPTED AND REVERTED 2026-08-27: splitting this across an extra
    // ST_ZOOMD state gave the divide a full clock, but the extra clock per
    // drawn chunk (~497 on the worst line) tipped the builder into a spiral --
    // sprite pixels 48021 -> 23961, lines pinned at the 30000 ceiling. This
    // engine is latency-critical, not just throughput-critical. A real fix
    // must make div16 CHEAPER (it is a 15-way parallel threshold search:
    // fifteen k*den products, fifteen comparators, a 15-way priority encode,
    // then the flipy subtract) rather than add a pipeline stage.
    logic [7:0] color_r;
    logic [10:0] tilenum_r;
    logic [1:0] size_cls;
    // 4 bits, not 3: the largest size class sets these to 8, which silently
    // truncated to 0 in 3 bits and made that class render nothing.
    logic [3:0] cols, xdiv;
    logic [17:0] map_base;
    logic       use_bank1;
    // 7 bits, not 6: chunk_n reaches 64, and chunk_i has to be able to
    // COUNT UP TO 64 for `chunk_i >= chunk_n` to ever terminate that class.
    logic [6:0] chunk_i, chunk_n;

    logic [2:0] k_r, j_r;
    logic [15:0] code_r;
    logic signed [12:0] curx_r, cury_r, zx_r, zy_r;
    logic [3:0]  src_row;
    logic [3:0]  yzoom_srcrow_r;

    // IC66 address on the normal-direction half is {VZ[6:0],VC[6:0]}.
    // VC is the destination line inside the chip's 128-line scaler space:
    // the active sprite begins at 128-height, then advances once per output
    // scanline. sy_adj_q is already the adjusted top coordinate used by the
    // existing clip path, so the lookup and the visible extent stay aligned.
    wire signed [13:0] yzoom_dest_w = $signed({5'b0, build_y}) -
                                       $signed({sy_adj_q[12], sy_adj_q});
    wire [7:0] yzoom_vc_w = (8'd128 - h0_q) + yzoom_dest_w[7:0];
    assign yzoom_rd_addr = {zoomy_r, yzoom_vc_w[6:0]};
    logic [7:0]  oy, ox;
    logic [7:0]  yspan, xspan;
    logic [4:0]  px_i;
    // Running px_i*xspan accumulator. Replaces a real multiplier that sat on
    // the design's worst setup path: px_i -> (px_i*xspan) -> /16 -> +curx_r ->
    // range compares -> lb_use/lb_pen/lb_pri write enable, all in one clock
    // (7_slow_1100mv_0c setup -0.173 ns on 2026-08-25's combined build).
    // px_i only ever walks 0..15 one step at a time, so k*xspan is just a
    // repeated add -- and xspan is provably <= 16 for every size class
    // (zx = (zoomx+1)/xdiv with xdiv 8/4/2 and zoomx+1 capped at 128/64/32),
    // so 9 bits cannot overflow across the 16 steps.
    logic [8:0]  dxacc;
    logic [63:0] row_data;

    wire start_build = hblank & ~hblank_d & ~vblank;

    // ---- free-running line scheduler ------------------------------------
    // The builder used to be started ONLY by the hblank rising edge. If a line
    // build overran one scanline, the next hblank found the FSM still busy and
    // that line's build was skipped outright -- and never retried, because the
    // trigger is an edge, not a backlog. So every over-budget line permanently
    // lost a scanline of sprites no matter how much lookahead the ring had.
    // Measured on MAME's 76-sprite "GAME OVER" frame through the real SDRAM
    // (sim/tb_chasehq_video_integration.sv): average build 3587 clk_sys against
    // a 6101-clock budget but a worst case of 7347, with 10% of lines over.
    // The engine is comfortably fast enough on average -- it just needs to be
    // allowed to catch up.
    //
    // Now the builder walks `next_build_y` and takes the next unbuilt line the
    // instant it goes idle, bounded so it never runs so far ahead that it
    // overwrites a slot still being displayed. vblank is used to pre-fill the
    // ring before the visible area starts.
    logic [8:0] next_build_y;
    logic       vblank_d;
    // During BOTH vblank regions (vcnt 256..261 at the bottom and 0..15 at the
    // top) the reference line is the first visible line, so the builder
    // pre-fills the ring from line 16. Using raw vcnt here made disp_y 256+
    // during the bottom vblank, which drove build_ahead massively negative and
    // sent the "fell behind" resync to 258 -- past the end of the frame -- so
    // the builder stopped entirely and only ~80 of 240 lines got built.
    wire        in_vblank_area = (vcnt < 9'd16) || (vcnt >= 9'd256);
    wire [8:0]  disp_y   = in_vblank_area ? 9'd16 : vcnt;
    wire signed [9:0] build_ahead =
        $signed({1'b0, next_build_y}) - $signed({1'b0, disp_y});

    // ---- ring-health instrumentation (2026-08-26) ------------------------
    // Hardware symptom: sprites vanish / show horizontal tears once traffic
    // cars enter, i.e. exactly when per-line build cost rises. These counters
    // exist to prove or disprove the ring-collision theory in sim rather than
    // by another hardware cycle. Read hierarchically from the bench.
    logic [31:0] spr_skip_count;      // lines abandoned by the fall-behind resync
    logic [31:0] spr_collide_count;   // builder wrote the slot being displayed
    logic [31:0] spr_build_count;     // lines actually built
    // Wasted-work counters (2026-08-26). The per-line cost distribution showed
    // this is a BURST problem (60.3% frame utilisation, but a 20-line run that
    // needs 36.7 scanlines of credit against SPR_LOOKAHEAD=48), so the fix is
    // to make heavy lines cheaper. These say WHERE the waste is before any RTL
    // is changed: a chunk whose whole X span is off-screen still pays a
    // spritemap round trip, a gfx round trip and 16 pixel clocks today.
    logic [31:0] spr_chunk_total;     // chunks that reached ST_ZOOM
    logic [31:0] spr_chunk_offx;      // ... whose X span is entirely off-screen
    logic [31:0] spr_chunk_blank;     // ... that wrote no pixel at all
    logic        chunk_wrote;
    logic signed [9:0] spr_min_ahead; // smallest build_ahead seen while displaying
    wire active_disp = !in_vblank_area;
    // HARDWARE INVARIANT -- from the schematic audit (docs/Chase HQ
    // Schematics/SCHEMATIC_RTL_AUDIT_2026-08-21.md): "keep the double-buffered
    // display line concept" and "whether the next line's buffer is COMPLETE
    // before the first pixel of that line". The display must never read a slot
    // the builder is writing.
    //
    // The line-START guard (build_ahead < 1 -> resync to disp_y+1) cannot
    // enforce that on its own, because the display catches up MID-LINE: from
    // that moment build_slot == display_slot and the builder keeps going. The
    // damage is not just tearing -- ST_CLEAR wipes all 320 lb_use bits of the
    // slot, i.e. it ERASES the line currently being scanned out. That is the
    // transparent horizontal line through sprites seen on hardware, and it is
    // why COL reads ~33000/frame while SKP reads only ~26: the builder resyncs
    // once and then collides continuously.
    //
    // Gate every line-buffer write on actually owning the slot. A line the
    // builder cannot finish is then shown STALE rather than erased, which is
    // both less visible and self-correcting on the next frame.
    // REGISTERED, deliberately. Build .11 used the combinational form of this
    // and failed timing at -0.380 ns with 108 of its violated paths landing on
    // u_sprites|Mult0~8 -- because the ST_PIX pixel write is ALREADY the
    // design's critical path (px_i -> multiply -> dx -> BRAM address -> compare
    // -> write enable, see the note in ST_PIX), and this added one more term to
    // that write enable.
    //
    // build_slot and display_slot both only change at a scanline boundary, so
    // the comparison never needs to be combinational. Registering it costs a
    // single-clk_sys window at each line transition (1 of 6101 cycles) during
    // which one stale pixel could still be written -- versus ST_CLEAR erasing
    // all 320 pixels of the displayed line, which is what this prevents.
    localparam bit LB_OWNER_GUARD = 1'b1;
    wire lb_owned_c = !LB_OWNER_GUARD || dbg_sw_q[1] || in_vblank_area ||
                      (build_slot != display_slot);
    logic lb_owned;
    always_ff @(posedge clk) lb_owned <= lb_owned_c;

    // dbg_sw arrives from the OSD status register, a long way across the
    // chip, and lands in already-tight logic (ST_XCHK's clip compare and
    // ST_PIX's blank-row test). Register it locally: it changes only when the
    // user moves a menu item, so a clock of latency is irrelevant, and this
    // keeps the cross-chip route off those paths entirely.
    // Pocket release keeps the functional guards/shortcuts enabled.
    wire [2:0] dbg_sw_q = 3'd0;

    // ---- TELEMETRY ISOLATION FLOPS (2026-08-27) -------------------------
    // Build 260827.02 FAILED timing at -0.797 ns with every worst path being
    //     zy_r / zoomy_r  ->  src_row / Mult0
    // i.e. the vertical-zoom divider in ST_ZOOM -- the same chain that failed
    // build .13 at -0.609. Cause: the saturation counters below observed
    // `zoom_row_hit` (and re-did the prefetch tag compare on k_r/j_r/spr_i)
    // directly, piling extra fanout onto a signal that is ON that path, and
    // .01 had only +0.063 ns of margin to give.
    //
    // Sample everything the telemetry needs ONCE into flops here, then let
    // both the synthesizable counters and the sim-only ones read these.
    // Net effect is FEWER loads on the critical signals, and the counts are
    // simply one clock late -- meaningless for per-frame telemetry.
    logic q_zoomhit, q_pixstall, q_mapwait, q_active, q_pfhit;
    always_ff @(posedge clk) begin
        q_zoomhit  <= (state == ST_ZOOM) && zoom_row_hit;
        q_pixstall <= (state == ST_PIX) &&
                      !(gfx_ack || pre_row_valid || px_i != 5'd0);
        q_mapwait  <= (state == ST_MAPWAIT);
        q_active   <= (state != ST_IDLE);
        q_pfhit    <= (state == ST_ZOOM) && zoom_row_hit && pg_valid &&
                      (pg_k == k_r) && (pg_j == j_r) && (pg_spr == spr_i);
    end

    // ================= SATURATION TELEMETRY (synthesizable) =============
    // Panel page 2, added 2026-08-27 at bazset's request. This is NOT
    // cosmetic: the sim cannot reproduce hardware SDRAM contention (the sim
    // CPU is stuck, so road/tilemap/CPU generate no competing traffic), so
    // on-board counters are the ONLY way to measure the real thing.
    // Everything here is PEAK-HOLD -- a per-frame rate changes 60x/second and
    // can only be photographed as a blur, which is why BS was useless.
    logic [15:0] sat_stall_c, sat_map_c, sat_chunk_c, sat_pfhit_c;
    logic [15:0] dbg_stall, dbg_wline, dbg_chunkpk, dbg_mappk, dbg_pfhit;
    always_ff @(posedge clk) begin
        if (reset) begin
            sat_stall_c <= 16'd0; sat_map_c   <= 16'd0;
            sat_chunk_c <= 16'd0; sat_pfhit_c <= 16'd0;
            dbg_stall   <= 16'd0; dbg_wline   <= 16'd0;
            dbg_chunkpk <= 16'd0; dbg_mappk   <= 16'd0;
            dbg_pfhit   <= 16'd0;
        end else begin
            if (q_active) begin
                if (q_pixstall) sat_stall_c <= sat_stall_c + 16'd1;
                if (q_mapwait)  sat_map_c   <= sat_map_c   + 16'd1;
                if (q_zoomhit)  sat_chunk_c <= sat_chunk_c + 16'd1;
                if (q_pfhit)    sat_pfhit_c <= sat_pfhit_c + 16'd1;
            end else begin
                // line finished: keep the WORST line's profile
                if (blk_clk > dbg_wline) begin
                    dbg_wline   <= blk_clk;
                    dbg_stall   <= sat_stall_c;
                    dbg_mappk   <= sat_map_c;
                    dbg_chunkpk <= sat_chunk_c;
                    dbg_pfhit   <= sat_pfhit_c;
                end
                sat_stall_c <= 16'd0; sat_map_c   <= 16'd0;
                sat_chunk_c <= 16'd0; sat_pfhit_c <= 16'd0;
            end
        end
    end

    // Raster caught up with the line being built == real /VSTOP condition.
    // REGISTERED for the same reason lb_owned is (build .11 failed timing at
    // -0.380 ns adding a combinational term to this part of the design).
    logic raster_caught;
    always_ff @(posedge clk)
        raster_caught <= RASTER_STOP && !dbg_sw_q[0] && active_disp &&
                         (build_ahead <= 10'sd0);
    // Per-line build cost and how many lines blew the 6101-clk scanline budget.
    // "Flickering / vanishing" is what an over-budget builder looks like, so
    // this is the number that says whether the ENGINE is keeping up at all.
    logic [15:0] blk_clk, chunk_frame, mapff_frame, bank0_frame;
`ifndef SYNTHESIS
    // ---- per-line cycle accounting (sim only, 2026-08-26) ----------------
    // The 22338-clk worst line has to be attributed before it can be fixed.
    // Buckets are by STATE, which is unambiguous and needs no guessing about
    // which cycles "count" as a stall:
    //   c_clear  ST_CLEAR                      line-buffer wipe
    //   c_scan   ST_LOADCHK/LOAD..LOAD4/SETUP  walking the 256-entry list
    //   c_loop   ST_NEXTK/POS/XCHK/ROWFIND/
    //            ZOOM/ZOOM2                    per-chunk setup arithmetic
    //   c_mapw   ST_MAPWAIT                    waiting on the spritemap ROM
    //   c_pix    ST_PIX                        gfx wait + actual pixel writes
    // w_* latch the profile of the WORST line seen so far.
    logic [15:0] c_clear, c_scan, c_loop, c_mapw, c_pix, c_chunks;
    logic [15:0] w_blk, w_clear, w_scan, w_loop, w_mapw, w_pix, w_chunks;
    // Chunks that reached ST_PIX and wrote NOTHING: pure waste, ~41 clk each.
    logic [15:0] c_blank, w_blank;
    // ST_PIX cycles spent purely STALLED on the gfx fetch (no ack, no
    // prefetched row, not yet drawing). This is the number the prefetch
    // exists to drive to zero, and it is what real SDRAM contention on
    // hardware inflates -- in sim the game CPU is stuck so the road/tilemap/
    // CPU masters generate almost no competing traffic.
    logic [15:0] c_gfxstall, w_gfxstall;
    // Chunks whose row was ALREADY in hand on entry (prefetch hit) vs chunks
    // that had to go and wait for it (prefetch miss).
    logic [15:0] c_pfhit, w_pfhit;
    // Splitting WHY the prefetch never hits: was it ever ISSUED, and did the
    // data arrive (pg_valid) by the time the consumer looked at it?
`ifndef SYNTHESIS
    logic [7:0]  pgdbg_n = 8'd0;
    logic [7:0]  pfdbg_n = 8'd0;
    logic [7:0]  pxdbg_n = 8'd0;
`endif
    logic [15:0] c_mhit, c_mmiss;
    state_t      prev_state;
    wire         mapw_first = (prev_state != ST_MAPWAIT);
    logic [15:0] c_pgissue, w_pgissue;   // gfx prefetch requests started
    logic [15:0] c_pgready, w_pgready;   // ST_ZOOM reached with pg_valid=1
    // TAG-MISMATCH PROBE (2026-08-27). arrived_in_time=76 vs tag_matched=0
    // means the row is IN HAND and we throw it away on the tag compare. These
    // say which of the three fields disagrees, and hold one live sample.
    logic [15:0] c_pgk_bad, w_pgk_bad;   // pg_k   != k_r   at a ready ST_ZOOM
    logic [15:0] c_pgj_bad, w_pgj_bad;   // pg_j   != j_r
    logic [15:0] c_pgs_bad, w_pgs_bad;   // pg_spr != spr_i
    logic [2:0]  d_pgk, d_kr, d_pgj, d_jr;
    logic [8:0]  d_pgs, d_spri;
    logic        d_have;                 // a sample was captured this line
`endif
    // Spritemap prefetch state. pf_busy = a prefetch round trip is in flight
    // for column pf_k; pf_valid = pf_code holds that column's map word.
    logic        pf_busy, pf_valid;
    logic [2:0]  pf_k, pf_j;
    logic [8:0]  pf_spr;
    logic [15:0] pf_code;
    // GFX prefetch, stage 2. Every column of a row shares the SAME src_row
    // (cury_r / zy_r are latched per ROW in ST_ROWFIND, not per column), so
    // once the next column's map word is in hand its gfx address is fully
    // known: {pf_code[13:0], srow}. That makes the second stage cheap.
    localparam bit GFX_PREFETCH = 1'b1;
    // HARD PER-LINE OBJECT BUDGET -- models /VSTOP + /OBJCHOFF.
    // On the real board the object engine is a real-time serialiser with no
    // line buffer (schematics sheets 5-15, see SCHEMATIC_TRANSCRIPTION.md). It
    // cannot fall behind: it walks objects until it runs out of line time and
    // then simply stops, so objects at the END of the list are dropped. Its
    // failure mode is MISSING sprites, never corrupted ones.
    // Our builder instead ran past the end of the line, fell behind the
    // raster, and then trampled the slot being displayed (COL ~33000/frame on
    // hardware build .10). Stopping at a budget makes falling behind
    // structurally impossible, which is both more accurate and removes the
    // corruption at its source.
    // Sim-only override so the TRUE uncapped per-line cost can be measured.
    // Needed because every throughput figure before 2026-08-26 was taken with
    // ZERO sprites on screen (the CPU writes tilenum 0 to all of them), so the
    // budget could never fire and the engine looked comfortably fast. With
    // MAME's real 132-sprite list injected the worst line is 6605 clk against
    // a 6000 budget -> 37202 aborts, and because sprites scan 0->255 the
    // aborts always cut the HIGH-index end: shadow (entry 69) survives, car
    // (entry 70) is dropped. That is the invisible-car bug.
    // ---- WHY THE FIXED PER-LINE CAP WAS WRONG (measured 2026-08-26) ------
    // The cap was 6000 clk_sys, just under the 6101 clk_sys scanline, on the
    // assumption that a build must fit inside one line. It must not. The
    // builder runs up to SPR_LOOKAHEAD (56) lines ahead precisely so that
    // cheap lines can FUND expensive ones. Measured against MAME's real
    // frame-3800 list (132 sprites) via +INJECT=1:
    //   avg  56 chunks/line     max 708 chunks/line   only 4 of 240 lines >497
    //   whole frame needs 551122 clk of the 1598462 clk available == 34%
    // So the engine has 3x headroom per FRAME and only overruns on a handful
    // of peak lines. The fixed cap threw away the banked lead and aborted
    // exactly those lines, and because sprites scan 0->255 with the highest
    // index on top, the abort always cut the TOP sprites: shadow (entry 69)
    // survived, car (entry 70) was dropped. Uncapped in sim: all sprites draw,
    // collide=0, min_ahead=1 -- i.e. no tearing and never overtaken.
    //
    // Correct condition is the raster one the real board uses (/VSTOP): stop
    // when the DISPLAY has actually caught up with the line being built, not
    // after an arbitrary clock count. LINE_BUDGET stays only as a runaway
    // ceiling so a wedged build cannot spin forever -- it is NOT a normal
    // operating limit any more.
`ifdef CHQ_LINE_BUDGET
    localparam bit  LINE_BUDGET_STOP = (`CHQ_LINE_BUDGET != 0);
    localparam [15:0] LINE_BUDGET    = 16'(`CHQ_LINE_BUDGET);
`else
    localparam bit  LINE_BUDGET_STOP = 1'b1;
    localparam [15:0] LINE_BUDGET    = 16'd30000;  // runaway ceiling only
`endif
    localparam bit  RASTER_STOP      = 1'b1;
    logic        pg_busy, pg_valid;
    logic [2:0]  pg_k, pg_j;
    logic [8:0]  pg_spr;
    logic [63:0] pg_data;
    logic        pre_row_valid;
    // Extract each planar pen before choosing the acknowledged/prefetched
    // row. Selecting the 64-bit row first puts pre_row_valid through four
    // variable bit selectors on the line-buffer write-enable path.
    wire [3:0] pixel_x = px_i[3:0] ^ {4{flipx_r}};
    wire [3:0] fetched_pen = {gfx_data[63 - 6'(pixel_x)],
                              gfx_data[47 - 6'(pixel_x)],
                              gfx_data[31 - 6'(pixel_x)],
                              gfx_data[15 - 6'(pixel_x)]};
    wire [3:0] buffered_pen = {row_data[63 - 6'(pixel_x)],
                               row_data[47 - 6'(pixel_x)],
                               row_data[31 - 6'(pixel_x)],
                               row_data[15 - 6'(pixel_x)]};
    wire pixel_from_fetch = (px_i == 0) && !pre_row_valid;
    wire [3:0] current_pen = pixel_from_fetch ? fetched_pen : buffered_pen;
    wire current_pen_nonzero = pixel_from_fetch ? (|fetched_pen) : (|buffered_pen);
    wire current_row_blank = pre_row_valid ? (row_data == 64'd0) : (gfx_data == 64'd0);
    // Cumulative, driven ONLY in the FSM block. The per-frame value is
    // taken as a delta in the instrumentation block -- driving it from
    // both would be a multi-driver error (cost 26 Quartus errors once).
    logic [31:0] spr_bstop_count;
    // Per-FRAME versions of the rate counters. The cumulative 32-bit ones
    // are kept for the sim benches, but on the hardware panel a free-running
    // total is unreadable -- and it kept climbing while the game was paused
    // (pause stops the CPUs; the video and sprite builder keep running),
    // which is what made the OVR digits look broken.
    logic [15:0] race_frame, coll_frame, over_frame, skip_prev, wract_frame, bstop_prev;
    logic [15:0] dbg_skip_l, dbg_coll_l;
    logic signed [9:0] ahead_frame, dbg_ahead_l;
    // A chunk's drawn X span is [curx_r, curx_r + zx_r): ST_PIX steps
    // dx = curx_r + (px_i*xspan)>>4 for px_i 0..15. If that span misses the
    // screen entirely, no pixel of this chunk can ever be written.
    wire signed [13:0] chunk_x0 = {curx_r[12], curx_r};
    wire signed [13:0] chunk_x1 = chunk_x0 + {{1{zx_r[12]}}, zx_r};
    wire chunk_offx = (chunk_x1 <= 14'sd0) ||
                      (chunk_x0 >= $signed(14'(H_VISIBLE)));
    // Same row-intersection test ST_ZOOM applies, hoisted so the counters can
    // see it without duplicating the arithmetic inside the FSM.
    wire signed [13:0] zoom_row_off = $signed({5'b0, build_y}) - $signed(cury_r);
    wire [7:0] zoom_yspan = (zy_r <= 0) ? 8'd1 : zy_r[7:0];
    // ---- PRE-MULTIPLIED VERTICAL SPAN (2026-08-27) ---------------------
    // div16() is "largest k in 1..15 with k*den <= num". The fifteen k*den
    // products depend ONLY on den (= zoom_yspan, from zy_r), which is latched
    // at least two states before ST_ZOOM uses it -- yet they were being
    // rebuilt inside ST_ZOOM's single clock, together with the zy_r->yspan
    // mux in front and the flipy subtract behind. That one chain has failed
    // FOUR builds: .13 (-0.609), 260827.02 (-0.797), .05 (-0.685) and .06
    // (-0.259 even after a fitter reseed), every path reading
    // zy_r[*] -> src_row[*].
    //
    // Build the products a clock early. ST_ZOOM is then only compare +
    // thermometer-encode, and zy_r is no longer on the path at all.
    // ZERO extra clocks -- unlike the ST_ZOOMD pipeline stage tried earlier,
    // whose one clock per chunk halved sprite output.
    // Proven bit-identical to div16() on all 32640 legal (row_off,den) pairs.
    // Written as explicit shift-adds, NOT as `k * zoom_yspan`. ------------
    // k is a CONSTANT 1..15, so every product is a sum of at most four
    // shifted copies -- a few 12-bit adders in fabric. Written as a multiply,
    // Quartus instead inferred fifteen DSP blocks AND extracted a clock
    // enable for them from the FSM (dmul only changes when zy_r changes, and
    // zy_r only changes on ST_ROWFIND's hit condition). That put the whole
    // row-find decision chain in front of a DSP enable pin five columns away:
    // build 260827.08's failing path ended `k_r[2] -> Mult2~8|ena[0]`, whose
    // last two hops alone cost 1.590 ns (0.596 IC + 0.994 CELL).
    // Fabric adders sit next to the ST_ZOOM comparators that consume them, so
    // the enable becomes a local LAB signal instead of a cross-chip haul.
    // Bit-exact with k*zoom_yspan by construction: max 15*255 = 3825 < 4096,
    // so no term overflows 12 bits.
    wire [11:0] y1 = {4'b0, zoom_yspan};
    wire [11:0] y2 = {3'b0, zoom_yspan, 1'b0};
    wire [11:0] y4 = {2'b0, zoom_yspan, 2'b0};
    wire [11:0] y8 = {1'b0, zoom_yspan, 3'b0};
    // ===== ROW-TOP TABLE (2026-08-27) ===================================
    // ST_ROWFIND walked j_scan 0..7 one clock at a time accumulating
    // rowacc += (zoomy+1), testing each row against build_y -- up to EIGHT
    // clocks per sprite that reaches it, all of it in the `loop` bucket we
    // are trying to shrink (2047 clk of an 8127-clk line vs a 6101 budget).
    //
    // rowtop(j) = (j*(zoomy+1))>>3 depends ONLY on zoomy1, so all nine
    // boundaries can be built a clock early and the row picked with one
    // parallel compare -- the same trick that fixed div16 (see dmul above).
    //
    // WRITTEN AS SHIFT-ADDS, NOT j*zoomy1: j is a CONSTANT 0..8, and a
    // multiply here makes Quartus infer DSP blocks with an FSM-derived clock
    // enable, which is exactly what put build 260827.08 at -0.558 ns. Max
    // 8*128 = 1024, so 11 bits is enough for every term.
    wire [10:0] ry1 = {3'b0, zoomy1};
    wire [10:0] ry2 = {2'b0, zoomy1, 1'b0};
    wire [10:0] ry4 = {1'b0, zoomy1, 2'b0};
    wire [10:0] ry8 = {      zoomy1, 3'b0};
    logic [10:0] rt [0:8];
    always_ff @(posedge clk) begin
        rt[0] <= 11'd0;
        rt[1] <=  ry1              >> 3;
        rt[2] <=  ry2              >> 3;
        rt[3] <= (ry1 + ry2)       >> 3;
        rt[4] <=  ry4              >> 3;
        rt[5] <= (ry1 + ry4)       >> 3;
        rt[6] <= (ry2 + ry4)       >> 3;
        rt[7] <= (ry1 + ry2 + ry4) >> 3;
        rt[8] <=  ry8              >> 3;
    end

    logic [11:0] dmul [1:15];
    always_ff @(posedge clk) begin
        dmul[1]  <= y1;
        dmul[2]  <= y2;
        dmul[3]  <= y1 + y2;
        dmul[4]  <= y4;
        dmul[5]  <= y1 + y4;
        dmul[6]  <= y2 + y4;
        dmul[7]  <= y1 + y2 + y4;
        dmul[8]  <= y8;
        dmul[9]  <= y1 + y8;
        dmul[10] <= y2 + y8;
        dmul[11] <= y1 + y2 + y8;
        dmul[12] <= y4 + y8;
        dmul[13] <= y1 + y4 + y8;
        dmul[14] <= y2 + y4 + y8;
        dmul[15] <= y1 + y2 + y4 + y8;
    end
    wire zoom_row_hit = (zoom_row_off >= 0) &&
                        (zoom_row_off < $signed({6'b0, zoom_yspan}));
    always_ff @(posedge clk) begin
        if (reset) begin
            // NOTE: spr_skip_count is reset in the FSM block below, where it is
            // also incremented. Resetting it here too gave it TWO drivers --
            // Quartus: 21x "Can't resolve multiple constant drivers". It only
            // surfaced when the counter was routed to the debug overlay; before
            // that it was unused and optimised away, so this counter has never
            // actually worked on hardware.
            spr_collide_count <= 32'd0;
            spr_build_count   <= 32'd0;
            spr_chunk_total   <= 32'd0;
            dbg_over    <= 16'd0;
            dbg_chunks  <= 16'd0;
            dbg_builds  <= 16'd0;
            blk_clk     <= 16'd0;
            chunk_frame <= 16'd0;
            dbg_mapff   <= 16'd0;
            dbg_bank0   <= 16'd0;
            mapff_frame <= 16'd0;
            bank0_frame <= 16'd0;
            dbg_race    <= 16'd0;
            race_frame  <= 16'd0;
            dbg_wract   <= 16'd0;
            wract_frame <= 16'd0;
            coll_frame  <= 16'd0;
            over_frame  <= 16'd0;
            dbg_coll_l  <= 16'd0;
            dbg_skip_l  <= 16'd0;
            skip_prev   <= 16'd0;
            dbg_bstop   <= 16'd0;
            bstop_prev  <= 16'd0;
            ahead_frame <= 10'sd255;
            dbg_ahead_l <= 10'sd255;
            spr_chunk_offx    <= 32'd0;
            spr_chunk_blank   <= 32'd0;
            spr_min_ahead     <= 10'sd255;
        end else begin
            if (active_disp && build_ahead < spr_min_ahead)
                spr_min_ahead <= build_ahead;
            // Same physical slot being written by the builder and read by the
            // display on a visible line == torn/blanked sprites on that line.
            if (active_disp && state != ST_IDLE && build_slot == display_slot) begin
                spr_collide_count <= spr_collide_count + 32'd1;
                coll_frame        <= coll_frame + 16'd1;
            end
            if (active_disp && build_ahead < ahead_frame) ahead_frame <= build_ahead;
            // THEORY UNDER TEST (2026-08-26): the snapshot starts on the vblank
            // rising edge, which is when a 68000 vblank IRQ rebuilds the sprite
            // list. If the CPU writes while we copy, we latch a half-rewritten
            // list -- which is what B:000 with an unchanged sprite TOTAL looks
            // like. This counts exactly that overlap.
            if (snap_busy && spr_cs && spr_we) race_frame <= race_frame + 16'd1;
            if (active_disp && spr_cs && spr_we) wract_frame <= wract_frame + 16'd1;
            if (state == ST_ZOOM && zoom_row_hit) begin
                spr_chunk_total <= spr_chunk_total + 32'd1;
                if (chunk_offx) spr_chunk_offx <= spr_chunk_offx + 32'd1;
            end
            if (state == ST_PIX && px_i >= 5'd16 && !chunk_wrote)
                spr_chunk_blank <= spr_chunk_blank + 32'd1;
            // per-line build clock / over-budget tally
            prev_state <= state;
            if (state != ST_IDLE) blk_clk <= blk_clk + 16'd1;
            else begin
                if (blk_clk > 16'd6101) over_frame <= over_frame + 16'd1;
                if (blk_clk != 16'd0)   dbg_builds <= dbg_builds + 16'd1;
                blk_clk <= 16'd0;
            end
`ifndef SYNTHESIS
            if (state != ST_IDLE) begin
                case (state)
                    ST_CLEAR:   c_clear <= c_clear + 16'd1;
                    ST_LOADCHK, ST_LOAD, ST_LOAD1, ST_LOAD2, ST_LOAD3,
                    ST_LOAD4, ST_SETUP:
                                c_scan  <= c_scan  + 16'd1;
                    ST_MAPWAIT: c_mapw  <= c_mapw  + 16'd1;
                    ST_PIX:     c_pix   <= c_pix   + 16'd1;
                    default:    c_loop  <= c_loop  + 16'd1;
                endcase
                if (state == ST_ZOOM && zoom_row_hit) c_chunks <= c_chunks + 16'd1;
                if (state == ST_PIX && px_i >= 5'd16 && !chunk_wrote)
                    c_blank <= c_blank + 16'd1;
                if (state == ST_PIX && !(gfx_ack || pre_row_valid || px_i != 5'd0))
                    c_gfxstall <= c_gfxstall + 16'd1;
                if (state == ST_ZOOM && zoom_row_hit && pg_valid &&
                    pg_k == k_r && pg_j == j_r && pg_spr == spr_i)
                    c_pfhit <= c_pfhit + 16'd1;
                if (state == ST_ZOOM && zoom_row_hit && pg_valid)
                    c_pgready <= c_pgready + 16'd1;
                if (state == ST_ZOOM && zoom_row_hit && pg_valid) begin
                    if (pg_k   != k_r)   c_pgk_bad <= c_pgk_bad + 16'd1;
                    if (pg_j   != j_r)   c_pgj_bad <= c_pgj_bad + 16'd1;
                    if (pg_spr != spr_i) c_pgs_bad <= c_pgs_bad + 16'd1;
                    // Latch the FIRST disagreement of the line only, so the
                    // sample belongs to one coherent moment rather than being
                    // overwritten by the last chunk on the line.
                    if (!d_have && !(pg_k == k_r && pg_j == j_r &&
                                     pg_spr == spr_i)) begin
                        d_have <= 1'b1;
                        d_pgk  <= pg_k;   d_kr   <= k_r;
                        d_pgj  <= pg_j;   d_jr   <= j_r;
                        d_pgs  <= pg_spr; d_spri <= spr_i;
                    end
                end
                // Is the spritemap private buffer actually being HIT? If it
                // is not, the module is still queueing at the shared chip on
                // every chunk and nothing has been gained.
                // COUNT EVENTS, NOT CLOCKS. The first version incremented
                // every cycle spent in ST_MAPWAIT: a hit leaves in 1 clock and
                // scored 1, a miss waited ~10 and scored 10, so the miss count
                // was inflated ~10x and the "47% hit rate" was meaningless.
                // Same class of error as counting request edges for bandwidth.

                // Both the map CONSUMPTION and the gfx PREFETCH gate on the
                // same tag compare. Neither ever matches. Dump what the
                // prefetch is actually holding when a chunk asks for it.
                if (state == ST_MAPWAIT && prev_state != ST_MAPWAIT &&
                    pfdbg_n < 14) begin
                    pfdbg_n <= pfdbg_n + 8'd1;
                    $display("PFTAG want k=%0d j=%0d spr=%0d | pf_valid=%b pf_busy=%b have k=%0d j=%0d spr=%0d",
                             k_r, j_r, spr_i, pf_valid, pf_busy,
                             pf_k, pf_j, pf_spr);
                end
                if (state == ST_ZOOM && zoom_row_hit && pgdbg_n < 20) begin
                    pgdbg_n <= pgdbg_n + 8'd1;
                    $display("PGZ k=%0d spr=%0d | pg_valid=%b pg_busy=%b pg_k=%0d pg_spr=%0d | pf_valid=%b pf_busy=%b",
                             k_r, spr_i, pg_valid, pg_busy, pg_k, pg_spr, pf_valid, pf_busy);
                end
                if (state == ST_PIX && GFX_PREFETCH && !pg_busy && !pg_valid &&
                    pf_valid && (pre_row_valid || px_i != 5'd0) &&
                    pf_k == (k_r + 3'd1) && pf_j == j_r && pf_spr == spr_i)
                    c_pgissue <= c_pgissue + 16'd1;
            end else begin
                if (blk_clk > w_blk) begin
                    w_blk    <= blk_clk;  w_clear <= c_clear;  w_scan <= c_scan;
                    w_loop   <= c_loop;   w_mapw  <= c_mapw;   w_pix  <= c_pix;
                    w_chunks <= c_chunks; w_blank <= c_blank;
                    w_gfxstall <= c_gfxstall; w_pfhit <= c_pfhit;
                    w_pgissue <= c_pgissue; w_pgready <= c_pgready;
                    w_pgk_bad <= c_pgk_bad; w_pgj_bad <= c_pgj_bad;
                    w_pgs_bad <= c_pgs_bad;
                end
                c_clear <= 16'd0; c_scan <= 16'd0; c_loop <= 16'd0;
                c_mapw  <= 16'd0; c_pix  <= 16'd0; c_chunks <= 16'd0;
                c_blank <= 16'd0; c_gfxstall <= 16'd0; c_pfhit <= 16'd0;
                c_pgissue <= 16'd0; c_pgready <= 16'd0;
                c_pgk_bad <= 16'd0; c_pgj_bad <= 16'd0; c_pgs_bad <= 16'd0;
                d_have    <= 1'b0;
            end
`endif
            // chunks actually drawn, sampled per frame so it reads as a rate
            if (state == ST_ZOOM && zoom_row_hit) chunk_frame <= chunk_frame + 16'd1;
            // Spritemap said "no tile here". ST_MAPWAIT holds map_req until
            // map_ack, then leaves, so this fires once per chunk.
            if (state == ST_MAPWAIT && map_ack && map_data == 16'hFFFF)
                mapff_frame <= mapff_frame + 16'd1;
            // Chunk reached the end of its 16 pixels having written at least
            // one, from bank 0. ZERO_ROW_SKIP bails to ST_NEXTK before px_i
            // hits 16, so fully-transparent chunks are correctly not counted.
            if (state == ST_PIX && px_i >= 5'd16 && chunk_wrote && !gfx_bank)
                bank0_frame <= bank0_frame + 16'd1;
            if (vblank && !vblank_d) begin
                dbg_chunks  <= chunk_frame;
                chunk_frame <= 16'd0;
                dbg_mapff   <= mapff_frame;
                mapff_frame <= 16'd0;
                dbg_bank0   <= bank0_frame;
                bank0_frame <= 16'd0;
                dbg_race    <= race_frame;
                race_frame  <= 16'd0;
                dbg_wract   <= wract_frame;
                wract_frame <= 16'd0;
                dbg_coll_l  <= coll_frame;
                coll_frame  <= 16'd0;
                dbg_over    <= over_frame;
                over_frame  <= 16'd0;
                // spr_skip_count is incremented in the FSM block, so it CANNOT
                // be cleared here without giving it a second driver (the exact
                // fault that cost 26 Quartus errors before). Take a per-frame
                // delta off it instead -- read-only, single driver preserved.
                dbg_skip_l  <= spr_skip_count[15:0] - skip_prev;
                skip_prev   <= spr_skip_count[15:0];
                // BS IS NOW A PEAK-HOLD, NOT A PER-FRAME RATE (2026-08-27).
                // bazset reported the per-frame value was unreadable on a TV:
                // it changes 60x/second, so it can only be photographed as a
                // blur ("3 digits, going up fast, worst at the boss"). A
                // number that can only be read by freezing the game is a
                // useless instrument. Peak-hold keeps the WORST per-frame
                // count seen since power-on, so a single glance at any moment
                // answers "did the builder ever run out of time, and how badly"
                // without pausing, filming, or catching the right frame.
                // 0000 after a full play session == never ran out of time.
                bstop_prev  <= spr_bstop_count[15:0];
                if ((spr_bstop_count[15:0] - bstop_prev) > dbg_bstop)
                    dbg_bstop <= spr_bstop_count[15:0] - bstop_prev;
                dbg_ahead_l <= ahead_frame;
                ahead_frame <= 10'sd255;
            end
        end
    end

    // chunk k,j from index
    // floor(num / den) for den in [1,255], result clamped to [0,15].
    // Implemented as a threshold search -- the largest k with k*den <= num --
    // rather than a division. The `/ yspan` this replaces synthesised to a
    // combinational lpm_divide sitting directly between build_y and gfx_addr,
    // and that one path was the entire critical path of the design:
    // -31.275 ns slack against a 10.4 ns period at 96MHz (2026-08-20 fit).
    // Each k*den is a multiply by a small constant, i.e. shifts and adds, so
    // the comparison tree is a fraction of the divider's delay.
    function automatic [3:0] div16(input [12:0] num, input [7:0] den);
        logic [3:0] r;
        begin
            r = 4'd0;
            for (int unsigned k = 1; k < 16; k = k + 1)
                if ((k * {5'b0, den}) <= {4'b0, num}) r = 4'(k);
            div16 = r;
        end
    endfunction

    // xdiv is only ever 8, 4 or 2, so this is a shift. Written as an explicit
    // shift so the tool cannot emit an lpm_divide for a variable divisor.
    wire [12:0] pocket_xprod = 13'(k_r * zoomx1);
    wire [12:0] pocket_xprod_next = pocket_xprod + {5'b0,zoomx1};
    function automatic [12:0] shr_xdiv(input [12:0] v, input [3:0] xd);
        begin
            case (xd)
                4'd8:    shr_xdiv = v >> 3;
                4'd4:    shr_xdiv = v >> 2;
                default: shr_xdiv = v >> 1;
            endcase
        end
    endfunction

    function automatic void chunk_kj(
        input logic [5:0] idx, input logic [1:0] cls,
        output logic [2:0] k, output logic [2:0] j
    );
        case (cls)
            2'd0: begin j = idx[5:3]; k = idx[2:0]; end
            2'd1: begin j = idx[4:2]; k = {1'b0, idx[1:0]}; end
            default: begin j = idx[3:1]; k = {2'b0, idx[0]}; end
        endcase
    endfunction

    always_ff @(posedge clk) begin
        if (reset) begin
            state    <= ST_IDLE;
            pf_busy  <= 1'b0;
            pf_valid <= 1'b0;
            pg_busy  <= 1'b0;
            pg_valid <= 1'b0;
            spr_bstop_count <= 32'd0;
            spr_skip_count <= 32'd0;
            hblank_d <= 1'b0;
            next_build_y <= 9'd16;
            vblank_d <= 1'b1;
            build_slot <= 6'd0;
            map_req  <= 1'b0;
            gfx_req  <= 1'b0;
            ys_i <= 8'd0; ys_ph <= 1'b0;
            yscan_pending <= 1'b1;   // build the table before the first frame
            snap_busy_d   <= 1'b0;
`ifdef SPRITE_WRITE_PIPE
            lb_wr_pending   <= 1'b0;
            lb_wr_addr      <= 15'd0;
            lb_wr_use_we    <= 1'b0;
            lb_wr_use_val   <= 1'b0;
            lb_wr_pen_we    <= 1'b0;
            lb_wr_pen_val   <= 16'd0;
            lb_wr_pri_we    <= 1'b0;
            lb_wr_pri_val   <= 1'b0;
`endif
        end else begin
`ifdef SPRITE_WRITE_PIPE
            // Commit the previous cycle's single line-buffer write before
            // accepting this cycle's request. ST_CLEAR and ST_PIX never
            // issue writes concurrently, so one pending record is enough.
            if (lb_wr_pending) begin
                if (lb_wr_use_we)    begin if(!lb_wr_addr[8]) lb_use_lo[{lb_wr_addr[14:9],lb_wr_addr[7:0]}] <= lb_wr_use_val; else if(lb_wr_addr[7:6]==0) lb_use_hi[{lb_wr_addr[14:9],lb_wr_addr[5:0]}] <= lb_wr_use_val; end
                if (lb_wr_pen_we)    begin if(!lb_wr_addr[8]) lb_pen_lo[{lb_wr_addr[14:9],lb_wr_addr[7:0]}] <= lb_wr_pen_val; else if(lb_wr_addr[7:6]==0) lb_pen_hi[{lb_wr_addr[14:9],lb_wr_addr[5:0]}] <= lb_wr_pen_val; end
                if (lb_wr_pri_we)    begin if(!lb_wr_addr[8]) lb_pri_lo[{lb_wr_addr[14:9],lb_wr_addr[7:0]}] <= lb_wr_pri_val; else if(lb_wr_addr[7:6]==0) lb_pri_hi[{lb_wr_addr[14:9],lb_wr_addr[5:0]}] <= lb_wr_pri_val; end
            end
            lb_wr_pending <= 1'b0;
            lb_wr_use_we <= 1'b0;
            lb_wr_pen_we <= 1'b0;
            lb_wr_pri_we <= 1'b0;
`endif
            hblank_d <= hblank;
            vblank_d <= vblank;
            // The snapshot has just landed, so the shadow is stable for this
            // whole frame: rebuild the Y-range table from it exactly once.
            snap_busy_d <= snap_busy;
            if (snap_busy_d && !snap_busy) yscan_pending <= 1'b1;
            // Restart the line walk at the top of every frame; the vblank
            // interval then pre-fills the ring before line 16 is displayed.
            if (vblank && !vblank_d) begin
                next_build_y <= 9'd16;
            end
            map_req  <= 1'b0;
            gfx_req  <= 1'b0;

            // ---- GLOBAL SPRITEMAP PREFETCH HANDLER -----------------------
            // Must live OUTSIDE the case. Two reasons, both found the hard way:
            //  1. map_req is defaulted low every clock above, so a prefetch
            //     request asserted inside a state lasts exactly one cycle and
            //     is never acked. Hold it here while the fetch is in flight.
            //  2. the ack can land while the FSM is in ST_NEXTK or ST_POS,
            //     which cannot see it. Retiring the fetch only inside ST_PIX
            //     deadlocked ST_XCHK waiting for an ack that had already
            //     passed -- measured as builds 738 -> 48, bank0 2408 -> 0,
            //     min_ahead +1 -> -239 in the video-integration bench.
            // ---- PROBE A: data-return cycle (SIM ONLY) ------------------
            // Proved the MAP prefetch tags match perfectly and are consumed
            // in ST_XCHK (hits on columns 1,2,3; the only misses are column 0
            // where nothing could have been prefetched yet). The 0-hit problem
            // is the separate GFX prefetch, which is gated behind this one.
`ifndef SYNTHESIS
            if (MAP_PREFETCH && pf_busy && map_ack && pfdbg_n < 10) begin
                pfdbg_n <= pfdbg_n + 8'd1;
                $display("PF_RET #%0d | latched pf_k=%0d pf_j=%0d pf_spr=%0d | live k_r=%0d j_r=%0d spr_i=%0d | pf_valid=%b map_req=%b state=%0d",
                         pfdbg_n, pf_k, pf_j, pf_spr, k_r, j_r, spr_i,
                         pf_valid, map_req, state);
            end
`endif
            if (MAP_PREFETCH && pf_busy) begin
                map_req <= 1'b1;
                if (map_ack) begin
                    pf_code  <= map_data;
                    pf_valid <= 1'b1;
                    pf_busy  <= 1'b0;
                    map_req  <= 1'b0;
                end
            end
            // Same global-handler rule as the map prefetch: gfx_req is
            // defaulted low every clock above, and the ack can land in any
            // state.
            if (GFX_PREFETCH && pg_busy) begin
                gfx_req <= 1'b1;
                if (gfx_ack) begin
                    pg_data  <= gfx_data;
                    pg_valid <= 1'b1;
                    pg_busy  <= 1'b0;
                    gfx_req  <= 1'b0;
                end
            end

            // /VSTOP equivalent: out of line time -> stop this line, keep
            // whatever is already drawn. Deliberately does NOT fire during
            // ST_CLEAR: abandoning a half-finished clear would leave the slot
            // holding a mix of this frame and the last.
            if (((LINE_BUDGET_STOP && !dbg_sw_q[0] && blk_clk > LINE_BUDGET) ||
                 raster_caught) &&
                state != ST_IDLE && state != ST_CLEAR && state != ST_DONE) begin
                state       <= ST_DONE;
                spr_bstop_count <= spr_bstop_count + 32'd1;
                map_req     <= 1'b0;
                gfx_req     <= 1'b0;
                pf_busy     <= 1'b0;
                pf_valid    <= 1'b0;
                pg_busy     <= 1'b0;
                pg_valid    <= 1'b0;
            end

            // Registered read of the Y-range table, one entry ahead of the
            // scan so ST_LOADCHK can reject a sprite every clock.
            ytop_q <= ytop_t[spr_i[7:0]];
            hgt_q  <= hgt_t [spr_i[7:0]];

            case (state)
            ST_IDLE: begin
                // Hold off while the frame snapshot is being taken so the
                // whole frame -- vblank pre-fill included -- is built from
                // one consistent sprite state.
                if (snap_busy) begin
                    // idle
                end else if (yscan_pending) begin
                    // Snapshot done, table stale: rebuild it before building
                    // any line of this frame. 512 clk, once, in vblank.
                    ys_i  <= 8'd0;
                    ys_ph <= 1'b0;
                    state <= ST_YSCAN;
                end else if (next_build_y > 9'd255) begin
                    // Frame's visible lines all built; wait for the vblank
                    // reload below.
                // During vblank the display is not showing a visible line, so
                // build_ahead == 0 is harmless there -- and REQUIRED, because
                // the frame reload sets next_build_y = disp_y = 16, which
                // would otherwise trip the guard and skip line 16 on every
                // single frame (observed as skips=5 over 4 frames).
                end else if (build_ahead < (in_vblank_area ? 10'sd0 : 10'sd1)) begin
                    // Fell behind (or exactly caught up with) the raster.
                    //
                    // COLLISION GUARD (2026-08-26). This used to resync with
                    // `next_build_y <= disp_y`, which makes build_ahead == 0 --
                    // and build_slot == display_slot, because both are just
                    // (line-16) mod RING. The builder would then run ST_CLEAR
                    // over the exact slot the display was reading that very
                    // scanline, blanking the sprites on it, and any partial
                    // rebuild tore it. Measured on frame 2600: 639,091 such
                    // cycles. Resync to disp_y + 1 so the builder always owns
                    // a DIFFERENT slot from the display. Line disp_y itself is
                    // then shown stale rather than torn/blank, which is both
                    // less visible and recoverable on the next frame.
                    spr_skip_count <= spr_skip_count + 32'd1;
                    next_build_y <= disp_y + 9'd1;
                end else if (build_ahead <= $signed(10'(SPR_LOOKAHEAD))) begin
                    spr_build_count <= spr_build_count + 32'd1;
                    build_y <= next_build_y;
                    build_slot <= 6'((next_build_y - 9'd16) & 9'd63);
                    clear_x <= 9'd0;
                    spr_i <= 9'd0;
                    // FIX A (2026-08-27): clear BOTH prefetch slots at line
                    // start. They were never invalidated across a line
                    // boundary, so every chunk of the new line compared its
                    // tag against a leftover from the PREVIOUS line and
                    // always missed. Measured: tag_matched=0 of 497 chunks,
                    // with dumps like "want k=0 j=2 spr=129 | have k=1 j=1
                    // spr=131" -- holding data for a sprite index from the
                    // line before.
                    pf_busy  <= 1'b0; pf_valid <= 1'b0;
                    pg_busy  <= 1'b0; pg_valid <= 1'b0;
                    // EXPERIMENT 2026-08-25: the slot tag can never
                    // invalidate anything (lb_tag stores build_slot at an
                    // address whose high bits ARE build_slot), so lb_use was
                    // never cleared. Route through the real clear pass.
                    state   <= ST_CLEAR;
                end
            end

            ST_CLEAR: begin
                if (lb_owned) begin
`ifdef SPRITE_WRITE_PIPE
                    lb_wr_pending   <= 1'b1;
                    lb_wr_addr      <= {build_slot, clear_x};
                    lb_wr_use_we    <= 1'b1;
                    lb_wr_use_val   <= 1'b0;
                    lb_wr_pen_we    <= 1'b0;
                    lb_wr_pri_we    <= 1'b0;
`else
                    begin if(!clear_x[8]) lb_use_lo[{build_slot,clear_x[7:0]}] <= 1'b0; else if(clear_x[7:6]==0) lb_use_hi[{build_slot,clear_x[5:0]}] <= 1'b0; end
`endif
                end
                if (clear_x == 9'(H_VISIBLE-1)) begin
                    // SPRITE PRIORITY DIRECTION (measured 2026-08-25).
                    // We previously scanned 255 -> 0 on the strength of
                    // chasehq_draw_sprites_16x16's `for (offs = bytes/2-4;
                    // offs >= 0; offs -= 4)`, which reads as "entry 0 drawn
                    // last => entry 0 on top". Rendering frame 2000 proved
                    // that WRONG against MAME 0.289b's own output:
                    //   sprites 69 (shadow) and 70 (car) sit at the identical
                    //   x=96,y=186,zoom=128x128. Isolating each through this
                    //   very RTL and scoring both composites against MAME's
                    //   frame PNG over their 1500-px overlap gave
                    //     entry-0-on-top (shadow wins): 62.6%
                    //     entry-255-on-top (car wins):  95.7%
                    //   and MAME matched car-only pens on 1187/1500 overlap
                    //   pixels vs shadow-only on 0.
                    // So the HIGHER entry index is on top. Either the driver
                    // source in doc/mame (fetched from git master) differs
                    // from the 0.289b build that produced these PNGs, or the
                    // loop reads the other way round; the observed output is
                    // the ground truth and it is unambiguous. Scan 0 -> 255
                    // so the last writer -- the highest index -- ends on top.
                    // Do not "restore" the 255 -> 0 scan from the source read.
                    spr_i <= 9'd0;
`ifdef SPR_FAST_YSCAN
                    state <= ST_LOADCHK;
`else
                    state <= ST_CHKPRIME;
`endif
                end else
                    clear_x <= clear_x + 9'd1;
            end

            // One word per state; spr_ab presents word N here, spr_qb holds
            // it in the next state.
            // One clock for spr_act_q to catch up with spr_i.
            // Prime the table read pipeline: ytop_q/hgt_q are registered, so
            // one clock is spent making them correspond to spr_i before the
            // scan can test one sprite per clock. Paid once per ENTRY to the
            // scan (i.e. per drawn sprite), not per rejected sprite.
            ST_CHKPRIME: state <= ST_LOADCHK;

            // ONE-CLOCK reject. Same test ST_LOAD2 computes into yclip_q,
            // but against the per-frame table instead of re-deriving it from
            // sprite word 0 through ST_LOAD/ST_LOAD1/ST_LOAD2/ST_LOAD3.
            // ST_LOAD1..LOAD3 still run for anything that survives and still
            // have the final say, so this can only skip sprites that would
            // have been rejected anyway -- it cannot change what is drawn.
            ST_LOADCHK: begin
                if (($signed({4'b0, build_y}) <  ytop_q) ||
                    ($signed({4'b0, build_y}) >= ytop_q + $signed({5'b0, hgt_q}))) begin
                    if (spr_i == 9'd255) state <= ST_DONE;
                    else begin
                        spr_i <= spr_i + 9'd1;
`ifdef SPR_FAST_YSCAN
                        ytop_q <= fast_next_ytop;
                        hgt_q  <= fast_next_hgt;
                        state  <= ST_LOADCHK;
`else
                        state <= ST_CHKPRIME;
`endif   // one clock for the read to settle
                    end
                end else begin
                    state <= ST_LOAD;
                end
            end

            // Build the Y-range table once per frame, straight after the
            // sprite-RAM snapshot completes (so it reads a stable shadow that
            // the CPU cannot change underneath it). 2 clocks per sprite, 512
            // per frame -- against the ~1280 clk per LINE it removes.
            ST_YSCAN: begin
                if (!ys_ph) begin
                    ys_ph <= 1'b1;          // address is on spr_ab this clock
                end else begin
                    automatic logic signed [12:0] sy0_y, syadj_y;
                    automatic logic [7:0] h_y;
                    // With IC66 loaded, use the PCB's four-line minimum zoom
                    // window. Otherwise retain the legacy arithmetic for old
                    // simulation benches that do not stream the lookup ROM.
                    h_y = yzoom_loaded ? b52_y_height(spr_qb[15:9]) :
                                         ({1'b0, spr_qb[15:9]} + 8'd1);
                    sy0_y   = $signed({4'b0, spr_qb[8:0]});
                    syadj_y = sy0_y + Y_OFFS + 13'sd128
                              - $signed({5'b0, h_y});
                    if (syadj_y > 13'sd320) syadj_y = syadj_y - 13'sd512;
                    ytop_t[ys_i] <= syadj_y;
                    hgt_t [ys_i] <= h_y;
                    ys_ph <= 1'b0;
                    if (ys_i == 8'd255) begin
                        yscan_pending <= 1'b0;
                        state         <= ST_IDLE;
                    end else ys_i <= ys_i + 8'd1;
                end
            end

            ST_LOAD: begin
                if (!spr_act_q) begin
                    if (spr_i == 9'd255) state <= ST_DONE;
                    else begin
                        spr_i <= spr_i + 9'd1;
`ifdef SPR_FAST_YSCAN
                        ytop_q <= fast_next_ytop;
                        hgt_q  <= fast_next_hgt;
                        state  <= ST_LOADCHK;
`else
                        state <= ST_CHKPRIME;
`endif
                    end
                end else
                    state <= ST_LOAD1;
            end

            ST_LOAD1: begin
                // Early whole-sprite Y-clip, straight off word 0 (the only
                // word this needs), added 2026-08-21 after sim instrumentation
                // showed the FSM restarts from spr_i=255 on every hblank
                // (chasehq_sprites_tb-confirmed intended design, see header
                // comment) but a non-matching sprite previously still paid
                // the full 4-word LOAD *and* looped through up to 64 ST_CHUNK/
                // ST_ZOOM iterations (each doing its own per-chunk row check)
                // before giving up -- over 500k restarts/2B clocks, real
                // sprites (57 of 256 slots populated) almost never got
                // reached: CHUNK/ZOOM/PIX were hit essentially once total.
                // This mirrors the exact sy_r adjustment ST_SETUP already
                // performs (same Y_OFFS/zoomy math, computed 3 cycles
                // earlier since it only needs word 0) so an out-of-range
                // sprite skips straight back to ST_LOAD for the next entry
                // instead of reading 3 more words and running the chunk
                // loop for a sprite that can never draw on this scanline.
                automatic logic signed [12:0] sy0, sy_adj;
                automatic logic [7:0] h0;
                zoomy_r <= spr_qb[15:9];
                sy0      = $signed({4'b0, spr_qb[8:0]});
                h0       = yzoom_loaded ? b52_y_height(spr_qb[15:9]) :
                                          ({1'b0, spr_qb[15:9]} + 8'd1);
                sy_r    <= sy0;
                // MAME applies the >0x140 sign wrap AFTER adding y_offs and
                // (128 - zoomy), not before (taito_z_v.cpp:276-281):
                //     y += y_offs;  y += (128 - zoomy);
                //     if (y > 0x140) y -= 0x200;
                // Testing the RAW y first, as this did, gives a different
                // answer for any sprite whose raw y is <= 0x140 but whose
                // adjusted y is above it -- that sprite ends up 512 lines away
                // from where MAME puts it.
                sy_adj = sy0 + Y_OFFS + 13'sd128
                         - $signed({5'b0, h0});
                if (sy_adj > 13'sd320) sy_adj = sy_adj - 13'sd512;
                sy_adj_q <= sy_adj;
                h0_q     <= h0;
                state    <= ST_LOAD2;
            end

            ST_LOAD2: begin
                // Range compares only -- the arithmetic settled last clock.
                // SIGNEDNESS (fixed 2026-08-25). build_y is unsigned [8:0]
                // and {5'b0,h0_q} is an unsigned concatenation, so BOTH
                // comparisons were evaluated UNSIGNED -- which silently threw
                // away every sprite whose adjusted Y is negative. For frame
                // 2000's top cloud band (sprites 52-55, raw y=420 -> sy_adj
                // = -50) the 13-bit pattern for -50 reads as 8142 unsigned,
                // so `build_y < sy_adj_q` was TRUE on every scanline and the
                // whole band was clipped away on every line of every frame.
                // MAME clips against a SIGNED y (taito_z_v.cpp:280-281 makes
                // it signed precisely so sprites can start above the screen).
                // Force both sides signed.
                yclip_q <= ($signed({4'b0, build_y}) < sy_adj_q) ||
                           ($signed({4'b0, build_y}) >= sy_adj_q + $signed({5'b0, h0_q}));
                pri_r   <= spr_qb[15];
                color_r <= spr_qb[14:7];
                zoomx_r <= spr_qb[6:0];
                state   <= ST_LOAD3;
            end

            ST_LOAD3: begin
                if (yclip_q) begin
                    // Out of range on this scanline: abandon before word 3 and
                    // before the chunk loop, exactly as the original in-ST_LOAD1
                    // test did, just two clocks later.
                    if (spr_i == 9'd255) state <= ST_DONE;
                    else begin
                        spr_i <= spr_i + 9'd1;
`ifdef SPR_FAST_YSCAN
                        ytop_q <= fast_next_ytop;
                        hgt_q  <= fast_next_hgt;
                        state  <= ST_LOADCHK;
`else
                        state <= ST_CHKPRIME;
`endif
                    end
                end else begin
                    flipy_r <= spr_qb[15];
                    flipx_r <= spr_qb[14];
                    sx_r    <= $signed({4'b0, spr_qb[8:0]});
                    state   <= ST_LOAD4;
                end
            end

            ST_LOAD4: begin
                tilenum_r <= spr_qb[10:0];
                state     <= ST_SETUP;
            end

            ST_SETUP: begin
                automatic logic signed [12:0] sy_t;
                zoomx1 <= {1'b0, zoomx_r} + 8'd1;
                zoomy1 <= h0_q;
                // signed adjust + y_offs
                // 13-bit signed arithmetic, so subtracting 512 genuinely
                // produces a negative coordinate. In the old 9-bit unsigned
                // form this subtraction was a no-op (V-512 mod 512 == V).
                // x has no offset added before the wrap, y does -- see the
                // matching note in ST_LOAD1.
                if (sx_r > 13'sd320)
                    sx_r <= sx_r - 13'sd512;
                sy_t = sy_r + Y_OFFS + 13'sd128
                       - $signed({5'b0, h0_q});
                sy_r <= (sy_t > 13'sd320) ? (sy_t - 13'sd512) : sy_t;

                if (tilenum_r == 11'd0) begin
                    if (spr_i == 9'd255) state <= ST_DONE;
                    else begin
                        spr_i <= spr_i + 9'd1;
`ifdef SPR_FAST_YSCAN
                        ytop_q <= fast_next_ytop;
                        hgt_q  <= fast_next_hgt;
                        state  <= ST_LOADCHK;
`else
                        state <= ST_CHKPRIME;
`endif
                    end
                end else begin
                    if (zoomx_r >= 7'h40) begin
                        // zoomx+1 will have bit6 if zoomx >= 0x40
                        size_cls  <= 2'd0;
                        cols      <= 4'd8;
                        xdiv      <= 4'd8;
                        map_base  <= {tilenum_r, 6'b0};
                        use_bank1 <= 1'b0;
                        chunk_n   <= 7'd64;
                    end else if (zoomx_r >= 7'h20) begin
                        size_cls  <= 2'd1;
                        cols      <= 4'd4;
                        xdiv      <= 4'd4;
                        map_base  <= {2'b0, tilenum_r, 5'b0} + 18'h20000;
                        use_bank1 <= 1'b1;
                        chunk_n   <= 7'd32;
                    end else begin
                        size_cls  <= 2'd2;
                        cols      <= 4'd2;
                        xdiv      <= 4'd2;
                        map_base  <= {3'b0, tilenum_r, 4'b0} + 18'h30000;
                        use_bank1 <= 1'b1;
                        chunk_n   <= 7'd16;
                    end
                    // fix size using zoomx1 bits after they're registered â€” use zoomx_r+1
                    // Re-evaluate with +1:
                    // handled above approximately; refine:
                    chunk_i <= 7'd0;
                    j_scan  <= 3'd0;
                    rowacc  <= 11'd0;
                    state   <= ST_ROWFIND;
                end
            end

            // Advance to the next COLUMN of the one row that intersects
            // this scanline (see ST_ROWFIND). Replaces the old 64-chunk walk.
            ST_NEXTK: begin
                // cols is 4 bits and is 8 for the 128x128 class -- cols[2:0]
                // truncates that to 0, so this compare must be done at full
                // width or every sprite stops after its first column.
                if (({1'b0, k_r} + 4'd1) >= cols) begin
                    if (spr_i == 9'd255) state <= ST_DONE;
                    else begin
                        spr_i <= spr_i + 9'd1;
`ifdef SPR_FAST_YSCAN
                        ytop_q <= fast_next_ytop;
                        hgt_q  <= fast_next_hgt;
                        state  <= ST_LOADCHK;
`else
                        state <= ST_CHKPRIME;
`endif
                    end
                end else begin
                    k_r   <= k_r + 3'd1;
                    state <= ST_POS;
                end
            end

            // Chunk position. Depends only on k_r/j_r/zoom/sx/sy -- NOT on the
            // spritemap word -- which is what makes the early Y-clip below
            // possible.
            ST_POS: begin
                        // position of this chunk
                        //
                        // NOT restructured to share the k*(zoom+1) multiply
                        // between curx/zx (tried 2026-08-25, twice): Quartus
                        // already shares these two small 3x8 multiplies, and
                        // hand-CSEing them into one multiply plus extra adders
                        // made the zoomx_r->zx_r path WORSE both times
                        // (-0.125 baseline -> -0.963 with 13-bit temporaries,
                        // -> -0.787 with correctly narrowed 11-bit ones).
                        // Leave the MULTIPLY STRUCTURE alone -- but the "+1"
                        // in front of it is a different matter, see below.
                        //
                        // zoomx1, NOT (zoomx_r + 1). ------------------------
                        // Same defect the Y axis had, one axis over. Build
                        // 260827.09's critical path was
                        //   zoomx_r[3] -> Add54(+1) -> Mult0~8(DSP) ->
                        //                 Selector10 -> Add56 -> zx_r[11]
                        // at -0.102 ns, and Add54 -- just the "+1" -- cost
                        // 1.664 ns of it (0.285 IC + 0.965 + 0.414).
                        // zoomx_r is latched in ST_LOAD2; ST_SETUP registers
                        // zoomx1 = zoomx_r + 1 two states later; ST_POS runs
                        // after ST_SETUP. So zoomx1 is always this sprite's
                        // value, already settled. Like zoomy1 before it,
                        // zoomx1 was assigned and NEVER READ -- dead code
                        // holding exactly what this path kept rebuilding,
                        // three times over in one expression.
                        // Value-identical: the 13-bit casts already evaluated
                        // the old adds in 13-bit context (zoomx_r+7'd1 would
                        // otherwise wrap 127+1 -> 0 in 7 bits), and zoomx1 is
                        // 8 bits holding 1..128. Costs ZERO extra clocks.
                        curx_r <= sx_r +
                                  $signed(shr_xdiv(pocket_xprod, xdiv));
                        zx_r   <= $signed(shr_xdiv(pocket_xprod_next, xdiv)) -
                                  $signed(shr_xdiv(pocket_xprod, xdiv));
                        // cury_r / zy_r are NOT recomputed here any more --
                        // every column of a row shares them, and ST_ROWFIND
                        // has already latched them and proven the row lands on
                        // this scanline. One state later the X span is known
                        // and can be rejected before any SDRAM traffic.
                        state   <= ST_XCHK;
            end

            // Early X-clip, added 2026-08-26. The Y axis already had one
            // (ST_ROWFIND); the X axis had none, so a column whose drawn span
            // lies entirely off-screen still paid a spritemap round trip, a
            // gfx round trip and 16 pixel clocks -- about 81 clk -- to write
            // nothing. MEASURED on capture frame 3800 over 3 frames:
            //     chunks=37422  offscreen_x=6675 (17.8%)  blank=22719 (60.7%)
            // and the per-line cost log showed the problem is BURSTS, not
            // throughput (60.3% frame utilisation, but a 20-line run needing
            // 36.7 scanlines of credit against SPR_LOOKAHEAD=48), so removing
            // work from exactly the heavy lines is the right lever.
            //
            // Costs one extra clock for a column that DOES draw, which is far
            // cheaper than the round trips it saves on one that does not.
            // Cannot change the rendered output: ST_PIX writes only where
            // dx >= 0 && dx < H_VISIBLE, so a span missing that range writes
            // nothing either way.
            ST_XCHK: begin
                // curx grows monotonically with k regardless of flipx (flipx
                // reorders which TILE is fetched, via px = cols-1-k in the
                // map_addr comb block, not where the column lands), so once a
                // column starts past the right edge every later one does too
                // and the whole sprite is finished for this scanline.
                if (EARLY_XCLIP && !dbg_sw_q[2] && chunk_x0 >= $signed(14'(H_VISIBLE))) begin
                    if (spr_i == 9'd255) state <= ST_DONE;
                    else begin
                        spr_i <= spr_i + 9'd1;
`ifdef SPR_FAST_YSCAN
                        ytop_q <= fast_next_ytop;
                        hgt_q  <= fast_next_hgt;
                        state  <= ST_LOADCHK;
`else
                        state <= ST_CHKPRIME;
`endif
                    end
                end else if (EARLY_XCLIP && !dbg_sw_q[2] && chunk_x1 <= 14'sd0) begin
                    // Entirely left of the screen; later columns may still land.
                    state <= ST_NEXTK;
                end else if (MAP_PREFETCH && pf_busy) begin
                    // Prefetch still in flight -- hold. The global handler
                    // above retires it and sets pf_valid, and the branch below
                    // picks it up on the next clock.
                    state <= ST_XCHK;
                end else if (MAP_PREFETCH && pf_valid &&
                             pf_k == k_r && pf_j == j_r && pf_spr == spr_i) begin
`ifndef SYNTHESIS
                    if (pxdbg_n < 10) begin
                        pxdbg_n <= pxdbg_n + 8'd1;
                        $display("XCHK HIT  k_r=%0d j_r=%0d spr_i=%0d", k_r, j_r, spr_i);
                    end
`endif
                    // Already have it -- skip the whole ST_MAPWAIT round trip.
                    pf_valid <= 1'b0;
                    code_r   <= pf_code;
                    state    <= (pf_code == 16'hFFFF) ? ST_NEXTK : ST_ZOOM;
                end else begin
`ifndef SYNTHESIS
                    if (pxdbg_n < 10) begin
                        pxdbg_n <= pxdbg_n + 8'd1;
                        $display("XCHK MISS live k_r=%0d j_r=%0d spr_i=%0d | pf_valid=%b pf_busy=%b held pf_k=%0d pf_j=%0d pf_spr=%0d",
                                 k_r, j_r, spr_i, pf_valid, pf_busy,
                                 pf_k, pf_j, pf_spr);
                    end
`endif
                    pf_valid <= 1'b0;      // stale (a column was clipped away)
                    map_req  <= 1'b1;
                    state    <= ST_MAPWAIT;
                end
            end

            // Early Y-clip, added 2026-08-25. Previously EVERY chunk paid a
            // full spritemap SDRAM round trip before ST_ZOOM discovered the
            // chunk wasn't on this scanline. A 128x128-class sprite has 64
            // chunks in an 8x8 grid but at most ONE ROW of 8 can intersect a
            // given scanline, so ~87% of those fetches were pure waste -- and
            // through the shared port-3 mux each one costs real latency.
            //
            // Measured in sim/tb_chasehq_video_integration.sv (the first bench
            // to run the video path against the real SDRAM controller, real
            // burst mux and real adapters): the sprite line build took 16080
            // clk_sys against a 6101-clock scanline budget, i.e. 2.6x over, so
            // only every 2nd-3rd line finished. That is the horizontal-line
            // corruption seen on hardware.
            //
            // The map word is only ever consumed as code_r for a chunk that
            // draws, so skipping the fetch for a clipped chunk cannot change
            // the rendered output.
            // Find the ONE chunk row that intersects this scanline, then
            // hand off to the per-column walk. Costs at most 8 clocks per
            // sprite, replacing 64 x 3 clocks of iterate-and-clip.
            ST_ROWFIND: begin
                // SERIAL row walk -- restored 2026-08-27 after the one-clock
                // parallel version FAILED bit-exactness.
                //
                // The parallel form built rt[j]=(j*zoomy1)>>3 for j=0..8 and
                // picked the lowest matching j in a single clock. It looked
                // right and it was faster (worst line 8127 -> 7713) but it
                // LOST OUTPUT: spr_opaque 48021 -> 47727, drawn 19668 -> 17366.
                // Sign-extending cj correctly ($signed(cj), not
                // $signed({1'b0,cj})) changed NOTHING -- byte-identical bad
                // numbers -- so the divergence is elsewhere in the
                // reformulation, not in that extension. Do NOT simply
                // re-apply it with the sign fix; it is still wrong.
                // Unresolved candidates if anyone retries: rowacc is an
                // 11-bit ACCUMULATOR and (j*zoomy1) is not necessarily the
                // same value once it wraps, and zoomy1 is only valid from
                // ST_SETUP onward while rt[] is rebuilt every clock.
                if (yzoom_loaded) begin
                    // Literal Chase H.Q. IC66 lookup. yzoom_q is the complete
                    // 7-bit source row selected by {VZ,VC}; splitting it at
                    // bit 4 directly gives the 16x16 map row and in-tile row.
                    // Keep the normal-direction row here. The existing map
                    // address and ST_ZOOM flip logic mirror chunk + in-tile
                    // row separately, together producing 127-source_y exactly.
                    j_r            <= yzoom_q[6:4];
                    yzoom_srcrow_r <= yzoom_q[3:0];
                    cury_r         <= $signed({4'b0, build_y});
                    zy_r           <= 13'sd1;
                    k_r            <= 3'd0;
                    state          <= ST_POS;
                end else begin
                    // Legacy arithmetic retained only as a safe fallback for
                    // simulation/old MRA streams that did not load B52-50.
                    automatic logic [7:0] ys_e;
                    automatic logic signed [13:0] row_off_e;
                    ys_e      = (zyv_w <= 0) ? 8'd1 : zyv_w[7:0];
                    row_off_e = $signed({5'b0, build_y}) - $signed(cury_w);
                    if (row_off_e >= 0 && row_off_e < $signed({6'b0, ys_e})) begin
                        j_r    <= j_scan;
                        cury_r <= cury_w;
                        zy_r   <= zyv_w;
                        k_r    <= 3'd0;
                        state  <= ST_POS;
                    end else if (j_scan == 3'd7) begin
                        if (spr_i == 9'd255) state <= ST_DONE;
                        else begin
                            spr_i <= spr_i + 9'd1;
`ifdef SPR_FAST_YSCAN
                            ytop_q <= fast_next_ytop;
                            hgt_q  <= fast_next_hgt;
                            state  <= ST_LOADCHK;
`else
                            state <= ST_CHKPRIME;
`endif
                        end
                    end else begin
                        j_scan <= j_scan + 3'd1;
                        rowacc <= rowacc + zy8_w;
                    end
                end
            end

            ST_MAPWAIT: begin
                map_req <= 1'b1;
                if (map_ack) begin
                    code_r  <= map_data;
                    map_req <= 1'b0;

                    if (map_data == 16'hFFFF) begin
                        state   <= ST_NEXTK;
                    end else begin
                        state  <= ST_ZOOM;
                    end
                end
            end

            ST_ZOOM: begin
                // A fixed scanline (build_y) can match at most one output
                // row of this chunk, so compute that row directly instead of
                // enumerating oy=0..yspan-1 one clock at a time (was costing
                // up to ~8 wasted cycles per non-matching chunk -- the
                // dominant cost across 256 sprites x up to 64 chunks each).
                logic signed [13:0] row_off;
                logic [3:0] srow;
                xspan = (zx_r <= 0) ? 8'd1 : zx_r[7:0];
                yspan = (zy_r <= 0) ? 8'd1 : zy_r[7:0];
                // Same signedness fix as ST_YCHK / ST_LOAD2.
                row_off = $signed({5'b0, build_y}) - $signed(cury_r);
                if (row_off >= 0 && row_off < $signed({6'b0, yspan})) begin
                    oy       <= row_off[7:0];
                    // One shared threshold search replaces two combinational
                    // lpm_divides that formed the whole critical path.
                    // FLIPY (2026-08-26). flipx was applied in TWO places --
                    // the chunk order (px) and the pixel select (px_sel) --
                    // but flipy was only ever applied to the chunk order (py).
                    // Nothing mirrored the rows INSIDE the 16x16 tile, so a
                    // vertically-flipped sprite came out chunk-mirrored but
                    // pixel-unmirrored. MAME hands flipy to prio_zoom_transpen,
                    // which mirrors the tile itself (taito_z_v.cpp:325).
                    // Measured impact today: flipy is set on 0 of 4732 live
                    // sprite entries across all 149 MAME attract captures, so
                    // this CANNOT change current output -- it is a latent
                    // correctness fix, not a candidate for the vanishing car.
                    // Same comparison as div16(), but against products that
                    // were built one clock ago -- see the dmul note above.
                    if (yzoom_loaded) begin
                        // IC66 already resolved the full 128-line scale phase.
                        // Use its low nibble directly instead of re-scaling
                        // each 16-line chunk independently (the source of the
                        // MAME/old-RTL Y-phase mismatch).
                        srow = yzoom_srcrow_r;
                    end else begin
                        srow = 4'd0;
                        for (int unsigned k = 1; k < 16; k = k + 1)
                            if ({1'b0, dmul[k]} <= 13'(row_off <<< 4)) srow = 4'(k);
                    end
                    if (flipy_r) srow = 4'd15 - srow;
                    src_row  <= srow;
                    gfx_bank <= use_bank1;
                    // MAP PREFETCH MOVED EARLIER (2026-08-27, experiment).
                    // The gfx prefetch cannot start until the NEXT column's
                    // map word is in hand, and that request was only being
                    // issued at the top of ST_PIX(k) -- so the gfx fetch began
                    // ~10 clk into a ~16 clk chunk and landed ~5 clk too late,
                    // which is exactly the one-column-late failure above.
                    // ST_XCHK(k) has already consumed column k's map word, so
                    // the map port is free from ST_ZOOM(k) onward. Requesting
                    // here buys the chain a few clocks of head start. The
                    // identical block in ST_PIX stays as the fallback -- its
                    // !pf_busy && !pf_valid guard makes it a no-op once this
                    // one has fired.
                    if (MAP_PREFETCH && !pf_busy && !pf_valid &&
                        (({1'b0, k_r} + 4'd1) < cols)) begin
                        pf_busy <= 1'b1;
                        pf_k    <= k_r + 3'd1;
                        pf_j    <= j_r;
                        pf_spr  <= spr_i;
                        map_req <= 1'b1;
                    end
                    if (GFX_PREFETCH && pg_valid &&
                        pg_k == k_r && pg_j == j_r && pg_spr == spr_i) begin
                        // Row already fetched during the previous chunk.
                        row_data      <= pg_data;
                        pre_row_valid <= 1'b1;
                        pg_valid      <= 1'b0;
                        gfx_req       <= 1'b0;
                        state         <= ST_PIX;
                    end else if (GFX_PREFETCH && pg_busy &&
                                 pg_k == k_r && pg_j == j_r &&
                                 pg_spr == spr_i) begin
                        // HOLD for an in-flight prefetch belonging to THIS
                        // column. REQUIRED -- do not "simplify" this away.
                        // Removing it (tried 2026-08-27) while keeping the
                        // early map prefetch was catastrophic:
                        //     bstop 0 -> 28 line aborts
                        //     gfx_stall 1600 -> 28107
                        //     worst line 8244 -> 30003 (runaway ceiling)
                        // The two are a MATCHED PAIR: issuing the map early
                        // means a prefetch is in flight for most chunks, and
                        // without this hold every one of them collides with
                        // the duplicate fetch ST_ZOOM2 issues, and the engine
                        // thrashes the SDRAM instead of using data it already
                        // asked for. See the one-column-late note above for
                        // why the prefetch exists at all.
                        state         <= ST_ZOOM;
                    end else begin
                        pg_valid      <= 1'b0;   // stale tag
                        pre_row_valid <= 1'b0;
                        // Issue the fetch one state later, from the REGISTERED
                        // src_row. Build .13 failed at -0.609 ns with 172 paths
                        // of the form zy_r -> gfx_addr: div16() -> srow ->
                        // flipy negate -> gfx_addr was all combinational in
                        // this state, and the prefetch mux tipped it over.
                        // Costs 1 clk per drawn chunk (~148 on the worst line)
                        // against the ~820 clk the prefetch saves.
                        state         <= ST_ZOOM2;
                    end
                    px_i     <= 5'd0;
                    dxacc    <= 9'd0;
                    chunk_wrote <= 1'b0;
                end else begin
                    state   <= ST_NEXTK;
                end
            end

            ST_ZOOM2: begin
                gfx_addr <= {code_r[13:0], src_row};
                gfx_req  <= 1'b1;
                state    <= ST_PIX;
            end

            ST_PIX: begin
                gfx_req <= 1'b1;
                // --- spritemap prefetch for the NEXT column ---------------
                // Started once this chunk is actually drawing (px_i != 0, so
                // the gfx round trip has already returned) and only when a
                // next column exists in this row. Mirrors the real board,
                // where the address generator runs concurrently with the
                // shift registers.
                if (MAP_PREFETCH) begin
                    if (!pf_busy && !pf_valid &&
                                 (({1'b0, k_r} + 4'd1) < cols)) begin
                        pf_busy <= 1'b1;
                        pf_k    <= k_r + 3'd1;
                        pf_j    <= j_r;
                        pf_spr  <= spr_i;
                        map_req <= 1'b1;
                    end
                end
                // --- gfx prefetch for the NEXT column ---------------------
                // Only once THIS chunk's row is in hand (px_i != 0 or the row
                // came from the prefetch), so the two never contend for the
                // gfx port, and only once the next column's map word has
                // landed.
                if (GFX_PREFETCH && !pg_busy && !pg_valid && pf_valid &&
                    (pre_row_valid || px_i != 5'd0) &&
                    pf_k == (k_r + 3'd1) && pf_j == j_r && pf_spr == spr_i) begin
                    pg_busy  <= 1'b1;
                    pg_k     <= pf_k;
                    pg_j     <= j_r;
                    pg_spr   <= spr_i;
                    gfx_addr <= {pf_code[13:0], src_row};
                    gfx_req  <= 1'b1;
                end
                // Fully transparent tile row: skip the 16 pixel clocks.
                // 4bpp planar, so a pen is zero exactly when all four of its
                // plane bits are zero; if the whole 64-bit row word is zero
                // then every one of the 16 pens is 0 and ST_PIX's own
                // `pix4 != 4'd0` guard would reject all 16 anyway. Provably
                // cannot change output, verified by the same EARLY_XCLIP-style
                // A/B on video_penidx.csv.
                //
                // Worth doing because it is the dominant remaining waste: after
                // the early X-clip, capture frame 3800 still showed
                //     chunks=30747  blank=16044 (52%)
                // i.e. half of all surviving chunks fetch a row and draw
                // nothing.
                if ((gfx_ack || pre_row_valid) && px_i == 0 && ZERO_ROW_SKIP && !dbg_sw_q[2] &&
                    current_row_blank) begin
                    if (!pg_busy) gfx_req <= 1'b0;
                    state   <= ST_NEXTK;
                end else if (gfx_ack || pre_row_valid || px_i != 0) begin
                    if (px_i == 0 && !pre_row_valid)
                        row_data <= gfx_data;
                    if (!pg_busy) gfx_req <= 1'b0;

                    if (px_i < 16) begin
                        logic [3:0] pix4;
                        logic signed [12:0] dx;
                        logic [8:0] pxo;
                        // Chase HQ sprites are PLANAR, not packed. From
                        // taito_z.cpp tile16x16_layout: plane offsets
                        // STEP4(0,16), x offsets STEP16(0,1), row stride
                        // 16*4 = 64 bits. So one 64-bit row word holds four
                        // 16-bit bitplanes end to end, NOT sixteen packed
                        // nibbles. MAME bit index b maps to row_data[63-b],
                        // and planenum 0 supplies the MSB of the pen, so
                        // pixel x = {bit(x), bit(16+x), bit(32+x), bit(48+x)}.
                        // Both old branches assumed a packed-nibble layout
                        // and produced garbage pens against the real ROM.
                        // gfx_data is new on the acknowledgement cycle while
                        // row_data still contains the previous row.
                        pix4 = current_pen;
                        dx = curx_r + $signed({4'b0, dxacc[8:4]});
                            if (current_pen_nonzero && dx >= 0 && dx < H_VISIBLE) begin
                            pxo = dx[8:0];
                            // Sprites are scanned LOW->HIGH (see ST_CLEAR);
                            // simple overwrite therefore leaves the
                            // HIGHEST-numbered covering sprite on top, which
                            // is what MAME 0.289b's output actually shows.
                            //
                            // That read was the last asynchronous RAM access
                            // in the design (Quartus: "lb_use is uninferred
                            // due to asynchronous read logic") AND the
                            // critical path: px_i -> multiply -> dx -> BRAM
                            // address -> data -> compare -> write enable, all
                            // in one cycle (-4.048ns at 96MHz, 2026-08-20).
                            chunk_wrote <= 1'b1;
                            if (lb_owned) begin
`ifdef SPRITE_WRITE_PIPE
                                lb_wr_pending   <= 1'b1;
                                lb_wr_addr      <= {build_slot, pxo};
                                lb_wr_use_we    <= 1'b1;
                                lb_wr_use_val   <= 1'b1;
                                lb_wr_pen_we    <= 1'b1;
                                lb_wr_pen_val   <= {4'b0, color_r, pix4};
                                lb_wr_pri_we    <= 1'b1;
                                lb_wr_pri_val   <= pri_r;
`else
                                begin if(!pxo[8]) lb_use_lo[{build_slot,pxo[7:0]}] <= 1'b1; else if(pxo[7:6]==0) lb_use_hi[{build_slot,pxo[5:0]}] <= 1'b1; end
                                begin if(!pxo[8]) lb_pen_lo[{build_slot,pxo[7:0]}] <= {4'b0, color_r, pix4}; else if(pxo[7:6]==0) lb_pen_hi[{build_slot,pxo[5:0]}] <= {4'b0, color_r, pix4}; end
                                begin if(!pxo[8]) lb_pri_lo[{build_slot,pxo[7:0]}] <= pri_r; else if(pxo[7:6]==0) lb_pri_hi[{build_slot,pxo[5:0]}] <= pri_r; end
`endif
                            end
                            // MAME uses primasks[priority] = {0xf0,0xfc}:
                            // bit 0 is always-on-top, bit 1 is under road/text.
                            // The mixer consumes that same polarity directly.
                            // Priority is written atomically with use/pen/owner
                            // inside lb_owned above. Writing it outside that
                            // guard can mutate a stale pixel when ownership
                            // rejects the current sprite.
                        end
                        px_i  <= px_i + 5'd1;
                        dxacc <= dxacc + {1'b0, xspan};
                    end else begin
                        // Exactly one output row of this chunk can ever
                        // match build_y (see ST_ZOOM) -- once it's drawn,
                        // this chunk is done for this scanline.
                        state   <= ST_NEXTK;
                    end
                end
            end

            ST_DONE: begin
                next_build_y <= next_build_y + 9'd1;
                state        <= ST_IDLE;
            end

            default: state <= ST_IDLE;
            endcase
        end
    end

    // spritemap address
    //
    // REVERTED 2026-08-27: a 4-word (64-bit) burst + private cache was tried
    // here, mirroring the road fix. It did NOT pay off and is not worth the
    // risk. One-line cache: 56% hit rate and bus occupancy got WORSE
    // (51.2M -> 53.6M busy cycles vs the road fix alone). Two-line cache:
    // worse again AND it changed the output (sprite pixels 48021 -> 47121,
    // worst line 9640 -> 30003), i.e. a correctness regression.
    //
    // WHY it does not work like the road did: the road walks one word every
    // 8 pixels straight across a 320-pixel line -- long, uninterrupted, and
    // strictly sequential, so a 4-word burst is always fully consumed. The
    // spritemap walks only `cols` entries per sprite row (8 at most, often 4
    // or 2) and then jumps to a different map_base for the next sprite, so
    // bursts are short-lived and the base changes constantly. On top of that
    // ST_MAPWAIT and the prefetch are two consumers wanting different groups
    // at the same time. Do NOT retry this without solving that first.
    always_comb begin
        logic [2:0] px, py, k_eff;
        // k_r / j_r are the authoritative chunk coordinates (set by
        // ST_ROWFIND / ST_NEXTK). While a prefetch is in flight the address
        // bus belongs to the NEXT column, not the one being drawn.
        k_eff = (MAP_PREFETCH && pf_busy) ? pf_k : k_r;
        px = flipx_r ? 3'(cols - 4'd1 - 4'(k_eff)) : k_eff;
        py = flipy_r ? (3'd7 - j_r) : j_r;
        case (size_cls)
            2'd0: map_addr = map_base + 18'({py, px});
            2'd1: map_addr = map_base + 18'({py, px[1:0]});
            default: map_addr = map_base + 18'({py, px[0]});
        endcase
    end

    // Registered line-buffer read (see the declaration note above). hcnt is
    // stable for PIX_DIV clk_sys cycles and the mixer samples at
    // video_ce_pix, so the one-clock latency settles well before use.
    always_ff @(posedge clk) begin
        if (reset) display_slot <= 6'd0;
        else display_slot <= (vcnt >= 9'd16) ? 6'((vcnt - 9'd16) & 9'd63) : 6'd0;
        lb_hi_q <= hcnt[8];
        lb_read_valid_q <= !reset && hcnt < 9'd320;
        lb_pen_lo_q <= lb_pen_lo[{display_slot,hcnt[7:0]}];
        lb_pen_hi_q <= lb_pen_hi[{display_slot,hcnt[5:0]}];
        lb_pri_lo_q <= lb_pri_lo[{display_slot,hcnt[7:0]}];
        lb_pri_hi_q <= lb_pri_hi[{display_slot,hcnt[5:0]}];
        lb_use_lo_q <= lb_use_lo[{display_slot,hcnt[7:0]}];
        lb_use_hi_q <= lb_use_hi[{display_slot,hcnt[5:0]}];
    end
    assign lb_pen_q = !lb_read_valid_q ? '0 : lb_hi_q ? lb_pen_hi_q : lb_pen_lo_q;
    assign lb_pri_q = !lb_read_valid_q ? '0 : lb_hi_q ? lb_pri_hi_q : lb_pri_lo_q;
    assign lb_use_q = !lb_read_valid_q ? '0 : lb_hi_q ? lb_use_hi_q : lb_use_lo_q;

    always_comb begin
        if (!hblank && hcnt < 9'(H_VISIBLE)) begin
            pix_opaque = lb_use_q;
            pix_pen    = lb_pen_q;
            pix_pri    = lb_pri_q;
            pix_target = 1'b0;
            pix_owner  = 8'hff;
        end else begin
            pix_opaque = 1'b0;
            pix_pen    = 16'd0;
            pix_pri    = 1'b0;
            pix_target = 1'b0;
            pix_owner  = 8'hff;
        end
    end

    assign dbg_sat_stall = dbg_stall;
    assign dbg_sat_wline = dbg_wline;
    assign dbg_sat_chunk = dbg_chunkpk;
    assign dbg_sat_map   = dbg_mappk;
    assign dbg_sat_pfhit = dbg_pfhit;

    // Pocket release: no MiSTer flight recorder or diagnostic upload.
    assign trace_busy = 1'b0;
    assign trace_done = 1'b0;
    assign ioctl_din = 8'd0;
    assign ioctl_upload_req = 1'b0;
endmodule
