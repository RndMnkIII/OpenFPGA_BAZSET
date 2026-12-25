<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#asuka_and_asuka"><img src="../docs/assets/readme/asuka.jpg" alt="Asuka Shoot ’em Up Collection marquee" width="800"></a>

# Asuka Shoot 'em Up Collection

**TAITO / VISCO · 1988–1993 · ANALOGUE POCKET**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-22863a?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_1.0.3-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Asuka_and_Asuka/Asuka_Pocket.zip) [![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge&logo=bookstack&logoColor=0b1727)](../docs/ROM_BUILDER_GUIDE.md)

[Download Asuka Shoot 'em Up Collection 1.0.3](Asuka_Pocket.zip) | [Windows ROM Builder](BAZSET_Asuka_ROM_Builder.exe) | [All BAZSET Cores](../)

[Supported games](#supported-games) &nbsp; · &nbsp; [Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Supported games

Four arcade games, five selectable ROM sets, one FPGA core. Three vertical shooters plus bonus maze game Maze of Flott were tested on Analogue Pocket by BAZSET.

| Arcade game | Year | Manufacturer | MAME 0.289 input | Pocket ROM output |
| --- | ---: | --- | --- | --- |
| Asuka & Asuka (World) | 1988 | Taito | `asuka.zip` | `Asuka & Asuka (World).rom` |
| Asuka & Asuka (Japan, rev 1) | 1988 | Taito | `asukaj.zip` (and `asuka.zip` for split sets) | `Asuka & Asuka (Japan).rom` |
| U.N. Defense Force: Earth Joker | 1993 | Visco | `earthjkr.zip` | `Earth Joker.rom` |
| Galmedes | 1992 | Visco | `galmedes.zip` | `Galmedes.rom` |
| Maze of Flott (Japan) - bonus maze game | 1989 | Taito | `mofflott.zip` | `Maze of Flott.rom` |

All four games use the vertical orientation. Select your game in the included Windows ROM builder, then launch the resulting ROM from the same Pocket core. Maze of Flott is included as a bonus maze game.

**Updating from the original Asuka & Asuka release?** Extract the new ZIP over the old files. The core ID `bazset.Asuka`, platform ID `asuka` and download URL are unchanged, so you will not have two entries in your Pocket menu. No new FPGA build or game ROMs are included.

*Arcade years, manufacturers and set identification: [MAME 0.289 — Taito Asuka hardware](https://github.com/mamedev/mame/blob/mame0289/src/mame/taito/asuka.cpp).*

## Game information

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#asuka_and_asuka) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.3 (P011) · Vertical**

Owner-tested; multiplayer not independently verified.

**One-credit challenge**

Try a bomb-free opening wave. Pick a gap between the first shots and make the smallest move that gets you through.

## Welcome to Asuka Shoot ’em Up Collection!

A collection of three vertical arcade shooters and bonus maze game Maze of Flott, built around the same Taito hardware family. Take a time-travelling fighter through historic battlefields in **Asuka & Asuka**, or switch to Visco's **Earth Joker** and **Galmedes** without installing another FPGA core.

| Pocket guide | Vertical shooter · 1.0.3 (P011) |
| :--- | :--- |
| Original display | Vertical |
| Multiplayer | Owner-tested. Multiplayer not independently verified |
| ROM input | `asuka.zip`, `asukaj.zip`, `earthjkr.zip`, `galmedes.zip`, `mofflott.zip` |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/asukaj"><img src="../docs/assets/references/asuka_and_asuka/mame/asukaj.png" alt="Asuka &amp; Asuka (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Asuka &amp; Asuka (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/asukaj">MAME set: asukaj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/asuka"><img src="../docs/assets/references/asuka_and_asuka/mame/asuka.png" alt="Asuka &amp; Asuka (World) — original arcade gameplay screenshot" width="220"></a><br><b>Asuka &amp; Asuka (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/asuka">MAME set: asuka</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/earthjkr"><img src="../docs/assets/references/asuka_and_asuka/mame/earthjkr.png" alt="Earth Joker — original arcade gameplay screenshot" width="220"></a><br><b>Earth Joker</b><br><a href="https://data.spludlow.co.uk/mame/machine/earthjkr">MAME set: earthjkr</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galmedes"><img src="../docs/assets/references/asuka_and_asuka/mame/galmedes.png" alt="Galmedes — original arcade gameplay screenshot" width="220"></a><br><b>Galmedes</b><br><a href="https://data.spludlow.co.uk/mame/machine/galmedes">MAME set: galmedes</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mofflott"><img src="../docs/assets/references/asuka_and_asuka/mame/mofflott.png" alt="Maze of Flott (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Maze of Flott (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/mofflott">MAME set: mofflott</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/asukaj">asukaj</a></td><td>Asuka &amp; Asuka (Japan, rev 1)</td><td>1988</td><td>Taito</td><td>2</td><td>320×240, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM5205 ADPCM @ 384.0 kHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/asuka">asuka</a></td><td>Asuka &amp; Asuka (World)</td><td>1988</td><td>Taito</td><td>2</td><td>320×240, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM5205 ADPCM @ 384.0 kHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galmedes">galmedes</a></td><td>Galmedes (Japan)</td><td>1992</td><td>Visco</td><td>2</td><td>320×240, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM5205 ADPCM @ 384.0 kHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mofflott">mofflott</a></td><td>Maze of Flott (Japan)</td><td>1989</td><td>Taito</td><td>2</td><td>320×240, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM5205 ADPCM @ 384.0 kHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/earthjkr">earthjkr</a></td><td>U.N. Defense Force: Earth Joker (US / Japan, set 1)</td><td>1993</td><td>Visco</td><td>2</td><td>320×240, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM5205 ADPCM @ 384.0 kHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Asuka_Pocket.zip](Asuka_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Fire | Fire |
| B | Bomb | Bomb |
| Start | Start | Start |
| Select | Coin | Coin |
| R | Service | Service |

*Packaged definition: Cores/bazset.Asuka/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Asuka & Asuka — original arcade artwork & screenshots

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/references/asuka_and_asuka/asuka-asuka-original-arcade-promotional-flyer-44a38478.webp" alt="Asuka &amp; Asuka - Original arcade promotional flyer" width="390">
</p>

</details>

<table>
<tr><td align="center" width="50%"><img src="../docs/assets/references/asuka_and_asuka/asuka-asuka-original-arcade-promotional-flyer-44a38478.webp" alt="Original arcade flyer" width="320"><br><b>Original arcade flyer</b></td><td align="center" width="50%"><img src="../docs/assets/references/asuka_and_asuka/original-arcade-gameplay-47bb7c48.webp" alt="Original arcade gameplay" width="240"><br><b>Arcade gameplay</b></td></tr>
<tr><td align="center" width="50%"><img src="../docs/assets/references/asuka_and_asuka/original-arcade-title-screen-72077e5a.webp" alt="Original arcade title screen" width="240"><br><b>Arcade title screen</b></td><td align="center" width="50%"><img src="../docs/assets/references/asuka_and_asuka/original-arcade-circuit-board-58d3a526.webp" alt="Original arcade circuit board" width="320"><br><b>Original arcade PCB</b></td></tr>
</table>

*Original arcade references from the [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/11637-asuka-asuka), not BAZSET Pocket captures. Artwork belongs to its respective rights holders.*

<a name="guide-history"></a>

## Did you know? — Asuka & Asuka

- MAME's original board record is dated 1988; Japanese trade magazine Game Machine announced a February 20, 1989 release.
- The four-round adventure includes ancient Egypt and World War II.
- The original arcade supports two simultaneous players.
- The original game uses a vertical raster display.

*Historical references: [Museum of the Game](https://www.arcade-museum.com/tech-center/machine/asuka) · [Game Machine, February 1, 1989](https://onitama.tv/gamemachine/pdf/19890201p.pdf#page=10).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## Playing tips

Keep moving to avoid enemy fire and watch the attack patterns of each boss. Learn the timing of enemy waves before pushing further up the screen.

<a name="arcade-board"></a>

<a name="guide-board"></a>

## Inside the arcade hardware

| Component | Original hardware |
| --- | --- |
| Main CPU | Motorola 68000 (8 MHz) |
| Sound CPU | Zilog Z80 (4 MHz) |
| Audio | Yamaha YM2151 and OKI MSM5205 |
| Display | Vertical raster |
| Controls | 8-way joystick, two action buttons per player |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## Pocket controls

| Pocket | Action |
| --- | --- |
| D-pad | Move |
| A | Fire |
| B | Bomb |
| Select | Coin |
| Start | Start |
| R | Service |

Vertical display; owner-tested on Pocket. Multiplayer and Dock have not been independently qualified.

## Release 1.0.3 (P011)

The collection uses the exact P011 bitstream confirmed working on Analogue Pocket by BAZSET. The source snapshot and updated multi-game builder are included in this repository.

| | Details |
| --- | --- |
| Original manufacturers | Taito and Visco |
| Arcade era | 1988–1993 |
| Genre | Vertical scrolling shooters + maze game |
| Target platform | Analogue Pocket |
| Status | **Released** |
| Public release | [ROM-free ZIP](Asuka_Pocket.zip) |

P011 corrects SDRAM read capture timing and sprite-cache write-data capture. Earlier private black-screen builds are superseded. This release does not claim exhaustive qualification of every feature.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## Installation

1. Download [Asuka_Pocket.zip](Asuka_Pocket.zip) and extract Cores, Platforms and Assets to the root of your Pocket SD card.
2. Run the [updated Windows ROM Builder](BAZSET_Asuka_ROM_Builder.exe). Select any of the five ROM sets in the supported-games table; browse to your own matching MAME 0.289 archive/folder and Pocket SD root (or a staging folder), then click Build.
3. The builder verifies every chip CRC, exact size (2,359,296 bytes) and SHA-256. It creates the selected game’s readable ROM filename in `Assets/asuka/common/`, as shown in the supported-games table. No numeric filename prefixes.
4. Launch the existing Arcade / Asuka Shooters core and select the generated ROM. Existing bazset.Asuka installations update in place; Maze of Flott is included as a bonus game.

No game ROMs are distributed. The ROM builder verifies the unchanged P011 ROM layout. See [build instructions](BUILD.md), [release verification](RELEASE_SHA256.json), and [source notices](NOTICE.txt).

<a name="guide-source"></a>

## Credits and references

Original arcade games: Taito (Asuka & Asuka) and Visco (Earth Joker, Galmedes). [Arcade hardware reference](https://www.arcade-museum.com/tech-center/machine/asuka) · [Game Machine trade coverage](https://onitama.tv/gamemachine/pdf/19890201p.pdf#page=10) · [Original arcade imagery](https://gamesdb.launchbox-app.com/games/images/11637-asuka-asuka). Upstream FPGA contributor credits and licenses are preserved in the source snapshot; see [NOTICE.txt](NOTICE.txt).

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
