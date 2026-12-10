# Analogizer support (branch `analogizer`)

This branch adds [Analogizer](https://github.com/RndMnkIII/Analogizer) analog video and SNAC
controller support to the BAZSET Pocket cores. The game logic of every core is untouched:
the changes are top-level wiring, Analogizer-only video taps that observe existing signals,
build-file entries and Pocket metadata.

Status: source integration only. **No core has been rebuilt in Quartus, fitted, timed or
tested on hardware in this branch**, and the release ZIPs and bitstreams in the repository
are still the pre-Analogizer builds.

## Shared layer: `common/analogizer/`

| File | Purpose |
|---|---|
| `bazset_analogizer.sv` | Wrapper instantiated once in each `core_top`. Answers the Analogizer config data slot, exposes the 0xF7 bridge read window, mixes SNAC pads into `cont1_key`/`cont2_key`, and drives the cartridge port. |
| `rtl/` | Analogizer RTL v1.4 (`openFPGA_Pocket_Analogizer` and its video/SNAC modules), as used in the Analogizer Xain'd Sleena core. |
| `analogizer.qip` | Adds the wrapper and RTL to a Quartus project (one `QIP_FILE` line per core). |
| `analogizer.sdc` | False paths for the Analogizer clock-domain synchronisers (the BAZSET SDCs only cut the APF clocks). |

The wrapper does the following:

- **Config slot.** `analogizer.bin` loads through data slot **10** at address `0xF7000000`. Its parameters are `0x1000000`, so the file lives in `Assets/analogizer/common/`. The wrapper acknowledges that slot itself and hides it from the core's own loader. No core uses slot 10, and every loader filters its bridge writes by address, so `0xF7xxxxxx` writes never reach it.
- **Always on.** There is no build macro. Without `analogizer.bin` the configuration register stays at 0.
- **SNAC mapping.** SNAC input is merged into the Pocket controller words according to the configured assignment:
  - P1→P1
  - P1→P2
  - P1/P2
  - swapped

  The controller type nibble is forced to "gamepad" when the Pocket reports none.
- **Blank Pocket screen.** This option only zeroes active-area pixels. The APF video control words are preserved.
- **Y/C constants.** These are computed per core clock: `round(f_sc · 2^40 / f_clk)`, with the burst window scaled from the 48 MHz reference.

One change was made to the upstream RTL. `openFPGA_Pocket_Analogizer.v` uses the generic
MiSTer-style HS/VS and HBlank/VBlank sampling, while the Xain'd Sleena copy samples on
every pixel.

## Per-core integration

| Core | Video clock | Visible px | Video source for Analogizer | Notes |
|---|---|---|---|---|
| Blood Warrior | 48 MHz | 320 | Native CE/RGB/HS/VS; HBlank/VBlank exported with the same 2-clock delay as the existing DE path | `SOURCE_SHA256.json` rehashed; `package_local.py` now expects `cartridge_adapter` 0 |
| B.Rap Boys | 48 MHz | 320 | Same pattern as Blood Warrior (M15 runtime) | `M15_SOURCE_SHA256.json` rehashed |
| Chack'n Pop | 48 MHz | 256 | `chack_pocket_glue` exports CE/HS/VS and splits the existing DE equation into HBlank/VBlank | `cartridge_adapter` −1 → 0 |
| Toki | 60 MHz | 256 | `emu.sv` exports CE/HBlank/VBlank/RGB from `toki_raster_counters`; HS/VS are rebuilt from the same counters because the Pocket build ties `VGA_HS/VS` to 0 | `cartridge_adapter` string `"0x80000000"` → integer 0 |
| Pack'n Bang Bang | 49.21875 MHz | 256 | New `rtl/packbang_analogizer_video.sv` observes the native pixel stream (fractional 4.9152 MHz CE, 320×256 total) | **Provisional sync**: the core defines no HS/VS, so the module places HS at h=272–295 and VS at lines 244–246 inside the existing blanking. `SOURCE_LOCK.json` rehashed; `package_pocket.py` expects 0 |
| Turtle Ship | jtframe | — | jtframe's own Analogizer path (`jtframe_analogizer`, `jtframe_pocket_anavideo`) | `JTFRAME_NO_ANALOGIZER` removed. Configured by **`crtcfg.bin`** in data slot **18** (`Assets/jtpatreon/common/`), as in the JT cores; platform `jtpatreon` added |
| CPS3 | — | — | Not integrated | Out of scope for this branch |

Every Analogizer core has `"analogizer"` (or `"jtpatreon"` for Turtle Ship) as its second
platform id. `cartridge_adapter` is integer 0 in all of them, because the Analogizer needs
cartridge-port power.

## User setup

1. Generate `analogizer.bin` with the Analogizer configuration utility (Pupdate / Analogizer
   tools) and place it in `Assets/analogizer/common/`.
2. For Turtle Ship, place `crtcfg.bin` (JT core configurator) in `Assets/jtpatreon/common/`.
3. With these cores the cartridge port is driven by the Analogizer interface. Use the
   Analogizer adapter, not a game cartridge.

## Verification done

- Verilator lint/elaboration of every modified `core_top` (vendor IP stubbed). The only errors
  left are the known upstream `BLKANDNBLK` constructs in the Analogizer SNAC module and in
  `fx68k`; Quartus accepts both.
- For Turtle Ship, `jtframe_analogizer` and `jtframe_pocket_anavideo` elaborate with the
  Analogizer enabled.
- `Blood_Warrior/verify_sources.py` and `B_Rap_Boys/verify_local_inputs.py` pass.
- `openfpga-validator@0.7.0` exits 0 on test ZIPs. Each test ZIP is the published release
  ZIP with only `core.json`/`data.json` replaced, for Blood Warrior, B.Rap Boys, Chack'n Pop,
  Pack'n Bang Bang and Turtle Ship. This checks metadata only; it is not a release
  validation, because the bitstreams are the old ones.

## Not done / to check before release

- Quartus build, fit and timing for every core. Blood Warrior's last recorded setup slack was
  0.122 ns, and the Kaneko cores are large.
- Hardware test of every video mode and SNAC type, especially the provisional Pack'n Bang
  Bang sync and Chack'n Pop's sync, which its source calls provisional.
- Turtle Ship: `build/` does not contain the jtframe-generated `jtframe_game_instance.v`
  included by `jtframe_pocket_top.v`. This predates this branch, and the file must be
  regenerated with the jtframe tool before Quartus can compile.
- Version numbers, release ZIPs and `RELEASE_VALIDATION.json` records are unchanged; they
  describe the pre-Analogizer builds.
