// =============================================================================
// chasehq_video_mixer.sv
// Combines TC0100SCN (BG0/BG1/FG0), TC0150ROD (road), and the zoomed-sprite
// engine into one final palette index per pixel, per the real paint order
// and priority-mask logic in taito_z_v.cpp's screen_update_chasehq (first
// cut -- see codex_changes.md 2026-08-19 for the source citations this is
// derived from, and the specific parts still flagged uncertain below).
// =============================================================================
//
// Real draw order (screen_update_chasehq, taito_z_v.cpp):
//   1. bitmap.fill(0)                                    -- background/black
//   2. bottom BG layer, OPAQUE, priority bit 0 (no-op: value 0 sets nothing)
//   3. top BG layer, transparent (pen 0 skipped), priority bit 1
//   4. road, tc0150rod->draw(..., 1, 2)                   -- priority bit 2
//   5. FG0/text layer, transparent, priority bit 4
//   6. sprites, masked by primasks[pri_bit] = {0xf0, 0xfc} against the
//      accumulated priority bitmap from steps 2-5.
//
// primasks[0]=0xf0 (bits 4-7) never overlaps bits {1,2,4} set above, so
// priority-bit-0 sprites always draw on top of every layer -- true
// "always on top". primasks[1]=0xfc (bits 2-7) overlaps bits 2 (road) and 4
// (text) but not bit 1 (top BG), so priority-bit-1 sprites draw over both
// BG layers but get occluded by the road and text layers. This matches the
// doc's own uncertain note ("priority - under and over the road").
//
// STILL UNVERIFIED / first-cut assumptions, flagged rather than silently
// assumed correct:
//   - Which BG layer is "bottom" (drawn opaque) vs "top" is taken directly
//     from tc0100scn.sv's pri_swap bit, matching bottomlayer()'s intent, but
//     the exact swap polarity hasn't been cross-checked against a real trace.
//   - The road is treated as drawing unconditionally over both BG layers
//     wherever it's opaque (no priority-bitmap gating on the way in) --
//     tc0150rod->draw()'s own primask arguments (1, 2) govern whether IT
//     paints over what's already there, which isn't replicated here since
//     tc0150rod.sv doesn't yet expose a priority-bitmap-aware skip path.
// =============================================================================

