<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#toaplan68k"><img src="../docs/assets/arcade/toaplan68k/marquee-color.jpg" alt="Toaplan 68k Multicore marquee" width="800"></a>

# Toaplan 68k Multicore

**Toaplan 68000 and related hardware · ANALOGUE POCKET · Arcade Multi**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![CORE](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Toaplan68K/Toaplan68K_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Toaplan68K/BAZSET_Toaplan68K_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipes](mra/README.md) · [Source](source/) · [All BAZSET cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Games](#arcade-board)

</div>

---

## Welcome

Truxton, Zero Wing, Out Zone, Hellfire, Fire Shark, Twin Cobra, Snow Bros. and more Toaplan 68000-era hardware in one Arcade Multi core. Owner-tested on Analogue Pocket. 74 selectable sets. Pick another game from the core settings menu with **Arcade Game**. Vertical games keep their shape.

<a name="play-controls"></a>

## Pocket controls

| Pocket | Game action |
|---|---|
| D-pad | Move |
| A | Button 1 |
| B / X / Y | Buttons 2 / 3 / 4 |
| Select | Coin |
| Start | Start |
| L | Player 2 start / Bet |
| R | Pause |

<a name="pocket-setup"></a>

## Installation

1. Download the [ROM-free ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Toaplan68K/Toaplan68K_Pocket.zip) and extract it to the root of your Pocket SD card.
2. Run `BAZSET_Toaplan68K_ROM_Builder.exe`, choose a game version and your own MAME ZIP or folder.
3. Choose the SD card root and build. Files go to `Assets/toaplan68k/common/`.
4. Open openFPGA > Arcade Multi > Toaplan 68k Multicore Multicore.

No game ROMs are included.

## Testing and known limits

Owner-tested; timing passes (+0.446 ns worst setup slack); not every set individually verified; high scores are not saved; no DIP switch menu; Dock and player 2 not verified. See the [verification notes](verification/README.md).

<a name="arcade-board"></a>

## Supported games and ROMs

Split sets also need their parent archive.

| Game | MAME archives | Pocket output |
|---|---|---|
| Truxton | truxton.zip | truxton.rom |
| Come Back Toto | toto.zip | toto.rom |
| Cookie & Bibi 2 | cookbib2.zip | cookbib2.rom |
| Cookie & Bibi 2 (English - Korean) | cookbib2c.zip, cookbib2.zip | cookbib2c.rom |
| Cookie & Bibi 2 (English, Set 2) | cookbib2a.zip, cookbib2.zip | cookbib2a.rom |
| Cookie & Bibi 2 (English, Set 3) | cookbib2b.zip, cookbib2.zip | cookbib2b.rom |
| Cookie & Bibi 3 | cookbib3.zip | cookbib3.rom |
| Demon's World | demonwld.zip | demonwld.rom |
| Demon's World (World) - Horror Story (Japan) (Set 2) | demonwld1.zip, demonwld.zip | demonwld1.rom |
| Demon's World (World) - Horror Story (Japan) (Set 3) | demonwld2.zip, demonwld.zip | demonwld2.rom |
| Demon's World (World) - Horror Story (Japan) (Set 4) | demonwld3.zip, demonwld.zip | demonwld3.rom |
| Demon's World (World) - Horror Story (Japan) (Set 5) | demonwld4.zip, demonwld.zip | demonwld4.rom |
| Demon's World (World) - Horror Story (Japan) (Set 6) | demonwld5.zip, demonwld.zip | demonwld5.rom |
| Final Tetris | finalttr.zip | finalttr.rom |
| Fire Shark | fireshrk.zip | fireshrk.rom |
| Fire Shark (Earlier) | fireshrka.zip, fireshrk.zip | fireshrka.rom |
| Fire Shark (Korea, Set 1, Easier) | fireshrkd.zip, fireshrk.zip | fireshrkd.rom |
| Fire Shark (Korea, Set 2, Harder) | fireshrkdh.zip, fireshrk.zip | fireshrkdh.rom |
| Flyin' Shark (Bootleg Of Hishou Zame) | fnshark.zip, fshark.zip | fnshark.rom |
| Flying Shark | fshark.zip | fshark.rom |
| Flying Shark (Bootleg With 8741) | fsharkbt.zip, fshark.zip | fsharkbt.rom |
| Flying Shark (World, Bootleg) | fsharkb.zip, fshark.zip | fsharkb.rom |
| Gulf War II | gulfwar2.zip | gulfwar2.rom |
| Gulf War II (Set 2) | gulfwar2a.zip, gulfwar2.zip | gulfwar2a.rom |
| Hellfire | hellfire.zip | hellfire.rom |
| Hellfire (1P Set) | hellfire1.zip, hellfire.zip | hellfire1.rom |
| Hellfire (1P Set, Older) | hellfire1a.zip, hellfire.zip | hellfire1a.rom |
| Hellfire (2P Set, Older) | hellfire2a.zip, hellfire.zip | hellfire2a.rom |
| Hishou Zame (Japan) | hishouza.zip, fshark.zip | hishouza.rom |
| Hishou Zame (Japan, Bootleg) | hishouzab.zip, fshark.zip | hishouzab.rom |
| Hyper Pacman | hyperpac.zip | hyperpac.rom |
| Hyper Pacman (Bootleg) | hyperpacb.zip, hyperpac.zip | hyperpacb.rom |
| Jiao! Jiao! Jiao! (China) | samesamecn.zip, fireshrk.zip | samesamecn.rom |
| Kyukyoku Tiger (Japan, 2 Player Alternate) | ktigera.zip, twincobr.zip | ktigera.rom |
| Kyukyoku Tiger (Japan, 2 Player Cooperative) | ktiger.zip, twincobr.zip | ktiger.rom |
| Macheonlu | mcheonru.zip | mcheonru.rom |
| New HyperMan | 3in1semi.zip | 3in1semi.rom |
| New HyperMan (3-In-1 With Cookie & Bibi & HyperMan) (Set 2) | 3in1semia.zip, 3in1semi.zip | 3in1semia.rom |
| Out Zone | outzone.zip | outzone.rom |
| Out Zone (Harder) | outzoneh.zip, outzone.zip | outzoneh.rom |
| Out Zone (Old Set) | outzonea.zip, outzone.zip | outzonea.rom |
| Out Zone (Older Set) | outzoneb.zip, outzone.zip | outzoneb.rom |
| Out Zone (Oldest Set) | outzonec.zip, outzone.zip | outzonec.rom |
| Out Zone (Zero Wing TP-015 PCB Conversion) | outzonecv.zip, outzone.zip | outzonecv.rom |
| Puzzle Break | pzlbreak.zip | pzlbreak.rom |
| Puzzle Break (Set 2) | pzlbreaka.zip, pzlbreak.zip | pzlbreaka.rom |
| Puzzle Express More More | moremore.zip | moremore.rom |
| Puzzle Express More More Plus | moremorp.zip | moremorp.rom |
| Puzzle King | 4in1boot.zip | 4in1boot.rom |
| Rally Bike | rallybik.zip | rallybik.rom |
| Same! Same! Same! (Japan, 1P Set) | samesame.zip, fireshrk.zip | samesame.rom |
| Same! Same! Same! (Japan, 1P Set, NEW VER! Hack) | samesamenh.zip, fireshrk.zip | samesamenh.rom |
| Same! Same! Same! (Japan, 2P Set) | samesame2.zip, fireshrk.zip | samesame2.rom |
| Sky Shark (Bootleg) | skysharkb.zip, fshark.zip | skysharkb.rom |
| Sky Shark (US, Set 1) | skyshark.zip, fshark.zip | skyshark.rom |
| Sky Shark (US, Set 2) | skysharka.zip, fshark.zip | skysharka.rom |
| Snow Bros. - Nick & Tom | snowbros.zip | snowbros.rom |
| Snow Bros. - Nick & Tom (Dooyong License) | snowbrosd.zip, snowbros.zip | snowbrosd.rom |
| Snow Bros. - Nick & Tom (Japan) | snowbrosj.zip, snowbros.zip | snowbrosj.rom |
| Snow Bros. - Nick & Tom (Set 2) | snowbrosa.zip, snowbros.zip | snowbrosa.rom |
| Snow Bros. - Nick & Tom (Set 3) | snowbrosb.zip, snowbros.zip | snowbrosb.rom |
| Snow Bros. - Nick & Tom (Set 4) | snowbrosc.zip, snowbros.zip | snowbrosc.rom |
| Suhoseong | suhosong.zip | suhosong.rom |
| Toppy & Rappy | toppyrap.zip | toppyrap.rom |
| Twin Cobra | twincobr.zip | twincobr.rom |
| Twin Cobra (US) | twincobru.zip, twincobr.zip | twincobru.rom |
| Twinkle | twinkle.zip | twinkle.rom |
| Twinkle (Set 2) | twinklea.zip, twinkle.zip | twinklea.rom |
| Vimana | vimana.zip | vimana.rom |
| Vimana (Japan) | vimanaj.zip, vimana.zip | vimanaj.rom |
| Vimana (World) | vimanan.zip, vimana.zip | vimanan.rom |
| Zero Wing | zerowing.zip | zerowing.rom |
| Zero Wing (1P Set) | zerowing1.zip, zerowing.zip | zerowing1.rom |
| Zero Wing (2P Set, Williams License) | zerowingw.zip, zerowing.zip | zerowingw.rom |

## Credits

- Toaplan 68K arcade core: **RodimusFVC** ([Arcade-Toaplan68K_MiSTer](https://github.com/RodimusFVC/Arcade-Toaplan68K_MiSTer)). Released on Pocket with permission.
- Analogue Pocket port and Windows ROM Builder: BAZSET.
- Chip cores and their licences: see [NOTICE](NOTICE.txt).

The games and their artwork belong to their respective owners. This project is not affiliated with or endorsed by them.

[Build instructions](BUILD.md) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

<div align="center">

## Follow BAZSET

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset), catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK).

**Happy Gaming!**

</div>
