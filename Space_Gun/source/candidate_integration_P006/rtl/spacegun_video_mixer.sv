// =============================================================================
// spacegun_video_mixer.sv — per-pixel layer composition for Space Gun
// =============================================================================
// Implements screen_update_spacegun (doc/mame/taito_z_v.cpp:960):
//   layer[0] = tc0100scn->bottomlayer()   drawn TILEMAP_DRAW_OPAQUE, pri 1
//   layer[1] = layer[0] ^ 1               drawn transparent, pri 2
//   layer[2] = text                       drawn transparent, pri 4
//   sprites last, primasks {0xf0, 0xfc}
//
// MAME's tilemap priority bitmap ORs the draw-call codes 1/2/4.
// drawgfx does NOT test (priority & primask): it tests
// (1 << priority_bitmap_value) & primask.
// Therefore Space Gun's masks mean:
//   0xf0 (spr_pri=0): sprite is over both BG layers, under text.
//   0xfc (spr_pri=1): sprite is over the bottom BG only, under top BG + text.
// Structure adapted from Chase_HQ's mixer (road stage removed — Space Gun
// has no TC0150ROD).
// =============================================================================
`default_nettype none

module spacegun_video_mixer (
    input  logic        pri_swap,       // tc0100scn pri_swap == bottomlayer()
    input  logic        bg0_disable,
    input  logic        bg1_disable,
    input  logic        fg0_disable,
    input  logic [15:0] bg0_pen,
    input  logic        bg0_opaque,
    input  logic [15:0] bg1_pen,
    input  logic        bg1_opaque,
    input  logic [9:0]  fg0_pen,
    input  logic        fg0_opaque,
    // sprite pixel from the sprite engine (Stage: wired when engine lands)
    input  logic        spr_en,         // sprite engine present
    input  logic        spr_opaque,
    input  logic        spr_pri,        // spriteram w1 bit15
    input  logic [11:0] spr_pen,
    output logic [11:0] pen_out,        // palette index for tc0110pcr pen_addr
    output logic        spr_blocked     // diagnostic tap
);

    // Select control first; no swapping 12-bit pen buses into top/bottom muxes.
    logic top_present, text_present, sprite_present, choose_sprite;
    logic choose_bg0, choose_bg1, choose_bg;
    always_comb begin
        top_present = pri_swap ? (!bg0_disable && bg0_opaque) :
                                 (!bg1_disable && bg1_opaque);
        text_present = !fg0_disable && fg0_opaque;
        sprite_present = spr_en && spr_opaque;
        choose_sprite = sprite_present && !text_present && (!spr_pri || !top_present);
        spr_blocked = sprite_present && !choose_sprite;
        choose_bg = !text_present && !choose_sprite;
        choose_bg0 = choose_bg && !bg0_disable && (pri_swap ? bg0_opaque : !top_present);
        choose_bg1 = choose_bg && !bg1_disable && (pri_swap ? !top_present : bg1_opaque);
        // FG always wins; otherwise sprite, then actual selected BG layer.
        pen_out = ({12{choose_bg0}} & bg0_pen[11:0]) |
                  ({12{choose_bg1}} & bg1_pen[11:0]) |
                  ({12{text_present}} & {2'b00,fg0_pen}) |
                  ({12{choose_sprite}} & spr_pen);
    end
endmodule
