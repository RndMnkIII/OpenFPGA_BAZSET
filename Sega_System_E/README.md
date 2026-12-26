<a name="cabinet"></a>
<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#sega_system_e"><img src="../docs/assets/arcade/segasysteme-opa.png" alt="Sega System E Arcade Multi — Opa-Opa over the hills" width="800"></a>

# Sega System E Arcade Multi

**SEGA &middot; 1985-1988 &middot; ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.1-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.1-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_E/Sega_System_E_Pocket.zip)

[![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder_EXE-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_E/BAZSET_Sega_System_E_ROM_Builder.exe)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) &middot; [FPGA Source](source/) &middot; [All BAZSET Cores](../)

[Controls](#play-controls) &middot; [Setup](#pocket-setup) &middot; [Playing tips](#play-tips) &middot; [Hardware](#arcade-board) &middot; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#sega_system_e) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.1 (P003) · Horizontal and vertical**

Owner-tested; multiplayer and Dock not independently verified.

**One-credit challenge**

Try a clean corner in Hang-On Jr., then switch to Fantasy Zone II and practise lining up a ground target while dodging airborne enemies.

## Welcome to Sega System E Arcade Multi!

Nine selectable arcade sets, one Pocket core (including Astro Flash): the colorful worlds of Fantasy Zone II, Opa Opa's maze action, Hang-On Jr.'s racing, and classic puzzle and action games. BAZSET adapted the existing SMS_MiSTer System E FPGA implementation and confirmed P003 working on real Pocket hardware.

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/astrofl"><img src="../docs/assets/references/sega_system_e/mame/astrofl.png" alt="Astro Flash (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Astro Flash (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/astrofl">MAME set: astrofl</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fantzn2"><img src="../docs/assets/references/sega_system_e/mame/fantzn2.png" alt="Fantasy Zone II - The Tears of Opa-Opa (MC-8123, 317-0057) — original arcade gameplay screenshot" width="220"></a><br><b>Fantasy Zone II - The Tears of Opa-Opa (MC-8123, 317-0057)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fantzn2">MAME set: fantzn2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hangonjr"><img src="../docs/assets/references/sega_system_e/mame/hangonjr.png" alt="Hang-On Jr. (Rev. B) — original arcade gameplay screenshot" width="220"></a><br><b>Hang-On Jr. (Rev. B)</b><br><a href="https://data.spludlow.co.uk/mame/machine/hangonjr">MAME set: hangonjr</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/megrescu"><img src="../docs/assets/references/sega_system_e/mame/megrescu.png" alt="Megumi Rescue (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Megumi Rescue (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/megrescu">MAME set: megrescu</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/opaopa"><img src="../docs/assets/references/sega_system_e/mame/opaopa.png" alt="Opa Opa (MC-8123, 317-0042) — original arcade gameplay screenshot" width="220"></a><br><b>Opa Opa (MC-8123, 317-0042)</b><br><a href="https://data.spludlow.co.uk/mame/machine/opaopa">MAME set: opaopa</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ridleofp"><img src="../docs/assets/references/sega_system_e/mame/ridleofp.png" alt="Riddle of Pythagoras (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Riddle of Pythagoras (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ridleofp">MAME set: ridleofp</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/slapshtr"><img src="../docs/assets/references/sega_system_e/mame/slapshtr.png" alt="Slap Shooter — original arcade gameplay screenshot" width="220"></a><br><b>Slap Shooter</b><br><a href="https://data.spludlow.co.uk/mame/machine/slapshtr">MAME set: slapshtr</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/tetrisse"><img src="../docs/assets/references/sega_system_e/mame/tetrisse.png" alt="Tetris (Japan, System E) — original arcade gameplay screenshot" width="220"></a><br><b>Tetris (Japan, System E)</b><br><a href="https://data.spludlow.co.uk/mame/machine/tetrisse">MAME set: tetrisse</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/transfrm"><img src="../docs/assets/references/sega_system_e/mame/transfrm.png" alt="Transformer — original arcade gameplay screenshot" width="220"></a><br><b>Transformer</b><br><a href="https://data.spludlow.co.uk/mame/machine/transfrm">MAME set: transfrm</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/astrofl">astrofl</a></td><td>Astro Flash (Japan)</td><td>1986</td><td>Sega</td><td>1</td><td>256×192, rotate 0°, 59.92 Hz</td><td>Sega 315-5177 @ 5.37 MHz</td><td>Sega 315-5124 SMS1 VDP @ 10.74 MHz; Sega VDP PSG @ 3.58 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fantzn2">fantzn2</a></td><td>Fantasy Zone II - The Tears of Opa-Opa (MC-8123, 317-0057)</td><td>1988</td><td>Sega</td><td>1</td><td>256×192, rotate 0°, 59.92 Hz</td><td>MC-8123 @ 5.37 MHz</td><td>Sega 315-5124 SMS1 VDP @ 10.74 MHz; Sega VDP PSG @ 3.58 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hangonjr">hangonjr</a></td><td>Hang-On Jr. (Rev. B)</td><td>1985</td><td>Sega</td><td>1</td><td>256×192, rotate 0°, 59.92 Hz</td><td>Zilog Z80 @ 5.37 MHz</td><td>Sega 315-5124 SMS1 VDP @ 10.74 MHz; Sega VDP PSG @ 3.58 MHz</td><td>paddle; pedal</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/megrescu">megrescu</a></td><td>Megumi Rescue</td><td>1987</td><td>Sega / Exa</td><td>2</td><td>256×192, rotate 90°, 59.92 Hz</td><td>Zilog Z80 @ 5.37 MHz</td><td>Sega 315-5124 SMS1 VDP @ 10.74 MHz; Sega VDP PSG @ 3.58 MHz</td><td>dial, 2 button(s); dial</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/opaopa">opaopa</a></td><td>Opa Opa (MC-8123, 317-0042)</td><td>1987</td><td>Sega</td><td>2</td><td>256×192, rotate 0°, 59.92 Hz</td><td>MC-8123 @ 5.37 MHz</td><td>Sega 315-5124 SMS1 VDP @ 10.74 MHz; Sega VDP PSG @ 3.58 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ridleofp">ridleofp</a></td><td>Riddle of Pythagoras (Japan)</td><td>1986</td><td>Sega / Nasco</td><td>2</td><td>256×192, rotate 90°, 59.92 Hz</td><td>Zilog Z80 @ 5.37 MHz</td><td>Sega 315-5124 SMS1 VDP @ 10.74 MHz; Sega VDP PSG @ 3.58 MHz</td><td>dial, 2 button(s); dial</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/slapshtr">slapshtr</a></td><td>Slap Shooter</td><td>1986</td><td>Sega</td><td>1</td><td>256×192, rotate 0°, 59.92 Hz</td><td>Zilog Z80 @ 5.37 MHz</td><td>Sega 315-5124 SMS1 VDP @ 10.74 MHz; Sega VDP PSG @ 3.58 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/tetrisse">tetrisse</a></td><td>Tetris (Japan, System E)</td><td>1988</td><td>Sega</td><td>2</td><td>256×192, rotate 0°, 59.92 Hz</td><td>Zilog Z80 @ 5.37 MHz</td><td>Sega 315-5124 SMS1 VDP @ 10.74 MHz; Sega VDP PSG @ 3.58 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/transfrm">transfrm</a></td><td>Transformer</td><td>1986</td><td>Sega</td><td>1</td><td>256×192, rotate 0°, 59.92 Hz</td><td>Zilog Z80 @ 5.37 MHz</td><td>Sega 315-5124 SMS1 VDP @ 10.74 MHz; Sega VDP PSG @ 3.58 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Sega_System_E_Pocket.zip](Sega_System_E_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Action 1 / Accel. | Action 1 / Accel. |
| B | Action 2 | Action 2 |
| R | Pause | Pause |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.SegaSystemE/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Supported games

| Game | MAME input | Year (arcade) | Display |
| --- | --- | --- | --- |
| Fantasy Zone II | fantzn2.zip | 1988 | Horizontal |
| Hang-On Jr. | hangonjr.zip | 1985 | Horizontal |
| Megumi Rescue | megrescu.zip | 1987 | Vertical |
| Opa Opa | opaopa.zip | 1987 | Horizontal |
| Riddle of Pythagoras | ridleofp.zip | 1986 | Vertical |
| Slap Shooter | slapshtr.zip | 1986 | Horizontal |
| Tetris | tetrisse.zip | 1988 | Horizontal |
| Transformer | transfrm.zip | 1986 | Horizontal |

### Additional selectable ROM sets

These curated variants use the existing released FPGA hardware profiles. Parent ZIPs may be needed for split sets; availability in the builder is not a separate hardware-playtest claim.

| Game / variant | Matching MAME ZIP(s) |
| --- | --- |
| Astro Flash (Japan) | `astrofl.zip` + `transfrm.zip` |

[Compatibility dashboard](../docs/COMPATIBILITY.md) &middot; [What's new](../docs/WHATS_NEW.md) &middot; [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>
## Screenshots and arcade artwork

[View the colour marquee](../docs/assets/arcade/segasysteme-opa.png) · [Pocket preview](../docs/assets/marquees/segasysteme.png) · [Earlier Opa-Opa layout](https://github.com/bazset/OpenFPGA_BAZSET/blob/595ce33/docs/assets/arcade/segasysteme-marquee.webp)

<table><tr><td align="center"><img src="../docs/assets/references/sega_system_e/fantasy-zone-ii-gameplay-reference-6ee50d98.webp" alt="Fantasy Zone II gameplay reference" width="240"><br>Fantasy Zone II</td><td align="center"><img src="../docs/assets/references/sega_system_e/megumi-rescue-arcade-gameplay-6eeb7775.webp" alt="Megumi Rescue arcade gameplay" width="180"><br>Megumi Rescue</td></tr></table>

Historical references, not Pocket captures. [Fantasy Zone II gallery](https://www.mobygames.com/game/13332/fantasy-zone-ii/screenshots/) and [Megumi Rescue history](https://nicole.express/2023/megumi-rescue-thyself.html). The marquee features Opa-Opa artwork from [SEGA Forever](https://x.com/SEGAForever/status/1391123011017773057). Original artwork and trademarks belong to their rights holders.

<a name="guide-history"></a>

## Did you know?

- System E is closely related to the Master System, but uses two video processors and extra RAM.
- The first games date from 1985; Hang-On Jr. brings Sega's motorcycle racing to this board.
- Fantasy Zone II and Opa Opa use MC-8123 encrypted CPUs in the supported sets.
- Megumi Rescue and Riddle of Pythagoras use vertical displays and specialized controls.

Source: [MAME System E driver](https://github.com/mamedev/mame/blob/master/src/mame/sega/segae.cpp).

<a name="play-tips"></a>
<a name="guide-tips"></a>

## Playing tips

- **Fantasy Zone II:** Fly, shoot and bomb.
- **Hang-On Jr.:** Steer and accelerate.
- **Megumi Rescue:** Move the rescue trampoline.
- **Opa Opa:** Collect coins and navigate mazes.
- **Riddle of Pythagoras:** Move the paddle.
- **Slap Shooter:** Aim and shoot.
- **Tetris:** Rotate and clear lines.
- **Transformer:** Shoot and avoid hazards.

<a name="arcade-board"></a>
<a name="guide-board"></a>

## Original arcade hardware

| | Details |
| --- | --- |
| Main CPU | Z80 family (including MC-8123) |
| Video | Dual Sega 315-5124 VDPs |
| Audio | Dual PSG |
| Native raster | 256 x 192 |

## Game information

| | Details |
| --- | --- |
| Arcade games | 9 selectable sets |
| Arcade years | 1985–1988 |
| Arcade company | Sega |
| Genres | Racing, shooting, maze action and puzzles |
| Pocket port | BAZSET for Analogue Pocket |
| Pocket category | Arcade Multi |
| Release | 1.0.1 (P003) |
| Status | Owner-tested working |

<a name="play-controls"></a>
<a name="guide-buttons"></a>

## Pocket controls

<img src="../docs/assets/controls-segasysteme.svg" alt="Sega System E Pocket controls" width="850">

| Button | Action |
| --- | --- |
| D-pad | Move / steer |
| A | Action 1 / accelerator |
| B | Action 2 |
| Select | Insert coin |
| Start | Start |
| R | Pause |

Game-specific controls vary. Dock and multiplayer are not independently qualified.

<a name="pocket-setup"></a>
<a name="guide-install"></a>

## ROM Builder and installation

[Quick start](START_HERE.txt) · [Release checksums](RELEASE_SHA256.json) · [Pocket artwork guide](../docs/ROM_BUILDER_GUIDE.md#pocket-menu-artwork)

**Already installed?** Copy only `Platforms/_images/segasysteme.bin` from the ZIP to the same location on your SD card to update the menu picture. Your existing ROMs and saves can stay in place.

1. [Download the ROM-free Pocket ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_E/Sega_System_E_Pocket.zip).
2. Copy Cores, Platforms and Assets to the Pocket SD root.
3. Run the included [native Windows GUI ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_E/BAZSET_Sega_System_E_ROM_Builder.exe); choose your own lawful MAME archives and SD root.
4. The builder creates `Assets/segasysteme/bazset.SegaSystemE/roms/<set>.rom` (303,108 bytes each).
5. Launch Arcade Multi > Sega System E and select a game. Allow the original startup delay.

No game ROMs included. [Beginner ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md).

<a name="guide-source"></a>

## Developer information and credits

[FPGA source](source/) | [Build instructions](BUILD.md) | [Qualification](DEVELOPMENT.md) | [Checksums](RELEASE_SHA256.json) | [Licenses and notices](NOTICE.txt)

Original FPGA implementation: Ben's Sega Master System Papilio core and [SMS_MiSTer contributors](https://github.com/MiSTer-devel/SMS_MiSTer/tree/bb77fbd8deca57e384d276e0ddb0454ee0242d32). Thanks to Jose Tejada (JT89), Daniel Wallner, MikeJ, TobiFlex, Sean Riddle, Sorgelig (T80), Omar Cornut (SMS Boot Loader), and all contributors. Analogue Pocket adaptation, verification and packaging by BAZSET. Original component terms preserved.

---

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>


## Compatibility update

Compatibility update 1.0.1: Astro Flash (Japan). Existing FPGA bitstream unchanged. New ROMs are produced by the included Windows builder from your own MAME archives. No game ROMs included.
