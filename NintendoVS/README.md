<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#nintendovs"><img src="../docs/assets/arcade/nintendovs/marquee-color.jpg" alt="Nintendo VS. System marquee" width="800"></a>

# Nintendo VS. System

**Nintendo VS. arcade board · ANALOGUE POCKET · Arcade Multi**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![CORE](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NintendoVS/NintendoVS_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NintendoVS/BAZSET_NintendoVS_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipes](mra/README.md) · [Source](source/) · [All BAZSET cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Games](#arcade-board)

</div>

---

## Welcome

Vs. Super Mario Bros., Vs. Duck Hunt, Vs. Excitebike, Vs. Castlevania, Vs. Dr. Mario and more Nintendo VS. System arcade games in one Arcade Multi core. Owner-tested on Analogue Pocket. 28 games. Choose one from the list when the core starts.

<a name="play-controls"></a>

## Pocket controls

| Pocket | Game action |
|---|---|
| D-pad | Move (light-gun games: aim the cursor) |
| A / B | Arcade buttons (A fires in light-gun games) |
| Select | Coin |
| Start | Start |
| R | Start 2P |

<a name="pocket-setup"></a>

## Installation

1. Download the [ROM-free ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NintendoVS/NintendoVS_Pocket.zip) and extract it to the root of your Pocket SD card.
2. Run `BAZSET_NintendoVS_ROM_Builder.exe`, choose a game version and your own MAME ZIP or folder.
3. Choose the SD card root and build. Files go to `Assets/nintendovs/common/`.
4. Open openFPGA > Arcade Multi > Nintendo VS. System Multicore.

No game ROMs are included.

## Testing and known limits

Owner-tested; timing passes (+1.062 ns worst setup slack); not every set individually verified; no save file, so high scores are not kept; no DIP switch menu; Dock and player 2 not verified; two-screen sets and Vs. Platoon are not supported. See the [verification notes](verification/README.md).

<a name="arcade-board"></a>

## Supported games and ROMs

Split sets also need their parent archive.

| Game | MAME archives | Pocket output |
|---|---|---|
| Vs Atari RBI Baseball | rbibb.zip | rbibb.rom |
| Vs Battle City | btlecity.zip | btlecity.rom |
| Vs Castlevania | cstlevna.zip | cstlevna.rom |
| Vs Clu Clu Land | cluclu.zip | cluclu.rom |
| Vs Dr Mario | drmario.zip | drmario.rom |
| Vs Duck Hunt | duckhunt.zip | duckhunt.rom |
| Vs Excitebike | excitebk.zip | excitebk.rom |
| Vs Freedom Force | vsfdf.zip | vsfdf.rom |
| Vs Gradius | vsgradus.zip | vsgradus.rom |
| Vs Gumshoe | vsgshoe.zip | vsgshoe.rom |
| Vs Hogans Alley | hogalley.zip | hogalley.rom |
| Vs Ice Climber | iceclimb.zip | iceclimb.rom |
| Vs Mach Rider | nvs_machrider.zip | nvs_machrider.rom |
| Vs Mighty Bomb Jack | nvs_mightybj.zip | nvs_mightybj.rom |
| Vs Ninja Jajamaru Kun | jajamaru.zip | jajamaru.rom |
| Vs Pinball | vspinbal.zip | vspinbal.rom |
| Vs Raid On Bungeling Bay | bnglngby.zip | bnglngby.rom |
| Vs Slalom | vsslalom.zip | vsslalom.rom |
| Vs Soccer | vssoccer.zip | vssoccer.rom |
| Vs Star Luster | starlstr.zip | starlstr.rom |
| Vs Stroke and Match Golf | smgolf.zip | smgolf.rom |
| Vs Super Mario Bros | suprmrio.zip | suprmrio.rom |
| Vs Super SkyKid | vsskykid.zip | vsskykid.rom |
| Vs Super Xevious | supxevs.zip | supxevs.rom |
| Vs TKO Boxing | tkoboxng.zip | tkoboxng.rom |
| Vs Tetris | vstetris.zip | vstetris.rom |
| Vs The Goonies | goonies.zip | goonies.rom |
| Vs Top Gun | topgun.zip | topgun.rom |

## Credits

- Nintendo VS. System arcade core: **RodimusFVC** ([Arcade-NintendoVS_MiSTer](https://github.com/RodimusFVC/Arcade-NintendoVS_MiSTer)). Released on Pocket with permission.
- Analogue Pocket port and Windows ROM Builder: BAZSET.
- Chip cores and their upstream authors (T65, T80 and others): see [NOTICE](NOTICE.txt).

The games and their artwork belong to their respective owners. This project is not affiliated with or endorsed by them.

[Build instructions](BUILD.md) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

<div align="center">

## Follow BAZSET

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset), catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK).

**Happy Gaming!**

</div>
