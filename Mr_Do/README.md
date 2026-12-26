<a name="cabinet"></a>
<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#mr_do"><img src="../docs/assets/arcade/mrdo-flyer.webp" alt="Mr. Do! — original striped Mr. Do! title" width="800"></a>

# Mr. Do!

**UNIVERSAL &middot; 1982 &middot; ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.0-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.0-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mr_Do/MrDo_Pocket.zip)

[![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder_EXE-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mr_Do/BAZSET_MrDo_ROM_Builder.exe)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) &middot; [FPGA Source](source/) &middot; [All BAZSET Cores](../)

[Controls](#play-controls) &middot; [Setup](#pocket-setup) &middot; [Playing tips](#play-tips) &middot; [Hardware](#arcade-board) &middot; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#mr_do) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 (P014) · Vertical**

Owner-tested; formal timing closure outstanding; Dock/multiplayer not independently verified.

**One-credit challenge**

Try clearing a scene by collecting every cherry. On the next credit, focus on dropping apples instead. Which route scores better?

## Welcome to Mr. Do!

Dig tunnels, collect cherries, dodge monsters and use your power ball or falling apples to clear the scene. Universal's colourful 1982 maze classic comes to Analogue Pocket through a port of Darren Olafson's existing MiSTer hardware implementation. The owner confirmed P014 working perfectly with the complete HUD visible.

| Pocket guide | Maze / Digging |
| --- | --- |
| Original display | Vertical |
| Multiplayer | Not independently verified on Pocket |
| ROM input | mrdo.zip |
| Release | 1.0.0 / B01, tested P014 |

[Compatibility dashboard](../docs/COMPATIBILITY.md) &middot; [What's new](../docs/WHATS_NEW.md) &middot; [Report an issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mrdo"><img src="../docs/assets/references/mr_do/mame/mrdo.png" alt="Mr. Do! — original arcade gameplay screenshot" width="220"></a><br><b>Mr. Do!</b><br><a href="https://data.spludlow.co.uk/mame/machine/mrdo">MAME set: mrdo</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mrdo">mrdo</a></td><td>Mr. Do!</td><td>1982</td><td>Universal</td><td>2</td><td>240×192, rotate 270°, 59.94 Hz</td><td>Zilog Z80 @ 4.10 MHz</td><td>SN76489 @ 4.10 MHz</td><td>joy 4-way, 1 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [MrDo_Pocket.zip](MrDo_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Fire | Fire |
| L | Pause | Pause |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.MrDo/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Screenshots and arcade artwork

[View the colour marquee](../docs/assets/arcade/mrdo-flyer.webp) · [Pocket preview](../docs/assets/marquees/mrdo.png) · [Original Mr. Do! artwork](https://images.launchbox-app.com/2d25316a-3eb2-4704-b13b-ed21313aacb5.jpg)

<table><tr><td align="center"><img src="../docs/assets/references/mr_do/original-mr-do-arcade-title-screen-acd1e9b0.webp" alt="Original Mr. Do! arcade title screen" width="192"><br>Original title</td><td align="center"><img src="../docs/assets/references/mr_do/original-mr-do-arcade-gameplay-2fb44467.webp" alt="Original Mr. Do! arcade gameplay" width="192"><br>Original gameplay</td></tr></table>

Historical reference images, not Pocket captures. [LaunchBox arcade image gallery](https://gamesdb.launchbox-app.com/games/images/26702-mr-do) &middot; [Universal's 1982 arcade flyer](https://flyers.arcade-museum.com/videogames/show/4070). Original game art belongs to its rights holders.

<a name="guide-history"></a>

## Did you know?

- Universal released the original arcade game in 1982.
- The 4-way joystick and single action button are the original arcade controls.
- The board uses a Z80 and two SN76489 sound chips.
- The original machine has a vertical display and supports two players; Pocket multiplayer is not independently verified.

[Arcade Museum machine and hardware reference](https://www.arcade-museum.com/tech-center/machine/mrdo).

<a name="play-tips"></a>
<a name="guide-tips"></a>

## Playing tips

Collect cherries in groups, use your power ball when an enemy blocks a tunnel, and watch for falling apples. Plan escape routes rather than digging yourself into a dead end.

<a name="arcade-board"></a>
<a name="guide-board"></a>

## Inside the arcade hardware

- Main CPU: Zilog Z80, approximately 4.1 MHz.
- Sound: two SN76489 chips, mono arcade sound.
- Original display: portrait raster, approximately 59.94 Hz.
- Pocket output: full native 256 x 192 active content, padded to 272 x 208 before 270-degree rotation.

[Arcade Museum reference](https://www.arcade-museum.com/tech-center/machine/mrdo). Original arcade specifications are distinct from Pocket qualification.

## Game information

| | Details |
| --- | --- |
| Developer / publisher | Universal |
| Year | 1982 |
| Genre | Maze / digging |
| Pocket port | BAZSET |
| Upstream FPGA hardware | Darren Olafson / MiSTer-devel |
| Release | 1.0.0 (B01), exact P014 bitstream |
| Hardware testing | Owner confirmed working perfectly |
| Formal timing | Outstanding; fitted successfully |
| Dock, sleep, multiplayer | Not independently qualified |

<a name="play-controls"></a>
<a name="guide-buttons"></a>

## Pocket controls

<img src="../docs/assets/controls-mr_do.svg" alt="Mr. Do! Pocket controller guide" width="800">

| Input | Action |
| --- | --- |
| D-pad | Move / dig |
| A | Fire power ball |
| Select | Coin |
| Start | Start |
| L | Pause (mappable) |

<a name="pocket-setup"></a>
<a name="guide-install"></a>

## ROM Builder and installation

[Quick start](START_HERE.txt) · [Release checksums](RELEASE_SHA256.json) · [Pocket artwork guide](../docs/ROM_BUILDER_GUIDE.md#pocket-menu-artwork)

**Already installed?** Copy only `Platforms/_images/mrdo.bin` from the ZIP to the same location on your SD card to update the menu picture. Your existing ROMs and saves can stay in place.

1. [Download the core ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mr_Do/MrDo_Pocket.zip) and extract Cores, Platforms and Assets to your Pocket SD card root.
2. Run the included native Windows [BAZSET ROM Builder EXE](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mr_Do/BAZSET_MrDo_ROM_Builder.exe) using your own lawful MAME mrdo.zip (0.289 reference).
3. Copy the verified 57,751-byte mrdo.rom to `Assets/mrdo/common/mrdo.rom`.
4. Launch Mr. Do! under Arcade in openFPGA.

No game ROMs are included. See the [beginner ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md).

<a name="guide-source"></a>

## Developer information

[Build instructions](BUILD.md) &middot; [Development history](DEVELOPMENT.md) &middot; [Verification](verification/) &middot; [Release checksums](RELEASE_SHA256.json).

P013 corrected uninitialized DIP defaults (Rack Test off); P014 restored the entire HUD. The owner-tested P014 bitstream is unchanged for release. The core fits in 3,669 ALMs (20%); TimeQuest reports negative timing slack, so formal timing closure remains outstanding.

**Credits:** Darren Olafson, [MiSTer-devel Arcade-MrDo_MiSTer](https://github.com/MiSTer-devel/Arcade-MrDo_MiSTer/tree/3d60852b205ded0876a3c5c604786929ae8df4e1), GPL-2.0. See [license](COPYING-GPL-2.0.txt) and [notices](NOTICE.txt). Pocket port and marquee layout by BAZSET.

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
