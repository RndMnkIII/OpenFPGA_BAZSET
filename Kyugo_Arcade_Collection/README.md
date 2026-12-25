<div align="center">
<img src="../docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="180">

# Kyugo Arcade Collection

**Kyugo / Orca · 1984–1987 · Analogue Pocket**

<img src="../docs/assets/arcade/kyugo/marquee-color.png" width="720" alt="Kyugo Arcade Collection marquee">

![Released](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![Core](https://img.shields.io/badge/CORE-1.0.1-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Kyugo_Arcade_Collection/Kyugo_Arcade_Collection_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Kyugo_Arcade_Collection/BAZSET_Kyugo_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipes](mra/README.md) · [Controls](#play-controls) · [Source](source/) · [All BAZSET cores](../)

</div>

**Released · 1.0.1 (P001) · Mixed**

Six original arcade titles in one owner-tested Pocket Arcade Multi core, featuring Airwolf, Flashgal, Gyrodine, Legend, Repulse and S.R.D. Mission.

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome to Kyugo Arcade Collection!

This BAZSET core collects six Kyugo-related arcade sets. Each set has its own screenshot and original hardware record below, with the shipped Pocket mappings documented separately.

## Arcade gameplay reference

<img src="../docs/assets/references/kyugo_arcade_collection/airwolf-mame-reference.webp" width="260" alt="airwolf original arcade gameplay reference"> <img src="../docs/assets/references/kyugo_arcade_collection/gyrodine-mame-reference.webp" width="260" alt="gyrodine original arcade gameplay reference">

*Original arcade/MAME reference images, not Pocket captures.* [Artwork sources](../docs/assets/references/README.md)

![Pocket grayscale marquee](artwork/kyugo.png)

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/airwolf"><img src="../docs/assets/references/kyugo_arcade_collection/mame/airwolf.png" alt="Airwolf — original arcade gameplay screenshot" width="220"></a><br><b>Airwolf</b><br><a href="https://data.spludlow.co.uk/mame/machine/airwolf">MAME set: airwolf</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/flashgal"><img src="../docs/assets/references/kyugo_arcade_collection/mame/flashgal.png" alt="Flashgal — original arcade gameplay screenshot" width="220"></a><br><b>Flashgal</b><br><a href="https://data.spludlow.co.uk/mame/machine/flashgal">MAME set: flashgal</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gyrodine"><img src="../docs/assets/references/kyugo_arcade_collection/mame/gyrodine.png" alt="Gyrodine — original arcade gameplay screenshot" width="220"></a><br><b>Gyrodine</b><br><a href="https://data.spludlow.co.uk/mame/machine/gyrodine">MAME set: gyrodine</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/legend"><img src="../docs/assets/references/kyugo_arcade_collection/mame/legend.png" alt="Legend — original arcade gameplay screenshot" width="220"></a><br><b>Legend</b><br><a href="https://data.spludlow.co.uk/mame/machine/legend">MAME set: legend</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/repulse"><img src="../docs/assets/references/kyugo_arcade_collection/mame/repulse.png" alt="Repulse — original arcade gameplay screenshot" width="220"></a><br><b>Repulse</b><br><a href="https://data.spludlow.co.uk/mame/machine/repulse">MAME set: repulse</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/srdmissn"><img src="../docs/assets/references/kyugo_arcade_collection/mame/srdmissn.png" alt="S.R.D. Mission — original arcade gameplay screenshot" width="220"></a><br><b>S.R.D. Mission</b><br><a href="https://data.spludlow.co.uk/mame/machine/srdmissn">MAME set: srdmissn</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/airwolf">airwolf</a></td><td>Airwolf</td><td>1987</td><td>Kyugo</td><td>2</td><td>288×224, rotate 0°, 59.67 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>AY-3-8910A PSG @ 1.54 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/flashgal">flashgal</a></td><td>Flashgal (set 1)</td><td>1985</td><td>Kyugo / Sega</td><td>2</td><td>288×224, rotate 0°, 59.67 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>AY-3-8910A PSG @ 1.54 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gyrodine">gyrodine</a></td><td>Gyrodine</td><td>1984</td><td>Crux</td><td>2</td><td>288×224, rotate 90°, 59.67 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>AY-3-8910A PSG @ 1.54 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/legend">legend</a></td><td>Legend</td><td>1986</td><td>Kyugo / Sega</td><td>2</td><td>288×224, rotate 0°, 59.67 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>AY-3-8910A PSG @ 1.54 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/repulse">repulse</a></td><td>Repulse</td><td>1985</td><td>Crux / Sega</td><td>2</td><td>288×224, rotate 90°, 59.67 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>AY-3-8910A PSG @ 1.54 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/srdmissn">srdmissn</a></td><td>S.R.D. Mission</td><td>1986</td><td>Kyugo / Taito</td><td>2</td><td>288×224, rotate 90°, 59.67 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>AY-3-8910A PSG @ 1.54 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Kyugo_Arcade_Collection_Pocket.zip](Kyugo_Arcade_Collection_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Fire / Attack | Fire / Attack |
| B | Shield / Jump | Shield / Jump |
| L | Start 2P | — |
| R | Pause | Pause |
| Start | Start 1P | Start 2P |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.Kyugo/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="guide-history"></a>

## Did you know?

- The six games share a related Kyugo arcade board.
- The original board uses two Z80 CPUs and AY-3-8910 sound chips.
- The collection contains both horizontal and vertical games.

Hardware and original game context: [upstream FPGA board](https://github.com/MiSTer-devel/Arcade-Kyugo_MiSTer).

<a name="guide-tips"></a>

## Playing tips

Compare the opening of Airwolf and Gyrodine: the scenery moves in different directions and threats enter from different parts of the screen.

## Supported games and ROMs

| Game | Required local archives | Pocket output | Bytes |
|---|---|---|---:|
| Airwolf | airwolf.zip | airwolf.rom | 217928 |
| Flashgal | flashgal.zip | flashgal.rom | 217928 |
| Gyrodine | gyrodine.zip | gyrodine.rom | 217928 |
| Legend | legend.zip | legend.rom | 217928 |
| Repulse | repulse.zip | repulse.rom | 217928 |
| S.R.D. Mission | srdmissn.zip | srdmissn.rom | 217928 |

<a name="guide-buttons"></a>

## Play controls

| Pocket | Game action |
|---|---|
| D-pad | Movement |
| A | Action 1 |
| B | Action 2 |
| Select | Coin / Credit |
| Start | Player 1 start |
| L | Player 2 start |
| R | Pause (remappable) |

Persistent high scores and custom DIP UI are not implemented in P001. Change games with the core game selector.

<a name="guide-install"></a>

## Pocket setup

1. Download the ROM-free ZIP and extract its SD-root folders to your Analogue Pocket SD card.
2. Open the included native Windows ROM Builder and browse to your own lawfully obtained MAME archives. Select the SD root/output directory.
3. Keep the generated filenames in Assets/kyugo/common/. Alternatively, use the independently qualified [MRA recipes](mra/README.md), checking exact size and SHA-256.
4. Start the core in openFPGA under Arcade Multi; select a game from the core selector.

No game ROMs are included.

<a name="guide-source"></a>

## Developer information, qualification and credits

Owner-tested P001; 76/76 timing checks passed, minimum slack +0.118 ns; Dock and multiplayer not independently verified. Both the exact FPGA bitstream and GUI ROM Builder from the previously tested build are preserved, without a new FPGA build. All 6 MRA recipe(s) passed actual local conversion and expected SHA-256 checks.

Original MiSTer FPGA board by RodimusFVC (commit b8616b9fb4bb2644db667774afdfc8bd4dcacf55). Pocket adaptation and Windows ROM Builder by BAZSET. RodimusFVC's [blanket permission](https://github.com/MiSTer-devel/Arcade-Kyugo_MiSTer/issues/4) permits free distribution with attribution, source availability and regular upstream review. Individual component licenses and notice files are retained. No paywall.

[FPGA source and build instructions](BUILD.md) · [Notices](NOTICE.txt) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) · [Slop Goblins Discord](https://discord.gg/epjZXhukK) · [X](https://x.com/bazset_)

**Happy Gaming!**


### 1.0.1 (2026-12-17) — marquee correction
Corrected the native 521 × 165 Pocket grayscale encoding using the existing original artwork. The tested FPGA bitstream, ROM builder, MRA files and game profiles are unchanged.
