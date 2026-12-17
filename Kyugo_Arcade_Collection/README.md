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

## Arcade gameplay reference

<img src="../docs/assets/references/kyugo_arcade_collection/airwolf-mame-reference.webp" width="260" alt="airwolf original arcade gameplay reference"> <img src="../docs/assets/references/kyugo_arcade_collection/gyrodine-mame-reference.webp" width="260" alt="gyrodine original arcade gameplay reference">

*Original arcade/MAME reference images, not Pocket captures.* [Artwork sources](../docs/assets/references/README.md)

![Pocket grayscale marquee](artwork/kyugo.png)

## Did you know?

- The six games share a related Kyugo arcade board.
- The original board uses two Z80 CPUs and AY-3-8910 sound chips.
- The collection contains both horizontal and vertical games.

Hardware and original game context: [upstream FPGA board](https://github.com/MiSTer-devel/Arcade-Kyugo_MiSTer).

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

## Pocket setup

1. Download the ROM-free ZIP and extract its SD-root folders to your Analogue Pocket SD card.
2. Open the included native Windows ROM Builder and browse to your own lawfully obtained MAME archives. Select the SD root/output directory.
3. Keep the generated filenames in Assets/kyugo/common/. Alternatively, use the independently qualified [MRA recipes](mra/README.md), checking exact size and SHA-256.
4. Start the core in openFPGA under Arcade Multi; select a game from the core selector.

No game ROMs are included.

## Developer information, qualification and credits

Owner-tested P001; 76/76 timing checks passed, minimum slack +0.118 ns; Dock and multiplayer not independently verified. Both the exact FPGA bitstream and GUI ROM Builder from the previously tested build are preserved, without a new FPGA build. All 6 MRA recipe(s) passed actual local conversion and expected SHA-256 checks.

Original MiSTer FPGA board by RodimusFVC (commit b8616b9fb4bb2644db667774afdfc8bd4dcacf55). Pocket adaptation and Windows ROM Builder by BAZSET. RodimusFVC's [blanket permission](https://github.com/MiSTer-devel/Arcade-Kyugo_MiSTer/issues/4) permits free distribution with attribution, source availability and regular upstream review. Individual component licenses and notice files are retained. No paywall.

[FPGA source and build instructions](BUILD.md) · [Notices](NOTICE.txt) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) · [Slop Goblins Discord](https://discord.gg/epjZXhukK) · [X](https://x.com/bazset_)

**Happy Gaming!**


### 1.0.1 (2026-12-17) — marquee correction
Corrected the native 521 × 165 Pocket grayscale encoding using the existing original artwork. The tested FPGA bitstream, ROM builder, MRA files and game profiles are unchanged.
