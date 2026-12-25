<a name="cabinet"></a>
<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#nintendo_8080"><img src="../docs/assets/arcade/nintendo8080-sheriff.png" alt="Nintendo 8080 Arcade Collection — Sheriff western artwork" width="800"></a>

# Nintendo 8080 Arcade Collection

**NINTENDO &middot; 1979-1980 &middot; ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.1-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.1-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Nintendo_8080/Nintendo8080_Pocket.zip)

[![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder_EXE-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Nintendo_8080/BAZSET_Nintendo8080_ROM_Builder.exe)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) &middot; [FPGA Source](source/) &middot; [All BAZSET Cores](../)

[Controls](#play-controls) &middot; [Setup](#pocket-setup) &middot; [Playing tips](#play-tips) &middot; [Hardware](#arcade-board) &middot; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#nintendo_8080) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.1 (P008) · Vertical**

Owner-tested; Dock and multiplayer not independently verified.

**One-credit challenge**

In Sheriff, aim through one gap and dodge sideways without turning your gun. Then switch to Space Fever and compare its three modes.

## Welcome to Nintendo 8080 Arcade Collection!

Five early Nintendo arcade classics plus Bandido: six selectable sets in one Pocket core. Defend the sheriff from bandits, battle waves of space invaders, steer your launcher and fight off the HeliFire fleet. BAZSET ported Meathax's Sheriff FPGA implementation and extended the hardware family; Bandido is included as a selectable variant. P008 is owner-tested on real Pocket hardware.

## Supported games

| Game | MAME input | Year (arcade) | Display |
| --- | --- | --- | --- |
| Sheriff | sheriff.zip | 1979 | Vertical |
| Space Fever | spacefev.zip | 1979 | Vertical |
| SF-HiSplitter | highsplt.zip | 1979 | Vertical |
| Space Launcher | spacelnc.zip | 1979 | Vertical |
| HeliFire | helifire.zip | 1980 | Vertical |

### Additional selectable ROM sets

These curated variants use the existing released FPGA hardware profiles. Parent ZIPs may be needed for split sets; availability in the builder is not a separate hardware-playtest claim.

| Game / variant | Matching MAME ZIP(s) |
| --- | --- |
| Bandido | `bandido.zip` + `sheriff.zip` |

[Compatibility dashboard](../docs/COMPATIBILITY.md) &middot; [What's new](../docs/WHATS_NEW.md) &middot; [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>
## Screenshots and arcade artwork

[View the colour marquee](../docs/assets/arcade/nintendo8080-sheriff.png) · [Pocket preview](../docs/assets/marquees/nintendo8080.png) · [Original Sheriff artwork](https://flyers.arcade-museum.com/videogame-flyers/1/sheriff-01887-01.jpg)

<table><tr><td align="center"><img src="../docs/assets/arcade/nintendo8080/sheriff.png" width="150" alt="Sheriff simulation"><br>Sheriff</td><td align="center"><img src="../docs/assets/arcade/nintendo8080/spacefev.png" width="150" alt="Space Fever simulation"><br>Space Fever</td><td align="center"><img src="../docs/assets/arcade/nintendo8080/highsplt.png" width="150" alt="SF-HiSplitter simulation"><br>SF-HiSplitter</td><td align="center"><img src="../docs/assets/arcade/nintendo8080/spacelnc.png" width="150" alt="Space Launcher simulation"><br>Space Launcher</td><td align="center"><img src="../docs/assets/arcade/nintendo8080/helifire.png" width="150" alt="HeliFire simulation"><br>HeliFire</td></tr></table>

These frames come from FPGA simulation.

<a name="guide-history"></a>

## Did you know?

- Sheriff lets you run one way and fire another. The Pocket keeps aiming independent of movement with B and X.
- Space Fever and SF-HiSplitter each give you three game modes. Choose one with B, X or Y.
- These games use an 8080 for the game logic and an 8035-family controller for sound. All five use a vertical display.

See the [original board and input definitions in MAME](https://github.com/mamedev/mame/blob/mame0289/src/mame/nintendo/n8080.cpp) and the [Pocket button map](#play-controls).

<a name="play-tips"></a>
<a name="guide-tips"></a>

## Playing tips

- **Sheriff** — Keep your aim on a gap between buildings while you sidestep incoming shots.
- **Space Fever and SF-HiSplitter** — Clear a column on the edge of a formation first to open up room to dodge.
- **Space Launcher** — Line up a gap before launching with A or Up, then steer left or right.
- **HeliFire** — Change depth to dodge fire, then move back under your next target.

<a name="arcade-board"></a>
<a name="guide-board"></a>

## Original arcade hardware

| | Details |
| --- | --- |
| Main CPU | Intel 8080-compatible |
| Sound | 8035-family microcontroller with discrete sound circuitry / DAC |
| Native active raster | 256 x 224, rotated vertically |

## Game information

| | Details |
| --- | --- |
| Arcade games | 5 games |
| Arcade years | 1979–1980 |
| Arcade company | Nintendo |
| Genres | Western and space shooters |
| Pocket port | BAZSET for Analogue Pocket |
| Pocket category | Arcade Multi |
| Release | 1.0.1 (P008) |
| Status | Owner-tested working; Dock and multiplayer not independently verified |

Reference: [MAME Nintendo 8080 driver](https://github.com/mamedev/mame/blob/mame0289/src/mame/nintendo/n8080.cpp).

<a name="play-controls"></a>
<a name="guide-buttons"></a>

## Pocket controls

![Controller mapping](../docs/assets/controls-nintendo8080.svg)

| Control | Function |
| --- | --- |
| D-pad | Movement / steering |
| A | Fire / launch |
| B, X | Sheriff aim rotation; Space Fever / SF-HiSplitter modes A, B |
| Y | Space Fever / SF-HiSplitter mode C |
| Select | Coin |
| Start | Start 1P |
| L | Start 2P where applicable |
| R | Mappable pause |

<a name="pocket-setup"></a>
<a name="guide-install"></a>

## ROM Builder and installation

[Quick start](START_HERE.txt) · [Release checksums](RELEASE_SHA256.json) · [Pocket artwork guide](../docs/ROM_BUILDER_GUIDE.md#pocket-menu-artwork)

**Already installed?** Copy only `Platforms/_images/nintendo8080.bin` from the ZIP to the same location on your SD card to update the menu picture. Your existing ROMs and saves can stay in place.

1. Extract the ROM-free package and copy Assets, Cores, Platforms and Presets to the SD root.
2. Run the included Windows GUI ROM Builder, select your own compatible MAME 0.289 archives and target SD card.
3. Build the desired games. The output is `Assets/nintendo8080/common/<set>.rom` (19,464 bytes each).
4. Open Arcade Multi, select Nintendo 8080 Arcade Collection, and select a game. Load another game through the Pocket menu without exiting the core.

No game ROMs are supplied. The ROM builder validates the archive contents and prevents overwriting a different file.

<a name="guide-source"></a>

## Developer information and credits

- Original Sheriff HDL: [Meathax](https://github.com/meathax/meatsauce/tree/00383ea96e0ba72af8039b32b895a952eec2d832/cores/sheriff), with permission to port.
- Pocket port and family extension: BAZSET. Thanks to the original CPU and sound core contributors and MAME developers.
- [Build instructions](BUILD.md) &middot; [Development evidence](DEVELOPMENT.md) &middot; [Release hashes](RELEASE_SHA256.json) &middot; [Notices and attribution](NOTICE.txt).
- P008 timing passed (76 checks); exact tested bitstream retained. Library package validation passed. Full independent PCB parity is not established.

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


## Compatibility update

Compatibility update 1.0.1: Bandido. Existing FPGA bitstream unchanged. New ROMs are produced by the included Windows builder from your own MAME archives. No game ROMs included.
