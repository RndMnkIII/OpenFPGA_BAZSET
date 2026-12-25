<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#iremm72"><img src="../docs/assets/arcade/irem_m72/marquee-color.jpg" alt="Irem M72 marquee" width="800"></a>

# Irem M72

**Irem M72 family · ANALOGUE POCKET · Arcade Multi**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![CORE](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/IremM72/IremM72_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/IremM72/BAZSET_IremM72_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipes](mra/README.md) · [Source](source/) · [All BAZSET cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Games](#arcade-board)

</div>

---

## Welcome

R-Type, R-Type II, Image Fight, Ninja Spirit, Hammerin' Harry and more of Irem M72, M81, M82, M84 and M85 in one Arcade Multi core. Owner-tested on Analogue Pocket. 14 games, 49 selectable sets. Pick another game from the core settings menu with **Arcade Game**. Vertical games keep their shape.

<a name="play-controls"></a>

## Pocket controls

| Pocket | Game action |
|---|---|
| D-pad | Move (Pound for Pound: trackball) |
| A | Fire |
| B / X / Y | Buttons 2 / 3 / 4 |
| Select | Coin |
| Start | Player 1 start |
| L | Player 2 start |
| R | Pause |

<a name="pocket-setup"></a>

## Installation

1. Download the [ROM-free ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/IremM72/IremM72_Pocket.zip) and extract it to the root of your Pocket SD card.
2. Run `BAZSET_IremM72_ROM_Builder.exe`, choose a game version and your own MAME ZIP or folder.
3. Choose the SD card root and build. Files go to `Assets/irem_m72/common/`.
4. Open openFPGA > Arcade Multi > Irem M72 Multicore.

No game ROMs are included.

## Testing and known limits

Owner-tested; timing passes (+1.493 ns worst setup slack); not every set individually verified; high scores are not saved; no DIP switch menu; Dock and player 2 not verified. See the [verification notes](verification/README.md).

<a name="arcade-board"></a>

## Supported games and ROMs

Split sets also need their parent archive.

| Game | MAME archives | Pocket output |
|---|---|---|
| R-Type | rtype.zip | rtype.rom |
| Air Duel | airduel.zip | airduel.rom |
| Air Duel (Japan, M72 Hardware) | airdueljm72.zip, airduel.zip | airdueljm72.rom |
| Air Duel (US Location Test, M82 Hardware) | airduelu.zip, airduel.zip | airduelu.rom |
| Air Duel (World, M72 Hardware) | airduelm72.zip, airduel.zip | airduelm72.rom |
| Armed Police Unit Gallop (Japan, M72 Hardware) | gallopm72.zip, cosmccop.zip | gallopm72.rom |
| Armed Police Unit Gallop (Japan, M84 Hardware) | gallop.zip, cosmccop.zip | gallop.rom |
| Battle Chopper | bchopper.zip | bchopper.rom |
| Cosmic Cop | cosmccop.zip | cosmccop.rom |
| Daiku No Gensan (Japan, M72 Hardware) | dkgensanm72.zip, hharry.zip | dkgensanm72.rom |
| Daiku No Gensan (Japan, M82 Hardware) | dkgensanm82.zip, hharry.zip | dkgensanm82.rom |
| Daiku No Gensan (Japan, M84 Hardware, Set 1) | dkgensan.zip, hharry.zip | dkgensan.rom |
| Daiku No Gensan (Japan, M84 Hardware, Set 2) | dkgensana.zip, hharry.zip | dkgensana.rom |
| Dragon Breed | dbreed.zip | dbreed.rom |
| Dragon Breed (Japan, M72 Hardware) | dbreedjm72.zip, dbreed.zip | dbreedjm72.rom |
| Dragon Breed (World, M72 Hardware) | dbreedm72.zip, dbreed.zip | dbreedm72.rom |
| Hammerin' Harry | hharry.zip | hharry.rom |
| Hammerin' Harry (Playmark Bootleg) | hharryb2.zip, hharry.zip | hharryb2.rom |
| Hammerin' Harry (US, M84 Hardware) | hharryu.zip, hharry.zip | hharryu.rom |
| Hammerin' Harry (World, M84 Hardware Bootleg) | hharryb.zip, hharry.zip | hharryb.rom |
| Image Fight | imgfight.zip | imgfight.rom |
| Image Fight (Japan) | imgfightj.zip, imgfight.zip | imgfightj.rom |
| Image Fight (Japan, Bootleg) | imgfightjb.zip, imgfight.zip | imgfightjb.rom |
| Ken-Go (Japan) | kengoj.zip, ltswords.zip | kengoj.rom |
| Ken-Go (World) | kengo.zip, ltswords.zip | kengo.rom |
| Legend Of Hero Tonma | loht.zip | loht.rom |
| Legend Of Hero Tonma (Japan) | lohtj.zip, loht.zip | lohtj.rom |
| Legend Of Hero Tonma (Japan, Bootleg With I8751) | lohtb2.zip, loht.zip | lohtb2.rom |
| Legend Of Hero Tonma (World, Bootleg With I8751) | lohtb3.zip, loht.zip | lohtb3.rom |
| Lightning Swords | ltswords.zip | ltswords.rom |
| Major Title | majtitle.zip | majtitle.rom |
| Major Title (Japan) | majtitlej.zip, majtitle.zip | majtitlej.rom |
| Mr. HELI No Daibouken (Japan) | mrheli.zip, bchopper.zip | mrheli.rom |
| Ninja Spirit | nspirit.zip | nspirit.rom |
| Pound For Pound | poundfor.zip | poundfor.rom |
| Pound For Pound (Japan) | poundforj.zip, poundfor.zip | poundforj.rom |
| Pound For Pound (US) | poundforu.zip, poundfor.zip | poundforu.rom |
| R-Type (Japan Prototype) | rtypejp.zip, rtype.zip | rtypejp.rom |
| R-Type (Japan) | rtypej.zip, rtype.zip | rtypej.rom |
| R-Type (Japan, Bootleg M82 Conversion) | rtypem82b.zip, rtype.zip | rtypem82b.rom |
| R-Type (US) | rtypeu.zip, rtype.zip | rtypeu.rom |
| R-Type (World Bootleg) | rtypeb.zip, rtype.zip | rtypeb.rom |
| R-Type II | rtype2.zip | rtype2.rom |
| R-Type II (Japan) | rtype2j.zip, rtype2.zip | rtype2j.rom |
| R-Type II (Japan, Bootleg M82 Conversion) | rtype2m82b.zip, rtype2.zip | rtype2m82b.rom |
| R-Type II (Japan, Revision C) | rtype2jc.zip, rtype2.zip | rtype2jc.rom |
| Saigo No Nindou (Japan) | nspiritj.zip, nspirit.zip | nspiritj.rom |
| X Multiply | xmultipl.zip | xmultipl.rom |
| X Multiply (Japan, M72 Hardware) | xmultiplm72.zip, xmultipl.zip | xmultiplm72.rom |

## Credits

- Irem M72 arcade core: **RodimusFVC** ([Arcade-IremM72_MiSTer](https://github.com/RodimusFVC/Arcade-IremM72_MiSTer)). Released on Pocket with permission.
- Analogue Pocket port and Windows ROM Builder: BAZSET.
- Chip cores and their upstream authors (MAME / ymfm, T80): see [NOTICE](NOTICE.txt).

The games and their artwork belong to their respective owners. This project is not affiliated with or endorsed by them.

[Build instructions](BUILD.md) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

<div align="center">

## Follow BAZSET

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset), catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK).

**Happy Gaming!**

</div>
