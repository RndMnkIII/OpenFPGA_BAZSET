<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#namcosystem1"><img src="../docs/assets/arcade/namcosystem1/marquee-color.jpg" alt="Namco System 1 Multicore marquee" width="800"></a>

# Namco System 1 Multicore

**Namco System 1 and System 86 · ANALOGUE POCKET · Arcade Multi**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![CORE](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NamcoSystem1/NamcoSystem1_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NamcoSystem1/BAZSET_NamcoSystem1_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipes](mra/README.md) · [Source](source/) · [All BAZSET cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Games](#arcade-board)

</div>

---

## Welcome

Rolling Thunder, Splatterhouse, Galaga '88, Pac-Mania, Dragon Spirit and more: Namco System 1 and System 86 in one Arcade Multi core. Owner-tested on Analogue Pocket. 51 selectable sets. Pick another game from the core settings menu with **Arcade Game**. Vertical games are shown upright at the correct shape.

## Did you know?

- Rolling Thunder (1986) runs on Namco's System 86 board; the System 1 board followed in 1987.
- System 1 uses three Motorola 6809 processors, a microcontroller and Yamaha YM2151 sound.
- Galaga '88, Pac-Mania, Dragon Spirit and Splatterhouse are all System 1 games.

<a name="play-controls"></a>

## Pocket controls

| Pocket | Game action |
|---|---|
| D-pad | Move (left/right also turns dial games) |
| A / B / X / Y / L | Buttons 1 / 2 / 3 / 4 / 5 |
| Select | Coin |
| Start | Player 1 start |
| R | Player 2 start |

<a name="pocket-setup"></a>

## Installation

1. Download the [ROM-free ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NamcoSystem1/NamcoSystem1_Pocket.zip) and extract it to the root of your Pocket SD card.
2. Run `BAZSET_NamcoSystem1_ROM_Builder.exe`, choose a game version and your own MAME ZIP or folder.
3. Choose the SD card root and build. Files go to `Assets/namcos1/common/`.
4. Open openFPGA > Arcade Multi > Namco System 1 Multicore.

No game ROMs are included.

## Testing and known limits

Owner-tested; timing passes (+0.650 ns worst setup slack); not every set individually verified; no pause; high scores are not saved; games use their default DIP settings; Dock and player 2 not verified. See the [verification notes](verification/README.md).

<a name="arcade-board"></a>

## Supported games and ROMs

Split sets also need their parent archive.

| Game | MAME archives | Pocket output |
|---|---|---|
| Bakutotsu Kijuutei | bakutotu.zip | bakutotu.rom |
| Blast Off | blastoff.zip | blastoff.rom |
| Blazer | blazer.zip | blazer.rom |
| Boxy Boy (SB) | boxyboya.zip, boxyboy.zip | boxyboya.rom |
| Boxy Boy | boxyboy.zip | boxyboy.rom |
| Chou Zetsurinjin Berabowman (Japan, Rev B) | berabohmb.zip, berabohm.zip | berabohmb.rom |
| Chou Zetsurinjin Berabowman | berabohm.zip | berabohm.rom |
| Dangerous Seed | dangseed.zip | dangseed.rom |
| Dragon Spirit (DS2) | dspirit2.zip, dspirit.zip | dspirit2.rom |
| Dragon Spirit (Old Version (DS1)) | dspirit1.zip, dspirit.zip | dspirit1.rom |
| Dragon Spirit | dspirit.zip | dspirit.rom |
| Face Off | faceoff.zip | faceoff.rom |
| Galaga '88 (02-03-88) | galaga88a.zip, galaga88.zip | galaga88a.rom |
| Galaga '88 (Japan) | galaga88j.zip, galaga88.zip | galaga88j.rom |
| Galaga '88 | galaga88.zip | galaga88.rom |
| Genpei ToumaDen | genpeitd.zip | genpeitd.rom |
| Hopping Mappy | hopmappy.zip | hopmappy.rom |
| Marchen Maze (Japan, Hack) | mmaze2.zip, mmaze.zip | mmaze2.rom |
| Marchen Maze | mmaze.zip | mmaze.rom |
| Pac-Mania (111187 Sound Program) | pacmaniao.zip, pacmania.zip | pacmaniao.rom |
| Pac-Mania (Japan) | pacmaniaj.zip, pacmania.zip | pacmaniaj.rom |
| Pac-Mania | pacmania.zip | pacmania.rom |
| Pistol Daimyo No Bouken | pistoldm.zip | pistoldm.rom |
| Pro Tennis World Court | wldcourt.zip | wldcourt.rom |
| Pro Yakyuu World Stadium '89 (Japan) | ws89.zip, ws.zip | ws89.rom |
| Pro Yakyuu World Stadium '90 (Japan) | ws90.zip, ws.zip | ws90.rom |
| Pro Yakyuu World Stadium | ws.zip | ws.rom |
| Puzzle Club | puzlclub.zip | puzlclub.rom |
| Quester Special Edition (Japan) | questers.zip, quester.zip | questers.rom |
| Quester | quester.zip | quester.rom |
| Rolling Thunder (Oldest) | rthunder0.zip, rthunder.zip | rthunder0.rom |
| Rolling Thunder (Rev 1) | rthunder1.zip, rthunder.zip | rthunder1.rom |
| Rolling Thunder (Rev 2) | rthunder2.zip, rthunder.zip | rthunder2.rom |
| Rolling Thunder (Rev 3, Hack) | rthundera.zip, rthunder.zip | rthundera.rom |
| Rolling Thunder | rthunder.zip | rthunder.rom |
| Rompers (Japan, Old Version) | romperso.zip, rompers.zip | romperso.rom |
| Rompers | rompers.zip | rompers.rom |
| Shadowland | shadowld.zip | shadowld.rom |
| Sky Kid Deluxe (Set 2) | skykiddxo.zip, skykiddx.zip | skykiddxo.rom |
| Sky Kid Deluxe | skykiddx.zip | skykiddx.rom |
| Souko Ban Deluxe (Japan, SB1) | soukobdx.zip, boxyboy.zip | soukobdx.rom |
| Splatterhouse (Japan, SH1) | splatterj.zip, splatter.zip | splatterj.rom |
| Splatterhouse (World, Old Version (SH2)) | splatter2.zip, splatter.zip | splatter2.rom |
| Splatterhouse | splatter.zip | splatter.rom |
| Tank Force (Japan) | tankfrcej.zip, tankfrce.zip | tankfrcej.rom |
| Tank Force (US, 4 Players) | tankfrce4.zip, tankfrce.zip | tankfrce4.rom |
| Tank Force | tankfrce.zip | tankfrce.rom |
| The Return Of Ishtar | roishtar.zip | roishtar.rom |
| Wonder Momo | wndrmomo.zip | wndrmomo.rom |
| Youkai Douchuuki (Japan, New Version (YD2, Rev B)) | youkaidk2.zip, shadowld.zip | youkaidk2.rom |
| Youkai Douchuuki (Japan, Old Version (YD1)) | youkaidk1.zip, shadowld.zip | youkaidk1.rom |

## Credits

- NamcoSystem1 arcade core: **Rodimus** ([Arcade-NamcoSystem1_MiSTer](https://github.com/RodimusFVC/Arcade-NamcoSystem1_MiSTer)). Released on Pocket with his permission.
- Analogue Pocket port and Windows ROM Builder: BAZSET.
- Chip models include work based on MAME; see [NOTICE](NOTICE.txt) and the source headers.

The games and their artwork belong to their respective owners. This project is not affiliated with or endorsed by them.

[Build instructions](BUILD.md) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

<div align="center">

## Follow BAZSET

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset), catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK).

**Happy Gaming!**

</div>
