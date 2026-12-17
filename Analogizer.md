<div align="center">

<img src="docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="200">

# OpenFPGA COLLECTION

### Analogizer support

**Analog video and original-controller (SNAC) support for the BAZSET Analogue Pocket arcade cores.**

![Platform](https://img.shields.io/badge/PLATFORM-Analogue_Pocket-2563eb?style=for-the-badge)
![Analogizer](https://img.shields.io/badge/ANALOGIZER-11_cores_build_in_CI-d97706?style=for-the-badge)
![Hardware](https://img.shields.io/badge/HARDWARE_TEST-Pending-555?style=for-the-badge)

[📚 Analogizer wiki](https://github.com/RndMnkIII/Analogizer/wiki) · [🧾 Supported cores and configuration](https://github.com/RndMnkIII/Analogizer/wiki/Supported-Cores-and-How-to-Configure-Them) · [RndMnkIII on X](https://x.com/RndMnkIII)

</div>

---

## Status

This repository adds [Analogizer](https://github.com/RndMnkIII/Analogizer/wiki) support to twelve BAZSET cores. Five carry the integration in git (Blood Warrior, B.Rap Boys, Chack'n Pop, Toki, Pack 'n Bang Bang); the other seven (Irem M62, Sega System E, Mysterious Stones, Nintendo 8080, Sunsoft Arcade Collection, Gorf, Wizard of Wor) get it generated at build time from the author's current sources (see [docs/ANALOGIZER_CI.md](docs/ANALOGIZER_CI.md)). The game logic of every core is untouched: the changes are top-level wiring, Analogizer-only video taps that only observe existing signals, build-file entries and Pocket metadata. Every modified source file carries a dated modification notice, and every change is listed in [Changes made to each core](#changes-made-to-each-core).

**Built in GitHub Actions, not tested on hardware.** On 2026-12-15 the cores were compiled for the first time with Quartus Prime Lite 17.0.2 in GitHub Actions (see [Quartus results](#quartus-results) and [docs/ANALOGIZER_CI.md](docs/ANALOGIZER_CI.md)): Chack'n Pop, Toki, Pack 'n Bang Bang and Blood Warrior (with a recorded fitter seed) meet timing, and so do seven more cores whose support is generated at build time (Irem M62, Sega System E, Mysterious Stones, Nintendo 8080, Sunsoft with a recorded seed, Gorf, Wizard of Wor); B.Rap Boys, Taito L, UPL and Mr. Do! Castle Family do not fit with the Analogizer layer, and Krull misses timing already without it. Dragon Gun and Locked 'n Loaded were reviewed on 2026-12-17 and are not built (see [Quartus results](#quartus-results)). No core has been tested on hardware for this change. The release ZIPs and bitstreams in the repository are still the pre-Analogizer builds, and the release versions, qualifications and `RELEASE_VALIDATION.json` records still describe those builds. Do not treat any Analogizer build as a qualified release until it has its own Quartus timing check, hardware test and validated ZIP (see [Adding or changing core code](#adding-or-changing-core-code)).

## Where to learn more

| Resource | Link |
|---|---|
| Analogizer wiki (setup, adapters, configuration) | [github.com/RndMnkIII/Analogizer/wiki](https://github.com/RndMnkIII/Analogizer/wiki) |
| Supported cores, compatible SNAC controllers, video outputs and the three configuration methods | [Supported Cores and How to Configure Them](https://github.com/RndMnkIII/Analogizer/wiki/Supported-Cores-and-How-to-Configure-Them) |
| News and updates from the Analogizer author | [RndMnkIII on X](https://x.com/RndMnkIII) |

The wiki is the authoritative reference for the adapter itself. This page documents only what the BAZSET cores implement.

## Supported cores

<table>
<tr>
<th align="left">Core</th>
<th align="left">Video clock</th>
<th align="left">Visible pixels</th>
<th align="left">Analogizer video source</th>
<th align="left">Notes</th>
</tr>
<tr>
<td><a href="Blood_Warrior/">Blood Warrior</a></td>
<td>48 MHz</td>
<td>320</td>
<td>Native pixel enable, RGB, HS and VS. HBlank and VBlank are exported with the same two-clock delay as the existing DE path.</td>
<td>Last recorded setup slack of the R16 release: 0.122 ns, so the rebuilt design needs a careful timing check. <code>SOURCE_SHA256.json</code> re-hashed.</td>
</tr>
<tr>
<td><a href="B_Rap_Boys/">B.Rap Boys</a></td>
<td>48 MHz</td>
<td>320</td>
<td>Same pattern as Blood Warrior (M15 runtime project).</td>
<td>The distributed M15 preview already has negative minimum slack and is not timing-qualified. <code>M15_SOURCE_SHA256.json</code> re-hashed.</td>
</tr>
<tr>
<td><a href="Chack_n_Pop/">Chack'n Pop</a></td>
<td>48 MHz</td>
<td>256</td>
<td><code>chack_pocket_glue</code> exports the pixel enable, HS and VS, and splits the existing DE equation into HBlank and VBlank.</td>
<td>Sync timing is the one the core source itself calls provisional. <code>cartridge_adapter</code> changed from −1 to 0.</td>
</tr>
<tr>
<td><a href="Toki/">Toki</a></td>
<td>60 MHz</td>
<td>256</td>
<td><code>emu.sv</code> exports the pixel enable, HBlank, VBlank and RGB from <code>toki_raster_counters</code>, with the native T544 syncs.</td>
<td>Development source preview, no release ZIP. <code>cartridge_adapter</code> changed from the string <code>"0x80000000"</code> to integer 0.</td>
</tr>
<tr>
<td><a href="Pack_n_Bang_Bang/">Pack 'n Bang Bang</a></td>
<td>49.21875 MHz</td>
<td>256</td>
<td>New <code>rtl/packbang_analogizer_video.sv</code> observes the native pixel stream (fractional 4.9152 MHz enable, 320 × 256 total).</td>
<td><strong>Provisional sync.</strong> The core defines no HS or VS, so the module places HS at h = 272–295 and VS at lines 244–246 inside the existing blanking. <code>SOURCE_LOCK.json</code> re-hashed.</td>
</tr>
<tr>
<td><a href="Irem_M62/">Irem M62</a></td>
<td>40 MHz</td>
<td>384</td>
<td><strong>Generated at build time</strong> from the author's sources. <code>m62_pocket_glue</code> exports the board clock, pixel enable, syncs, blanks and RGB.</td>
<td>Meets timing in CI (setup +2.11 ns).</td>
</tr>
<tr>
<td><a href="Sega_System_E/">Sega System E</a></td>
<td>53.693175 MHz</td>
<td>256</td>
<td><strong>Generated at build time</strong> from the author's sources. <code>systeme_pocket_glue</code> exports the clock, pixel enable, syncs, blanks and the 12-bit colour widened to RGB.</td>
<td>Meets timing in CI (setup +1.93 ns). The build adds a link for <code>rtl/mboot.mif</code>.</td>
</tr>
<tr>
<td><a href="Mysterious_Stones/">Mysterious Stones</a></td>
<td>48 MHz</td>
<td>256</td>
<td><strong>Generated at build time</strong> from the author's sources. <code>stones_adapter</code> exports the raster, passed up through <code>stones_pocket_glue</code>.</td>
<td>Meets timing in CI (setup +5.54 ns).</td>
</tr>
<tr>
<td><a href="Nintendo_8080/">Nintendo 8080</a></td>
<td>50.4 MHz</td>
<td>256</td>
<td><strong>Generated at build time</strong> from the author's sources. <code>n8080_adapter</code> exports the native raster (clock, pixel enable, syncs, blanks and RGB).</td>
<td>Meets timing in CI (setup +2.16 ns).</td>
</tr>
<tr>
<td><a href="Sunsoft_Arcade_Collection/">Sunsoft Arcade Collection</a></td>
<td>40 MHz</td>
<td>256</td>
<td><strong>Generated at build time</strong> from the author's sources. <code>sunsoft_adapter</code> exports the native raster (clock, pixel enable, syncs, blanks and RGB).</td>
<td>Meets timing in CI with fitter seed 2 (setup +5.36 ns).</td>
</tr>
<tr>
<td><a href="Gorf/">Gorf</a></td>
<td>14.318 MHz</td>
<td>360</td>
<td><strong>Generated at build time</strong> from the author's sources. <code>gorf_pocket_glue</code> exports the clock, pixel enable, syncs, blanks and RGB.</td>
<td>Meets timing in CI (setup +5.01 ns).</td>
</tr>
<tr>
<td><a href="Wizard_of_Wor/">Wizard of Wor</a></td>
<td>14.318 MHz</td>
<td>360</td>
<td><strong>Generated at build time</strong> from the author's sources. The same <code>gorf_pocket_glue</code> module of its own project.</td>
<td>Meets timing in CI (setup +3.78 ns).</td>
</tr>
</table>

**No build:** Taito L System, UPL Arcade Collection and Mr. Do! Castle Family do not fit in the device with the Analogizer layer, and Krull does not meet timing even without it (see [Quartus results](#quartus-results)). **Reviewed, not built:** [Dragon Gun](Dragon_Gun/) and [Locked 'n Loaded](Locked_n_Loaded/), which are too close to the size of the device. **Not included:** [Turtle Ship](Turtle_Ship/) (a jtframe core), [Capcom CPS III](CPS3/) (out of scope) and the cores not listed here.

Every Analogizer core lists `"analogizer"` as its second platform id and uses the integer `0` for `core.framework.hardware.cartridge_adapter`, because the Analogizer needs cartridge-port power. This follows the [BAZSET release rules](AGENTS.md).

## What you need

1. An Analogizer adapter on the Pocket's cartridge port. See the [wiki](https://github.com/RndMnkIII/Analogizer/wiki) for details of the adapter. A game cartridge cannot be used at the same time.
2. An `analogizer.bin` configuration file made with **Pupdate**, placed on the SD card in `Assets/analogizer/common/`. The [wiki page on supported cores](https://github.com/RndMnkIII/Analogizer/wiki/Supported-Cores-and-How-to-Configure-Them) explains this and the other configuration methods.
3. Your own lawful game ROMs, prepared with the core's ROM Builder as before. No game ROMs are distributed here. The community builds install as their own core, `RndMnkIII.<Name>_Analogizer`, next to the original one; only Irem M62 and Sega System E read their ROMs from the core's own folder, so their `roms` folder has to be copied from the original core's folder to the new one (the other cores use `Assets/<platform>/common/`, which both cores share; see [docs/ANALOGIZER_CI.md](docs/ANALOGIZER_CI.md)).

Without `analogizer.bin` the Analogizer configuration register stays at 0 and the core behaves as a normal Pocket core. There is no build macro: the support is always compiled in.

## Video outputs and controllers

The Analogizer RTL v1.4 in `common/analogizer/rtl/` implements these options. The wiki lists which of them a given adapter revision supports.

| Setting in `analogizer.bin` | Values implemented |
|---|---|
| Video type | RGBS, RGsB, YPbPr, Y/C (NTSC and PAL), and scandoubler modes: none, scanlines 25 %, 50 %, 75 %, and HQ2x |
| Pocket screen | Optional blanking of the Pocket display (only active-area pixels are zeroed; the APF video control words are preserved) |
| SNAC controller | Disabled, DB15 (normal and fast), NES, SNES (and swapped), PC Engine 2-button, 6-button and multitap, PlayStation (125 kHz and 250 kHz, digital and analog), N64 pads (Joybus, up to four; see [N64 controllers](#n64-controllers-joybus)) |
| Controller assignment | SNAC P1 → P1, SNAC P1 → P2, SNAC P1 and P2, swapped |

PS/2 keyboard and mouse support in the Analogizer RTL is not connected by the BAZSET wrapper; only gamepad words are mixed. Analog sticks map to the D-pad.

## N64 controllers (Joybus)

Up to four Nintendo 64 controllers can be used on the SNAC port. They are one more SNAC controller type, value **`0x15`** in the SNAC controller type field of `analogizer.bin` (bits 4:0 of the first configuration word); the Analogizer Configurator offers it (0x14 there is the JVS IO board, which is why the N64 type is not 0x14). The engine is `common/analogizer/rtl/analogizer_n64.sv`; its bit timing and pin map are those of the N64 SNAC support in MIRLO64 (same author).

**Hardware.** The N64 SNAC board with its cable harness, on adapter configuration A. The Joybus is one wire a pad, with a pull-up to 3.3 V on the board; the FPGA never drives a 1, it either pulls the line low or lets it go.

| Port | Cartridge-port pin | SNAC signal | Direction control |
|---|---|---|---|
| 1 | `cart_tran_pin30` | IO5 | its own |
| 2 | `cart_tran_pin31` | IO6 | its own |
| 3 | `cart_tran_bank0[4]` | IO3 | bank 0 (one direction for its bits) |
| 4 | `cart_tran_bank0[7]` | IN4 | bank 0 (one direction for its bits) |

**How it reads them.** One port at a time, never two at once. Each port has a 250 µs slot, and a poll sends the controller-state command `0x01` and reads the 4-byte reply (a bit is a 4 µs cell: 1 = 1 µs low, 0 = 3 µs low; each reply bit is read 2 µs after its falling edge). A poll of a pad takes about 165 µs (its reply delay is a few µs) and 135 µs for an empty port, well inside the slot. While port 3 or 4 is pulled low, bank 0 is an output with the other bits held high (the level the pull-up gives); the rest of the time it is an input, so a controller's reply is never fought. A pad counts as present after one good reply and until 32 polls in a row have none; an absent pad reads as no buttons.

**How many pads.** The core decides: the `N64_PADS` parameter of `bazset_analogizer` (1 to 4, default 2) is the number of ports polled. Ports above it are never driven or read, and a round is `N64_PADS` x 250 µs (500 µs for two players, so each pad is read about every half millisecond). Players 1 and 2 go through the usual assignment table into `cont1_key` and `cont2_key`. The wrapper looks only at the two low bits of the assignment, so the four-player entries of the configurator (4 and 5) act as 0 and 1 here; choose "SNAC P1,P2 -> Pocket P1,P2" (2). Players 3 and 4 come out as the 16-bit words `snac_p3_key` and `snac_p4_key` (clk_74a, same bit layout as the low half of a Pocket controller word); a two-player core leaves them unconnected. None of the five current cores uses them.

**Mapping to the Pocket keys.** The stick counts as the D-pad beyond ±32 (its range is about ±80); `STICK_TH` in `analogizer_n64.sv` changes the threshold. The pad's reset flag (L + R + Start) is dropped. The unsigned stick words `p1_joy_state` and `p2_joy_state` are also filled, centred on `0x80`, for a core that wants the stick as such.

| N64 | Pocket key |
|---|---|
| D-pad, or stick beyond ±32 | Up, Down, Left, Right |
| A, B | A, B |
| C-Left, C-Up | X, Y |
| C-Down, C-Right | L2, R2 |
| L, R | L1, R1 |
| Z | Select (the coin input in the arcade cores) |
| Start | Start |

As with every SNAC type, a player taken by the SNAC assignment replaces the Pocket's own controls for that player; with no pad on that port the player gets no input.

## Shared layer: `common/analogizer/`

| File | Purpose |
|---|---|
| `bazset_analogizer.sv` | Wrapper instantiated once in each `core_top`. Answers the Analogizer configuration data slot, exposes the `0xF7` bridge read window, merges SNAC pads into `cont1_key` and `cont2_key`, and drives the cartridge port. It also defines `bazset_sync`, the 3-stage synchroniser used for every clock-domain crossing in the layer. |
| `rtl/` | Analogizer RTL v1.4 (`openFPGA_Pocket_Analogizer` and its video and SNAC modules) by RndMnkIII, with the upstream component notices in each file. |
| `rtl/analogizer_n64.sv` | N64 Joybus engine for up to four pads, called from the SNAC module for controller type `0x15` (see [N64 controllers](#n64-controllers-joybus)). |
| `sim/n64/` | Verilator benches for the N64 engine and for its connection to the SNAC module (`run.sh`, `run_snac.sh`). Not part of any build. |
| `analogizer.qip` | Adds the wrapper and RTL to a Quartus project (one `QIP_FILE` line per core). |
| `analogizer.sdc` | False paths for the Analogizer clock-domain synchronisers (`bazset_sync` first stages). The BAZSET SDC files only cut the APF clocks. |

How the wrapper behaves:

- **Configuration slot.** `analogizer.bin` loads through data slot 10 at address `0xF7000000` (parameters `0x1000000`). The wrapper acknowledges that slot itself and hides it from each core's own loader. No core uses slot 10, and the loaders reject any other slot.
- **Controller type.** When the Pocket reports no controller type, the wrapper reports a gamepad (type 2) so the SNAC pads are seen.
- **Y/C constants.** They are computed per core clock as `round(f_sc · 2^40 / f_clk)`, with the burst window scaled from the 48 MHz reference.
- **One edit to the upstream RTL.** `openFPGA_Pocket_Analogizer.v` uses the generic MiSTer-style HS/VS and HBlank/VBlank sampling, because the copy written for the Xain'd Sleena core samples on every pixel.

## Changes made to each core

Date of all changes below: **2026-12-10**, by Javier (RndMnkIII). This list, together with the one-line notice at the top of each changed source file, is the modification record that the licenses of these cores ask for (GNU GPL §2(a) in the version 2 license texts, §5(a) in version 3). Files whose format has no comments (JSON, hash manifests) are recorded here only.

| Core | Changed file | Change |
|---|---|---|
| Blood Warrior | `source/core/core_top.sv` | Instantiates `bazset_analogizer`. |
| | `source/core/bloodwar_pocket_game.sv`, `bloodwar_pocket_native_boot.sv` | Export HBlank and VBlank for the Analogizer video path. |
| | `source/bloodwar_pocket.qsf` | Adds `common/analogizer/analogizer.qip`. |
| | `source/sources.f` | Adds the `common/analogizer` source files to the simulation and lint list. |
| | `package_local.py` | Asserts `cartridge_adapter == 0`. |
| | `metadata/Cores/bazset.BloodWarrior/core.json`, `data.json` | Analogizer platform id, `cartridge_adapter` 0, config data slot. |
| | `SOURCE_SHA256.json` | Hashes updated. |
| B.Rap Boys | `source/Brap_Boys_Pocket_P001/fpga_m15_runtime/core/core_top.sv` | Instantiates `bazset_analogizer`. |
| | `source/Brap_Boys_Pocket_P001/rtl/brap_pocket_game.sv`, `verification/m14_rtl/brap_pocket_native.sv` | Export HBlank and VBlank for the Analogizer video path. |
| | `source/Brap_Boys_Pocket_P001/fpga_m15_runtime/brap_pocket.qsf` | Adds `analogizer.qip`. |
| | `metadata/Cores/bazset.BRapBoys/core.json`, `data.json` | Analogizer platform id, `cartridge_adapter` 0, config data slot. |
| | `M15_SOURCE_SHA256.json` | Hashes updated. |
| Chack'n Pop | `apf/src/fpga/core/core_top.v` | Instantiates `bazset_analogizer`. |
| | `apf/src/fpga/core/chack_pocket_glue.sv` | Exports native video timing and RGB for the Analogizer video path. |
| | `apf/src/fpga/ap_core.qsf` | Adds `analogizer.qip`. |
| | `apf/core.json`, `apf/data.json` | Analogizer platform id, `cartridge_adapter` −1 → 0, config data slot. |
| Toki | `apf/src/fpga/core/core_top.v` | Instantiates `bazset_analogizer`. |
| | `apf/src/fpga/core/toki_pocket_io.sv`, `game/hardware/T1357_FAST_ROM_RESTART_SAFE/emu.sv` | Export native video timing and RGB for the Analogizer video path. |
| | `apf/src/fpga/ap_core.qsf` | Adds `analogizer.qip`; SignalTap disabled. |
| | `apf/core.json`, `apf/data.json` | Analogizer platform id, `cartridge_adapter` `"0x80000000"` → 0, config data slot. |
| Pack 'n Bang Bang | `source/core/core_top.sv` | Instantiates `bazset_analogizer`. |
| | `source/rtl/packbang_pocket_system.sv` | Exports video signals to the new module. |
| | `source/rtl/packbang_analogizer_video.sv` | **New file.** Derives CE, HS, VS, HBlank and VBlank from the native pixel stream. |
| | `source/ap_core.qsf` | Adds `analogizer.qip` and the new module; SignalTap disabled and the `stp1.stp` references removed (that file is not in the repository). |
| | `source/apf_source_files.f` | Adds the new module and the `common/analogizer` source files to the file list. |
| | `tools/package_pocket.py` | Asserts `cartridge_adapter == 0`. |
| | `source/metadata/core.json`, `data.json` | Analogizer platform id, `cartridge_adapter` 0, config data slot. |
| | `source/SOURCE_LOCK.json` | Hashes updated. |
| | `tools/report_failing_paths.tcl`, `tools/TIMING.md` | **New.** Diagnostic script that dumps the failing timing paths of a finished compile, and how to run it. Not part of the core or the release ZIP. |
| All cores | `common/analogizer/` | **New directory.** Shared wrapper, constraints and Analogizer RTL. Revised on 2026-12-11 after the first Pack 'n Bang Bang timing report (see [Quartus results](#quartus-results)): (1) `bazset_analogizer.sv` defines `bazset_sync`, the APF `synch_3` with `AUTO_SHIFT_REGISTER_RECOGNITION OFF`, and uses it for all its crossings; `openFPGA_Pocket_Analogizer.v` uses it for the configuration synchroniser; (2) `rst_apf` no longer has an asynchronous clear from `pll_locked`, and both reset inputs go through `bazset_sync`; (3) `analogizer.sdc` and `analogizer.qip` follow the rename, so the layer no longer needs `synch_3` from the core. The three source manifests that list these files were re-hashed. Added on 2026-12-11: (4) N64 controller type `0x15` (`rtl/analogizer_n64.sv`, a new `N64_PADS` parameter, outputs `snac_p3_key` and `snac_p4_key`); the two source lists that name the shared files (`Blood_Warrior/source/sources.f`, `Pack_n_Bang_Bang/source/apf_source_files.f`) and the three manifests were updated for it. |

SignalTap was switched off in the Quartus projects of Toki and Pack 'n Bang Bang (it was on in both); it is a build setting, not a logic change. Compiled bitstreams, ROM builders and release ZIPs were not changed.

## Adding or changing core code

These are the rules the original author documents in this repository ([AGENTS.md](AGENTS.md), each core's `BUILD.md` and `LICENSE`). Follow them for any change to a core, Analogizer-related or not.

1. **Keep the structure and every notice.** Keep the existing directory layout and all upstream license notices, provenance files and `NOTICE.txt` content. Do not remove or rewrite another author's header.
2. **Mark every change.** The core licenses require that modified files carry a prominent notice that you changed them and the date. Put one comment line at the top of the file, like the ones already in the Analogizer changes, and add the change to the table above for files that cannot hold comments:

   ```systemverilog
   // Modified 2026-12-10 by Javier (RndMnkIII): <what changed>. See Analogizer.md.
   ```

3. **Update the source identity records and re-verify.** Re-hash the changed files in the core's manifest, then run its check:

   | Core | Record | Check |
   |---|---|---|
   | Blood Warrior | `SOURCE_SHA256.json` | `python verify_sources.py` in `Blood_Warrior/` |
   | B.Rap Boys | `M15_SOURCE_SHA256.json` | `python verify_local_inputs.py` in `B_Rap_Boys/` |
   | Pack 'n Bang Bang | `source/SOURCE_LOCK.json` | Compare each listed SHA-256 with the file |
   | Chack'n Pop, Toki | None | Follow the core's README |

   The hash manifests of Blood Warrior and B.Rap Boys describe the frozen release source, so a legitimate change must be re-hashed, not worked around.
4. **Build with Quartus Prime Lite 17.0.x** for the 5CEBA4F23C8 and follow the core's `BUILD.md` or README. Check the Map, Fit, STA and Assembly reports. Blood Warrior requires non-negative timing in all corners before assembly. A local build needs its own timing check: only a distributed release is bound to the Quartus receipt it shipped with, and a fresh compile can give a different placement.
5. **Package.** Compress the RBF, reverse the bit order of every byte to make `bitstream.rbf_r`, and build the ZIP with the core's packaging script (it expects `cartridge_adapter` 0 for the Analogizer cores). Keep the SD-card layout at the ZIP root.
6. **Validate the exact ZIP** before using or sharing it:

   ```sh
   npx --yes openfpga-validator@0.7.0 check path/to/Core_Pocket.zip
   ```

   Require exit code 0, review warnings, and never report a pass that was not actually run. Do not publish unvalidated builds.
7. **Test on hardware** when possible. A schema pass does not prove correct gameplay or video timing.
8. **Documentation-only changes** must not alter the core, ROM builder, source or ZIP. No game ROMs may be added to the repository. Submission to the openFPGA Library is done only on the repository maintainer's request.

## Building in GitHub Actions

`.github/workflows/analogizer-build.yml` compiles the Analogizer cores with Quartus in GitHub, checks timing, packages the result on top of the published ZIP of each core and runs the Library validator on the exact ZIP. Run it from **Actions → Analogizer build**. The cores and their Quartus projects are listed in `.github/analogizer/cores.json`; how it works and its limits are in [docs/ANALOGIZER_CI.md](docs/ANALOGIZER_CI.md). The ZIPs it produces are community builds: they are not the author's releases and have not been tested on hardware.

## Licenses and provenance

- Each core keeps its own license files and notices. Nothing in this branch changes them. The Blood Warrior, B.Rap Boys and Chack'n Pop folders carry a GNU GPL version 2 license text, Pack 'n Bang Bang carries version 3, and individual source files carry their own SPDX identifiers. Toki has no top-level license file for the BAZSET code; its upstream component licenses and provenance notes (for example the `PROVENANCE.md` files under `game/vendor/`) apply.
- `common/analogizer/bazset_analogizer.sv` and `analogizer.qip` are marked `GPL-3.0-or-later`.
- The Analogizer RTL in `common/analogizer/rtl/` is by RndMnkIII and incorporates components from other authors (for example MiSTer scandoubler, HQ2x and Y/C modules, whose GPL notices remain in their files). Their notices are retained unchanged.
- The Analogizer adapter and its documentation are by RndMnkIII; see the wiki linked above.

## Verification performed on this branch

- Verilator elaboration of every modified `core_top` with vendor IP stubbed. The only errors left are the known upstream `BLKANDNBLK` constructs in the Analogizer SNAC module and in `fx68k`, which Quartus accepts.
- Verilator benches of the N64 controller type (`common/analogizer/sim/n64/`): the engine against four bit-level controller models on pulled-up lines (command and cell timing measured on the wire, one line at a time, bank 0 never driving a 1 into a reply, every port polled once a round, buttons, stick threshold, pad taken out and put back, a line stuck low, reply delays of 2 to 90 µs, pad speeds of −4 % to +4 %) at 49.22, 50, 62.5 and 98.45 MHz with one to four ports, and the SNAC module with type `0x15` (pins and player words). Deliberately broken copies of the engine are caught by the benches.
- `python verify_sources.py` (Blood Warrior), `python verify_local_inputs.py` (B.Rap Boys) and the Pack 'n Bang Bang `SOURCE_LOCK.json` comparison pass after the notices were added.
- `openfpga-validator@0.7.0` exited 0 on test ZIPs for Blood Warrior, B.Rap Boys, Chack'n Pop and Pack 'n Bang Bang. Each test ZIP is the published release ZIP with only `core.json` and `data.json` replaced, so this checks metadata only and is not a release validation. Toki has no release ZIP in the repository.

**N64 benches, re-run on 2026-12-16** (Verilator 5.054; with g++ 13 the build needs `-CFLAGS "-std=c++20 -fcoroutines"` for `--timing`): the engine bench passes in its six clock and pad-count configurations and the SNAC-connection bench in its four. The SNAC bench now also checks the C-Left, C-Up and C-Down mapping (X, Y, L2). **Not done for the N64 controller type:** any test with a real N64 controller or SNAC board. The type is compiled into every core through `bazset_analogizer`, and the Quartus builds above include it.

**Not done:** a build of B.Rap Boys with the Analogizer layer (it does not fit, see below); and hardware tests of every video mode and SNAC type, especially the provisional Pack 'n Bang Bang and Chack'n Pop sync.

## Quartus results

**Pack 'n Bang Bang, first compile, 2026-12-11** (Quartus Prime Lite 17.1.0 Build 590, which differs from the 17.0.x the core documents). Analysis and synthesis, fitting and assembly succeeded; 8,863 of 18,480 ALMs (48 %), 288 of 308 RAM blocks (94 %), pins 224 of 224. Timing was **not** met in the slow-corner analysis: setup slack −10.363 ns on `clk_74a` (TNS −692), −3.543 ns on the 49.22 MHz game clock (TNS −105), hold −0.172 ns (fast 0 °C model) and recovery −4.484 ns (one endpoint).

The path report (`report_failing_paths.tcl`, see [`Pack_n_Bang_Bang/tools/TIMING.md`](Pack_n_Bang_Bang/tools/TIMING.md)) showed that every failing path belongs to the Analogizer layer, none to the core:

| Violation | Path | Cause |
|---|---|---|
| Setup into `clk_74a` (all of the TNS) and the hold failure | `snac_game_cont_type[*]` (game clock) to `synch_3:cfg_s` | Quartus 17.1 turned the first stage of this synchroniser into M10K shift-register RAM (`altshift_taps`). The register names that `analogizer.sdc` cuts no longer exist, so the crossing was left timed against a 0.04 ns clock relationship. |
| Setup into the game clock (all of the TNS) | `analogizer_config[*]`, `i_busyr`, bridge `reset_n` (`clk_74a`) to the `scanlines_analogizer` shift-register RAM | The first stages of `analogizer_sync` and of the reset synchroniser were merged into the same kind of RAM, with the same result. |
| Recovery | `por[2]` to `rst_apf` | The wrapper's asynchronous clear of `rst_apf` from `pll_locked`. |

A RAM input register as first stage is also not a proper synchroniser, so this was a hardware risk as well as a timing report problem. The fixes are the three revisions listed in the change log for `common/analogizer/`. The Quartus report files themselves were not added to the repository.

**GitHub Actions, 2026-12-15** (Quartus Prime Lite **17.0.2 Build 602**, image `raetro/quartus:17.0`, the version named in the cores' `.qsf`; workflow [`analogizer-build.yml`](.github/workflows/analogizer-build.yml)). The first compile of Chack'n Pop, Pack 'n Bang Bang, Toki and Blood Warrior missed timing by 6.3 to 7.1 ns on **one** path in each, the same one: `rst_apf` (clk_vid) to `i_busyr` in `openFPGA_Pocket_Analogizer` (clk_74a), an uncut crossing of a reset that belonged to the wrong clock domain. `bazset_analogizer.sv` now builds `rst_74a` (reset and PLL lock synchronised into clk_74a) and a new input `i_rst_74a` resets `i_busyr`. After that:

| Core | With Analogizer | Same compile without it (`main`) |
|---|---|---|
| Chack'n Pop | meets timing (worst setup +2.0 ns) | meets timing |
| Toki | meets timing | meets timing |
| Pack 'n Bang Bang | meets timing | meets timing |
| Blood Warrior | misses by 0.39 ns on the SDRAM data inputs (`dram_dq` to the PHY) with the project's seed; **fitter seed 2 meets timing** (worst setup +0.234 ns; seed 6 +0.157 ns; seeds 1, 3, 4 and 5 miss) | meets timing, but by only +0.107 ns |
| B.Rap Boys | **does not fit**: the fitter needs 2164 LABs and the device has 1848 | fits, but misses timing by 0.25 ns |

**The other cores, generated at build time** (same tool version, 2026-12-15). These cores carry no Analogizer code in git: [`tools/analogizer_ci/apply_analogizer.py`](tools/analogizer_ci/apply_analogizer.py) adds the layer to the author's current sources inside the job (see [docs/ANALOGIZER_CI.md](docs/ANALOGIZER_CI.md#generated-integration-no-rework-when-the-author-commits)).

| Core | With Analogizer | Notes |
|---|---|---|
| Irem M62 | meets timing (setup +2.11 ns, hold +0.08 ns) | |
| Sega System E | meets timing (+1.93 / +0.12 ns) | needs a link for `rtl/mboot.mif` |
| Mysterious Stones | meets timing (+5.54 / +0.11 ns) | |
| Nintendo 8080 | meets timing (+2.16 / +0.07 ns) | |
| Sunsoft Arcade Collection | meets timing with fitter seed 2 (+5.36 / +0.12 ns) | the project's seed misses hold by 0.04 ns on a path inside the core |
| Gorf | meets timing (+5.01 / +0.11 ns) | |
| Wizard of Wor | meets timing (+3.78 / +0.12 ns) | |
| Taito L System | **does not fit** (more than the 308 M10K blocks) | the original also misses timing by 0.65 ns in this flow |
| UPL Arcade Collection | **does not fit** (2042 LABs needed, 1848 available) | the original fits with 85 % of the ALMs |
| Mr. Do! Castle Family | **does not fit** (more than the 308 M10K blocks) | |
| Krull | misses timing by 4.86 ns | the original misses by 6.29 ns, so it is not caused by the layer |

**Reviewed, not built** (2026-12-17, found by the upstream sync). [Dragon Gun](Dragon_Gun/) and [Locked 'n Loaded](Locked_n_Loaded/) have no community build. The numbers are the author's own, from the `evidence/` folder of each core:

| Core | Author's fit | Author's timing | Analogizer |
|---|---|---|---|
| Dragon Gun | 15,840 of 18,480 ALMs, 302 of 308 M10K, 43 of 66 DSP | four corners, setup +0.055 ns, hold +0.109 ns | **not built**: not expected to fit |
| Locked 'n Loaded | 15,811 of 18,480 ALMs, 302 of 308 M10K, 39 of 66 DSP | four corners, setup +0.209 ns, hold +0.036 ns | **not built**: not expected to fit |

This is an estimate, not a fit of these two cores. Both are in the size class of UPL, which fits with 85 % of the ALMs and needed 2,042 LABs with the layer against 1,848 available, and the layer's own M10K blocks (about 7) would take the total past 308. They have no standard `core_top.v` (the top is `dg_pocket_apf_top_resource_p006`, with its own asset loader and bridge logic), so the generator cannot patch them, and a hand integration would have to change the asset loading of releases the author has tested on hardware. They are not in `.github/analogizer/cores.json`. If a later release of either core is smaller, it can be reviewed again.

The layer costs about 1,900 ALMs and a few M10K blocks (measured on Sunsoft: 4,315 to 6,192 ALMs). A core that is already close to the size of the device will not fit. Disabled cores can still be built by naming their id in *Run workflow*.

Each job that met timing also assembled the compressed RBF, packaged it on top of the published ZIP and passed `openfpga-validator@0.7.0`. The bitstreams are untested on hardware. B.Rap Boys needs a decision on what the Analogizer layer may give up there (the scandoubler, HQ2x and Y/C paths are always present in the layer) or on the core's own size; it is switched off in `.github/analogizer/cores.json` until then and builds only when named. A fitter seed is valid only for the exact source it was found with.

---

<div align="center">

## Follow BAZSET

Follow for new arcade cores, betas, development updates and community discussions.

[![Patreon](https://img.shields.io/badge/FOLLOW-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset)
[![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

**Happy Gaming!**

</div>
