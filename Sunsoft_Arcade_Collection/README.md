<a name="cabinet"></a>
<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#sunsoft_arcade_collection"><img src="../docs/assets/arcade/sunsoft-markham.png" alt="Sunsoft Arcade Collection — Markham aircraft" width="800"></a>

# Sunsoft Arcade Collection

**SUN ELECTRONICS &middot; 1983-1985 &middot; ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.1-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.1-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sunsoft_Arcade_Collection/SunsoftArcadeCollection_Pocket.zip)

[![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder_EXE-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sunsoft_Arcade_Collection/BAZSET_IkkiSunsoft_ROM_Builder.exe)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) &middot; [FPGA Source](source/) &middot; [All BAZSET Cores](../)

[Controls](#play-controls) &middot; [Setup](#pocket-setup) &middot; [Playing tips](#play-tips) &middot; [Hardware](#arcade-board) &middot; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## December 13, 2026 – compatibility expansion
Seven selectable games: Ikki, Markham, Strength & Skill, BanBam, Farmers Rebellion (farmer.zip), The Guiness (guiness.zip), Pettan Pyuu (pettanp.zip). Owner reported all additional games worked. Pettan Pyuu protection is provisional HLE; incomplete original MCU dump. One updated native Windows graphical builder.

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#sunsoft_arcade_collection) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.1 (P004) · Horizontal 240 x 224**

Owner-tested; seven titles; Dock/multiplayer not independently verified.

**One-credit challenge**

In Markham, alternate between ground and air targets for a full wave. Switch to Ikki and try collecting coins without getting boxed in.

## Welcome to Sunsoft Arcade Collection!

Seven early Sun Electronics arcade titles, selectable in one Pocket Arcade Multi core. BAZSET adapted Meathax's authorized MiSTer Ikki core and independently implemented the additional board functions for Markham, Strength & Skill and BanBam. P004 was tested on real Pocket hardware by BAZSET and reported working.

## Supported games

| Game | MAME input | Year | Original display |
| --- | --- | --- | --- |
| Ikki | ikki.zip | 1985 | Horizontal |
| Markham | markham.zip | 1983 | Horizontal |
| Strength & Skill | strnskil.zip | 1984 | Horizontal |
| BanBam | banbam.zip | 1984 | Horizontal |
| Farmers Rebellion | farmer.zip | — | Horizontal |
| The Guiness | guiness.zip | — | Horizontal |
| Pettan Pyuu | pettanp.zip | — | Horizontal |

[Compatibility dashboard](../docs/COMPATIBILITY.md) &middot; [What's new](../docs/WHATS_NEW.md) &middot; [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>
## Screenshots and arcade artwork

[View the colour marquee](../docs/assets/arcade/sunsoft-markham.png) · [Pocket preview](../docs/assets/marquees/ikkisunsoft.png) · [Original Markham artwork](https://flyers.arcade-museum.com/videogame-flyers/5/markham-05474-01.jpg)

<table><tr><td align="center"><img src="../docs/assets/sunsoft_arcade_collection/ikki.png" width="240" alt="Ikki"><br>Ikki</td><td align="center"><img src="../docs/assets/sunsoft_arcade_collection/markham.png" width="240" alt="Markham"><br>Markham</td></tr><tr><td align="center"><img src="../docs/assets/sunsoft_arcade_collection/strnskil.png" width="240" alt="Strength & Skill"><br>Strength & Skill</td><td align="center"><img src="../docs/assets/sunsoft_arcade_collection/banbam.png" width="240" alt="BanBam"><br>BanBam</td></tr></table>

FPGA simulation captures using original arcade data, not photographs of Pocket hardware. Original title artwork and trademarks belong to their respective rights holders.

<a name="guide-history"></a>

## Did you know?

- These seven titles share related early Sun Electronics arcade architecture.
- Ikki dates to 1985; Markham dates to 1983.
- All seven are selectable without separate core installations.

Sources: [MAME Markham-family driver](https://github.com/mamedev/mame/blob/mame0289/src/mame/sunelectronics/markham.cpp) and [Ikki driver](https://github.com/mamedev/mame/blob/mame0289/src/mame/sunelectronics/ikki.cpp).

<a name="play-tips"></a>
<a name="guide-tips"></a>

## Playing tips

- **Ikki** — Keep moving as you collect coins. Leave a gap between enemies so you can turn back for an item.
- **Markham** — Try A and B early in the first stage. Use one attack for airborne targets and the other for ground positions.
- **Strength & Skill** — Watch the event prompts. Practise the timing of each action before trying to beat your score.
- **BanBam** — Leave yourself an escape route before moving into a narrow passage. A is the only action button you need.

<a name="arcade-board"></a>
<a name="guide-board"></a>

## Original arcade hardware

| | Details |
| --- | --- |
| CPUs | Two Z80 at 4 MHz |
| Audio | Two SN76489-family PSGs |
| Display | 240 x 224, 4:3 |

## Game information

| | Details |
| --- | --- |
| Arcade games | 7 games |
| Arcade years | 1983–1985 |
| Arcade company | Sun Electronics |
| Genres | Action, shooting and sports |
| Pocket port | BAZSET for Analogue Pocket |
| Pocket category | Arcade Multi |
| Release | 1.0.1 (P004) |
| Status | Owner-tested working |

<a name="play-controls"></a>
<a name="guide-buttons"></a>

## Pocket controls

<img src="../docs/assets/controls-sunsoft_arcade_collection.svg" alt="Sunsoft Arcade Collection Pocket controls" width="850">

| Button | Action |
| --- | --- |
| D-pad | Move |
| A | Action 1 |
| B | Action 2 (Markham and Strength & Skill) |
| Select | Insert coin |
| Start | Start 1P |
| L | Start 2P |
| R | Mappable pause |
| X | Service |

Dock and multiplayer have not been separately qualified.

<a name="pocket-setup"></a>
<a name="guide-install"></a>

## ROM Builder and installation

[Quick start](START_HERE.txt) · [Release checksums](RELEASE_SHA256.json) · [Pocket artwork guide](../docs/ROM_BUILDER_GUIDE.md#pocket-menu-artwork)

**Already installed?** Copy only `Platforms/_images/ikkisunsoft.bin` from the ZIP to the same location on your SD card to update the menu picture. Your existing ROMs and saves can stay in place.

1. [Download the ROM-free Pocket ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sunsoft_Arcade_Collection/SunsoftArcadeCollection_Pocket.zip).
2. Copy Cores, Platforms and Assets to the Pocket SD root.
3. Run the included [native Windows BAZSET GUI ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sunsoft_Arcade_Collection/BAZSET_IkkiSunsoft_ROM_Builder.exe), select your own lawful MAME archives and the SD root.
4. The builder creates `Assets/ikkisunsoft/common/<set>.rom` (176,648 bytes each).
   For split sets, keep farmer.zip with ikki.zip, guiness.zip with strnskil.zip, and pettanp.zip with banbam.zip if shared chips are missing. Complete/merged sets are accepted when all required chips are present.
5. Launch Arcade Multi > Sunsoft Arcade Collection and choose one of the seven games.

No game ROMs included. [Beginner ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md).

<a name="guide-source"></a>

## Developer information and credits

[FPGA source](source/) | [Build instructions](BUILD.md) | [Checksums and verification](RELEASE_SHA256.json) | [Source provenance](source/docs/SOURCE_PROVENANCE.md) | [Licenses and notices](NOTICE.txt)

Original Ikki FPGA design: Andrea Bogazzi (Meathax), used with permission. Pocket adaptation and independent additional board logic: BAZSET. Thanks to Jose Tejada (Jotego), T80 contributors, MAME contributors and Analogue's APF framework contributors. Original component terms are preserved.

P004 simulation qualification: 560 native frames, 150 hot-reload frames, six bridge transfers with no overruns. All 76 timing slacks positive; minimum +0.125 ns. BanBam uses original-board-compatible high-level protection behavior, not execution of the original MCU; its random nibble behavior is approximate. No physical PCB parity is asserted.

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
