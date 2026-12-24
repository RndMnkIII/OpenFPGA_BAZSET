//============================================================================
//  tn_pkg - bus between the boards and the shared picture (tn_video)
//  Copyright (C) 2026 Rodimus
//============================================================================
package tn_pkg;

typedef struct packed {
    logic        gfx1k;
    logic        half;
    logic        swap;
    logic        flip;
    logic  [2:0] pri;
    logic  [8:0] sx0, sy0, sx1, sy1;
} vid_i_t;

typedef struct packed {
    logic  [8:0] vc;
    logic        line_start;            // first clock of a line
    logic        vblank;                // F8 to the next 08
} vid_o_t;

endpackage
