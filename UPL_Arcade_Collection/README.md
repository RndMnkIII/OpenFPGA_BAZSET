<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> &nbsp; **OPENFPGA COLLECTION**

<img src="../docs/assets/arcade/upl-arcade-collection-final.webp" width="800" alt="UPL Arcade Collection">

# UPL Arcade Collection

**UPL • 1987–1989 • ANALOGUE POCKET**

![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![Games](https://img.shields.io/badge/SETS-16-395f9f?style=for-the-badge)

**Released - 1.0.0 (P010) - Owner-tested on Analogue Pocket.**

[Download the ROM-free core ZIP](UPL_Arcade_Collection_Pocket.zip) | [Windows ROM Builder](BAZSET_UPL_ROM_Builder.exe)

[Arcade website](https://bazset.github.io/OpenFPGA_BAZSET/#upl_arcade_collection) · [All cores](../) · [Follow BAZSET](https://www.patreon.com/c/bazset)

[Games](#games) · [Controls](#play-controls) · [Availability](#pocket-setup) · [Development](#development) · [Arcade history](#arcade-board)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## Games

Five UPL arcade families and 16 selectable sets in a single Arcade Multi core: colorful platforming, multidirectional combat, mechanical worlds and vertical shooting.

| Game | Year | MAME parent ZIP | Display | Genre |
| --- | --- | --- | --- | --- |
| **Ninja-Kid II** | 1987 | `ninjakd2.zip` | Horizontal | Action platformer |
| **Mutant Night** | 1987 | `mnight.zip` | Horizontal | Action platformer |
| **Ark Area** | 1988 | `arkarea.zip` | Horizontal | Multidirectional shooter |
| **Atomic Robo-Kid** | 1988 | `robokid.zip` | Horizontal | Scrolling shooter |
| **Omega Fighter** | 1989 | `omegaf.zip` | Vertical | Vertical shooter |

All 16 sets are selectable. The additional sets have passed local ROM conversion and simulation. The owner confirmed the P010 build works on Pocket.

| Selectable set | MAME ZIP |
| --- | --- |
| Ark Area | `arkarea.zip` |
| Atomic Robo-Kid (Japan Type-2 Set 1) | `robokidj.zip` |
| Atomic Robo-Kid (Japan Type-2 Set 2) | `robokidj2.zip` |
| Atomic Robo-Kid (Japan) | `robokidj3.zip` |
| Atomic Robo-Kid | `robokid.zip` |
| JT 104 | `jt104.zip` |
| Mutant Night (Japan) | `mnightj.zip` |
| Mutant Night | `mnight.zip` |
| Ninja Kid II | `ninjakd2.zip` |
| Ninja-Kid II (Set 2) | `ninjakd2a.zip` |
| Ninja-Kid II (Set 3) | `ninjakd2b.zip` |
| Ninja-Kid II (Set 4) | `ninjakd2c.zip` |
| Omega Fighter (Set 2) | `omegafa.zip` |
| Omega Fighter Special | `omegafs.zip` |
| Omega Fighter | `omegaf.zip` |
| Rad Action | `rdaction.zip` |

### Ninja-Kid II (1987)

<img src="../docs/assets/references/upl_arcade_collection/ninja-kid-ii-historical-gameplay-reference-e3b7fb93.webp" alt="Ninja-Kid II historical gameplay reference" width="480">

Leap between ledges, use wall rebounds and tackle the monsters in every arena. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=ninjakd2).

*Reference imagery: Nintendo / HAMSTER; not a Pocket capture.*

### Mutant Night (1987)

<img src="../docs/assets/references/upl_arcade_collection/mutant-night-historical-gameplay-reference-a72f8eee.webp" alt="Mutant Night historical gameplay reference" width="480">

Guide the unusual one-eyed hero through surreal alien stages and use power-ups to overcome enemies. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=mnight).

*Reference imagery: Nintendo / HAMSTER; not a Pocket capture.*

### Ark Area (1988)

<img src="../docs/assets/references/upl_arcade_collection/ark-area-historical-gameplay-reference-df753e2c.webp" alt="Ark Area historical gameplay reference" width="480">

Survive waves of enemies across arena-like science-fiction battlefields. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=arkarea).

*Reference imagery: Nintendo / HAMSTER; not a Pocket capture.*

### Atomic Robo-Kid (1988)

<img src="../docs/assets/references/upl_arcade_collection/atomic-robo-kid-historical-gameplay-reference-b87ac232.webp" alt="Atomic Robo-Kid MAME arcade reference" width="480">

Fly through branching mechanical worlds, collect weapons and take on enormous bosses. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=robokid).

