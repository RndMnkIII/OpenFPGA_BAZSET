// fantasia_pkg.sv — shared constants for the Fantasia core.
// Hardware facts from MAME expro02.cpp, for the CRC-verified ROM set in
// fantasia.zip = MAME set `fantasia` (940429 PCB):
//   GAME(1994, fantasia, 0, comad, ...)  -> machine config `comad`:
//     68000 @ 12MHz (inherited from expro02; the 10MHz set_clock belongs to
//     machine `fantasia` = the New Fantasia sets), VIEW2 tilemap PRESENT with
//     invert_flip + encrypted tile ROMs (init_expro02), CALC1 removed,
//     fantasia_map (real OKI status read at 0xF00000, no random kludge).
//
// Board: 68000 @ 12MHz, 16MHz osc /3 = 5.333MHz pixel clock
//        (screen.set_raw(341x262, 256x224 visible, ~60Hz)),
//        OKI MSM6295 @ 2MHz (12/6) pin7 LOW => stream rate 2e6/165,
//        Kaneko VIEW2 (2 layers, 32x32 16x16x4bpp tiles, line scroll, colbase 0x400),
//        Kaneko VU-002 sprites (512, 16x16x4bpp, colbase 0x100, offsets (0,-0x40)),
//        256x256 RGB555 bg bitmap + 256x256 indexed fg bitmap (palette bit0 = transparency).
package fantasia_pkg;

  // Unified EXPRO-02 / Comad board modes. Selected by MRA ROM index 1.
  localparam logic [3:0] MODE_EXPRO02       = 4'd0; // original Kaneko EXPRO-02 + VIEW2 + CALC1
  localparam logic [3:0] MODE_COMAD_VIEW2   = 4'd1; // Fantasia 940307/940429
  localparam logic [3:0] MODE_COMAD_NOVIEW2 = 4'd2; // New Fantasia/Fantasy95/Miss World96
  localparam logic [3:0] MODE_SUPMODEL      = 4'd3;
  localparam logic [3:0] MODE_SMISSW        = 4'd4;
  localparam logic [3:0] MODE_FANTSIA2      = 4'd5;
  localparam logic [3:0] MODE_SUPMODL2      = 4'd6;
  localparam logic [3:0] MODE_GALHUSTL      = 4'd7;
  localparam logic [3:0] MODE_ZIPZAP        = 4'd8;


  // ---- system clock plan -------------------------------------------------
  // clk = 48MHz, all enables integral:
  //   fx68k phi enables every 2 ticks => T-state every 4 ticks = 12MHz CPU.
  //   pixel enable every 9 ticks => 48/9 = 5.333MHz (16MHz/3).
  //   OKI master enable every 24 ticks => 2MHz (12MHz/6 per PCB notes).
  localparam int CLK_HZ      = 48_000_000;
  localparam int PHI_DIV     = 2;    // each phi phase repeats every 4 clk ticks = 12MHz CPU
  localparam int PIX_DIV     = 9;    // pixel every 9 ticks = 5.333MHz
  localparam int OKI_DIV     = 24;   // OKI master clock every 24 ticks = 2MHz
  localparam int TICK_PERIOD = 36;   // lcm(2*PHI_DIV, PIX_DIV): enable schedule period

  // ---- video timing (screen.set_raw(16000000/3, 341, 0, 256, 262, 0, 224)) --
  localparam int HTOTAL = 341;
  localparam int HWIDTH = 256;
  localparam int VTOTAL = 262;
  localparam int VHEIGHT = 224;

  // ---- SDRAM word map (16-bit words) --------------------------------------
  // Fixed family image: 11 MiB for every MRA. Smaller regions are FF padded.
  // This accommodates Gals Panic's 2 MiB VU-002 ROMs and pgalvip's >1 MiB
  // OKI region while keeping one downloader contract for every board mode.
  localparam [22:0] MR_MAIN = 23'h000000; // 0x280000 words = 5 MiB main/data window
  localparam [22:0] MR_SPR  = 23'h280000; // 0x100000 words = 2 MiB sprite ROM reserve
  localparam [22:0] MR_OKI  = 23'h380000; // 0x100000 words = 2 MiB OKI reserve
  localparam [22:0] MR_GFX  = 23'h480000; // 0x100000 words = 2 MiB VIEW2 tile reserve
  localparam [22:0] MR_FGFB = 23'h580000; // 0x010000 words (fg_ind8 bitmap 256x256)
  localparam [22:0] MR_BGFB = 23'h590000; // 0x010000 words (bg_rgb555 bitmap 256x256)
  localparam [22:0] MR_ZIP_AUX = 23'h5A0000; // extra 32768 words: Zip & Zap upper work RAM
  localparam [22:0] MR_END  = 23'h5A8000; // include deterministic pre-CPU clearing of auxiliary scratch
  localparam [22:0] FAMILY_IMAGE_WORDS = 23'h580000; // 11 MiB / 2

  // ---- BRAM map -----------------------------------------------------------
  localparam int WRAM_WORDS  = 32768;  // 0xC80000-0xC8FFFF bytes
  localparam int FB_WORDS    = 65536;  // fg_ind8 / bg_rgb555, one 256x256 word each
  localparam int PAL_WORDS   = 2048;   // dynamic palette entries (GRBx_555)

  // ---- interrupts (expro02_state::scanline) ------------------------------
  // scanline 0   -> IRQ level 5
  // scanline 112 -> IRQ level 4
  // scanline 224 -> IRQ level 3
  localparam int IRQ5_LINE = 0;
  localparam int IRQ4_LINE = 112;
  localparam int IRQ3_LINE = 224;

endpackage
