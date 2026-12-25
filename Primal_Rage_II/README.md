<div align="center">

<img src="../docs/assets/bazset-logo-transparent.png" alt="BAZSET" width="120">

# OpenFPGA COLLECTION

<img src="../docs/assets/readme/primalrage2.jpg" alt="Primal Rage II, experimental" width="700">

## Primal Rage II

Atari Games, 1996 · Analogue Pocket (openFPGA)

![Status](https://img.shields.io/badge/STATUS-IN%20DEVELOPMENT-b7791f?style=for-the-badge) ![ROMs](https://img.shields.io/badge/GAME_ROMS-Not_included-555?style=for-the-badge)

[![Download](https://img.shields.io/badge/EXPERIMENTAL-0.83.0--experimental-b7791f?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Primal_Rage_II/PrimalRageII_Pocket.zip)

</div>

> **Under development.** This is an experimental preview, not a finished release. Expect problems.

Atari's unreleased-in-arcades sequel to Primal Rage puts digitised fighters into a prehistoric brawl. This port boots,
plays the intro, attract mode and fights on a real Pocket, but it is not smooth yet.

## Known issues

- Fight animation can look uneven, with missing frames.
- Sound can crackle or beep around the start of a game.
- Background graphics can be corrupted. A fix in this build has only been tested in simulation and partly on hardware.
- Loading screens are slow and fights can pause briefly while the SD card is read.
- The first Start after loading has reset the core on an earlier build; a second try worked.
- Dock, sleep, save states and two-player play are not verified.

<a id="pocket-setup"></a>
## ROMs and installation

1. Download [the experimental ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Primal_Rage_II/PrimalRageII_Pocket.zip) and copy `Assets`, `Cores` and `Platforms` to the top of your SD card.
2. Run the included `BAZSET_PrimalRageII_ROM_Builder.exe`.

```text
WHAT YOU NEED (your own legally obtained copies; none are supplied)

1. primrag2.zip  - MAME 0.289 set "primrag2" (Primal Rage 2, version 0.36a)
     pr2_036.u14  CRC c86450cd     pr2_036.u16  CRC 3ee39e4f
     pr2_036.u15  CRC 4b24bd54     pr2_036.u17  CRC 3681516c
     tw02         CRC 583e8e1c     at28c16      CRC 62c21283
2. coh1000w.zip  - MAME Sony ZN-1 BIOS for Warner/Atari boards
     msm27c402zb.ic353  CRC 45e8a4b4     tw01.ic652  CRC 1cac067e
     coh1000a, coh1000c and coh1000t are other boards and will NOT work.
3. primrag2.vhd  - the game's hard disk as a raw image, exactly 1,081,737,216 bytes
     SHA-256 791c03d81e21ad16b9cd01206c94a5efae12cc1e2b055a1c01f096de74b75fa0
     If you have MAME's primrag2.chd, chdman should convert it (not tested by us):
       chdman extracthd -i primrag2.chd -o primrag2.vhd

Put all three in one folder on your PC, run BAZSET_PrimalRageII_ROM_Builder.exe,
choose that folder, choose your Pocket SD card and press VERIFY && BUILD ROM.
It writes these to Assets/primalrage2/common/ and verifies each one:
     bios.rom      (from coh1000w.zip)
     board.rom     (from both ZIPs)
     fastload.rom  (program ROMs plus disk data read from your primrag2.vhd)
     primrag2.vhd  (copied for you)
The BIOS and program ROMs are separate chips on the arcade board. They are not on
the hard disk, so the disk image cannot replace the two ZIPs.
```

BAZSET Pocket Manager users: tick experimental downloads, keep the three files in your ROM folder, and copy
`primrag2.vhd` to `Assets/primalrage2/common/` yourself (the manager does not copy it).

If you used a private test pack, the small files are now named `bios.rom`, `board.rom` and `fastload.rom`.

[ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipes](mra/README.md) (fastload.rom needs the ROM Builder)

<a id="play-controls"></a>
## Pocket controls

| Pocket | Game |
|---|---|
| D-pad | Move |
| X / Y / L | Punch 1 / 2 / 3 |
| A / B / R | Kick 1 / 2 / 3 |
| Select | Coin |
| Start | Start |

## Original arcade hardware

Sony ZN-1 based board (MIPS CPU, PlayStation-family graphics and sound) with a hard disk. Horizontal, 4:3.

## Developer information

[Build](BUILD.md) · [Source](source/) · [Credits and licences](NOTICE.txt)

Marquee artwork: Primal Rage II © 1995 Atari Games Corp. All rights reserved by the rights holders.

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) · [Slop Goblins Discord](https://discord.gg/epjZXhukK) · [X](https://x.com/bazset_)

**Happy Gaming!**
