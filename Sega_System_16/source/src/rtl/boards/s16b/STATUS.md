# System 16B board (variant 2): STATUS

Resume notes for the 16B fold-in. Owner of this folder: the 16B main-board / integration agent; `video/` is the 16B
video agent's work (integrated: `s16b_video`, contract in `video/STATUS.md`).

## In progress (resume here; 2026-11-28)

Work folder: `verilator_local_files/Arcade-SegaSystem16_MiSTer/`. Final binary so far `obj_e5` (tree md5s
`src_e5.md5`); its gates all pass (below) and the interim ready-to-compile note went to the coordinator, valid for
every set except goldnaxe / goldnaxe2. The owner will not test on hardware before 2026-11-29 night.

1. **goldnaxe / goldnaxe2 hang: cause found (not an RTL bug in our logic; MAME needs its 2 ms freeze for it).**
   - Symptom (`long/L2`): display off at 374 forever, no 68000 interrupt after frame 375.
   - Root cause (traces `s16b/gx/m2/mcu.txt` = MAME i8751 MOVX / P1 from frame 1, `ref16b/mcutrace.lua`;
     `dbg/gx/mcu.txt` + `dbg/gx2/evt.txt` = sim, scratch harness printing the 68000 PC / SR per frame and the address
     of every write that reaches the 315-5195 registers; `ref16b/mcudiff.py` compares them): the i8751 MOVX / P1
     sequences are identical to MAME's for frames 1-151 (151 / 151 frames). In frame 151 the i8751 rewrites the region
     registers as every frame but moves region 4 (sprite RAM) from base 50 to 60 (`XW ff19 60` at 1333 us after VBLANK,
     MAME the same at 1332 us). In the sim the 68000 is at that moment in a loop writing sprite RAM at 5002xx: its next
     write (1334 us) no longer hits any region and lands in the 315-5195 registers (offset & 1F), then 1,022 such
     writes per frame zero the region registers (10-1D), the transfer addresses and the interrupt register: the i8751's
     transfers then read garbage (first difference: frame 152, transfer read of DSW at C42002 = F1 / 48, MAME FF) and
     the game dies at 375. In MAME the 68000 is frozen for 2 ms after the i8751's P1 write at 79 us (spin_68k_w), so it
     is not running at 1333 us and resumes after the move; MAME's own comment: "otherwise the 68k and i8751 end up
     fighting on goldnaxe causing hangs". Every unmapped address reaches the registers on the real 315-5195 too (games
     program them at FE00xx, FFC0xx, FF00xx or C000xx: `s16b/b5/ref/*/acc.txt`), so the stray writes are not a
     decode error of ours. P1 is written only with FF by goldnaxe (no level to halt the 68000 with).
   - Freeze experiment (scratch tree `spin/` = e5 tree + MAME's 2 ms 68000 freeze after every i8751 P1 write, DIAG-REVERT,
     not in the core tree; `spin/gx/`): no stray register write after frame 5, interrupts continue (2 vector fetches
     per frame through 381+), display back on at frame 380 (MAME about 390), frame 400 = MAME's title scene (letters in
     another animation phase, 42k px); without the freeze the screen stays black from 390 (`long/L2/sim/goldnaxe`).
   - **Verdict: goldnaxe / goldnaxe2 work only with MAME's freeze** (or a real-board mechanism nobody has documented,
     for instance wait states on the 68000's sprite RAM accesses). Owner rule: stopped and reported; RTL unchanged.
     Owner decision needed: add the freeze for the 16B i8751 sets (every set or goldnaxe only), or ship goldnaxe /
     goldnaxe2 as known to hang at the end of the first attract cycle.
   - **2026-11-30 (HW + sim, clean room: schematics + MAME + our traces):** owner's HW build hangs ~6 s in, coin or
     not (= this item). Schematic 171-5357: the 315-5195 makes the 68000's DTACK, owns BR / BG / BGACK and HALT; EDAK =
     VDTACK from the 315-5197; i8751 P1 = input bus S0-7, not wired to the 68000 (MAME's P1 freeze has no physical
     counterpart). Region size bits 3-2 are a per-region attribute (every 16B set: VRAM 11 = EDAK, sprites 01, others
     00 / 10). **Ruled out:** per-region DTACK waits (scratch `wait/`, 4 runs w = 0/0/0, 1/2/0, 2/3/0, 1/2/2 extra
     clocks): all hang, first stray write F151. **Why (trace `wait/acc151`):** the 68000's sprite loop (PC 301A-302A,
     writes 500000+) runs 803-3280 us after IRQ4 (113 us); the i8751 moves region 4 at 1332 us and publishes the new
     base to work RAM (FFECC4 = 0060) at 1512 us. Any 68000 speed overlaps it; it only works if the 68000 is off the
     bus for the i8751's VBLANK work (MAME: frozen 79-2079 us). The real trigger for that hold (mapper BR / HALT) is
     not in our sources.
   - **2026-11-30 FIX IN CORE (owner chose it; interim, trigger still MAME's):** `s16b_board.sv` `mcu_hold`: i8751
     sets (`mcu_en`) hold the 68000's BR low for 20000 68000 clocks after every i8751 P1 write (BGACK never asserted).
     Core-tree sim (`hold/`, 420 frames, judge.py): goldnaxe + goldnaxe2 RUNS ON, 0 stray mapper writes, IRQs continue
     past F380, DISP 0 at F375 / 1 at F380 = same as the `spin/` freeze run. Awaiting owner HW test. **Still open:**
     what really holds the 68000 on the board (needs board probing of BR / BG / HALT, or a 315-5195 decap / doc).
   - **2026-11-30 other sources (owner OK'd reading jotego to understand, no code taken):** jtcores s16b mapper =
     bus request per i8751 transfer only (BR / BG / BGACK for ~7 clocks per reg-05 transfer), no long hold, no
     goldnaxe special case; whether their goldnaxe survives frame 375 is not known. MAME's own comment: "maybe the
     interrupts should happen at different times, or there's some way to steal the bus?" = MAME doesn't know either.
     Charles MacDonald s16b.txt (real-board tests, `jtcores/cores/s16b/doc/`): 68000 writing reg 02 ($05) halts it,
     reg 04 ($09) repeatedly resets it (no-MCU behaviour); size bits 3-2 ("mm"): VRAM needs both set, both set on any
     other region locks up (= EDAK-only DTACK, matches our reading). MAME i8751 trace F151: VBLANK work = P1 at 78 us
     to last transfer at 1516 us, ~22 transfers ~75 us apart, IRQ4 raised by the i8751 itself (reg 04 = 0B) at 106 us.
     Per-transfer bus steals cost the 68000 microseconds, so they can't fix the race; still no source for a long hold.
   - **2026-11-30 owner's disassembly** (`Useful Information/disassembly/goldnaxe_{mcu,maincpu}.dasm`). Transfer
     addresses are 68000 WORD addresses (7FF662 = FFECC4). i8751 INT0 (0ACD): P1 = FF then read = INPUT read (MAME
     hooks the port latch write); first transfer at 0AF5 (inputs -> FFEC96); IRQ4 to the 68000 (reg 04 = 0B, 0B07) only
     if main loop set $20.0 (finished its last pass). Main loop (07AB-09E3): ~14 transfers, then every 256 passes (r4:r5
     counter) writes one of 8 memory maps (table 0522, n = r4 & 7) and publishes sprite base (n+2)<<4 to FFECC4; if
     FFEC1E set, map 0 + base 20; then setb $20.0, spin until the next INT0. Only status bit polled: reg 02 bit 6
     (transfer busy). 68000 IRQ4 (0404 -> 2F60): FFEC1C++, reads FFECC4 ONCE (2F80) into A2, copies the whole sprite
     list (~3 ms) through A2. **No software handshake protects the copy** -> the hold is pure hardware, and it must start
     before the IRQ4 write (at or before the first transfer, ~88 us) and last past the FFECC4 publish (~1.52 ms).
     Unmapped 64K banks = mapper registers, which is why the stale-base copy writes the registers.
   - **2026-12-01 ROOT CAUSE + REAL FIX (supersedes the 2 ms hold, which is removed):** Furrtek / Sean Gonsalves die
     trace of the 315-5195 (`Useful Information/schematics/315-5195/`): no long bus hold exists (bus taken per transfer,
     released at op end; only Reg6 D2 continuous mode keeps it, goldnaxe never sets it). Page 13 K20 = MCU MODE: first
     MCU write sets it until reset, after which **68000 register writes are ignored**. Our mapper (MAME-derived) took
     them, so the stale-base sprite copy rewrote the map. Fix in Rodimus_Chips `sega_315_5195` (master, copied
     byte-identical here; chip bench 0 mismatches, mutants 27/27) + `s16b_board.sv` hold removed (BR tied high again).
     Scratch `mmode/` 420 frames: goldnaxe + goldnaxe2 run on (IRQs past F380, display back at F379), the ignored writes
     fall only in the map-move frames (gx F151 780 + F407 8; gx2 F227 779); wb3 event log identical to baseline.
     Long coin + play runs vs MAME in `long/L3/judge.txt` (coin F3500, end F5900): goldnaxe + goldnaxe2 FIXED:
     all-black 184 -> 7, longest frozen stretch 5490 -> 210 frames (MAME 244), worst play picture 71328 -> 3729 px
     (play = normal input-timing divergence, same class as altbeast6), P1 writes 5888 = MAME. altbeast6 + tturfu
     (regression check): verdicts identical to L2 line for line. **Owner HW test 2026-12-01: built and works.** Write-up:
     Rodimus_Chips `sega_315_5195/MCU_MODE.md`.
2. **Long-run verdicts (`long/L2/judge.txt`, binary `obj_e5`, MAME refs `long/L1/ref`, schedule `long/sched.py`):**
   | Set | Frames | Coin | Verdict | Pictures identical to a MAME frame (rest nearest) |
   |---|---|---|---|---|
   | bodyslam (16A) | 11,200 | 8,800 | pass | 360 / 373 |
   | quartet (16A) | 7,900 | 5,500 | pass | 251 / 263 |
   | quarteta (16A) | 7,900 | 5,500 | pass | 251 / 263 |
   | quartet2 (16A) | 7,900 | 5,500 | pass | 262 / 263 |
   | tturfu | 9,700 | 7,300 | pass | 288 / 323 |
   | wrestwar | 7,000 | 4,600 | pass | 121 / 233 |
   | ddux1 | 6,500 | 4,100 | pass | 195 / 216 |
   | altbeast | 6,400 | 4,000 | pass | 101 / 213 |
   | altbeastj | 6,400 | 4,000 | pass | 107 / 213 |
   | altbeast6 | 6,400 | 4,000 | pass | 118 / 213 |
   | goldnaxe | 5,900 | 3,500 | **hang at 375** (item 1) | black from 390 |
   | goldnaxe2 | 5,900 | 3,500 | **hang at 375** (same) | black from 390 |
   Pass = every frame reached, no 68000 reset on the 16B sets (16A: P1.6 pulses equal MAME's, P1 writes per frame
   within 0.05 %), attract cycle completes, coin + start taken, play to the end frame. Nearest-matched pictures checked
   by eye (worst ones: wrestwar 750 / 5370, altbeast 5040, tturfu 3270, ddux1 480 / 900): the same scene with an
   animation phase / position offset (the i8751 sets run without MAME's freeze, so the timing differs).
3. **Mutants: done, 29 / 29 caught or explained** (`s16b/mut2/summary.txt`, `result.txt`, `mut2.py`): 28 caught, 1
   explained (lo_tag: lockonph's work RAM is 64 KB, a_ta[17] is always 0, so the dropped tag bit never differs).
   - 62-frame runs against the d-batch refs: 16 caught.
   - Longer runs on `s16b/x/` refs (`*_l`): df_bank (300 frames), fp_latch (1000), c_tag (600), ms_byte / ms_flag
     (1400). The first compare was void (reference path `s16b/x/ref` missing: link added).
   - Directed tests (`*_d`, `dt/`): split_ram, fp_spr, ym_d, bl_iack, df_nmi, lo_oki, lo_win. `dt/dt.py` writes a real
     set's ROM layout with hand-assembled 68000 / Z80 code (and OKI data): `dt/<test>/roms` for MAME (it runs with
     wrong CRCs), `dt/<test>/bundle` for the harness (MS_ROMS). `dt/run_dt.sh` = MAME ref + sim + compare. Good builds
     match MAME on every test (split RAM 1234 / 5678, sprite entries 1111 / 2222, YM2413 writes 0F 11 20 33 from
     D15-D8, split latch INT taken after EI (marker 55), dfjail port 40 = 40h: no NMI, OKI status F1).
4. **Attract pictures** (`long/P1`, 1200-1800 frames, scratch slack harness `slack/` = e5 tree + a line-slack print):
   lockonph 58 / 59 identical (1 nearest, 881 px), dfjail 39 / 39, fpointbl 38 / 39 (frame 810: a one-frame tile-row
   transition). Tile slack (min clocks between a line's preparation end and its scan-out, of 3,200): lockonph 2,090
   (sprites 6,012) over 402,304 lines, dfjail 2,093, fpointbl 2,095; 0 overruns.
5. **Audio vs MAME with a coin insert** (`s16b/aud2/*.wavcmp`, high-passed 10 ms envelopes): lockonph 0.996 / -0.1 dB
   (OKI + YM2151), atomicp 0.992 / 0.0 dB (YM2413, built-in instrument table), aliensyn7 0.921 / +5.4 dB (MC-8123;
   the known +3-5 dB of MAME's netlist output stage), sdibl2 0.793 / +7.5 dB, fpointbl 0.508 / +4.5 dB (MAME's
   power-on netlist transient in second 0; the coin sound present in both), dfjail 0.659 / +0.6 dB (second 1 silent in
   the sim: a boot-time sample missed, see the one-frame boot phase; later seconds equal).

6. **Gates on `obj_e5`** (RTL unchanged since; `src_e5.md5`): 16B unchanged 25 sets / 375 data files byte-identical
   to `s16b/b5` (`proofs/e5.result`); 16A unchanged 112 / 112 (`proofs/e5a.result`); d1-d5 lockstep 16 sets
   (`s16b/d<n>/*.cmp`); passaudit `--master` and `--new-core` PASS; gen_mra `--check` exit 0 (184 sets, 0
   unaccounted; 16B 136 supported, 9 SKIP); lint `-Wall`: warnings only in vendor chips (`lint_disp_e5.txt`); fwdref
   silent; `dupdecl.py` 0; make pool_check OK; `releases/` = generator output (196 MRAs).
   Master change: `ddr_rom` RAM write port (`RAM_WR`, default 0), md5 9b883d51 in master / SegaSystem16 / Atari68K;
   Atari68K before / after 88 / 88 output files identical (`a68k/before.md5`, `a68k/after.md5`).

### Next steps (ordered, for a restart)
1. goldnaxe: fixed by the 315-5195 MCU mode (item 1, 2026-12-01); owner HW test 2026-12-01: works. Alien Syndrome
   also confirmed working on HW by the owner (2026-12-01). Standards pass done 2026-12-01 (core note "Standards pass"); owner HW check after it: everything works.
2. Final report sent to the coordinator; if the session restarted before that, send it from this file.
3. Owner questions: NVRAM for fantzn2x / fantzn2xp / lockonph, exctleag positional control, YM2413
   instrument table, aceattac new chips, DDR3 ROM-path boot slowness.

## Done

- 16B zips in `games/mame/` (28 parents copied; `wwthomas.zip` is missing from `~/Emulation/mame/roms/`;
  `bayroute.zip` lacks bayroute1's sound.a7-a11, MAME cannot run that set either); `ym2413.zip` (MAME device set for
  atomicp / snapper).
- MAME sources in `Useful Information/mame/`: segas16b.h, segas16b_v.cpp, 315_5195.cpp/.h, mc8123.cpp/.h,
  upd7759.cpp/.h (segas16b.cpp, segaic16*, fd1089 / fd1094 were already there, identical).
- `tools/gen_mra.py`: segas16b.cpp in DRIVERS (PER_DRIVER), 136 16B sets supported (variant 2), 9 in SKIP with the
  reason (`--check`); the 16A MRAs are byte-identical to the previous generator's.
- Chips copied byte-identical: `rtl/rodimus/sega_315_5195` (mapper, fleet wrapper, 16B region decode),
  `sega_315_5248`, `sega_315_5250`, `upd7759sv`, `mc8123`, `okim6295`, `ym2413sv`; listed in `files.qip`, guarded by
  POOL_MODS.
- Dispatcher: board 2 (`is_s16b`), slots `sega_315_5195_0` (+ `sega_315_5195_s16b`: claim + target),
  `sega_315_5248_0`, `sega_315_5250_0` / `_1`, `upd7759_0`, `mc8123_0`, `okim6295_0`, `ym2413_0`; ROM cache rc_a 20 bits
  (tag 11); DDR3 ports til 20 / spr 21 / smp 20 bits with per-board bases, dram port (DDR3 work RAM); RAM blocks 2 / 3
  = 32K (16A uses the low half), 6 / 7 4K, 8 / 9 2K, 28 2K; output mux by variant.
- Board `s16b_board.sv`: 68000 bus through the mapper (registered region decode = fast path, posted writes),
  open-bus latch, word cache (preloaded with the first 64 KB of program ROM before the CPUs start) + ROM cache +
  decrypt stage keyed on the 68000 address, mapper transfers (raw ROM words on unencrypted sets), I/O + custom inputs
  (sjryuko, afighter analog, passshtj, sdi, dunkshot, hwchamp MSM6253, wfishing reel encoder), 5797 chips, tile
  banks, IRQ4 / mapper IPL, i8751 MOVX 00-1F to the mapper's MCU port, INT0 = VBLANK, P1 = SERVICE; DDR3 work RAM
  cache, bootleg maps (`boot_dec`), Korean IRQ2 timer, YM2413 strobe, wb3 / tturf stand-in (`s16b_mcu_sim.sv`).
- Sound `sound/s16b_sound.sv`: Z80 5 MHz, YM2151 4 MHz, uPD7759 640 kHz slave (control 40, data / status 80, DRQ =
  NMI, pins high at power-up), bank window from DDR3 with Z80 clock-enable stalls, mix 0.43 / 0.48; MC-8123 stage;
  bootleg modes smap 2 (dfjail DAC / NMI), 3 (lockonph OKI), 4 (fpointbl latch at E000).
- Video integrated (`s16b_video`, bootleg modes from the video agent).
- Top level: 16B analog controls (dunkshot P3 / P4 dials, hwchamp monitor / limits + handles on the bat sticks,
  sdi X1 reversed, wfishing reel on the P1 X dial); ddr_rom RAM_WR 1 (DDR3 work RAM writes).
- Harness `verilator/board_tb.sv`: variant-2 traces (acc incl. mapper transfers tagged D, MAPW / IOW / SNDRD / UPDC /
  UPDD / UPDN / OBUS / YMW events, i8751 MOVX, 64 KB tile dump, bootleg-board dumps), 8 MB DDRAM model, `+ddrend` /
  `+ddrbyte`, `+mcupc`; Makefile waives UNOPTFLAT; `build_rom.py` uses `core.games()`.

## 16B DDR3 / index-0 layout

| Region | Index-0 base | Size | Port / offset |
|---|---|---|---|
| b_maincpu_hi / _lo | 0x000000 / 0x080000 | 512K each | prg via the ROM cache: rc_a = {lo, ROM word address} |
| soundcpu 0000-7FFF | 0x120000 | 32K | ROM block rom0 (Z80 program) |
| maincpu:key / mcu / soundcpu:key | 0x12A000 | 8K | ROM block rom2 |
| b_tiles | 0x200000 | 1M | til_a: plane p at p x 0x40000 (every set) |
| b_sprites_hi / _lo | 0x300000 / 0x400000 | 1M each | spr_a: hi plane at 0, lo plane at 0x100000 |
| b_soundbank | 0x500000 | 512K | smp_a: soundcpu offset - 0x10000 (lockonph: Z80 8000-F7FF at 0, OKI at 0x40000) |
| DDR3 work RAM | 0x600000 | 256K | dram port (row reads) + ddr_rom RAM writes |

16B core bytes (game_cfg): [1:0] decrypt mode, [3] work RAM in DDR3 (16C 256 KB, lockonph 64 KB), [6:4] ROM board
(0 5358 small, 1 5358, 2 5521, 3 5704, 4 5797, 5 Korean), [8] uPD7759 ROMs, [10:9] Z80 bank region (1 = 256K,
2 = 512K), [11] MC-8123, [12] YM2413 on the 68000, [23:16] program ROM / 64K, [24] i8751, [27:25] bootleg map,
[29:28] i8751 stand-in, [31:30] Korean IRQ2 timer, [39:32] I/O variant (0 std, 1 aceattac, 2 dunkshot, 3 hwchamp,
4 passshtj, 5 sdi, 6 sjryuko, 7 afighter analog, 8 wfishing), [47:40] sprites region / 64K (0 = none),
[54:48] tile code mask bits 14-8, [55] ALT tilemap (dunkshot, sjryuko, timescan).

## Verification (scripts outside the tree: `verilator_local_files/Arcade-SegaSystem16_MiSTer/ref16b/`)

- `trace16b.lua` (the mapper drops MAME's taps on every remap: reinstalled from the space's change notifier;
  this crashes MAME now and then, `run_ref.sh` repeats such runs, complete runs are identical; boards without the
  mapper handled), `run_ref.sh`, `cmp16b.py`, `cmpz80.py`, `simbatch.sh`, `sumcmp.py`, `mcutrace.lua` / `mcudiff.py`
  (i8751 traces without 68000 taps), `audio2.sh` (audio with a coin insert).
- Mutants: earlier `s16b/mut/mutants.py` (24 / 24), this run `s16b/mut2/mut2.py` (29: 28 caught, 1 explained).
- 16A proof: `proofs/p16a_one.sh` (baseline `s16b/proof_base.md5`); 16B proof: `proofs/p16b_one.sh` (baseline
  `s16b/b5/sim`).

## Results of the earlier 16B fold-in (binary `s16b/Vboard_tb_b5`)

- 16B lockstep, 122 frames, 25 sets (`s16b/b5/*.cmp`): bus accesses identical to the first IRQ-timing point; mapper
  writes, I/O control writes, sound-latch reads, uPD7759 control / data identical in value and frame on every non-MCU
  set; pictures 0 differing pixels at frames 59 / 121 on 23 sets. This run's e5 binary reproduces every one of its
  375 data files byte for byte.
- Audio: tturfu 0.871, shinobi5 0.894, altbeast 0.911, sim +3-5 dB (MAME's netlist output stage).

## Fit estimate (owner's 16A fit + both 16B runs, not a Quartus run)

M10K: 535-540 before this run + 8 (palette blocks 6 / 7 4K: +4, sprite blocks 8 / 9 2K: +2, block 28: +2) + 0-2
(ym2413sv tables, if Quartus maps them to block RAM; its arrays are MLAB) = 543-550 / 553. Fallback (owner-approved):
`WC_W` 14 = -36. ALM: 34-36.5k before + ym2413sv (~1.2-2k) + okim6295 (~0.6k) + mc8123 (~0.4k) + bootleg decode / DDR3
cache / Korean timer / stand-in / sound modes (~0.8-1.2k) + video bootleg modes (~0.3-0.6k) = ~37-41k / 41,910
(89-98 %): the ALMs are the fit risk now. DSP 74-79 + 1-2 (OKI mix) = 75-81 / 112. Timing risk: the 315-5195
pass-through decode is one combinational path into the board's registered decode at 50.35 MHz.

## Next

Owner: Quartus compile of the e5 tree (every enabled set; goldnaxe / goldnaxe2 hang without MAME's freeze); decisions:
goldnaxe freeze, NVRAM for fantzn2x / fantzn2xp / lockonph, exctleag / suprleag / exctleagd positional control, YM2413
instrument table, aceattac (new chips CXD1095 + uPD4701).
