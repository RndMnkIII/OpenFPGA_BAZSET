<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> **[OpenFPGA COLLECTION](https://bazset.github.io/OpenFPGA_BAZSET/)**

<img src="../docs/assets/readme/zeroteamusa.webp" width="800" alt="Zero Team USA title artwork">

# Zero Team USA

**SEIBU KAIHATSU · 1993 · ANALOGUE POCKET**

[Download v0.1.0](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Zero_Team_USA/ZeroTeamUSA_Pocket.zip) · [ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Zero_Team_USA/BAZSET_ZeroTeamUSA_ROM_Builder.exe) · [Installation guide](../docs/ROM_BUILDER_GUIDE.md)

</div>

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
## Installation

Extract the ZIP to the Pocket SD-card root. Run the included native Windows ROM Builder with your own authorized `zeroteam.zip`; select the SD root. It verifies and constructs `Assets/zeroteamusa/common/zeroteamusa.rom`. An MRA is included. No game ROMs are provided.

## Developer information

[Source](source/) · [Build instructions](BUILD.md) · [Offline MRA](mra/) · [License notices](NOTICE.txt) · [Compatibility](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md)

Original arcade game: Seibu Kaihatsu. FPGA upstream: Meathax; Umberto Parisi (rmonic79), Jamie Iles, Jose Tejada Gomez, Guy Hutchison, Sorgelig, Andreas Naive and Olivier Galibert and original contributors; Pocket adaptation: BAZSET. The source and package retain individual third-party notices.

Owner-tested on Pocket.

**[Follow BAZSET](https://www.patreon.com/c/bazset)** · [X](https://x.com/bazset_) · [Slop Goblins Discord](https://discord.gg/epjZXhukK)

**Happy Gaming!**
