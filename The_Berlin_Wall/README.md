<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#the_berlin_wall"><img src="../docs/assets/readme/berlwall.jpg" alt="The Berlin Wall arcade marquee" width="800"></a>

# The Berlin Wall

**Kaneko • 1991 • ANALOGUE POCKET**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![CORE](https://img.shields.io/badge/CORE-B01%20(v1.0.0)-8b5cf6?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-Download%20available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/The_Berlin_Wall/BerlinWall_Pocket.zip)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#the_berlin_wall) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 (B01/P013) · Horizontal**

Owner-tested; multiplayer not independently verified.

**One-credit challenge**

Dig a trap near the edge of a platform. Can you send an enemy down a level and still leave yourself a clear escape route?

## 🕹️ Welcome to The Berlin Wall!

A colourful Kaneko platform puzzle: wield a hammer, create traps in the floor, knock monsters through and collect the rewards.

| Pocket guide | Arcade platformer · 1.0.0 |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Owner-tested. Multiplayer not independently verified |
| ROM input | `berlwall.zip` (World) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/berlwall"><img src="../docs/assets/references/the_berlin_wall/mame/berlwall.png" alt="The Berlin Wall (World) — original arcade gameplay screenshot" width="220"></a><br><b>The Berlin Wall (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/berlwall">MAME set: berlwall</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/berlwall">berlwall</a></td><td>The Berlin Wall</td><td>1991</td><td>Kaneko</td><td>2</td><td>256×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>YM2149 SSG @ 1.00 MHz; OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 3 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [BerlinWall_Pocket.zip](BerlinWall_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Dig | Dig |
| B | Fill | Fill |
| X | Mystery | Mystery |
| R | Pause | Pause |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.BerlinWall/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Original arcade artwork & screenshots

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/references/the_berlin_wall/the-berlin-wall-original-promotional-flyer-a1019062.webp" alt="The Berlin Wall — Original promotional flyer" width="390">
</p>

</details>

<table>
<tr><td align="center" width="50%"><img src="../docs/assets/references/the_berlin_wall/the-berlin-wall-original-promotional-flyer-a1019062.webp" alt="Original promotional flyer" width="320"><br><b>Original promotional flyer</b></td><td align="center" width="50%"><img src="../docs/assets/references/the_berlin_wall/original-arcade-gameplay-17e05a30.webp" alt="Original arcade gameplay" width="320"><br><b>Original arcade gameplay</b></td></tr>
<tr><td align="center" width="50%"><img src="../docs/assets/references/the_berlin_wall/arcade-title-screen-fab2a638.webp" alt="Arcade title screen" width="320"><br><b>Arcade title screen</b></td><td align="center" width="50%"><img src="../docs/assets/references/the_berlin_wall/original-arcade-cabinet-reference-20ecdc45.webp" alt="Original arcade cabinet reference" width="320"><br><b>Original arcade cabinet reference</b></td></tr>
</table>

*Images are original arcade references from the [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/28841-the-berlin-wall), not BAZSET Pocket captures. Game imagery belongs to its respective rights holders.*

[Explore more arcade imagery](https://gamesdb.launchbox-app.com/games/images/28841-the-berlin-wall) · [Additional arcade reference](https://gamesdb.launchbox-app.com/games/details/28841-the-berlin-wall)

<a name="guide-history"></a>

## 💡 Did you know?

- The game reworks the floor-trap concept popularised by Space Panic.
- Trapped enemies can be knocked through floors and transformed into fruit.
- Kaneko’s original arcade board uses a 68000 processor.
- LaunchBox records an unreleased planned Sega Genesis conversion.

*Historical references: [Arcade history](https://www.arcade-history.com/game/234) · [Additional reference](https://gamesdb.launchbox-app.com/games/details/28841-the-berlin-wall).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Plan escape routes before digging; trap an enemy, then knock it down to the next platform.

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

Motorola 68000; dual AY-3-8910 and OKI6295; horizontal display.

## 📋 Game information

| | Details |
| --- | --- |
| Original developer/publisher | Kaneko |
| Original arcade era | 1991 |
| Genre | Arcade platform puzzle |
| Main processor | Motorola 68000 |
| Display | Horizontal (256 × 224, 4:3) |
| Pocket port | BAZSET |
| Core snapshot | B01 (1.0.0; P013 FPGA) |
| Status | Released; owner-tested |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

<img src="../docs/assets/controls-the_berlin_wall.svg" alt="The Berlin Wall illustrated Pocket control guide" width="850">

| Button | Action |
| --- | --- |
| D-pad | Move |
| A | Dig |
| B | Fill |
| X | Mystery |
| START | Start |
| SELECT | Coin |
| R | Pause/resume |

Both controller ports have the above mapping; multiplayer and Dock configurations are not independently qualified.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 ROM Builder and installation

1. [Download the ROM-free release ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/The_Berlin_Wall/BerlinWall_Pocket.zip).
2. Extract the Cores, Platforms and Assets folders to the root of your Pocket SD card.
3. Run `BAZSET_BerlinWall_Pocket_ROM_Builder.exe` on Windows and select your own `berlwall.zip` (MAME World set). Select the SD or staging root. The builder verifies the chips and writes `Assets/berlwall/common/berlwall.rom` (6,422,528 bytes).
4. Start The Berlin Wall from openFPGA.

[Illustrated ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md) · [START_HERE.txt](START_HERE.txt)

<a name="guide-source"></a>

## 🛠️ Developer information and release notes

**B01 (v1.0.0; P013 FPGA):** owner-confirmed working on Analogue Pocket. The exact tested FPGA bytes are preserved, with release metadata updated for the Library validator. The CPU ROM cache now holds an acknowledged word through the entire 68000 bus cycle, correcting the reproduced X ADDRESS ERROR. The sprite list is captured coherently at scanline 224 to address intermittent enemy flicker.

- Original gameplay replay passed 310 frames, including the prior crash point, 11,780,856 ROM comparisons and 96,430 SDRAM bursts.
- Focused regression passed 800 original sound-routine returns; zero sprite snapshot overruns in the gameplay replay.
- Quartus fitting and all reported timing checks passed (+0.035 ns minimum slack). No timing exception.
- The tested build retains its non-overlay crash recorder. If a fault occurs, exit the core normally and look for `BAZSET_BW_CRASH.txt` in Saves on the SD card. Core Settings > Stop & Save can manually capture a report; copy it before relaunching.
- Owner confirmed the build works; exhaustive stages, multiplayer and Dock configurations are not independently verified.

[Build instructions](BUILD.md) · [Source](source/) · [Build qualification](BUILD_QUALIFICATION.json) · [Release hashes](RELEASE_SHA256.json) · [Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

## Credits and references

Original arcade title: Kaneko. [Museum of the Game — The Berlin Wall](https://www.arcade-museum.com/Videogame/berlin-wall) provides historical reference information. FPGA implementation and Pocket port: BAZSET, with upstream contributors including Jorge Cwik (FX68K) and Jose Tejada Gomez (JT49 and JT6295). [License](LICENSE) · [Component notices](NOTICE.txt). Analogue Pocket Framework original terms are retained in the corresponding source. Game names and historical references belong to their respective rights holders.

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
