<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#technos6809"><img src="../docs/assets/arcade/technos6809/marquee-color.jpg" alt="Technos 6809 marquee" width="800"></a>

# Technos 6809

**Technos Japan hardware and relatives · ANALOGUE POCKET · Arcade Multi**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![CORE](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Technos6809/Technos6809_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Technos6809/BAZSET_Technos6809_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipes](mra/README.md) · [Source](source/) · [All BAZSET cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Games](#arcade-board)

</div>

---

## Welcome

Double Dragon, Double Dragon II, China Gate, Xain'd Sleena, Battle Lane and more in one Arcade Multi core. Owner-tested on Analogue Pocket. 36 selectable sets. Pick another game from the core settings menu with **Arcade Game**.

<a name="play-controls"></a>

## Pocket controls

| Pocket | Game action |
|---|---|
| D-pad | Move |
| A / B / X | Buttons 1 / 2 / 3 |
| Select | Coin |
| Start | Player 1 start |
| R | Player 2 start |

<a name="pocket-setup"></a>

## Installation

1. Download the [ROM-free ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Technos6809/Technos6809_Pocket.zip) and extract it to the root of your Pocket SD card.
2. Run `BAZSET_Technos6809_ROM_Builder.exe`, choose a game version and your own MAME ZIP or folder.
3. Choose the SD card root and build. Files go to `Assets/technos6809/common/`.
4. Open openFPGA > Arcade Multi > Technos 6809.

No game ROMs are included.

## Testing and known limits

Owner-tested; timing passes (+0.319 ns worst setup slack); not every set individually verified; no pause; high scores are not saved; DIP switches are raw bit flips; Dock and player 2 not verified. See the [verification notes](verification/README.md).

<a name="arcade-board"></a>

## Supported games and ROMs

Split sets also need their parent archive.

| Game | MAME archives | Pocket output |
|---|---|---|
| Double Dragon | ddragon.zip | ddragon.rom |
| Battle Lane! Vol. 5 | battlane.zip | battlane.rom |
| Battle Lane! Vol. 5 (Set 2) | battlane2.zip, battlane.zip | battlane2.rom |
| Battle Lane! Vol. 5 (Set 3) | battlane3.zip, battlane.zip | battlane3.rom |
| China Gate | chinagat.zip | chinagat.rom |
| Dangerous Dungeons | ddungeon.zip | ddungeon.rom |
| Dangerous Dungeons (Set 2) | ddungeone.zip, ddungeon.zip | ddungeone.rom |
| Dark Tower | darktowr.zip | darktowr.rom |
| Double Dragon (Bootleg With HD6309) | ddragonbl.zip, ddragon.zip | ddragonbl.rom |
| Double Dragon (Bootleg With MC6803) | ddragonbla.zip, ddragon.zip | ddragonbla.rom |
| Double Dragon (Bootleg) | ddragonbl2.zip, ddragon.zip | ddragonbl2.rom |
| Double Dragon (Japan Set 1) | ddragonj.zip, ddragon.zip | ddragonj.rom |
| Double Dragon (Japan Set 2) | ddragonja.zip, ddragon.zip | ddragonja.rom |
| Double Dragon (US Set 1) | ddragonu.zip, ddragon.zip | ddragonu.rom |
| Double Dragon (US Set 2) | ddragonua.zip, ddragon.zip | ddragonua.rom |
| Double Dragon (US Set 3) | ddragonub.zip, ddragon.zip | ddragonub.rom |
| Double Dragon (World Set 2) | ddragona.zip, ddragon.zip | ddragona.rom |
| Double Dragon II- The Revenge | ddragon2.zip | ddragon2.rom |
| Double Dragon II- The Revenge (Japan) | ddragon2j.zip, ddragon2.zip | ddragon2j.rom |
| Double Dragon II- The Revenge (US) | ddragon2u.zip, ddragon2.zip | ddragon2u.rom |
| Double Dragon II- The Revenge (US, Bootleg) | ddragon2bl.zip, ddragon2.zip | ddragon2bl.rom |
| Sai Yu Gou Ma Roku (Japan Bootleg 1) | saiyugoub1.zip, chinagat.zip | saiyugoub1.rom |
| Sai Yu Gou Ma Roku (Japan Bootleg 2) | saiyugoub2.zip, chinagat.zip | saiyugoub2.rom |
| Sai Yu Gou Ma Roku (Japan) | saiyugou.zip, chinagat.zip | saiyugou.rom |
| Solar-Warrior (US) | solrwarr.zip, xsleena.zip | solrwarr.rom |
| Super Toffy | stoffy.zip | stoffy.rom |
| Super Toffy (Unico License) | stoffyu.zip, stoffy.zip | stoffyu.rom |
| Thunder Strike | tstrike.zip | tstrike.rom |
| Thunder Strike (Set 2, Older) | tstrikea.zip, tstrike.zip | tstrikea.rom |
| Toffy | toffy.zip | toffy.rom |
| Toffy (Unencrypted) | toffya.zip, toffy.zip | toffya.rom |
| Xain'd Sleena | xsleena.zip | xsleena.rom |
| Xain'd Sleena (Bootleg, Bugfixed) | xsleenaba.zip, xsleena.zip | xsleenaba.rom |
| Xain'd Sleena (Bootleg, Set 1) | xsleenab.zip, xsleena.zip | xsleenab.rom |
| Xain'd Sleena (Bootleg, Set 2) | xsleenabb.zip, xsleena.zip | xsleenabb.rom |
| Xain'd Sleena (Japan) | xsleenaj.zip, xsleena.zip | xsleenaj.rom |

## Credits

- Technos6809 arcade core: **Rodimus** ([Arcade-Technos6809_MiSTer](https://github.com/RodimusFVC/Arcade-Technos6809_MiSTer)). Released on Pocket with his permission.
- Analogue Pocket port and Windows ROM Builder: BAZSET.
- Chip cores and their upstream authors (MAME / ymfm, T80, T48): see [NOTICE](NOTICE.txt).

The games and their artwork belong to their respective owners. This project is not affiliated with or endorsed by them.

[Build instructions](BUILD.md) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

<div align="center">

## Follow BAZSET

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset), catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK).

**Happy Gaming!**

</div>
