// M372 authentic original MAME Galpani2 DSW1/DSW2 input words (CPU 780000,780002).
// Status index 0 maps to PCB default FF/FF. NEVER force Free Play at default.
// The old GP2-only "B.Rap" OSD/status bits 15:18 are safely repurposed:
// u25_calc3_candidate is explicitly 0 in this GP2-only top.
module gp2_mame_osd_dsw_m372(
 input wire[63:0]status,
 output wire[7:0]dsw1,
 output wire[7:0]dsw2
);
 // MAME original SW-B (DSW1) low byte:
 // upper two: maximum unit players; then lives; picture; difficulty.
 assign dsw1={2'd3-status[51:50],
              2'd3-status[23:22],
              ~status[63],
              3'd7-status[29:27]};
 // SW-A DSW2: service, demo, flip, dispenser, coinage.
 // 0 = Free Play is an EXPLICIT 16th selection, not the default.
 assign dsw2={~status[14],~status[7],~status[4],~status[5],
              4'hf-status[18:15]};
endmodule
