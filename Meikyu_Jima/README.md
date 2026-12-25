<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#meikyu_jima"><img src="../docs/assets/arcade/meikyu_jima/marquee-color.webp" alt="Meikyū Jima — adapted Japanese-title marquee" width="800"></a>

# Meikyū Jima (迷宮島)

**IREM • 1988 • ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.0-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-RELEASED-238636?style=for-the-badge)

**Released · 1.0.0 (B01/P004) — owner tested**

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.0-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Meikyu_Jima/MeikyuJima_Pocket.zip)

[![ROM Builder](https://img.shields.io/badge/ROM_BUILDER-Windows_EXE-395f9f?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Meikyu_Jima/Meikyu_Jima_ROM_Builder.exe) [![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[FPGA source](source/) · [Release receipt](RELEASE_RECEIPT.json)

[All BAZSET cores](../) · [Game info](#guide-history) · [Controls](#play-controls) · [Availability](#pocket-setup) · [Hardware](#arcade-board) · [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#play-tips) · [Hardware](#arcade-board) · [Controls](#play-controls) · [Development](#development-lab) · [Credits](#credits-and-references) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#meikyu_jima) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 (B01/P004) · Original Japanese arcade edition · Horizontal**

The revised P004 FPGA build passed the tile-memory, ROM upload, fitting and timing checks. BAZSET confirmed it works on a real Analogue Pocket. The public ZIP preserves the exact tested FPGA image without recompilation.

## 🕹️ Welcome to Meikyū Jima!

Irem's 1988 ice-themed maze puzzler challenges you to turn hazards into useful paths, line up blocks and collect the special bags in each room. Think ahead and keep an escape route open as you work your way through the labyrinth.

This project targets the original Japanese arcade edition (MAME set <code>kikcubic</code>) for Analogue Pocket. It is not the personalized title-screen build and is not a port of the NES game.

| Pocket guide | Maze / puzzle · 1.0.0 (B01/P004) |
| --- | --- |
| Original display | Horizontal |
| Original players | One or two, alternating |
| Target arcade ROM set | <code>kikcubic.zip</code> — Japan |
| Pocket hardware status | Owner-tested P004; Dock and alternate-player behavior not separately verified |
| Windows ROM Builder | Included Windows GUI and offline standalone EXE |
| Public package | [ROM-free ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Meikyu_Jima/MeikyuJima_Pocket.zip) |
| Grayscale marquee | [521 x 165 PNG](Artwork/Meikyu_Jima_Grayscale.png) (also included in the ZIP) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/kikcubic"><img src="../docs/assets/references/meikyu_jima/mame/kikcubic.png" alt="Meikyu Jima (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Meikyu Jima (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/kikcubic">MAME set: kikcubic</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/kikcubic">kikcubic</a></td><td>Meikyu Jima (Japan)</td><td>1988</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 4-way, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [MeikyuJima_Pocket.zip](MeikyuJima_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Action 1 | Action 1 |
| B | Action 2 | Action 2 |
| Start | Start | Start |
| Select | Coin | Coin |
| X | Start 2P | — |
| L | Service | — |
| R | Pause | — |

*Packaged definition: Cores/bazset.MeikyuJima/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Artwork & arcade references

<p align="center"><img src="../docs/assets/arcade/meikyu_jima/marquee-color.webp" alt="Colour Japanese-title Meikyū Jima marquee" width="680"></p>

*Japanese-title collection marquee adapted from the artwork supplied by BAZSET. It is not presented as an unmodified historical marquee or a gameplay capture.*

- [Museum of the Game — original arcade entry](https://www.arcade-museum.com/Videogame/meikyuu-shima)
- [Arcade Italia — Japanese arcade set and reference imagery](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=kikcubic&lang=en)
- [Arcade History — original game reference](https://www.arcade-history.com/?id=1605&n=meikyuujima&page=detail)

Owner-approved screenshots and gameplay video may be added when available. Historical imagery belongs to its respective rights holders.

<a name="guide-history"></a>

## 💡 Did you know?

- **Labyrinth Island:** The Japanese name 迷宮島 translates to Labyrinth Island.
- **A 1988 original:** Arcade History records the Japanese release in June 1988 and credits development to Nanao Corporation.
- **Two-button puzzle play:** The arcade board uses a four-way joystick and two action buttons, with solo or alternating two-player play.
- **A sweet bonus:** Ice cream and popsicle pickups add points as you solve the maze.

Historical references: [Arcade History](https://www.arcade-history.com/?id=1605&n=meikyuujima&page=detail), [Museum of the Game](https://www.arcade-museum.com/Videogame/meikyuu-shima) and [Arcade Italia](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=kikcubic&lang=en).

<a name="play-tips"></a>

## 🏆 Playing tips

Check the whole room before committing to a block arrangement. Use blocks to create safe paths, avoid isolating yourself with enemies nearby, and leave optional bonus pickups until you can reach them safely.

<a name="arcade-board"></a>

## 🛠️ Inside the arcade hardware

| Device | Original Japanese arcade |
| --- | --- |
| Main processor | Zilog Z80, approximately 3.58 MHz |
| Sound processor | Zilog Z80, approximately 3.58 MHz |
| Sound hardware | Yamaha YM2151 and DAC |
| Raster | 384 × 256, approximately 55 Hz |
| Controls | Four-way joystick, two action buttons |

Hardware references: [Arcade History](https://www.arcade-history.com/?id=1605&n=meikyuujima&page=detail) and [Arcade Italia](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=kikcubic&lang=en). These are original arcade specifications, not claims of Pocket feature qualification.

## 📋 Game information

| Item | Details |
| --- | --- |
| Publisher | Irem |
| Year | 1988 |
| Genre | Puzzle / maze |
| Edition | Japanese arcade — 迷宮島 |
| Platform | Analogue Pocket openFPGA |
| Pocket adaptation | BAZSET |
| Public release status | Released, version 1.0.0 |
| Release date | December 14, 2026 |

<a name="play-controls"></a>

## 🎮 Pocket controls

<img src="../docs/assets/controls-meikyu_jima.svg" alt="Illustrated Meikyu Jima controller mapping" width="850">

Published configuration mapping. Individual action semantics and alternate-player behavior have not been separately qualified.

| Button | Draft action |
| --- | --- |
| D-pad | Movement |
| A | Action 1 |
| B | Action 2 |
| SELECT | Coin |
| START | Start |
| X | Start 2P |
| L | Service |
| R | Pause |

Dock, external controllers, alternate-player behavior and pause have not been fully verified.

## Release qualification

- Owner confirmed the P004 revision works on a real Analogue Pocket.
- Tile RAM qualification: 4,999 of 4,999 synthetic deadlines met; no incorrect data.
- Full 983,040-byte APF ROM upload simulation passed.
- Quartus fitting: 5,022 / 18,480 ALMs (27%); timing gate passed, minimum reported slack +0.083 ns.
- The public ZIP uses the exact owner-tested bitstream. Version, cartridge adapter and controller metadata were normalized for Pocket/Library; the canonical BAZSET icon and About text were added. No FPGA rebuild.
- Library validator 0.7.0: exit code 0. Windows builder GUI opened; exact local nine-chip conversion matched the private test output.
- Dock, alternate-player operation, pause behaviour, high-score saving and save states were not separately qualified.

[Release receipt](RELEASE_RECEIPT.json) · [Corresponding source and build instructions](source/)

<a name="pocket-setup"></a>

## 📥 ROM Builder & installation

1. [Download MeikyuJima_Pocket.zip](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Meikyu_Jima/MeikyuJima_Pocket.zip) and extract it on your computer.
2. Copy Cores, Platforms and Assets onto the SD card root, merging folders.
3. Open the included [Meikyu Jima Windows ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Meikyu_Jima/Meikyu_Jima_ROM_Builder.exe), using your own legally supplied original Japanese arcade archive <code>kikcubic.zip</code>.
4. Save the 983,040-byte <code>kikcubic.rom</code> to <code>Assets/meikyujima/bazset.MeikyuJima/roms/kikcubic.rom</code>.
5. Launch Meikyu Jima in openFPGA.

No game ROMs or personalized title data are included. The builder checks chip sizes and CRCs and does not download game files.

[Illustrated installation tutorial](../docs/ROM_BUILDER_GUIDE.md) · [START_HERE](START_HERE.txt) · [ROM Builder source](Meikyu_Jima_ROM_Builder.py) · [Greyscale Pocket marquee](../docs/assets/marquees/meikyujima.png)

## Credits and references

Original arcade game: Irem / Nanao. FPGA foundation: José Tejada Gómez (Jotego) and the [jtcores contributors](https://github.com/jotego/jtcores), using the open Vigilante hardware implementation and associated modules as a foundation. Pocket adaptation: BAZSET. MAME hardware documentation is a reference. This independent adaptation is not an official Jotego release or endorsement. Contributor credits and component notices are included in the ZIP and [corresponding FPGA source](source/). The public foundation is pinned to [the verified GPL donor revision](https://github.com/jotego/jtcores/tree/c68f02ea27b20040ad30407ef595c49d2dd72ef1).

No commercial game ROMs, personalized title files or private beta builds are distributed. The public release contains the Japanese-edition hardware adaptation only; original game files are supplied by the user.

---

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
