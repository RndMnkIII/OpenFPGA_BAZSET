<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> **[OpenFPGA COLLECTION](https://bazset.github.io/OpenFPGA_BAZSET/)**

<img src="../docs/assets/readme/zeroteamusa.webp" width="800" alt="Zero Team USA title artwork">

# Zero Team USA

**SEIBU KAIHATSU · 1993 · ANALOGUE POCKET**

[Download v0.1.0](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Zero_Team_USA/ZeroTeamUSA_Pocket.zip) · [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Zero_Team_USA/BAZSET_ZeroTeamUSA_ROM_Builder.exe) · [Installation guide](../docs/ROM_BUILDER_GUIDE.md)

</div>

## At a glance

[Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome to Zero Team USA

Seibu Kaihatsu's 1993 side-scrolling brawler sends a team of costumed heroes into battles against street gangs and stage bosses. The original game supports cooperative play and lets players use breakable scenery against enemies. The North American cabinet was distributed under the Fabtek license.

### Did you know?
- The arcade's video is a 320 × 256 raster, using the Seibu Raiden II hardware family.
- The original board combines an NEC V30 main CPU and Z80 sound CPU, with OPL2 and OKI ADPCM audio.
- Up to four players were supported by the original game. Pocket Dock/multiplayer has not been independently verified.
- This release uses the US MAME set, `zeroteam`, rather than exposing every regional alternate as another game.

### Playing tips
Keep moving when enemies surround you, use jumps to reposition, and take advantage of breakable objects. Learn boss attack patterns before committing to an attack.

### Arcade references
[Original game and cabinet description](https://www.arcade-museum.com/Videogame/zero-team) · [US board and MAME technical information](https://www.arcade-museum.com/tech-center/machine/zeroteam) · [Original artwork and gallery](https://gamesdb.launchbox-app.com/games/images/40273-zero-team-usa).

The marquee above was supplied by the owner; the original Seibu/Fabtek artwork is credited to its rights holders.

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/zeroteam"><img src="../docs/assets/references/zero_team_usa/mame/zeroteam.png" alt="Zero Team USA (US) — original arcade gameplay screenshot" width="220"></a><br><b>Zero Team USA (US)</b><br><a href="https://data.spludlow.co.uk/mame/machine/zeroteam">MAME set: zeroteam</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/zeroteam">zeroteam</a></td><td>Zero Team USA (US)</td><td>1993</td><td>Seibu Kaihatsu (Fabtek license)</td><td>4</td><td>320×256, rotate 0°, 55.41 Hz</td><td>NEC V30 @ 16.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>OKI MSM6295 ADPCM @ 1.02 MHz; YM3812 OPL2 @ 3.58 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [ZeroTeamUSA_Pocket.zip](ZeroTeamUSA_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 | Controller 3 | Controller 4 |
|---|---|---|---|---|
| A | Attack | Attack | Attack | Attack |
| B | Jump | Jump | Jump | Jump |
| R | Pause | Pause | Pause | Pause |
| Start | Start | Start | Start | Start |
| Select | Coin | Coin | Coin | Coin |

*Packaged definition: Cores/bazset.ZeroTeamUSA/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Arcade information

| Game | Zero Team USA |
| --- | --- |
| Developer | Seibu Kaihatsu |
| Year | 1993 |
| Genre | Beat 'em up |
| Display | Horizontal |
| Selectable set | One — zeroteam |
| Pocket hardware | Owner-tested P011ZA |
| Pocket multiplayer / Dock | Not independently verified |
| Original CPU / audio | NEC V30; Z80, YM3812, OKI MSM6295 |
| Original resolution | 320 × 256 |

[Historical arcade reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=zeroteam) · [Original artwork reference](https://gamesdb.launchbox-app.com/games/images/40273-zero-team-usa)

<a name="play-controls"></a>
<a name="guide-buttons"></a>

## Pocket controls

| Pocket | Action |
| --- | --- |
| D-pad | Movement |
| A | Attack |
| B | Jump |
| Select | Coin |
| Start | Start |
| R | Pause |

<a name="pocket-setup"></a>
<a name="guide-install"></a>

## Installation

Extract the ZIP to the Pocket SD-card root. Run the included native Windows ROM Builder with your own authorized `zeroteam.zip`; select the SD root. It verifies and constructs `Assets/zeroteamusa/common/zeroteamusa.rom`. An MRA is included. No game ROMs are provided.

<a name="guide-source"></a>

## Developer information

[Source](source/) · [Build instructions](BUILD.md) · [Offline MRA](mra/) · [License notices](NOTICE.txt) · [Compatibility](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md)

Original arcade game: Seibu Kaihatsu. FPGA upstream: Meathax; Umberto Parisi (rmonic79), Jamie Iles, Jose Tejada Gomez, Guy Hutchison, Sorgelig, Andreas Naive and Olivier Galibert and original contributors; Pocket adaptation: BAZSET. The source and package retain individual third-party notices.

Owner-tested on Pocket.

**[Follow BAZSET](https://www.patreon.com/c/bazset)** · [X](https://x.com/bazset_) · [Slop Goblins Discord](https://discord.gg/epjZXhukK)

## Follow BAZSET

- [Patreon](https://www.patreon.com/c/bazset) ? interaction, Quips and upcoming previews.
- [Slop Goblins Discord](https://discord.gg/epjZXhukK) ? community chat.
- [X](https://x.com/bazset_).

**Happy Gaming!**
