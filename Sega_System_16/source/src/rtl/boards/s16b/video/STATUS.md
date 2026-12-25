# s16b video subsystem - status

Owner: the 16B video agent. Files: `rtl/boards/s16b/video/*.sv`, `verilator/s16b_video/*`. Build output and logs:
`/Work/Projects/verilator_local_files/Arcade-SegaSystem16_MiSTer/s16b_video/` (`obj`, `out`, `mut`, `equiv`),
never the core tree.

## State
Done and verified. The board (`s16b_board.sv`, the board owner's file) instances `s16b_video` with the bootleg inputs
wired. Bootleg variants added: Philko palette (dfjail, lockonph), 4bpp tiles / text with sprite pens 800h and a 4K
palette (lockonph), bootleg page / scroll latch, 256-entry sprite list and bootleg sprite origin (fpointbl, fpointbj).
With every new input 0 the behaviour is unchanged (equivalence bench against the pre-extension RTL, and the base runs
reproduce the pre-extension logs line for line). Lockstep 0 mismatches in every scenario and latency model up to the
brief's level (fixed 48 + bursts), both seeds; mutants 91 / 91; lint / fwdref / pool_arrays clean.

## Files (compile order, after `rtl/ram_pool_pkg.sv` and `rtl/boards/s16a/video/s16a_vid_pal.sv`)
```
set_global_assignment -name SYSTEMVERILOG_FILE rtl/boards/s16b/video/s16b_vid_tile.sv
set_global_assignment -name SYSTEMVERILOG_FILE rtl/boards/s16b/video/s16b_vid_spr.sv
set_global_assignment -name SYSTEMVERILOG_FILE rtl/boards/s16b/video/s16b_video.sv
```
`s16a_vid_pal.sv` (16A, unchanged) is reused: the 16B palette is the same `sega_16bit_common_base::palette_init` /
`paletteram_w` as 16A (both driver states derive from it); the selftest checks all 96 table values against the reference.

## Design summary
- Raster 400 x 262 at ce_pix = clk / 8 (MAME 16B `set_raw(25.1748 MHz / 4, 400, 0, 320, 262, 0, 224)`), identical to
  `s16b_video_stub` (sync positions, start in line 261 after rst, h_adj / v_adj move only the sync pulses).
- `s16b_vid_tile`: BG, FG, text -> 14-bit line word {thr, pen[10:0]}; 16 pages, row scroll, alternate rows, column
  scroll (16-pixel columns from x = -8), tile banks, 16B and ALT word formats; page / scroll latches read at the start
  of line 261. Row cache slot = {layer, segment}, 3 planes (4 with bpp4) x 8 rows, one-clock lookup (plane p, row r in
  lane (r + 3p) & 7: lanes r, r + 3, r + 6, r + 1), tags = 15-bit code. Up to two lines ahead (3 line slots x 320 in
  the 1K line buffer). Line 0: cache warm-up pass in line 260 with the unlatched registers (tag-checked, so a register
  write in between only costs misses), cut off at 261 if still running; an abort keeps every completed cache slot.
- `s16b_vid_spr`: all 16B list fields (end, hide, flip, signed 8-bit pitch, bank through the default / alternate bank
  list and the numbanks modulo, priority, colour, vertical zoom: row k + (k * vzoom) / 32, horizontal zoom
  accumulator 4 * hzoom); rows cut at the screen edge they run towards (MAME's 512-pixel word-loop end is always
  off-screen there, also with origin 75); 1 word per clock, 1 pixel write per clock; 4 job slots each with group 0 +
  group 1, continuation fetch for longer rows. Up to two lines ahead (3 slots x 320); line 0 starts in line 260.
- Mix (segas16b_v `screen_update`): sprite pixel shows when priority >= tile threshold; colour 3F = effects pen of the
  pixel below; sprite pens 400h + {colour, pixel} (bpp4: 800h). Display enable off = black.
- Bootleg variants (static inputs, change only under rst):
  - `pal_philko`: palette word sRRRRRGGGGGBBBBB remapped to the Sega layout at the palette read
    ({p15, p0, p5, p10, p4..p1, p9..p6, p14..p11}); the RAM keeps the CPU's word, as MAME's `philko_paletteram_w`.
  - `bpp4` (lockonph, `gfx_8x8x4_planar`): tiles and text read a fourth plane (tiles store C0000h, one more DDR3 read
    per tile segment on a cache miss); pen = colour x 16 + pixel (tile colour 7 bits, text 3 bits), pixel 0
    transparent; sprite pens 800h | (pix & 3FFh); palette address 12 bits.
  - `bl_lat` + `bl_regs` (fpointbl `tilemap_16b_fpointbl_fill_latch`): the line-261 latch takes pages BP1,
    bitswap(BP3) = nibble-reversed, 0, 0; y BS0, BS8 + 2, 0, 0; x -BS4 - 1, -BS12 - 1, 0, 0 (16 bits), instead of text
    RAM 740-74F. Row / column scroll tables still come from text RAM, as in MAME.
  - `spr_256`: list of 256 entries (sprite RAM address 11 bits).
  - `spr_org_boot` (fpointbl `set_local_originx(75)`, `set_local_originy(-2)`): screen x = xpos - 75, flipped
    245 - xpos (default xpos - 184 / 504 - xpos); sprite row y is shown on screen line y + 2.

## Integration contract (for the board / dispatcher)
| Port | Connect to |
|---|---|
| `rst` | board reset (download, variant, watchdog): restarts the raster in line 261 and clears the row cache |
| `vctl_flip` / `vctl_disp_en` | video control write (standard I/O offset 0): D6 / D5 |
| `tile_bank0` / `tile_bank1` | board `tbank0` / `tbank1` (reset 0 / 1) |
| `tilemap_alt` | `game_cfg[55]` |
| `til_code_mask[14:0]` | tile count - 1 = `{game_cfg[54:48], 8'hFF}`; tiles region / 24 - 1, with bpp4 region / 32 - 1 (lockonph 80000h: 3FFFh) |
| `spr_numbanks[4:0]` | sprites region / 128 KB = `game_cfg[45:41]` (region / 64 KB >> 1; 0 = no clamp, as MAME) |
| `spr_bank_alt` | ROM board 171-5358 small or 171-5358: `game_cfg[6:4] <= 3'd1` |
| `pal_philko` | 1 for the Philko palette boards (dfjail, lockonph) |
| `bpp4` | 1 for lockonph; tiles store = the MAME tiles region in quarters, quarter p at p x 40000h (quarter <= 256 KB) |
| `bl_lat` | 1 for fpointbl / fpointbj |
| `bl_regs[95:0]` | {BS12, BS8, BS4, BS0, BP3, BP1}, BP1 in [15:0]: bootleg scroll words n = C46000 + 2n, page words n = C46020 + 2n |
| `spr_256` | 1 for fpointbl / fpointbj (sprite RAM 440000-440FFF) |
| `spr_org_boot` | 1 for fpointbl / fpointbj (fpointbla's origin x 60 is not provided) |
| `crt_flip`, `h_adj`, `v_adj` | as for `s16a_video` |
| `video_*`, `ce_pix` | as the stub; `video_vblank` rises at line 224 (IRQ4 / INT0 edge) |
| `vid_overrun` | pulse, diagnostic only |
| `til_*` (a 20 bits), `spr_*` (a 21 bits), `drom_q` | dispatcher row ports (layout = the board's: tiles plane p at p x 40000h, sprites hi plane at 0, lo at 100000h) |

Pool roles -> blocks (port A of 2-9 stays the 68000's: the video drives only port B there, A fields are 0):
`p_tile_hi/lo` 2 / 3 (32K x 8), `p_text_hi/lo` 4 / 5 (2K x 8), `p_pal_hi/lo` 6 / 7 (4K x 8: 12-bit address, 2K used
unless bpp4), `p_spr_hi/lo` 8 / 9 (2K x 8: 11-bit address, 1K used unless spr_256), `p_slb_lo/hi` 11 / 12,
`p_tlb_lo/hi` 16 / 17 (bits 7-0 / 13-8), `p_tcl[0..7]` 18-25 (1K x 8, all 1K used with bpp4: address {plane, slot}),
`p_tct_lo/hi` 26 / 27 (256 x 8). The dispatcher's blocks 6 / 7 (12-bit) and 8 / 9 (11-bit) already have these sizes.

## Verification assets (`verilator/s16b_video/`)
| File | What |
|---|---|
| `s16b_ref.h/.cpp` | reference: MAME code extracted (list in the header, incl. the lockonph / fpointbl configs), minimal shims |
| `spec_model.h/.cpp` | line-based form of the RTL algorithm; checked against the reference by the selftest |
| `ref_selftest.cpp` | hand cases (palette = s16a_vid_pal tables, plane order, text origin, latch, scroll, sprite origin, shadow; Philko remap, 4bpp plane order / pens / sprite base / shadow, bootleg latch, bootleg origin, 256 entries) + spec model vs reference |
| `scen.h` | random board states (ROM sizes, scroll modes, sprite lists, bootleg registers) |
| `tb_s16b_video.sv/.cpp` | lockstep bench: pool RAM models (palette 4K, sprite 2K), DDR3 model (latency, bursts, hold windows, program reads), timing checks, latch test |
| `scripts/mutate.py` | mutant campaign (scratch copies, builds in `.../s16b_video/mut`) |
| `Makefile` | `ref_selftest`, `sim`, `run ARGS=...`, `lint` |

Scenarios: base = tiles, sprites, zoom, edges, maxload, palette, modes, latch, longrows (every bootleg input 0);
boot = philko, bpp4 (4bpp, with / without Philko, both word formats), lockonph (4bpp + Philko, CRT flip), bootleg
(bootleg latch, register writes at lines 5 / 250 / 260), spr256 (incl. lists without an end word), sprorg (origin
edge positions), fpointbl (latch + 256 entries + origin). bpp4max (the maxload demand with four planes) is a capacity
test, run only when named.

Bench policy: the first frame after every reset (raster start in line 261: no warm-up pass, cold cache) is run but
not compared; every later frame is compared in full. ROM changes and mode-input changes reset the DUT, as a download
resets the board. The mixed model's hold windows follow the global clock count, so its numbers depend on which
scenarios ran before (`--scen=base` reproduces the pre-extension plan order).

## Resume
- `make -C .../verilator/s16b_video ref_selftest ARGS=--frames=1000`
- `make -C .../verilator/s16b_video sim`, then `.../s16b_video/obj/Vtb` (5 latency models x 16 scenarios), `--seed=N`,
  `--scen=<name>|all|quick|base|boot`, `--lat=MIN:MAX --burst=P:X --hold=P:L --prg=P`, `--stress`, `--adj=H:V`,
  `--dbg`, `+strace`.
- `python3 -B -I .../verilator/s16b_video/scripts/mutate.py [--workers=N] [name ...]` (N <= 6; 4 builds x make -j 2)

## Verification numbers (final RTL)
- Selftest: hand cases PASS; spec model vs reference (a quarter of the ROM sets per bootleg input) 2,000 frames /
  143,360,000 pixels / 0 differences (seed 5), also 1,000 (seed 7), 600 (seed 3) and 1,000 (seed 1) frames 0.
- Unchanged old behaviour: equivalence bench (scratch, `.../s16b_video/equiv`: the current RTL with every new input 0
  and the pre-extension RTL side by side, every clock: video outputs, syncs, overrun, DDR3 requests, every pool port,
  the tile line buffer word through its layout change) over the base plan, seeds 1 and 2: 881,783,310 clocks each,
  0 mismatches; over the overload model (`--stress`, aborts and dropped lines), 167,731,190 clocks each, 0 mismatches.
  `--scen=base` output identical line for line (all 45 scenario lines, slack, longest line, warm-up, reads, overruns,
  TOTAL, TIMING) to the pre-extension runs, and `--stress` seed 1 identical to the pre-extension overload log.
- Lockstep, plan = fixed 24, fixed 48, random 6-48, burst (30 + 80 every 32nd read), mixed (random 16-48, + 80 every
  64th, 40 of 1600 clocks held, a program read every 200):
  - base, seed 1 and seed 2 each 970 frames / 69,529,600 pixels / 0 mismatches / 0 overruns, timing 1,068,970 checks /
    0 errors each.
  - boot, seed 1 and seed 2 each 520 frames / 37,273,600 pixels / 0 mismatches / 0 overruns, timing 575,770 checks /
    0 errors each.
  - all (default plan, base + boot in one run), seed 1 and seed 2 each 1,490 frames / 106,803,200 pixels /
    0 mismatches / 0 overruns, timing 1,644,740 checks / 0 errors each.
- Worst slack to the display start, tile / sprite clocks, over both seeds and all five models (the model in brackets;
  base from the base runs, boot from the boot runs):
  base: tiles 1992 / 6394, sprites 1993 / 5538, zoom 2090 / 5683, edges 1993 / 5505, maxload 1414 (mixed) / 2889
  (burst), palette 2090 / 5582, modes 1986 / 3234, latch 867 (burst) / 5811, longrows 2090 / 4772.
  boot: philko 1996 / 5456, bpp4 1281 (burst) / 5477, lockonph 1265 (burst) / 4621, bootleg 740 (burst) / 5754,
  spr256 1993 / 4226, sprorg 1993 / 5314, fpointbl 576 (burst) / 4694. The lowest tile values are the latch-type
  scenarios (register writes at line 260 defeat the line-0 warm-up), as base latch. Longest single line (absorbed by
  the 2-line lead): base tile 4,985 / sprite 3,510; boot tile 4,224 / sprite 2,173 clocks.
- Fixed-latency sweep (seed 1): base 52 PASS (tile slack 811), 56 PASS (271), 64 maxload only (2 frames, 3 overruns),
  72 maxload, 80 maxload + latch; boot 52 PASS (tile slack 510), 56 PASS (338), 64 bootleg and fpointbl 1 frame each
  (1 overrun each, line 0 after the register writes at line 260, as base latch at 80).
- bpp4 capacity (`--scen=bpp4max`: the maxload demand with four planes: 90 % tiles, row + column scroll, 128 sprites
  on the line): fixed 32 / 36 / 40 / 44 PASS both seeds (tile slack 1993 / 1993 / 1370 / 659), fixed 48 seed 1 PASS
  (151), seed 2 1 frame (1 overrun, longest line 6,436 clocks); random 6-48 PASS (1977); burst 1 frame each seed;
  mixed seed 1 PASS (220), seed 2 1 frame. One more read per missed segment = 4/3 of the 3-plane tile reads, so this
  matches base maxload at fixed 64 (48 x 4 / 3). Capacity statement, not part of the pass criteria.
- Overload model (`--stress`: random 24-48, + 100 every 16th read, 60 of 1600 clocks held, a program read every 40;
  about 260-520 reads per line), base: 26 / 194 frames differ, 71 overruns (maxload 10, latch 11: the register writes
  at line 260 defeat the line-0 warm-up, modes 3, tiles 2); sprites, zoom, edges, palette, longrows still pass.
  boot (seed 1): 47 / 104 frames differ, 92 tile overruns (bpp4 18 frames / 48 overruns, lockonph 11 / 18, bootleg
  11 / 14, fpointbl 5 / 10, spr256 2 / 2); philko and sprorg pass. Capacity statement, not part of the pass criteria.
- Mutants 91 / 91 caught (the 4 raster mutants by the timing checks, the others by picture mismatches; quick set: the 16 plan scenarios, at most 8 frames each, fixed 24
  + mixed, `--adj=-3:-2`; the baseline quick set PASSES, 252 frames): the 57 base mutants plus 34 for the bootleg logic (Philko remap / LSB order / field /
  effect bit; plane 3 pen, read count, answer, cache fill lane, lookup lane, lookup address, hit copy; pen width,
  line word 14 bits, pen bit 10, BG / FG transparency on 4 bits, sprite base, palette address width; latch select,
  page 0, nibble reverse, y0, y + 2, -x - 1, x1 register, alternates 0; 256-entry end and last entry, sprite RAM
  address width; origin select, x 75, flipped 245, y -2, y sign).
- `verilator --lint-only -Wall` clean, `fwdref.py` silent, `pool_arrays.py` silent; the board-level `-Wall` lint
  (`lint_disp.sh`) has no warning in the video files.

## Open
1. Sprite RAM scratch words 5 / 7 are not written back (as 16A); the picture does not depend on them.
2. Lead of two lines (16A: one): RAM is read up to two lines before display; the latch timing itself is exact.
3. Sprite engine capacity: one pixel write per clock (about 2,900 sprite pixels per line), 4 job slots; MAME has none.
4. bpp4 tile capacity: four reads per missed tile segment; the worst-case demand (bpp4max) fits up to fixed latency 44
   but not always at fixed 48 / burst / mixed (see above); the bpp4 and lockonph scenarios pass every model of the plan.
5. Not covered: 64 KB sprite regions (numbanks 0); fpointbla (sprite origin x 60, MAME MACHINE_NOT_WORKING).
