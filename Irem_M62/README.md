<a name="cabinet"></a>
<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#irem_m62"><img src="../docs/assets/arcade/iremm62-kungfu.png" alt="Irem M62 — Kung-Fu Master fighting scene" width="800"></a>

# Irem M62

**IREM &middot; 1984–1986 &middot; ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.2-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.2-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Irem_M62/IremM62_Pocket.zip)

[![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder_EXE-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Irem_M62/BAZSET_Irem_M62_ROM_Builder.exe)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) &middot; [FPGA Source](source/) &middot; [All BAZSET Cores](../)

[Controls](#play-controls) &middot; [Setup](#pocket-setup) &middot; [Playing tips](#play-tips) &middot; [Hardware](#arcade-board) &middot; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#irem_m62) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.2 (P014) · Horizontal and vertical**

Owner-tested; multiplayer and Dock not independently verified.

**One-credit challenge**

Start with Lode Runner. Dig a trap and get past the first guard without doubling back. Then try Kung-Fu Master and see how quickly you can switch directions.

## Welcome to Irem M62!

Eleven arcade classics in a single Arcade Multi core: run and dig through the Lode Runner series, fight through Kung-Fu Master, explore caves with Spelunker, and take on Kid Niki, Horizon, The Battle-Road and Youjyuden. The exact P014 core was tested by BAZSET on Pocket and reported working perfectly. The first public release retains that bitstream.

[Compatibility](../docs/COMPATIBILITY.md) &middot; [What's new](../docs/WHATS_NEW.md) &middot; [Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

## Supported arcade games

| Game | MAME input | Year | Native raster | Rotation |
| --- | --- | --- | --- | --- |
| Lode Runner | `ldrun.zip` | 1984 | 384 x 256 | 0 degrees |
| Lode Runner II: The Bungeling Strikes Back | `ldrun2.zip` | 1984 | 384 x 256 | 0 degrees |
| Lode Runner III: The Golden Labyrinth | `ldrun3.zip` | 1985 | 384 x 256 | 0 degrees |
| Lode Runner IV | `ldrun4.zip` | 1986 | 384 x 256 | 0 degrees |
| Kung-Fu Master | `kungfum.zip` | 1984 | 256 x 256 | 0 degrees |
| Horizon | `horizon.zip` | 1985 | 256 x 256 | 0 degrees |
| The Battle-Road | `battroad.zip` | 1984 | 256 x 256 | 90 degrees |
| Kid Niki: Radical Ninja | `kidniki.zip` | 1986 | 384 x 256 | 0 degrees |
| Spelunker | `spelunkr.zip` | 1985 | 384 x 256 | 0 degrees |
| Spelunker II | `spelunk2.zip` | 1986 | 384 x 256 | 0 degrees |
| Youjyuden | `youjyudn.zip` | 1986 | 256 x 256 | 270 degrees |

### Additional selectable ROM sets

These curated variants use the existing released FPGA hardware profiles. Parent ZIPs may be needed for split sets; availability in the builder is not a separate hardware-playtest claim.

| Game / variant | Matching MAME ZIP(s) |
| --- | --- |
| Spartan X (Japan) | `spartanx.zip` + `kungfum.zip` |
| Spelunker (Japan) | `spelunkrj.zip` + `spelunkr.zip` |
| Lode Runner III (Japan) | `ldrun3jc.zip` + `ldrun3.zip` |
| Kaiketsu Yanchamaru (Japan) | `yanchamr.zip` + `kidniki.zip` |

Lot Lot is not included (upstream incomplete).

<a name="arcade-gallery"></a>
## Screenshots and arcade artwork

[View the colour marquee](../docs/assets/arcade/iremm62-kungfu.png) · [Pocket preview](../docs/assets/marquees/iremm62.png) · [Original Kung-Fu Master artwork](../docs/assets/references/irem_m62/historical-arcade-flyer-0c9c7c00.webp)

<table><tr><td align="center"><img src="../docs/assets/references/irem_m62/kung-fu-master-original-arcade-gameplay-759a962c.webp" alt="Kung-Fu Master original arcade gameplay" width="320"><br>Kung-Fu Master</td><td align="center"><img src="../docs/assets/references/irem_m62/kid-niki-original-arcade-gameplay-f2d63c9b.webp" alt="Kid Niki original arcade gameplay" width="320"><br>Kid Niki</td></tr></table>
<details><summary>Original Kung-Fu Master arcade flyer</summary><img src="../docs/assets/references/irem_m62/historical-arcade-flyer-0c9c7c00.webp" width="420" alt="Historical arcade flyer"></details>

Historical reference images, not Pocket captures: [Kung-Fu Master gallery](https://gamesdb.launchbox-app.com/games/images/8406-kung-fu-master) and [Kid Niki gallery](https://gamesdb.launchbox-app.com/games/images/20377-kid-niki-radical-ninja). Original arcade artwork belongs to its respective rights holders. Pocket system slate is the owner-tested original BAZSET design.

<a name="guide-history"></a>

## Did you know?

- Irem M62 supports several very different arcade genres across a shared hardware family.
- The core includes all four Irem Lode Runner titles.
- Kung-Fu Master was released in 1984; it follows Thomas as he fights through successive floors.
- Kid Niki (1986), also known as Kaiketsu Yanchamaru in Japan, is a side-scrolling action platformer.

Sources: [MAME M62 driver](https://github.com/mamedev/mame/blob/master/src/mame/irem/m62.cpp), [upstream implementation](https://github.com/MiSTer-devel/Arcade-IremM62_MiSTer), [Kung-Fu Master history](https://gamesdb.launchbox-app.com/games/details/8406-kung-fu-master), [Kid Niki history](https://gamesdb.launchbox-app.com/games/details/20377-kid-niki-radical-ninja).

<a name="play-tips"></a>
<a name="guide-tips"></a>

## Playing tips

Lode Runner: dig strategically and plan an escape route. Kung-Fu Master: alternate punches and kicks and learn enemy patterns. Kid Niki: time jumps and attacks. Spelunker: approach hazards cautiously and use your tools deliberately.

<a name="arcade-board"></a>
<a name="guide-board"></a>

## Original arcade hardware

| | Details |
| --- | --- |
| Manufacturer | Irem |
| Main CPU | Z80 |
| Sound | 6800-family sound CPU, AY-compatible PSG and MSM5205 ADPCM |
| Video | 256 x 256 or 384 x 256 native; horizontal and vertical modes |

## Game information

| | Details |
| --- | --- |
| Arcade games | 11 original game titles, 15 selectable sets |
| Arcade years | 1984–1986 |
| Arcade company | Irem |
| Genres | Brawling, platforming, racing and shooting |
| Pocket port | BAZSET for Analogue Pocket |
| Pocket category | Arcade Multi |
| Core version | 1.0.2 (B01 / P014) |
| Status | Owner-tested working; 120 reported timing checks pass |

<a name="play-controls"></a>
<a name="guide-buttons"></a>

## Pocket controls

<img src="../docs/assets/controls-irem_m62.svg" alt="Pocket controller map" width="850">

| Button | Action |
| --- | --- |
| D-pad | Move |
| A / B | Game-specific action 1 / action 2 |
| Select | Insert coin |
| Start | Start 1P |
| X | Start 2P |

Kung-Fu Master: kick/punch; Kid Niki: fire/jump. Other game actions follow their original controls. Dock and multiplayer are not independently qualified.

<a name="pocket-setup"></a>
<a name="guide-install"></a>

## ROM Builder and installation

[Quick start](START_HERE.txt) · [Release checksums](RELEASE_SHA256.json) · [Pocket artwork guide](../docs/ROM_BUILDER_GUIDE.md#pocket-menu-artwork)

**Already installed?** Copy only `Platforms/_images/iremm62.bin` from the ZIP to the same location on your SD card to update the menu picture. Your existing ROMs and saves can stay in place.

1. [Download the ROM-free Pocket ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Irem_M62/IremM62_Pocket.zip) and extract to your PC.
2. Copy Cores, Platforms and Assets to your Pocket SD root.
3. Run the included [native Windows BAZSET GUI ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Irem_M62/BAZSET_Irem_M62_ROM_Builder.exe). Use your own lawful arcade ROM archives from the table above.
4. Choose the SD root and build the desired games. The output is `Assets/iremm62/bazset.IremM62/roms/<set>.rom` (657,700 bytes per game).
5. Launch Arcade Multi > Irem M62 and choose the game.

No game ROMs included. No Python required to use the GUI. [Beginner tutorial](../docs/ROM_BUILDER_GUIDE.md).

<a name="guide-source"></a>

## Developer information and credits

[Source](source/) | [Build instructions](BUILD.md) | [Qualification](DEVELOPMENT.md) | [Checksums](RELEASE_SHA256.json) | [Notices](NOTICE.txt)

Original Irem arcade titles. Existing [MiSTer M62 FPGA implementation](https://github.com/MiSTer-devel/Arcade-IremM62_MiSTer) at commit `8324124866ca9957a6fbbf7912291f2c6bb035b7`, based on PACE by Mark McDougall (tcdev), enhanced by Gyorgy Szombathelyi, with all component contributors credited in original headers. Pocket adaptation, verification and packaging by BAZSET. See component licenses; no original game ROMs are distributed.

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

Compatibility update 1.0.2: Spartan X (Japan), Spelunker (Japan), Lode Runner III (Japan). Existing FPGA bitstream unchanged. New ROMs are produced by the included Windows builder from your own MAME archives. No game ROMs included.


## Compatibility update

Compatibility update 1.0.2: Kaiketsu Yanchamaru (Japan). Existing FPGA bitstream unchanged. New ROMs are produced by the included Windows builder from your own MAME archives. No game ROMs included.
