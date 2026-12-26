<a name="cabinet"></a>
<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#seicross"><img src="../docs/assets/marquees/seicross-color.webp" alt="Seicross original title artwork" width="800"></a>

# Seicross Arcade Multi

**NICHIBUTSU / ALICE &middot; 1981-1984 &middot; ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.2-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.2-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Seicross/Seicross_Pocket.zip)

[![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder_EXE-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Seicross/BAZSET_Seicross_ROM_Builder.exe)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) &middot; [FPGA Source](source/) &middot; [All BAZSET Cores](../)

[Controls](#play-controls) &middot; [Setup](#pocket-setup) &middot; [Playing tips](#play-tips) &middot; [Hardware](#arcade-board) &middot; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## December 13, 2026 – compatibility expansion
Five menu entries: Seicross, Sector Zone (alternate title of Seicross; owner accepted), Frisky Tom, Radical Radial and Radical Radial (Japan). The builder accepts matching local archives, including parents for split sets.

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#seicross) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.2 (P001) · Horizontal and vertical**

Owner-tested; multiplayer and Dock not independently verified.

**One-credit challenge**

Pick up energy without breaking your line through the next obstacle. Then try Frisky Tom and plot the shortest route to a broken pipe.

## Welcome to Seicross Arcade Multi!

Three early arcade games on one Pocket core: ride a futuristic bike in Seicross, repair pipes in Frisky Tom, and tackle the action in Radical Radial. Ported from Meathax's existing MiSTer core, preserving the original FPGA game logic. BAZSET tested P001 on real Pocket hardware and reported it working.

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/friskyt"><img src="../docs/assets/references/seicross/mame/friskyt.png" alt="Frisky Tom — original arcade gameplay screenshot" width="220"></a><br><b>Frisky Tom</b><br><a href="https://data.spludlow.co.uk/mame/machine/friskyt">MAME set: friskyt</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/radrad"><img src="../docs/assets/references/seicross/mame/radrad.png" alt="Radical Radial — original arcade gameplay screenshot" width="220"></a><br><b>Radical Radial</b><br><a href="https://data.spludlow.co.uk/mame/machine/radrad">MAME set: radrad</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/radradj"><img src="../docs/assets/references/seicross/mame/radradj.png" alt="Radical Radial (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Radical Radial (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/radradj">MAME set: radradj</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/sectrzon"><img src="../docs/assets/references/seicross/mame/sectrzon.png" alt="Sector Zone — original arcade gameplay screenshot" width="220"></a><br><b>Sector Zone</b><br><a href="https://data.spludlow.co.uk/mame/machine/sectrzon">MAME set: sectrzon</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/seicross"><img src="../docs/assets/references/seicross/mame/seicross.png" alt="Seicross — original arcade gameplay screenshot" width="220"></a><br><b>Seicross</b><br><a href="https://data.spludlow.co.uk/mame/machine/seicross">MAME set: seicross</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/friskyt">friskyt</a></td><td>Frisky Tom (set 1)</td><td>1981</td><td>Nichibutsu</td><td>2</td><td>256×224, rotate 0°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz; NSC8105 @ 3.07 MHz</td><td>AY-3-8910A PSG @ 1.54 MHz; 4-Bit R-2R DAC</td><td>joy 8-way</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/radradj">radradj</a></td><td>Radical Radial (Japan)</td><td>1983</td><td>Logitec Corp.</td><td>2</td><td>256×224, rotate 0°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz; NSC8105 @ 3.07 MHz</td><td>AY-3-8910A PSG @ 1.54 MHz; 4-Bit R-2R DAC</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/radrad">radrad</a></td><td>Radical Radial (US)</td><td>1982</td><td>Logitec Corp. (Nichibutsu USA license)</td><td>2</td><td>256×224, rotate 0°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz; NSC8105 @ 3.07 MHz</td><td>AY-3-8910A PSG @ 1.54 MHz; 4-Bit R-2R DAC</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/sectrzon">sectrzon</a></td><td>Sector Zone (set 1)</td><td>1984</td><td>Nichibutsu / Alice</td><td>2</td><td>256×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz; NSC8105 @ 3.07 MHz</td><td>AY-3-8910A PSG @ 1.54 MHz; 4-Bit R-2R DAC</td><td>joy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/seicross">seicross</a></td><td>Seicross (set 1)</td><td>1984</td><td>Nichibutsu / Alice</td><td>2</td><td>256×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz; NSC8105 @ 3.07 MHz</td><td>AY-3-8910A PSG @ 1.54 MHz; 4-Bit R-2R DAC</td><td>joy 8-way, 1 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Seicross_Pocket.zip](Seicross_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Fire / Shoot | Fire / Shoot |
| B | Jump | Jump |
| X | Service | — |
| L | Start 2P | — |
| R | Pause | — |
| Start | Start 1P | Start 2P |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.Seicross/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Supported games

| Game | MAME input | Year | Original display |
| --- | --- | --- | --- |
| Seicross (set 1) | seicross.zip | 1984 | Vertical |
| Sector Zone (alternate title) | sectrzon.zip | 1984 | Vertical |
| Frisky Tom (set 1) | friskyt.zip | 1981 | Horizontal |
| Radical Radial (US) | radrad.zip | 1982 | Horizontal |

### Additional selectable ROM sets

These curated variants use the existing released FPGA hardware profiles. Parent ZIPs may be needed for split sets; availability in the builder is not a separate hardware-playtest claim.

| Game / variant | Matching MAME ZIP(s) |
| --- | --- |
| Radical Radial (Japan) | `radradj.zip` + `radrad.zip` |

[Compatibility dashboard](../docs/COMPATIBILITY.md) &middot; [What's new](../docs/WHATS_NEW.md) &middot; [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>
## Screenshots and arcade artwork

<table><tr><td align="center"><img src="../docs/assets/references/seicross/seicross-original-arcade-title-98805c7a.webp" alt="Seicross original arcade title" width="240"><br>Original title screen</td><td align="center"><img src="../docs/assets/references/seicross/seicross-original-arcade-gameplay-3c601d0c.webp" alt="Seicross original arcade gameplay" width="240"><br>Original gameplay</td></tr></table>

Historical reference images, not Pocket captures. [LaunchBox gallery](https://gamesdb.launchbox-app.com/games/images/38779-seicross). Original title artwork and trademarks belong to their respective rights holders.

<a name="guide-history"></a>

## Did you know?

- Seicross and Sector Zone are related titles in the same hardware family.
- Frisky Tom dates to 1981 and was released by Nichibutsu.
- Radical Radial's US version dates to 1982 and was licensed by Nichibutsu USA.
- This Pocket core lets you select three different games without separate core installations.

Source: [MAME Seicross hardware driver](https://github.com/mamedev/mame/blob/master/src/mame/nichibutsu/seicross.cpp).

<a name="play-tips"></a>
<a name="guide-tips"></a>

## Playing tips

Seicross: steer around obstacles, collect energy and use fire against enemies. Frisky Tom: navigate the pipes and repair breaks while evading hazards. Radical Radial: use movement, shooting and jumping to negotiate obstacles.

<a name="arcade-board"></a>
<a name="guide-board"></a>

## Original arcade hardware

| | Details |
| --- | --- |
| Main CPU | Z80 |
| Companion CPU | 6801-family |
| Audio | AY-compatible PSG and DAC |
| Native raster | 256 x 224 |

## Game information

| | Details |
| --- | --- |
| Arcade games | 3 game families, 5 selectable ROM sets |
| Arcade years | 1981–1984 |
| Arcade company | Nichibutsu / Alice |
| Genres | Racing, shooting and pipe repair |
| Pocket port | BAZSET for Analogue Pocket |
| Pocket category | Arcade Multi |
| Release | 1.0.2 (B01 / P001) |
| Status | Owner-tested working |

<a name="play-controls"></a>
<a name="guide-buttons"></a>

## Pocket controls

<img src="../docs/assets/controls-seicross.svg" alt="Seicross Arcade Multi Pocket controller guide" width="850">

| Button | Action |
| --- | --- |
| D-pad | Move |
| A | Fire / Shoot |
| B | Jump (Radical Radial) |
| Select | Insert coin |
| Start | Start 1P |
| L | Start 2P |
| R | Pause |
| X | Service |

Frisky Tom uses directions only. Allow the original self-test to complete; multiplayer and Dock are not independently qualified.

<a name="pocket-setup"></a>
<a name="guide-install"></a>

## ROM Builder and installation

[Quick start](START_HERE.txt) · [Build instructions](BUILD.md)

1. [Download the ROM-free Pocket ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Seicross/Seicross_Pocket.zip).
2. Copy Cores, Platforms and Assets to your Pocket SD root.
3. Run the included [native Windows BAZSET GUI ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Seicross/BAZSET_Seicross_ROM_Builder.exe), choose your own lawful MAME archives and SD root, and build the desired games.
   For Sector Zone, keep sectrzon.zip and seicross.zip together if the split set needs parent chips; a complete merged seicross.zip also works.
4. The builder creates `Assets/seicross/bazset.Seicross/roms/<set>.rom` (47,428 bytes per game).
5. Launch Arcade Multi > Seicross and choose a game.

No game ROMs included. [Beginner ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md).

<a name="guide-source"></a>

## Developer information and credits

[FPGA source](source/) | [Build instructions](BUILD.md) | [Qualification](DEVELOPMENT.md) | [Checksums](RELEASE_SHA256.json) | [Licenses and notices](NOTICE.txt)

Original MiSTer FPGA design by Andrea Bogazzi (Meathax), from [Meatsauce](https://github.com/meathax/meatsauce/tree/00383ea96e0ba72af8039b32b895a952eec2d832/cores/Seicross). Thanks to Jose Tejada (Jotego), JTFRAME, JT680x, JT49 and all component contributors. Analogue Pocket adaptation, verification and packaging by BAZSET. Original component terms preserved. No original arcade ROMs are distributed.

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

Compatibility update 1.0.2: Radical Radial (Japan). Existing FPGA bitstream unchanged. New ROMs are produced by the included Windows builder from your own MAME archives. No game ROMs included.
