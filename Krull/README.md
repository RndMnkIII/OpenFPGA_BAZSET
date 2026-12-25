<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#krull"><img src="../docs/assets/readme/krull.jpg" alt="Krull original arcade marquee" width="800"></a>

# Krull

**GOTTLIEB · 1983 · ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.0-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Hardware_tested-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.0-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Krull/Krull_Pocket.zip)
[![Builder](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Krull/BAZSET_Krull_ROM_Builder.exe)
[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) · [X / Twitter](https://x.com/bazset_) · [FPGA Source](source_snapshot/) · [All BAZSET Cores](../)

[Controls](#play-controls) · [Setup](#pocket-setup) · [Playing tips](#play-tips) · [Hardware](#arcade-board) · [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Game information

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#krull) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 (P020) · Vertical**

Owner-tested; Dock and multiplayer not independently verified.

**One-credit challenge**

Keep moving in one direction while attacking in another. Try changing your aim through all four directions without stopping.

## Welcome to Krull!

Enter the fantasy world of the 1983 Gottlieb arcade adventure, inspired by the movie. Move with the left stick and attack in four directions. The exact P020 build was tested on Pocket by BAZSET and reported working great. This is the hardware-tested public preview.

| Pocket guide | Details |
| --- | --- |
| Original display | Vertical |
| Pocket raster | 250 × 240, rotation 270° |
| ROM input | krull.zip |
| Dock | Not qualified |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/krull"><img src="../docs/assets/references/krull/mame/krull.png" alt="Krull — original arcade gameplay screenshot" width="220"></a><br><b>Krull</b><br><a href="https://data.spludlow.co.uk/mame/machine/krull">MAME set: krull</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/krull">krull</a></td><td>Krull</td><td>1983</td><td>Gottlieb</td><td>1</td><td>256×240, rotate 270°, 61.42 Hz</td><td>Intel 8088 @ 5.00 MHz; MOS Technology 6502 @ 894.9 kHz</td><td>Gottlieb Sound rev. 1; MC1408 DAC</td><td>doublejoy 8-way</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Krull_Pocket.zip](Krull_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 |
|---|---|
| A | Shoot Right |
| B | Shoot Down |
| X | Shoot Up |
| Y | Shoot Left |
| Start | Start |
| Select | Coin |

*Packaged definition: Cores/bazset.Krull/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Screenshots

<details><summary>View the original arcade artwork</summary>
<p align="center"><img src="artwork/flyer.jpg" alt="Krull original Gottlieb arcade flyer" width="415"></p>
</details>

<table><tr><td align="center"><img src="artwork/title.jpg" alt="Original Krull title screen" width="240"><br><b>Title screen</b></td><td align="center"><img src="artwork/gameplay.jpg" alt="Original Krull arcade gameplay" width="240"><br><b>Arcade gameplay</b></td></tr></table>

Historical arcade art and screenshots from the [LaunchBox arcade gallery](https://gamesdb.launchbox-app.com/games/images/11880-krull), not Pocket captures.

<a name="guide-history"></a>

## Did you know?

- Gottlieb released Krull in 1983.
- The game was programmed by Matt Householder and Chris Krubel.
- Jeff Lee worked on video graphics and David Thiel on sound.

[Hardware history](https://arcarc.xmission.com/Web%20Archives/ionpool.net%20%28Dec-31-2020%29/arcade/gottlieb/krull.html) · [Original flyer](https://flyers.arcade-museum.com/videogames/show/4452).

<a name="play-tips"></a>

<a name="guide-tips"></a>

## Playing tips

Use the four independent attack buttons to shoot in a direction without changing the direction of movement. Try the game settings to adjust difficulty, lives or demo sounds.

<a name="arcade-board"></a>

<a name="guide-board"></a>

## Inside the arcade hardware

| Component | Details |
| --- | --- |
| Board family | Gottlieb 8088 graphics system |
| Main CPU | 8088-compatible core |
| Sound | 6502 and Votrax synthesis |
| Game data | 139,264-byte ROM image |
| Original publisher | Gottlieb, 1983 |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## Pocket controls

<img src="../docs/assets/controls-krull.svg" alt="Krull Pocket two-stick control guide" width="850">

| Button | Function |
| --- | --- |
| D-pad | Move |
| A | Shoot right |
| B | Shoot down |
| X | Shoot up |
| Y | Shoot left |
| Select | Coin |
| Start | Start |
| Pocket menu | Pause |

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## ROM Builder and installation

1. Download the [ROM-free core](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Krull/Krull_Pocket.zip).
2. Extract Cores, Platforms and Assets to the Pocket SD root.
3. Open the included [BAZSET Windows ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Krull/BAZSET_Krull_ROM_Builder.exe), select your own krull.zip and choose the SD root.
4. The builder validates the chips and writes **Assets/krull/common/krull.rom**, 139,264 bytes.
5. Select **Arcade → Krull** in openFPGA.

See the [illustrated ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md). No game ROMs included.

<a name="guide-source"></a>

## Developer information and credits

Original Gottlieb arcade hardware. Based on [MiSTer-devel Arcade-QBert_MiSTer](https://github.com/MiSTer-devel/Arcade-QBert_MiSTer), with the BAZSET Krull adaptation and Pocket platform integration. [Build instructions](BUILD.md), [license](LICENSE), [notice](NOTICE.txt), and [source snapshot](source_snapshot/). The original tested FPGA image is unchanged.

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

[Patreon](https://www.patreon.com/c/bazset) · [Slop Goblins Discord](https://discord.gg/epjZXhukK) · [X](https://x.com/bazset_)

**Happy Gaming!**
