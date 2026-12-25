<a name="cabinet"></a>
<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> **[OpenFPGA COLLECTION](https://bazset.github.io/OpenFPGA_BAZSET/)**

<img src="../docs/assets/readme/mystston.jpg" width="800" alt="Mysterious Stones original arcade marquee">

# Mysterious Stones

**TECHNOS JAPAN · 1984 · ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.0-8b5cf6?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-Hardware_tested-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mysterious_Stones/MysteriousStones_Pocket.zip)

[Download Pocket core](MysteriousStones_Pocket.zip) · [Windows ROM Builder](BAZSET_MysteriousStones_ROM_Builder.exe) · [Installation tutorial](../docs/ROM_BUILDER_GUIDE.md)

[Controls](#play-controls) · [Setup](#pocket-setup) · [Playing tips](#play-tips) · [Hardware](#arcade-board) · [Gallery](#arcade-gallery) · [FPGA source](source/) · [All cores](../)

</div>

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#mysterious_stones) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 (P001) · Portrait**

Owner-tested; multiplayer and Dock not independently verified.

**One-credit challenge**

Use kicks in tight spaces and save the pistol for an open stretch. Can you cross the first room without getting cornered?

## Welcome to Mysterious Stones

Explore ancient temples, fight enemies and uncover mysterious artifacts in Technos Japan's 1984 arcade adventure. The exact P001 FPGA image was successfully tested by Barry on Pocket.

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mystston"><img src="../docs/assets/references/mysterious_stones/mame/mystston.png" alt="Mysterious Stones - Dr. John&#x27;s Adventure — original arcade gameplay screenshot" width="220"></a><br><b>Mysterious Stones - Dr. John&#x27;s Adventure</b><br><a href="https://data.spludlow.co.uk/mame/machine/mystston">MAME set: mystston</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/myststono"><img src="../docs/assets/references/mysterious_stones/mame/myststono.png" alt="Mysterious Stones - Dr. Kick in Adventure — original arcade gameplay screenshot" width="220"></a><br><b>Mysterious Stones - Dr. Kick in Adventure</b><br><a href="https://data.spludlow.co.uk/mame/machine/myststono">MAME set: myststono</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/myststonoi"><img src="../docs/assets/references/mysterious_stones/mame/myststonoi.png" alt="Mysterious Stones - Dr. Kick in Adventure (Itisa PCB) — original arcade gameplay screenshot" width="220"></a><br><b>Mysterious Stones - Dr. Kick in Adventure (Itisa PCB)</b><br><a href="https://data.spludlow.co.uk/mame/machine/myststonoi">MAME set: myststonoi</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mystston">mystston</a></td><td>Mysterious Stones: Dr. John&#x27;s Adventure</td><td>1984</td><td>Technos Japan</td><td>2</td><td>256×240, rotate 270°, 57.44 Hz</td><td>MOS Technology 6502 @ 1.50 MHz</td><td>AY-3-8910A PSG @ 1.50 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/myststono">myststono</a></td><td>Mysterious Stones: Dr. Kick in Adventure</td><td>1984</td><td>Technos Japan</td><td>2</td><td>256×240, rotate 270°, 57.44 Hz</td><td>MOS Technology 6502 @ 1.50 MHz</td><td>AY-3-8910A PSG @ 1.50 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/myststonoi">myststonoi</a></td><td>Mysterious Stones: Dr. Kick in Adventure (Itisa PCB)</td><td>1984</td><td>Technos Japan</td><td>2</td><td>256×240, rotate 270°, 57.44 Hz</td><td>MOS Technology 6502 @ 1.50 MHz</td><td>AY-3-8910A PSG @ 1.50 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [MysteriousStones_Pocket.zip](MysteriousStones_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Fire Pistol | Fire Pistol |
| B | Kick | Kick |
| R | Pause | Pause |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.MysteriousStones/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Arcade artwork and reference

<img src="artwork/mystston.png" width="521" alt="Grayscale arcade marquee">

[Original marquee archive](https://gamesdb.launchbox-app.com/games/images/37789-mysterious-stones-dr-johns-adventure).

<img src="artwork/sim_40.png" width="240" alt="P001 simulator title screen"> <img src="artwork/sim_95.png" width="240" alt="P001 simulator travel screen">

These are actual RTL simulation captures, not photographs of Pocket hardware.



## Arcade gameplay reference

<img src="../docs/assets/references/mysterious_stones/mystston-mame-reference.webp" width="260" alt="mystston original arcade gameplay reference">

*Original arcade/MAME reference imagery, not a capture from the Pocket core.* [Artwork sources](../docs/assets/references/README.md)

<a name="guide-history"></a>

## Did you know?

- Three original ROM revisions share one FPGA image.
- The original board uses a 6502-family CPU and two AY-family sound generators.
- Native video is 256 × 240 at about 57.44 Hz, displayed vertically.

<a name="play-tips"></a>
<a name="guide-tips"></a>

## Playing tips

Use the pistol and kick to clear enemies and work through temple rooms.

<a name="arcade-board"></a>
<a name="guide-board"></a>

## Original arcade hardware

| Feature | Detail |
| --- | --- |
| Developer | Technos Japan |
| Year | 1984 |
| Display | Portrait (270°); original refresh |
| CPU | 6502-family, 1.5 MHz |
| ROM sets | mystston, myststono, myststonoi |

## Game information

| | Details |
| --- | --- |
| Arcade games | 1 game, 3 ROM sets |
| Arcade years | 1984 |
| Arcade company | Technos Japan |
| Genres | Temple exploration and action |
| Pocket port | BAZSET for Analogue Pocket |
| Release | 1.0.0 (P001) |
| Hardware testing | Owner-tested on Pocket. Dock and multiplayer remain unverified. |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## Pocket controls

<img src="../docs/assets/controls-mysterious_stones.svg" width="850" alt="Pocket control guide">

| Control | Action |
| --- | --- |
| D-pad | Move |
| A | Fire pistol |
| B | Kick |
| Start | Start |
| Select | Coin |
| R | Pause / resume |

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## ROM Builder and installation

[Quick start](START_HERE.txt) · [Build instructions](BUILD.md)

Extract the ZIP to the root of your SD card. On Windows run the included [BAZSET ROM Builder](BAZSET_MysteriousStones_ROM_Builder.exe), select your legally obtained MAME ZIP and SD root. It validates the original chips and writes `Assets/mystston/common/*.rom`. Select the desired revision from the Pocket arcade menu. No ROMs included. See [the beginner guide](../docs/ROM_BUILDER_GUIDE.md).

<a name="guide-source"></a>

## Developer information

Port of [Meathax's MiSTer source](https://github.com/meathax/meatsauce) with his permission; original credits and licenses retained in [NOTICE](NOTICE.txt), [LICENSES](LICENSES/) and [source provenance](PROVENANCE_P001.json). [Build steps](BUILD.md). P001: 2,116 ALMs, 211 RAM blocks, minimum internal slack +0.136 ns. External APF I/O timing is not fully constrained. Individual revisions, Dock, high-score persistence and complete PCB parity are not independently confirmed; runtime DIP UI and high-score persistence are not implemented.

[Compatibility](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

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
