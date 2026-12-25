<div align="center">
<img src="../docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="180">

# Pac-Man

> **Superseded.** Use [Puckman Multi](../Puckman_Multi/), which includes Pac-Man and many more games. This 1.0.0 package stays here for existing links.

**Namco / Midway · 1980 · Analogue Pocket**

<img src="../docs/assets/arcade/pac_man/marquee-color.jpg" width="720" alt="Pac-Man marquee">

![Released](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![Core](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Pac_Man/PacMan_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Pac_Man/BAZSET_PacMan_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipe](mra/README.md) · [Controls](#play-controls) · [Source](source/) · [All BAZSET cores](../)

</div>

**Released · 1.0.0 (P004) · Vertical**

The maze classic, owner-tested on Analogue Pocket. Clear the dots, dodge four ghosts and use the power pellets to turn the chase around.

<!-- BAZSET_MAME_SCREENSHOTS_START -->

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome to Pac-Man!

This BAZSET core brings Namco's 1980 maze-chase game to the Analogue Pocket. Original arcade controls and the shipped Pocket button assignments are documented separately below.

## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pacman"><img src="../docs/assets/references/pac_man/mame/pacman.png" alt="Pac-Man (Midway) — original arcade gameplay screenshot" width="220"></a><br><b>Pac-Man (Midway)</b><br><a href="https://data.spludlow.co.uk/mame/machine/pacman">MAME set: pacman</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pacman">pacman</a></td><td>Pac-Man (Midway)</td><td>1980</td><td>Namco (Midway license)</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Namco WSG @ 96.0 kHz</td><td>joy 4-way</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [PacMan_Pocket.zip](PacMan_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| Start | Start 1P | Start 2P |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.PacMan/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="guide-history"></a>

## Did you know?

- Namco released the game in Japan as Puck Man. Midway licensed it for North America as Pac-Man.
- Each ghost follows its own targeting rule, which is why they do not simply bunch up behind you.
- An 8-bit level counter overflows on level 256 and scrambles half the maze.

<a name="guide-tips"></a>

## Playing tips

Ghosts slow down in the side tunnels and you do not. Use them to break a chase. Hold the next direction before you reach a corner to turn as early as possible.

## Arcade hardware

A Z80 at 3.072 MHz, one tile layer, eight sprites and a three-voice Namco sound generator. The original monitor is mounted vertically.

## Supported games and ROMs

| Game | Required local archives | Pocket output | Bytes |
|---|---|---|---:|
| Pac-Man (Midway) | pacman.zip and/or puckman.zip | Pac-Man.rom | 133376 |

A merged puckman.zip works by itself. With split sets, keep both archives in the same folder. Other versions of the game are not supported in this release.

<a name="guide-buttons"></a>

## Play controls

| Pocket | Game action |
|---|---|
| D-pad | Move |
| Select | Coin |
| Start | Player 1 start |

DIP switches are fixed: 3 lives, bonus life at 10,000 points, 1 coin per credit.

<a name="guide-install"></a>

## Pocket setup

1. Download the ROM-free ZIP and extract it to the root of your Pocket SD card.
2. Run BAZSET_PacMan_ROM_Builder.exe and choose your own MAME archive, then the SD card root.
3. Check that Pac-Man.rom is in Assets/pacman_bf/common/. The [MRA recipe](mra/README.md) is an alternative.
4. Open openFPGA > Arcade > Pac-Man.

No game ROMs are included.

## Testing and known limits

The owner confirmed that this exact bitstream works on Analogue Pocket. Internal timing passes at all four corners with +0.511 ns worst setup slack. External I/O ports have no timing constraints. Dock and second-player controls are not verified. There is no save state, pause or DIP menu.

<a name="guide-source"></a>

## Credits

Arcade hardware HDL by [RodimusFVC](https://github.com/RodimusFVC/Arcade-Pacman_MiSTer) (commit 30b43fde59d6ad624db7432a933437ca05cf56d2), MIT license, based on MAME research by Nicola Salmoria and Stephane Humbert (BSD-3-Clause). T80 CPU core under its own license. BAZFRAME Pocket framework, Pocket adaptation and Windows ROM Builder by BAZSET.

Pac-Man and the marquee artwork belong to Bandai Namco Entertainment and their respective owners. This project is not affiliated with or endorsed by them.

[Build instructions](BUILD.md) · [Notices](NOTICE.txt) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) · [Slop Goblins Discord](https://discord.gg/epjZXhukK) · [X](https://x.com/bazset_)

**Happy Gaming!**
