<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#bonks_adventure"><img src="../docs/assets/readme/bonkadv.jpg" alt="Bonk&#x27;s Adventure arcade marquee" width="800"></a>

# Bonk's Adventure with Analogizer Support

**KANEKO • 1994 • ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-B01%20(1.0.0)-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/STATUS-Hardware%20tested-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_B01-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Bonks_Adventure/BonksAdventure_Pocket.zip)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [FPGA Source](source/) • [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#bonks_adventure) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 (B01/P001) · Horizontal**

Owner-tested; multiplayer not independently verified.

**One-credit challenge**

Try to clear the first group with headbutts alone. Compare a standing hit with one started in the air.

## 🕹️ Welcome to Bonk's Adventure!

Guide the prehistoric hero through short, colourful arcade stages, head-butting enemies, jumping over hazards and collecting bonuses.

Kaneko's arcade version has its own fast-paced structure, with a selection of stages and arcade-style score challenges. Now available for Analogue Pocket through BAZSET openFPGA.

| Pocket guide | Action / Platformer · 1.0.0 (B01/P001) |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Owner-tested. Multiplayer not independently verified |
| ROM input | `bonkadv.zip` (World) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/bonkadv"><img src="../docs/assets/references/bonks_adventure/mame/bonkadv.png" alt="Bonk&#x27;s Adventure (World) — original arcade gameplay screenshot" width="220"></a><br><b>Bonk&#x27;s Adventure (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/bonkadv">MAME set: bonkadv</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/bonkadv">bonkadv</a></td><td>B.C. Kid (Europe) / Bonk&#x27;s Adventure: Arcade Version (US, China, Korea) / Kyukyoku!! PC Genjin: Special Arcade Version (Japan)</td><td>1994</td><td>Kaneko (Hudson Soft / Red license)</td><td>2</td><td>320×240, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 16.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [BonksAdventure_Pocket.zip](BonksAdventure_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Head Butt | Head Butt |
| B | Jump | Jump |
| L | Pause | Pause |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.BonksAdventure/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Screenshots & arcade artwork

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/references/bonks_adventure/bonk-s-adventure-original-european-arcade-flyer-adf1acfa.webp" alt="Bonk's Adventure original European arcade flyer" width="420">
</p>

</details>

<table>
<tr>
<td align="center" width="50%"><img src="../docs/assets/references/bonks_adventure/bonk-s-adventure-arcade-title-screen-0d1ace08.webp" alt="Bonk's Adventure arcade title screen" width="320"><br><b>Original arcade title screen</b></td>
<td align="center" width="50%"><img src="../docs/assets/references/bonks_adventure/bonk-s-adventure-arcade-gameplay-31709f95.webp" alt="Bonk's Adventure arcade gameplay" width="320"><br><b>Original arcade gameplay</b></td>
</tr>
</table>

*Historical reference images, not captures of the Pocket core. Flyer and screenshots: [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/35030-bonks-adventure). Game imagery belongs to the respective rights holders.*

<a name="guide-history"></a>

## 💡 Did you know?

- **Arcade exclusive design:** Kaneko developed this arcade entry rather than the teams behind the console installments.
- **Different names:** The game was also released as B.C. Kid in Europe and Ultimate!! PC Caveman in Japan.
- **Choose your adventure:** The original arcade game offered a stage selection and 28 stages.
- **Arcade competition:** The original cabinet supported two simultaneous players, including cooperative and competitive play.

*Game history sources: [The Bonk Compendium](https://bonkzonk.com/game.ktn?Game=kpcg) and [Hardcore Gaming 101](https://hardcoregaming101.net/bonks-adventure-arcade-version/).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Use your head butt to manage enemies and make good use of the short stages; collect bonuses when it is safe to do so.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

- **Main processor:** Motorola 68000
- **Sound hardware:** Two OKI MSM6295 sample chips
- **Original display:** Horizontal, 320 × 240
- **Hardware family:** Kaneko 16-bit arcade hardware with Toybox behavioral interface

[MAME Kaneko driver](https://github.com/mamedev/mame/blob/mame0289/src/mame/kaneko/kaneko16.cpp) • [The Bonk Compendium](https://bonkzonk.com/game.ktn?Game=kpcg). Original arcade features are not a claim of Pocket feature qualification.

## 📋 Game information

| | Details |
| --- | --- |
| Developer / publisher | Kaneko |
| Arcade year | 1994 |
| Genre | Action / Platformer |
| Main processor | Motorola 68000 |
| Sound hardware | Dual OKI MSM6295 |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core version | B01 (1.0.0), P001 |
| Release date | December 11, 2026 |
| Status | Owner-tested on Analogue Pocket |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

<img src="../docs/assets/controls-bonks_adventure.svg" alt="Illustrated Bonk's Adventure control guide" width="850">

| Button | Action |
| --- | --- |
| D-pad | Move |
| A | Head Butt |
| B | Jump |
| L | Pause |
| START | Start |
| SELECT | Coin |

Both controller mappings exist in the core; multiplayer on Pocket has not been independently confirmed.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 ROM Builder and installation

1. [Download BonksAdventure_Pocket.zip](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Bonks_Adventure/BonksAdventure_Pocket.zip).
2. Extract Cores, Platforms and Assets to the root of your Pocket SD card.
3. Run the included standalone BAZSET BonksAdventure ROM Builder with your own World `bonkadv.zip` arcade ROM set.
4. Copy the generated `Assets/bonkadv/common/bonkadv.rom` (14,811,136 bytes) to the SD card.
5. Launch Bonk's Adventure in the openFPGA menu.

[Illustrated ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md)

> No original game ROM files are supplied. The ROM Builder requires the user's own lawful ROM set and checks the chips and resulting asset.

<a name="guide-source"></a>

## ⚙️ Developer information & release notes

The owner confirmed P001 works on Pocket. B01 preserves those exact FPGA bytes; the standard BAZSET grayscale platform artwork, author icon, and About text were corrected. The original MiSTer implementation is unchanged.

| Item | Details |
| --- | --- |
| FPGA target | Cyclone V 5CEBA4F23C8 |
| Build software | Quartus Prime Lite 17.0 |
| Logic utilization | 8,934 / 18,480 ALMs (48%) |
| RAM blocks | 202 / 308 M10K (66%) |
| Timing | All 680 independent memory and global path checks passed; +0.120 ns worst slack |
| Video | 320 × 240 horizontal |
| Build project | [source/bonk_pocket.qpf](source/bonk_pocket.qpf) |
| ROM preparation | [tools/rom_builder](tools/rom_builder/) |
| Known limitations | Save/high score persistence unsupported; multiplayer, Dock and extended play coverage not independently qualified |

CPU simulation passed 900 frames with no address exception. Independent captured-frame replay and audio comparison passed. See [timing qualification](TIMING_QUALIFICATION.json) and [release validation](RELEASE_VALIDATION.json). Simulation is not a guarantee of every game path.

### Source and credits

- [Build instructions](BUILD.md) and [FPGA source](source/)
- [ROM Builder tools](tools/)
- [Source hashes](SOURCE_SHA256.json), [provenance](PROVENANCE.json), [license](LICENSE) and [notices](NOTICE.txt)
- MAME Toybox simulation reference: BSD-3-Clause; [license](MAME-BSD-3-Clause.txt). Original program, graphics, audio and MCU ROM dumps are not included.

---

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

[Back to the arcade catalogue](../README.md)

</div>
