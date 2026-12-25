<div align="center">
<img src="../docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="180">

# Qix

**Taito · 1981 · Analogue Pocket**

<img src="../docs/assets/arcade/qix/marquee-color.jpg" width="720" alt="Qix marquee">

![Released](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![Core](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Qix/Qix_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Qix/BAZSET_Qix_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipes](mra/README.md) · [Controls](#play-controls) · [Source](source/) · [All BAZSET cores](../)

</div>

**Released · 1.0.0 (P015) · Vertical**

The original Taito territory puzzle, owner-tested on Analogue Pocket. Draw boundaries to claim the screen while evading Qix and Sparx.

## Arcade gameplay reference

<img src="../docs/assets/references/qix/qix-mame-reference.webp" width="260" alt="qix original arcade gameplay reference">

*Original arcade/MAME reference images, not Pocket captures.* [Artwork sources](../docs/assets/references/README.md)

![Pocket grayscale marquee](artwork/qix.png)

## Did you know?

- Qix is a territory-claiming puzzle rather than a conventional shooter.
- There are distinct fast and slow draw controls.
- The board has separate main and video CPU logic.

Hardware and original game context: [upstream FPGA board](https://github.com/RodimusFVC/Arcade-Qix_MiSTer).

## Playing tips

Watch how a short line can cut off a large area. Slow drawing scores more but exposes the player to danger for longer.

## Supported games and ROMs

| Game | Required local archives | Pocket output | Bytes |
|---|---|---|---:|
| Qix | qix.zip | qix.rom | 61440 |

## Play controls

| Pocket | Game action |
|---|---|
| D-pad | Movement |
| A | Draw Fast |
| B | Draw Slow |
| Select | Coin / Credit |
| Start | Player 1 start |
| L | Player 2 start |
| R | Pause |
| X | Test Advance |

Original Qix only; other board variants are not advertised. If the original operator/service setup appears on a cold boot, use the mapped Test Advance control.

## Pocket setup

1. Download the ROM-free ZIP and extract its SD-root folders to your Analogue Pocket SD card.
2. Open the included native Windows ROM Builder and browse to your own lawfully obtained MAME archives. Select the SD root/output directory.
3. Keep the generated filenames in Assets/qix/common/. Alternatively, use the independently qualified [MRA recipes](mra/README.md), checking exact size and SHA-256.
4. Start the core in openFPGA under Arcade; load Qix.

No game ROMs are included.

## Developer information, qualification and credits

Owner-tested P015; reported minimum internal timing slack +0.151 ns; Dock, multiplayer and persistent NVRAM not independently verified. Both the exact FPGA bitstream and GUI ROM Builder from the previously tested build are preserved, without a new FPGA build. All 1 MRA recipe(s) passed actual local conversion and expected SHA-256 checks.

Original MiSTer arcade FPGA design by RodimusFVC (commit 3428e82bb60ac967f814cadc408058313c648b42). Pocket adaptation and Windows ROM Builder by BAZSET. RodimusFVC's [blanket permission](https://github.com/MiSTer-devel/Arcade-Kyugo_MiSTer/issues/4) permits free distribution with attribution, source availability and regular upstream review. Individual component licenses and notice files are retained. No paywall.

[FPGA source and build instructions](BUILD.md) · [Notices](NOTICE.txt) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) · [Slop Goblins Discord](https://discord.gg/epjZXhukK) · [X](https://x.com/bazset_)

**Happy Gaming!**