`timescale 1ns / 1ps

module chasehq_video_mixer (
    input  logic [15:0] bg0_pen,
    input  logic         bg0_opaque,
    input  logic [15:0] bg1_pen,
    input  logic         bg1_opaque,
    input  logic [9:0]  fg0_pen,
    input  logic         fg0_opaque,
    input  logic         pri_swap,
    input  logic         bg0_disable,
    input  logic         bg1_disable,
    input  logic         fg0_disable,

    input  logic [15:0] road_pen,
    input  logic [2:0]  road_pri,
    input  logic         road_opaque,

    input  logic [15:0] spr_pen,
    input  logic         spr_pri,      // 0 = always-on-top, 1 = under road/text
    input  logic         spr_opaque,

    output logic [15:0] pen_out,
    // True only when an opaque sprite survives the priority mask and is the
    // source of pen_out for the current pixel. B02 uses this to apply the
    // PCB-proven tunnel palette correction without touching road/SCN pens.
    output logic         spr_selected,
    // Bug-hunt taps (2026-08-26). Hardware shows big sprites present in
    // sprite RAM (B:054) and DRAWN by the engine (B0:093D) yet invisible on
    // screen, so they are being masked here. 95.2% of live sprites in MAME's
    // captures carry pri=0, and a pri=0 sprite is blocked by exactly ONE
    // thing: the text-layer priority bit. So if fg0_opaque is true where
    // MAME's text tilemap is pen-0 transparent, nearly every sprite vanishes.
    output logic         spr_blocked,   // sprite pixel suppressed by priority
    output logic         fg0_hit,       // text layer claimed this pixel

    // ---- DEBUG LAYER KILL SWITCHES (2026-08-27) ----------------------
    // bit0 BG0, bit1 BG1, bit2 FG0/text, bit3 ROAD, bit4 SPRITES.
    // Added at bazset's request to settle the road-over-sprites question
    // ON HARDWARE. Justified by a measurement that invalidated my own
    // earlier dismissal: road_opaque_px = 0 for the WHOLE sim run -- the
    // road never draws a pixel in simulation because the game CPU is
    // stuck, so the "720 frames, zero sprites blocked" result NEVER
    // exercised road-vs-sprite and proves nothing about it. Turning the
    // road off while playing is the direct experiment.
    input  logic [4:0]   layer_kill
);
    logic bottom_kill, top_kill;
    logic bottom_opaque, bottom_disable;
    logic [15:0] bottom_pen;
    logic top_opaque, top_disable;
    logic [15:0] top_pen;

    // bottomlayer(): pri_swap selects which of BG0/BG1 paints first
    // (opaque, fallback background) vs second (transparent, on top).
    always_comb begin
        if (pri_swap) begin
            bottom_pen = bg1_pen; bottom_opaque = bg1_opaque; bottom_disable = bg1_disable;
            top_pen    = bg0_pen; top_opaque    = bg0_opaque; top_disable    = bg0_disable;
            bottom_kill = layer_kill[1]; top_kill = layer_kill[0];
        end else begin
            bottom_pen = bg0_pen; bottom_opaque = bg0_opaque; bottom_disable = bg0_disable;
            top_pen    = bg1_pen; top_opaque    = bg1_opaque; top_disable    = bg1_disable;
            bottom_kill = layer_kill[0]; top_kill = layer_kill[1];
        end
    end

    logic [15:0] mixed;
    wire text_blocks_sprite = !fg0_disable && fg0_opaque && !layer_kill[2];

    // B02 literal B52-01 road/object selector.
    //
    // Factory Chase H.Q. page 15 plus the sister Night Striker schematic
    // resolve the live PROM inputs:
    //   A0 = OBJ_TRANSPARENT = NOR(QBB0..QBB3)
    //   A1 = QBB12 = sprite priority (1 = under the high-priority road)
    //   A4 = RTB10 = road-transparent/invalid qualifier
    //   A6 = RTB12 = high/near road-priority qualifier
    // with A7 hard-grounded. The real b52-01.7 image then reduces to:
    //   ROAD_SELECT = !RTB10 &
    //                 (OBJ_TRANSPARENT | (RTB12 & QBB12)).
    //
    // In this RTL the equivalent signals are already explicit:
    //   !RTB10         = road_opaque (unless the debug road kill is active)
    //   OBJ_TRANSPARENT= !spr_opaque
    //   RTB12          = road_pri[1] (disp road priority 2, not low value 1)
    //   QBB12          = spr_pri.
    // The 16-case B02_VERIFY_B52_01_MIXER_EQUIV.py oracle proves this is
    // behaviorally identical to the previously derived MAME primask rule.
    // Keeping the equation here documents the actual PCB rather than the
    // emulator approximation. Text priority is a later/separate blocker.
    wire b52_road_valid      = road_opaque && !layer_kill[3];
    wire b52_obj_transparent = !spr_opaque;
    wire b52_rtb12_high      = road_pri[1];
    wire b52_qbb12_sprpri    = spr_pri;
    wire b52_road_select     = b52_road_valid &&
                               (b52_obj_transparent ||
                                (b52_rtb12_high && b52_qbb12_sprpri));

    always_comb begin
        // Step 2: bottom BG, opaque -- real background fallback (MAME fills
        // pen 0 first, then draws bottom layer OPAQUE which overwrites
        // every pixel including its own pen-0 ones).
        // TC0100SCN stores every fetched pen, including banked pen zero,
        // and outputs pen 0 for invalid/incomplete/stale lines. Transparency
        // is relevant only to the top layer, never to this opaque bottom draw.
        mixed = (!bottom_disable && !bottom_kill) ? bottom_pen : 16'h0000;

        // Step 3: top BG, transparent.
        if (!top_disable && top_opaque && !top_kill)
            mixed = top_pen;

        // Step 4: road, transparent, drawn over both BG layers.
        if (road_opaque && !layer_kill[3])
            mixed = road_pen;

        // Step 5: FG0/text, transparent, drawn over everything so far.
        if (text_blocks_sprite)
            mixed = {6'b0, fg0_pen};

        // Step 6: object/sprite source through the literal B52-01 rule.
        //
        // B52-01 decides only ROAD versus OBJECT. A visible high-priority
        // object (QBB12=0) always wins the road comparison. A visible
        // low-priority object (QBB12=1) is covered only by a valid road whose
        // RTB12 high/near qualifier is asserted. If the object is transparent,
        // any valid road is selected. This is exactly the physical PROM truth
        // table, not a hand-authored priority ladder.
        //
        // FG0/text is outside that road/object PROM choice and remains the
        // later blocker established by the Taito draw path. The road layer
        // kill is included in b52_road_valid so hardware debug behavior stays
        // useful: hiding the road must not leave invisible road priority
        // suppressing sprites.
        spr_blocked  = 1'b0;
        spr_selected = 1'b0;
        if (spr_opaque && !layer_kill[4]) begin
            if (!b52_road_select && !text_blocks_sprite) begin
                mixed = spr_pen;
                spr_selected = 1'b1;
            end else
                spr_blocked = 1'b1;
        end
    end
    assign fg0_hit = !fg0_disable && fg0_opaque;

    assign pen_out = mixed;
endmodule
