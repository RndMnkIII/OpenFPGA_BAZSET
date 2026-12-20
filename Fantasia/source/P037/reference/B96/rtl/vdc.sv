// vdc.sv — video timing generator (EXPRO-02: 16MHz/3 pixel clock, 341x262, 256x224@~60Hz)
// plus the per-scanline interrupt generator matching expro02_state::scanline().
import fantasia_pkg::*;
module vdc (
    input  logic clk,
    input  logic reset,          // sync reset, high active
    input  logic ce_pix,         // 1-tick pulse per pixel clock (48MHz/9)

    output logic [8:0] hcount,   // 0..340
    output logic [8:0] vcount,   // 0..261
    output logic hblank,         // high outside visible 0..255
    output logic vblank,         // high outside visible 0..223
    output logic hsync,
    output logic vsync,
    output logic ce_pix_out,     // aligned ce for consumers (same as ce_pix)

    output logic irq5,           // pulse at start of scanline 0
    output logic irq4,           // pulse at start of scanline 112
    output logic irq3            // pulse at start of scanline 224
);

  // MAME: hsync 15.68kHz, vsync ~60Hz; polarities typical arcade negative sync.
  // Sync positions chosen to resemble standard 15kHz video; exact placement does
  // not affect the MAME comparison (MAME uses raw beam math only).

  always_ff @(posedge clk) begin
    if (reset) begin
      hcount <= 0; vcount <= 0;
    end else if (ce_pix) begin
      if (hcount == HTOTAL-1) begin
        hcount <= 0;
        if (vcount == VTOTAL-1) vcount <= 0;
        else vcount <= vcount + 9'd1;
      end else begin
        hcount <= hcount + 9'd1;
      end
    end
  end

  assign hblank = (hcount >= HWIDTH);
  assign vblank = (vcount >= VHEIGHT);
  assign hsync  = hblank & (hcount < HWIDTH+24);   // ~24 px sync pulse during blank
  assign vsync  = vblank & (vcount < VHEIGHT+3);   // 3 lines
  assign ce_pix_out = ce_pix;

  // scanline IRQs: asserted for one pixel time at the first pixel of the line
  assign irq5 = ce_pix & (hcount == 0) & (vcount == 0);
  assign irq4 = ce_pix & (hcount == 0) & (vcount == 112);
  assign irq3 = ce_pix & (hcount == 0) & (vcount == 224);

endmodule
