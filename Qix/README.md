<div align="center">
<img src="../docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="180">

# Qix

**Taito · 1981 · Analogue Pocket**

<img src="../docs/assets/arcade/qix/marquee-color.jpg" width="720" alt="Qix marquee">

![Released](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![Core](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Qix/Qix_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Qix/BAZSET_Qix_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipes](mra/README.md) · [Controls](#play-controls) · [Source](source/) · [All BAZSET cores](../)

</div>

**Released · 1.0.0 (P015) · Vertical**

The original Taito territory puzzle, owner-tested on Analogue Pocket. Draw boundaries to claim the screen while evading Qix and Sparx.

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome to Qix!

This BAZSET core brings Taito's 1981 territory-capture arcade game to the Analogue Pocket. The original MAME control data and the actual shipped Pocket mapping are documented separately below.

## Arcade gameplay reference

<img src="../docs/assets/references/qix/qix-mame-reference.webp" width="260" alt="qix original arcade gameplay reference">

*Original arcade/MAME reference images, not Pocket captures.* [Artwork sources](../docs/assets/references/README.md)

![Pocket grayscale marquee](artwork/qix.png)

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/qix"><img src="../docs/assets/references/qix/mame/qix.png" alt="Qix — original arcade gameplay screenshot" width="220"></a><br><b>Qix</b><br><a href="https://data.spludlow.co.uk/mame/machine/qix">MAME set: qix</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/qix">qix</a></td><td>Qix (Rev 2)</td><td>1981</td><td>Taito America</td><td>2</td><td>256×256, rotate 270°, 55.84 Hz</td><td>Motorola MC6809E @ 1.25 MHz; Motorola MC6802 @ 3.69 MHz</td><td>Discrete Sound</td><td>joy 4-way, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Qix_Pocket.zip](Qix_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Draw Fast | Draw Fast |
| B | Draw Slow | Draw Slow |
| X | Test Advance | — |
| L | Start 2P | — |
| R | Pause | — |
| Start | Start 1P | Start 2P |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.Qix/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="guide-history"></a>

## Did you know?

- Qix is a territory-claiming puzzle rather than a conventional shooter.
- There are distinct fast and slow draw controls.
- The board has separate main and video CPU logic.

Hardware and original game context: [upstream FPGA board](https://github.com/RodimusFVC/Arcade-Qix_MiSTer).

<a name="guide-tips"></a>

## Playing tips

Watch how a short line can cut off a large area. Slow drawing scores more but exposes the player to danger for longer.

## Supported games and ROMs

| Game | Required local archives | Pocket output | Bytes |
|---|---|---|---:|
| Qix | qix.zip | qix.rom | 61440 |

<a name="guide-buttons"></a>

## Play controls

| Pocket | Game action |
|---|---|
| D-pad | Movement |
| A | Draw Fast |
| B | Draw Slow |
| Select | Coin / Credit |
| Start | Player 1 start |
| L | Player 2 start |
| R | Pause |
| X | Test Advance |

Original Qix only; other board variants are not advertised. If the original operator/service setup appears on a cold boot, use the mapped Test Advance control.

<a name="guide-install"></a>

## Pocket setup

1. Download the ROM-free ZIP and extract its SD-root folders to your Analogue Pocket SD card.
2. Open the included native Windows ROM Builder and browse to your own lawfully obtained MAME archives. Select the SD root/output directory.
3. Keep the generated filenames in Assets/qix/common/. Alternatively, use the independently qualified [MRA recipes](mra/README.md), checking exact size and SHA-256.
4. Start the core in openFPGA under Arcade; load Qix.

No game ROMs are included.

<a name="guide-source"></a>

## Developer information, qualification and credits

Owner-tested P015; reported minimum internal timing slack +0.151 ns; Dock, multiplayer and persistent NVRAM not independently verified. Both the exact FPGA bitstream and GUI ROM Builder from the previously tested build are preserved, without a new FPGA build. All 1 MRA recipe(s) passed actual local conversion and expected SHA-256 checks.

Original MiSTer arcade FPGA design by RodimusFVC (commit 3428e82bb60ac967f814cadc408058313c648b42). Pocket adaptation and Windows ROM Builder by BAZSET. RodimusFVC's [blanket permission](https://github.com/MiSTer-devel/Arcade-Kyugo_MiSTer/issues/4) permits free distribution with attribution, source availability and regular upstream review. Individual component licenses and notice files are retained. No paywall.

[FPGA source and build instructions](BUILD.md) · [Notices](NOTICE.txt) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) · [Slop Goblins Discord](https://discord.gg/epjZXhukK) · [X](https://x.com/bazset_)

**Happy Gaming!**
