<a name="cabinet"></a>
<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#nintendo_8080"><img src="../docs/assets/arcade/nintendo8080/marquee-color.jpg" alt="Nintendo 8080 collection marquee" width="800"></a>

# Nintendo 8080 Arcade Collection

**NINTENDO &middot; 1979-1980 &middot; ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.0-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.0-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Nintendo_8080/Nintendo8080_Pocket.zip)

[![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder_EXE-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Nintendo_8080/BAZSET_Nintendo8080_ROM_Builder.exe)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) &middot; [FPGA Source](source/) &middot; [All BAZSET Cores](../)

[Controls](#play-controls) &middot; [Setup](#pocket-setup) &middot; [Playing tips](#play-tips) &middot; [Hardware](#arcade-board) &middot; [Gallery](#arcade-gallery)

</div>

---

## Welcome to Nintendo 8080 Arcade Collection!

Five early Nintendo arcade classics in one selectable Pocket core. Defend the sheriff from bandits, battle waves of space invaders, steer your launcher and fight off the HeliFire fleet. BAZSET ported Meathax's Sheriff FPGA implementation and extended the family to all five supported games. P008 is owner-tested on real Pocket hardware.

## Supported games

| Game | MAME input | Year (arcade) | Display |
| --- | --- | --- | --- |
| Sheriff | sheriff.zip | 1979 | Vertical |
| Space Fever | spacefev.zip | 1979 | Vertical |
| SF-HiSplitter | highsplt.zip | 1979 | Vertical |
| Space Launcher | spacelnc.zip | 1979 | Vertical |
| HeliFire | helifire.zip | 1980 | Vertical |

[Compatibility dashboard](../docs/COMPATIBILITY.md) &middot; [What's new](../docs/WHATS_NEW.md) &middot; [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>
## Screenshots and arcade artwork

<table><tr><td align="center"><img src="../docs/assets/arcade/nintendo8080/sheriff.png" width="150" alt="Sheriff simulation"><br>Sheriff</td><td align="center"><img src="../docs/assets/arcade/nintendo8080/spacefev.png" width="150" alt="Space Fever simulation"><br>Space Fever</td><td align="center"><img src="../docs/assets/arcade/nintendo8080/highsplt.png" width="150" alt="SF-HiSplitter simulation"><br>SF-HiSplitter</td><td align="center"><img src="../docs/assets/arcade/nintendo8080/spacelnc.png" width="150" alt="Space Launcher simulation"><br>Space Launcher</td><td align="center"><img src="../docs/assets/arcade/nintendo8080/helifire.png" width="150" alt="HeliFire simulation"><br>HeliFire</td></tr></table>

Actual FPGA simulation frame captures, not physical Pocket photographs. The collection marquee is an owner-approved original retro tribute; the ZIP contains the matching 521 x 165 grayscale Pocket artwork.

<a name="play-tips"></a>
## Playing tips

- **Sheriff:** Move with the D-pad and rotate your aim using B and X; fire with A.
- **Space Fever and SF-HiSplitter:** Select game A, B or C, move and fire.
- **Space Launcher:** Steer left/right and launch with A or Up.
- **HeliFire:** Move with the D-pad and fire with A.

<a name="arcade-board"></a>
## Original arcade hardware

| | Details |
| --- | --- |
| Main CPU | Intel 8080-compatible |
| Sound | 8035-family microcontroller with discrete sound circuitry / DAC |
| Native active raster | 256 x 224, rotated vertically |
| Pocket category | Arcade Multi |
| Release | 1.0.0 (P008) |
| Status | Owner-tested working; Dock and multiplayer not independently verified |

Reference: [MAME Nintendo 8080 driver](https://github.com/mamedev/mame/blob/mame0289/src/mame/nintendo/n8080.cpp).

<a name="play-controls"></a>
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
## Pocket setup

1. Extract the ROM-free package and copy Assets, Cores, Platforms and Presets to the SD root.
2. Run the included Windows GUI ROM Builder, select your own compatible MAME 0.289 archives and target SD card.
3. Build the desired games. The output is Assets/nintendo8080/common/<set>.rom (19,464 bytes each).
4. Open Arcade Multi, select Nintendo 8080 Arcade Collection, and select a game. Load another game through the Pocket menu without exiting the core.

No game ROMs are supplied. The ROM builder validates the archive contents and prevents overwriting a different file.

## Development and credits

- Original Sheriff HDL: [Meathax](https://github.com/meathax/meatsauce/tree/00383ea96e0ba72af8039b32b895a952eec2d832/cores/sheriff), with permission to port.
- Pocket port and family extension: BAZSET. Thanks to the original CPU and sound core contributors and MAME developers.
- [Build instructions](BUILD.md) &middot; [Development evidence](DEVELOPMENT.md) &middot; [Release hashes](RELEASE_SHA256.json) &middot; [Notices and attribution](NOTICE.txt).
- P008 timing passed (76 checks); exact tested bitstream retained. Library package validation passed. Full independent PCB parity is not established.

---

<div align="center">

[Follow BAZSET on Patreon](https://www.patreon.com/c/bazset) &middot; [Follow on X](https://x.com/bazset_)

**Happy Gaming!**

</div>