*Reference imagery: The King of Grabs; not a Pocket capture.*

### Omega Fighter (1989)

<img src="../docs/assets/references/upl_arcade_collection/omega-fighter-historical-gameplay-reference-f63cf204.webp" alt="Omega Fighter historical gameplay reference" width="480">

Risk point-blank attacks against giant enemy craft for higher scores. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=omegaf).

*Reference imagery: PlayStation / HAMSTER; not a Pocket capture.*

## Play controls

| Pocket control | Function |
| --- | --- |
| D-pad | Move |
| A | Action 1 (game-specific) |
| B | Action 2 (game-specific) |
| Select | Coin |
| Start | Player 1 start |
| R | Player 2 start / bypass the Atomic Robo-Kid setup screen |

Omega Fighter uses vertical orientation; other families use horizontal. Dock and full alternate-player behavior have not been separately qualified.

## Pocket setup

1. Download [the ROM-free ZIP](UPL_Arcade_Collection_Pocket.zip). Extract and merge the Cores, Assets and Platforms folders into the SD root.
2. Run [BAZSET UPL ROM Builder](BAZSET_UPL_ROM_Builder.exe) on Windows. Select the folder containing your own MAME 0.289 ZIPs (merged or split, with the parent ZIP available when needed).
3. Select the output folder `Assets/uplarcade/bazset.UPLArcade/roms/` on your SD card, then click **Build all available games**. Each prepared file is 2,260,996 bytes. The builder verifies CRC and SHA-1 before packing.
4. Insert the SD card, open openFPGA > Arcade Multi > UPL Arcade Collection, and select the desired set.

No game ROMs are included. See the [illustrated ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md).

## Release and development

- P010: owner confirmed the private build works on Pocket on December 13, 2026.
- All 16 sets passed ROM loading and board simulation; 53/53 qualification checks passed, including repeated game switching and 42 graphics cases.
- Atomic Robo-Kid CPU memory wait opportunities decreased from 23.45% to 2.94% in the measured 1,350-frame replay (87.5% fewer waits), with zero missed sprite deadlines in the final run. Arcade CPU clock rates are unchanged; this is not an overclock or a promise of zero original-board slowdown.
- Quartus fit: 15,757/18,480 ALMs, 303/308 RAM blocks; all reported timing checks passed, minimum slack +0.086 ns.
- [Known issues and testing limits](KNOWN_ISSUES.md) | [Source and build instructions](source/README.md) | [Credits and licenses](CREDITS.txt).

## Arcade board

The games share a related UPL hardware family with framebuffer-based video. Atomic Robo-Kid and Omega Fighter extend the original platform with more elaborate scrolling and shooter gameplay. The collection uses the friendlier family name rather than the engineering label “UPL Framebuffer.”

[Atomic Robo-Kid historical flyer](https://flyers.arcade-museum.com/videogames/show/5085) · [MAME UPL hardware reference](https://github.com/mamedev/mame/blob/master/src/mame/upl/ninjakd2.cpp)

Marquee artwork supplied and approved by BAZSET, featuring Atomic Robo-Kid.

Artwork and game images belong to their respective rights holders; reference screenshots are not BAZSET Pocket captures.

**Happy Gaming!**
