<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#solomons_key"><img src="../docs/assets/readme/solomon.jpg" alt="Solomon&#x27;s Key arcade marquee" width="800"></a>

# Solomon's Key

**TECMO &middot; 1986 &middot; ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.0-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.0-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Solomons_Key/SolomonsKey_Pocket.zip)

[![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder_EXE-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Solomons_Key/BAZSET_SolomonsKey_ROM_Builder.exe)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) &middot; [X / Twitter](https://x.com/bazset_) &middot; [FPGA Source](source/) &middot; [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#solomons_key) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 (P002) · Horizontal**

Owner-tested; timing unqualified; multiplayer not independently verified.

**One-credit challenge**

Before you move, trace a path to the key and then the door. Can you finish the room with one fewer block than last time?

## Welcome to Solomon's Key!

Guide Dana through puzzle-packed rooms, create and break blocks, dodge enemies and reach the exit with the key before time runs out.

**Now available for Analogue Pocket.** BAZSET's exact P002 bitstream was owner-tested and reported working perfectly. Formal timing closure remains outstanding; no unverified features are claimed.

| Pocket guide | Action puzzle platformer · 1.0.0 (P002) |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Owner-tested. Timing unqualified. Multiplayer not independently verified |
| ROM input | `solomon.zip` (arcade) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/solomon"><img src="../docs/assets/references/solomons_key/mame/solomon.png" alt="Solomon&#x27;s Key (arcade) — original arcade gameplay screenshot" width="220"></a><br><b>Solomon&#x27;s Key (arcade)</b><br><a href="https://data.spludlow.co.uk/mame/machine/solomon">MAME set: solomon</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/solomon">solomon</a></td><td>Solomon&#x27;s Key (US)</td><td>1986</td><td>Tecmo</td><td>2</td><td>256×224, rotate 0°, 60.00 Hz</td><td>Zilog Z80 @ 4.00 MHz; Zilog Z80 @ 3.07 MHz</td><td>YM2149 SSG @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [SolomonsKey_Pocket.zip](SolomonsKey_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Block | Block |
| B | Magic | Magic |
| X | Start 2P | Start 2P |
| Start | Start 1P | Start 1P |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.SolomonsKey/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Screenshots

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/references/solomons_key/solomon-s-key-original-arcade-flyer-6808b2fc.webp" alt="Solomon's Key original arcade flyer" width="520">
</p>

</details>

<table>
<tr>
<td align="center" width="50%"><img src="../docs/assets/references/solomons_key/original-arcade-gameplay-78890c92.webp" alt="Original arcade gameplay" width="320"><br><b>Original arcade gameplay</b></td>
<td align="center" width="50%"><img src="../docs/assets/references/solomons_key/another-original-arcade-room-350d55d6.webp" alt="Another original arcade room" width="320"><br><b>Another arcade room</b></td>
</tr>
<tr>
<td align="center" width="50%"><img src="../docs/assets/references/solomons_key/original-title-screen-b0ef25fd.webp" alt="Original title screen" width="320"><br><b>Original title screen</b></td>
<td align="center" width="50%"><img src="../docs/assets/marquees/solomon.png" alt="Pocket grayscale title logo" width="320"><br><b>Pocket marquee</b></td>
</tr>
</table>

*Historical arcade reference artwork from the [LaunchBox gallery](https://gamesdb.launchbox-app.com/games/images/38967-solomons-key), not Pocket captures. Artwork belongs to its respective rights holders.*

<a name="guide-history"></a>

## Did you know?

- **Tecmo arcade classic:** released in 1986.
- **Two versions:** the arcade and home versions were developed at the same time, unusual for the era.
- **Puzzle magic:** Dana can manipulate blocks to reach items, keys and exits under time pressure.

*History: [Arcade Archives](https://www.arcadearchives.com/en/title/aca-009/).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## Playing tips

Plan the route to the key and exit before committing to a jump. Use blocks to create safe paths and avoid enemy hazards.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

<a name="guide-board"></a>

## Inside the arcade hardware

- **Main and sound processors:** Zilog Z80
- **Sound:** YM2149 PSGs
- **Original display:** horizontal; Pocket active display 256 x 224

## Game information

| | Details |
| --- | --- |
| Developer | Tecmo |
| Original release year | 1986 |
| Genre | Action / Puzzle / Platformer |
| Main processor | Zilog Z80 |
| Sound hardware | YM2149 PSGs |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core version | 1.0.0 (P002) |
| Release date | December 12, 2026 |
| Status | Owner-tested working; formal timing closure outstanding |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## Pocket controls

<img src="../docs/assets/controls-solomons_key.svg" alt="Illustrated Solomon's Key controller guide" width="850">

| Button | Action |
| --- | --- |
| D-pad | Movement |
| A | Block |
| B | Magic |
| SELECT | Insert coin |
| START | Start 1P |
| X | Start 2P |

Multiplayer, Dock, pause and score saving are not independently qualified.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## Installation

1. [Download the Pocket core ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Solomons_Key/SolomonsKey_Pocket.zip) and extract to your PC.
2. Copy the Cores, Platforms and Assets folders to the Pocket SD root.
3. Double-click **BAZSET_SolomonsKey_ROM_Builder.exe**, supplied in the ZIP, or [download the standalone Windows EXE](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Solomons_Key/BAZSET_SolomonsKey_ROM_Builder.exe). No Python installation is required.
4. Select your own lawful solomon.zip, choose the Pocket SD root, and build.
5. Confirm the builder creates Assets/solomon/common/solomon.rom (266,240 bytes), then launch from Arcade.

The standalone WinForms builder uses the same BAZSET template as Chack'n Pop, verified with a local MAME archive and GUI startup. No original ROMs are included.

[Beginner ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md)

---

<a name="guide-source"></a>

## Source and credits

[Source](source/apf_p002/) | [Build documentation](BUILD.md) | [Qualification](DEVELOPMENT.md) | [Checksums](RELEASE_SHA256.json).

Original arcade game by Tecmo. Existing GPL arcade hardware implementation from [MiSTer-devel/Arcade-SolomonsKey_MiSTer](https://github.com/MiSTer-devel/Arcade-SolomonsKey_MiSTer), commit a566454bf557b9587ec34a3c79f72f08a2b746ff, and its original source-header contributors. Pocket framework adaptation, verification and branding by BAZSET; [notices](NOTICE.txt) and [GPL license](COPYING). No game ROMs or private footage are distributed.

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
