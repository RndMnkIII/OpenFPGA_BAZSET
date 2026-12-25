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

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome

Truxton, Zero Wing, Out Zone, Hellfire, Fire Shark, Twin Cobra, Snow Bros. and more Toaplan 68000-era hardware in one Arcade Multi core. Owner-tested on Analogue Pocket. 74 selectable sets. Pick another game from the core settings menu with **Arcade Game**. Vertical games keep their shape.

<a name="play-controls"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

<details><summary>View all 74 game/set screenshots</summary>

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/toto"><img src="../docs/assets/references/toaplan68k/mame/toto.png" alt="Come Back Toto — original arcade gameplay screenshot" width="220"></a><br><b>Come Back Toto</b><br><a href="https://data.spludlow.co.uk/mame/machine/toto">MAME set: toto</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/cookbib2"><img src="../docs/assets/references/toaplan68k/mame/cookbib2.png" alt="Cookie &amp; Bibi 2 — original arcade gameplay screenshot" width="220"></a><br><b>Cookie &amp; Bibi 2</b><br><a href="https://data.spludlow.co.uk/mame/machine/cookbib2">MAME set: cookbib2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/cookbib2c"><img src="../docs/assets/references/toaplan68k/mame/cookbib2c.png" alt="Cookie &amp; Bibi 2 (English - Korean) — original arcade gameplay screenshot" width="220"></a><br><b>Cookie &amp; Bibi 2 (English - Korean)</b><br><a href="https://data.spludlow.co.uk/mame/machine/cookbib2c">MAME set: cookbib2c</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/cookbib2a"><img src="../docs/assets/references/toaplan68k/mame/cookbib2a.png" alt="Cookie &amp; Bibi 2 (English, Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Cookie &amp; Bibi 2 (English, Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/cookbib2a">MAME set: cookbib2a</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/cookbib2b"><img src="../docs/assets/references/toaplan68k/mame/cookbib2b.png" alt="Cookie &amp; Bibi 2 (English, Set 3) — original arcade gameplay screenshot" width="220"></a><br><b>Cookie &amp; Bibi 2 (English, Set 3)</b><br><a href="https://data.spludlow.co.uk/mame/machine/cookbib2b">MAME set: cookbib2b</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/cookbib3"><img src="../docs/assets/references/toaplan68k/mame/cookbib3.png" alt="Cookie &amp; Bibi 3 — original arcade gameplay screenshot" width="220"></a><br><b>Cookie &amp; Bibi 3</b><br><a href="https://data.spludlow.co.uk/mame/machine/cookbib3">MAME set: cookbib3</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/demonwld"><img src="../docs/assets/references/toaplan68k/mame/demonwld.png" alt="Demon&#x27;s World — original arcade gameplay screenshot" width="220"></a><br><b>Demon&#x27;s World</b><br><a href="https://data.spludlow.co.uk/mame/machine/demonwld">MAME set: demonwld</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/demonwld1"><img src="../docs/assets/references/toaplan68k/mame/demonwld1.png" alt="Demon&#x27;s World (World) - Horror Story (Japan) (Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Demon&#x27;s World (World) - Horror Story (Japan) (Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/demonwld1">MAME set: demonwld1</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/demonwld2"><img src="../docs/assets/references/toaplan68k/mame/demonwld2.png" alt="Demon&#x27;s World (World) - Horror Story (Japan) (Set 3) — original arcade gameplay screenshot" width="220"></a><br><b>Demon&#x27;s World (World) - Horror Story (Japan) (Set 3)</b><br><a href="https://data.spludlow.co.uk/mame/machine/demonwld2">MAME set: demonwld2</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/demonwld3"><img src="../docs/assets/references/toaplan68k/mame/demonwld3.png" alt="Demon&#x27;s World (World) - Horror Story (Japan) (Set 4) — original arcade gameplay screenshot" width="220"></a><br><b>Demon&#x27;s World (World) - Horror Story (Japan) (Set 4)</b><br><a href="https://data.spludlow.co.uk/mame/machine/demonwld3">MAME set: demonwld3</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/demonwld4"><img src="../docs/assets/references/toaplan68k/mame/demonwld4.png" alt="Demon&#x27;s World (World) - Horror Story (Japan) (Set 5) — original arcade gameplay screenshot" width="220"></a><br><b>Demon&#x27;s World (World) - Horror Story (Japan) (Set 5)</b><br><a href="https://data.spludlow.co.uk/mame/machine/demonwld4">MAME set: demonwld4</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/demonwld5"><img src="../docs/assets/references/toaplan68k/mame/demonwld5.png" alt="Demon&#x27;s World (World) - Horror Story (Japan) (Set 6) — original arcade gameplay screenshot" width="220"></a><br><b>Demon&#x27;s World (World) - Horror Story (Japan) (Set 6)</b><br><a href="https://data.spludlow.co.uk/mame/machine/demonwld5">MAME set: demonwld5</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/finalttr"><img src="../docs/assets/references/toaplan68k/mame/finalttr.png" alt="Final Tetris — original arcade gameplay screenshot" width="220"></a><br><b>Final Tetris</b><br><a href="https://data.spludlow.co.uk/mame/machine/finalttr">MAME set: finalttr</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fireshrk"><img src="../docs/assets/references/toaplan68k/mame/fireshrk.png" alt="Fire Shark — original arcade gameplay screenshot" width="220"></a><br><b>Fire Shark</b><br><a href="https://data.spludlow.co.uk/mame/machine/fireshrk">MAME set: fireshrk</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fireshrka"><img src="../docs/assets/references/toaplan68k/mame/fireshrka.png" alt="Fire Shark (Earlier) — original arcade gameplay screenshot" width="220"></a><br><b>Fire Shark (Earlier)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fireshrka">MAME set: fireshrka</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fireshrkd"><img src="../docs/assets/references/toaplan68k/mame/fireshrkd.png" alt="Fire Shark (Korea, Set 1, Easier) — original arcade gameplay screenshot" width="220"></a><br><b>Fire Shark (Korea, Set 1, Easier)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fireshrkd">MAME set: fireshrkd</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fireshrkdh"><img src="../docs/assets/references/toaplan68k/mame/fireshrkdh.png" alt="Fire Shark (Korea, Set 2, Harder) — original arcade gameplay screenshot" width="220"></a><br><b>Fire Shark (Korea, Set 2, Harder)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fireshrkdh">MAME set: fireshrkdh</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fnshark"><img src="../docs/assets/references/toaplan68k/mame/fnshark.png" alt="Flyin&#x27; Shark (Bootleg Of Hishou Zame) — original arcade gameplay screenshot" width="220"></a><br><b>Flyin&#x27; Shark (Bootleg Of Hishou Zame)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fnshark">MAME set: fnshark</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fshark"><img src="../docs/assets/references/toaplan68k/mame/fshark.png" alt="Flying Shark — original arcade gameplay screenshot" width="220"></a><br><b>Flying Shark</b><br><a href="https://data.spludlow.co.uk/mame/machine/fshark">MAME set: fshark</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fsharkbt"><img src="../docs/assets/references/toaplan68k/mame/fsharkbt.png" alt="Flying Shark (Bootleg With 8741) — original arcade gameplay screenshot" width="220"></a><br><b>Flying Shark (Bootleg With 8741)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fsharkbt">MAME set: fsharkbt</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fsharkb"><img src="../docs/assets/references/toaplan68k/mame/fsharkb.png" alt="Flying Shark (World, Bootleg) — original arcade gameplay screenshot" width="220"></a><br><b>Flying Shark (World, Bootleg)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fsharkb">MAME set: fsharkb</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gulfwar2"><img src="../docs/assets/references/toaplan68k/mame/gulfwar2.png" alt="Gulf War II — original arcade gameplay screenshot" width="220"></a><br><b>Gulf War II</b><br><a href="https://data.spludlow.co.uk/mame/machine/gulfwar2">MAME set: gulfwar2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gulfwar2a"><img src="../docs/assets/references/toaplan68k/mame/gulfwar2a.png" alt="Gulf War II (Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Gulf War II (Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/gulfwar2a">MAME set: gulfwar2a</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hellfire"><img src="../docs/assets/references/toaplan68k/mame/hellfire.png" alt="Hellfire — original arcade gameplay screenshot" width="220"></a><br><b>Hellfire</b><br><a href="https://data.spludlow.co.uk/mame/machine/hellfire">MAME set: hellfire</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hellfire1"><img src="../docs/assets/references/toaplan68k/mame/hellfire1.png" alt="Hellfire (1P Set) — original arcade gameplay screenshot" width="220"></a><br><b>Hellfire (1P Set)</b><br><a href="https://data.spludlow.co.uk/mame/machine/hellfire1">MAME set: hellfire1</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hellfire1a"><img src="../docs/assets/references/toaplan68k/mame/hellfire1a.png" alt="Hellfire (1P Set, Older) — original arcade gameplay screenshot" width="220"></a><br><b>Hellfire (1P Set, Older)</b><br><a href="https://data.spludlow.co.uk/mame/machine/hellfire1a">MAME set: hellfire1a</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hellfire2a"><img src="../docs/assets/references/toaplan68k/mame/hellfire2a.png" alt="Hellfire (2P Set, Older) — original arcade gameplay screenshot" width="220"></a><br><b>Hellfire (2P Set, Older)</b><br><a href="https://data.spludlow.co.uk/mame/machine/hellfire2a">MAME set: hellfire2a</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hishouza"><img src="../docs/assets/references/toaplan68k/mame/hishouza.png" alt="Hishou Zame (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Hishou Zame (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/hishouza">MAME set: hishouza</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hishouzab"><img src="../docs/assets/references/toaplan68k/mame/hishouzab.png" alt="Hishou Zame (Japan, Bootleg) — original arcade gameplay screenshot" width="220"></a><br><b>Hishou Zame (Japan, Bootleg)</b><br><a href="https://data.spludlow.co.uk/mame/machine/hishouzab">MAME set: hishouzab</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hyperpac"><img src="../docs/assets/references/toaplan68k/mame/hyperpac.png" alt="Hyper Pacman — original arcade gameplay screenshot" width="220"></a><br><b>Hyper Pacman</b><br><a href="https://data.spludlow.co.uk/mame/machine/hyperpac">MAME set: hyperpac</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hyperpacb"><img src="../docs/assets/references/toaplan68k/mame/hyperpacb.png" alt="Hyper Pacman (Bootleg) — original arcade gameplay screenshot" width="220"></a><br><b>Hyper Pacman (Bootleg)</b><br><a href="https://data.spludlow.co.uk/mame/machine/hyperpacb">MAME set: hyperpacb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/samesamecn"><img src="../docs/assets/references/toaplan68k/mame/samesamecn.png" alt="Jiao! Jiao! Jiao! (China) — original arcade gameplay screenshot" width="220"></a><br><b>Jiao! Jiao! Jiao! (China)</b><br><a href="https://data.spludlow.co.uk/mame/machine/samesamecn">MAME set: samesamecn</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ktigera"><img src="../docs/assets/references/toaplan68k/mame/ktigera.png" alt="Kyukyoku Tiger (Japan, 2 Player Alternate) — original arcade gameplay screenshot" width="220"></a><br><b>Kyukyoku Tiger (Japan, 2 Player Alternate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ktigera">MAME set: ktigera</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ktiger"><img src="../docs/assets/references/toaplan68k/mame/ktiger.png" alt="Kyukyoku Tiger (Japan, 2 Player Cooperative) — original arcade gameplay screenshot" width="220"></a><br><b>Kyukyoku Tiger (Japan, 2 Player Cooperative)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ktiger">MAME set: ktiger</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mcheonru"><img src="../docs/assets/references/toaplan68k/mame/mcheonru.png" alt="Macheonlu — original arcade gameplay screenshot" width="220"></a><br><b>Macheonlu</b><br><a href="https://data.spludlow.co.uk/mame/machine/mcheonru">MAME set: mcheonru</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/3in1semi"><img src="../docs/assets/references/toaplan68k/mame/3in1semi.png" alt="New HyperMan — original arcade gameplay screenshot" width="220"></a><br><b>New HyperMan</b><br><a href="https://data.spludlow.co.uk/mame/machine/3in1semi">MAME set: 3in1semi</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/3in1semia"><img src="../docs/assets/references/toaplan68k/mame/3in1semia.png" alt="New HyperMan (3-In-1 With Cookie &amp; Bibi &amp; HyperMan) (Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>New HyperMan (3-In-1 With Cookie &amp; Bibi &amp; HyperMan) (Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/3in1semia">MAME set: 3in1semia</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/outzone"><img src="../docs/assets/references/toaplan68k/mame/outzone.png" alt="Out Zone — original arcade gameplay screenshot" width="220"></a><br><b>Out Zone</b><br><a href="https://data.spludlow.co.uk/mame/machine/outzone">MAME set: outzone</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/outzoneh"><img src="../docs/assets/references/toaplan68k/mame/outzoneh.png" alt="Out Zone (Harder) — original arcade gameplay screenshot" width="220"></a><br><b>Out Zone (Harder)</b><br><a href="https://data.spludlow.co.uk/mame/machine/outzoneh">MAME set: outzoneh</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/outzonea"><img src="../docs/assets/references/toaplan68k/mame/outzonea.png" alt="Out Zone (Old Set) — original arcade gameplay screenshot" width="220"></a><br><b>Out Zone (Old Set)</b><br><a href="https://data.spludlow.co.uk/mame/machine/outzonea">MAME set: outzonea</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/outzoneb"><img src="../docs/assets/references/toaplan68k/mame/outzoneb.png" alt="Out Zone (Older Set) — original arcade gameplay screenshot" width="220"></a><br><b>Out Zone (Older Set)</b><br><a href="https://data.spludlow.co.uk/mame/machine/outzoneb">MAME set: outzoneb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/outzonec"><img src="../docs/assets/references/toaplan68k/mame/outzonec.png" alt="Out Zone (Oldest Set) — original arcade gameplay screenshot" width="220"></a><br><b>Out Zone (Oldest Set)</b><br><a href="https://data.spludlow.co.uk/mame/machine/outzonec">MAME set: outzonec</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/outzonecv"><img src="../docs/assets/references/toaplan68k/mame/outzonecv.png" alt="Out Zone (Zero Wing TP-015 PCB Conversion) — original arcade gameplay screenshot" width="220"></a><br><b>Out Zone (Zero Wing TP-015 PCB Conversion)</b><br><a href="https://data.spludlow.co.uk/mame/machine/outzonecv">MAME set: outzonecv</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pzlbreak"><img src="../docs/assets/references/toaplan68k/mame/pzlbreak.png" alt="Puzzle Break — original arcade gameplay screenshot" width="220"></a><br><b>Puzzle Break</b><br><a href="https://data.spludlow.co.uk/mame/machine/pzlbreak">MAME set: pzlbreak</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pzlbreaka"><img src="../docs/assets/references/toaplan68k/mame/pzlbreaka.png" alt="Puzzle Break (Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Puzzle Break (Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/pzlbreaka">MAME set: pzlbreaka</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/moremore"><img src="../docs/assets/references/toaplan68k/mame/moremore.png" alt="Puzzle Express More More — original arcade gameplay screenshot" width="220"></a><br><b>Puzzle Express More More</b><br><a href="https://data.spludlow.co.uk/mame/machine/moremore">MAME set: moremore</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/moremorp"><img src="../docs/assets/references/toaplan68k/mame/moremorp.png" alt="Puzzle Express More More Plus — original arcade gameplay screenshot" width="220"></a><br><b>Puzzle Express More More Plus</b><br><a href="https://data.spludlow.co.uk/mame/machine/moremorp">MAME set: moremorp</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/4in1boot"><img src="../docs/assets/references/toaplan68k/mame/4in1boot.png" alt="Puzzle King — original arcade gameplay screenshot" width="220"></a><br><b>Puzzle King</b><br><a href="https://data.spludlow.co.uk/mame/machine/4in1boot">MAME set: 4in1boot</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rallybik"><img src="../docs/assets/references/toaplan68k/mame/rallybik.png" alt="Rally Bike — original arcade gameplay screenshot" width="220"></a><br><b>Rally Bike</b><br><a href="https://data.spludlow.co.uk/mame/machine/rallybik">MAME set: rallybik</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/samesame"><img src="../docs/assets/references/toaplan68k/mame/samesame.png" alt="Same! Same! Same! (Japan, 1P Set) — original arcade gameplay screenshot" width="220"></a><br><b>Same! Same! Same! (Japan, 1P Set)</b><br><a href="https://data.spludlow.co.uk/mame/machine/samesame">MAME set: samesame</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/samesamenh"><img src="../docs/assets/references/toaplan68k/mame/samesamenh.png" alt="Same! Same! Same! (Japan, 1P Set, NEW VER! Hack) — original arcade gameplay screenshot" width="220"></a><br><b>Same! Same! Same! (Japan, 1P Set, NEW VER! Hack)</b><br><a href="https://data.spludlow.co.uk/mame/machine/samesamenh">MAME set: samesamenh</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/samesame2"><img src="../docs/assets/references/toaplan68k/mame/samesame2.png" alt="Same! Same! Same! (Japan, 2P Set) — original arcade gameplay screenshot" width="220"></a><br><b>Same! Same! Same! (Japan, 2P Set)</b><br><a href="https://data.spludlow.co.uk/mame/machine/samesame2">MAME set: samesame2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/skysharkb"><img src="../docs/assets/references/toaplan68k/mame/skysharkb.png" alt="Sky Shark (Bootleg) — original arcade gameplay screenshot" width="220"></a><br><b>Sky Shark (Bootleg)</b><br><a href="https://data.spludlow.co.uk/mame/machine/skysharkb">MAME set: skysharkb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/skyshark"><img src="../docs/assets/references/toaplan68k/mame/skyshark.png" alt="Sky Shark (US, Set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Sky Shark (US, Set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/skyshark">MAME set: skyshark</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/skysharka"><img src="../docs/assets/references/toaplan68k/mame/skysharka.png" alt="Sky Shark (US, Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Sky Shark (US, Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/skysharka">MAME set: skysharka</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/snowbros"><img src="../docs/assets/references/toaplan68k/mame/snowbros.png" alt="Snow Bros. - Nick &amp; Tom — original arcade gameplay screenshot" width="220"></a><br><b>Snow Bros. - Nick &amp; Tom</b><br><a href="https://data.spludlow.co.uk/mame/machine/snowbros">MAME set: snowbros</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/snowbrosd"><img src="../docs/assets/references/toaplan68k/mame/snowbrosd.png" alt="Snow Bros. - Nick &amp; Tom (Dooyong License) — original arcade gameplay screenshot" width="220"></a><br><b>Snow Bros. - Nick &amp; Tom (Dooyong License)</b><br><a href="https://data.spludlow.co.uk/mame/machine/snowbrosd">MAME set: snowbrosd</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/snowbrosj"><img src="../docs/assets/references/toaplan68k/mame/snowbrosj.png" alt="Snow Bros. - Nick &amp; Tom (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Snow Bros. - Nick &amp; Tom (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/snowbrosj">MAME set: snowbrosj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/snowbrosa"><img src="../docs/assets/references/toaplan68k/mame/snowbrosa.png" alt="Snow Bros. - Nick &amp; Tom (Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Snow Bros. - Nick &amp; Tom (Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/snowbrosa">MAME set: snowbrosa</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/snowbrosb"><img src="../docs/assets/references/toaplan68k/mame/snowbrosb.png" alt="Snow Bros. - Nick &amp; Tom (Set 3) — original arcade gameplay screenshot" width="220"></a><br><b>Snow Bros. - Nick &amp; Tom (Set 3)</b><br><a href="https://data.spludlow.co.uk/mame/machine/snowbrosb">MAME set: snowbrosb</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/snowbrosc"><img src="../docs/assets/references/toaplan68k/mame/snowbrosc.png" alt="Snow Bros. - Nick &amp; Tom (Set 4) — original arcade gameplay screenshot" width="220"></a><br><b>Snow Bros. - Nick &amp; Tom (Set 4)</b><br><a href="https://data.spludlow.co.uk/mame/machine/snowbrosc">MAME set: snowbrosc</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/suhosong"><img src="../docs/assets/references/toaplan68k/mame/suhosong.png" alt="Suhoseong — original arcade gameplay screenshot" width="220"></a><br><b>Suhoseong</b><br><a href="https://data.spludlow.co.uk/mame/machine/suhosong">MAME set: suhosong</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/toppyrap"><img src="../docs/assets/references/toaplan68k/mame/toppyrap.png" alt="Toppy &amp; Rappy — original arcade gameplay screenshot" width="220"></a><br><b>Toppy &amp; Rappy</b><br><a href="https://data.spludlow.co.uk/mame/machine/toppyrap">MAME set: toppyrap</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/truxton"><img src="../docs/assets/references/toaplan68k/mame/truxton.png" alt="Truxton — original arcade gameplay screenshot" width="220"></a><br><b>Truxton</b><br><a href="https://data.spludlow.co.uk/mame/machine/truxton">MAME set: truxton</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/twincobr"><img src="../docs/assets/references/toaplan68k/mame/twincobr.png" alt="Twin Cobra — original arcade gameplay screenshot" width="220"></a><br><b>Twin Cobra</b><br><a href="https://data.spludlow.co.uk/mame/machine/twincobr">MAME set: twincobr</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/twincobru"><img src="../docs/assets/references/toaplan68k/mame/twincobru.png" alt="Twin Cobra (US) — original arcade gameplay screenshot" width="220"></a><br><b>Twin Cobra (US)</b><br><a href="https://data.spludlow.co.uk/mame/machine/twincobru">MAME set: twincobru</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/twinkle"><img src="../docs/assets/references/toaplan68k/mame/twinkle.png" alt="Twinkle — original arcade gameplay screenshot" width="220"></a><br><b>Twinkle</b><br><a href="https://data.spludlow.co.uk/mame/machine/twinkle">MAME set: twinkle</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/twinklea"><img src="../docs/assets/references/toaplan68k/mame/twinklea.png" alt="Twinkle (Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Twinkle (Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/twinklea">MAME set: twinklea</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/vimana"><img src="../docs/assets/references/toaplan68k/mame/vimana.png" alt="Vimana — original arcade gameplay screenshot" width="220"></a><br><b>Vimana</b><br><a href="https://data.spludlow.co.uk/mame/machine/vimana">MAME set: vimana</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/vimanaj"><img src="../docs/assets/references/toaplan68k/mame/vimanaj.png" alt="Vimana (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Vimana (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/vimanaj">MAME set: vimanaj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/vimanan"><img src="../docs/assets/references/toaplan68k/mame/vimanan.png" alt="Vimana (World) — original arcade gameplay screenshot" width="220"></a><br><b>Vimana (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/vimanan">MAME set: vimanan</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/zerowing"><img src="../docs/assets/references/toaplan68k/mame/zerowing.png" alt="Zero Wing — original arcade gameplay screenshot" width="220"></a><br><b>Zero Wing</b><br><a href="https://data.spludlow.co.uk/mame/machine/zerowing">MAME set: zerowing</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/zerowing1"><img src="../docs/assets/references/toaplan68k/mame/zerowing1.png" alt="Zero Wing (1P Set) — original arcade gameplay screenshot" width="220"></a><br><b>Zero Wing (1P Set)</b><br><a href="https://data.spludlow.co.uk/mame/machine/zerowing1">MAME set: zerowing1</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/zerowingw"><img src="../docs/assets/references/toaplan68k/mame/zerowingw.png" alt="Zero Wing (2P Set, Williams License) — original arcade gameplay screenshot" width="220"></a><br><b>Zero Wing (2P Set, Williams License)</b><br><a href="https://data.spludlow.co.uk/mame/machine/zerowingw">MAME set: zerowingw</a></td></tr>
</table>

</details>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

<details><summary>View MAME data for all 74 supported sets</summary>

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/toto">toto</a></td><td>Come Back Toto</td><td>1996</td><td>SoftClub</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 6.00 MHz</td><td>YM3812 OPL2 @ 3.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/cookbib2c">cookbib2c</a></td><td>Cookie &amp; Bibi 2 (English / Korean)</td><td>1996</td><td>SemiCom</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/cookbib2">cookbib2</a></td><td>Cookie &amp; Bibi 2 (English, set 1)</td><td>1996</td><td>SemiCom</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz; Atmel AT89C52 @ 16.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/cookbib2a">cookbib2a</a></td><td>Cookie &amp; Bibi 2 (English, set 2)</td><td>1996</td><td>SemiCom</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz; Atmel AT89C52 @ 16.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/cookbib2b">cookbib2b</a></td><td>Cookie &amp; Bibi 2 (English, set 3)</td><td>1996</td><td>SemiCom</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/cookbib3">cookbib3</a></td><td>Cookie &amp; Bibi 3</td><td>1997</td><td>SemiCom</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/demonwld">demonwld</a></td><td>Demon&#x27;s World (World) / Horror Story (Japan) (set 1)</td><td>1990</td><td>Toaplan</td><td>2</td><td>320×240, rotate 0°, 55.16 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/demonwld1">demonwld1</a></td><td>Demon&#x27;s World (World) / Horror Story (Japan) (set 2)</td><td>1989</td><td>Toaplan</td><td>2</td><td>320×240, rotate 0°, 55.16 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/demonwld2">demonwld2</a></td><td>Demon&#x27;s World (World) / Horror Story (Japan) (set 3)</td><td>1989</td><td>Toaplan</td><td>2</td><td>320×240, rotate 0°, 55.16 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/demonwld3">demonwld3</a></td><td>Demon&#x27;s World (World) / Horror Story (Japan) (set 4)</td><td>1989</td><td>Toaplan</td><td>2</td><td>320×240, rotate 0°, 55.16 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/demonwld4">demonwld4</a></td><td>Demon&#x27;s World (World) / Horror Story (Japan) (set 5)</td><td>1989</td><td>Toaplan</td><td>2</td><td>320×240, rotate 0°, 55.16 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/demonwld5">demonwld5</a></td><td>Demon&#x27;s World (World) / Horror Story (Japan) (set 6)</td><td>1989</td><td>Toaplan (APM Electronics license)</td><td>2</td><td>320×240, rotate 0°, 55.16 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/finalttr">finalttr</a></td><td>Final Tetris</td><td>1993</td><td>Jeil Computer System</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 999.9 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fireshrk">fireshrk</a></td><td>Fire Shark</td><td>1990</td><td>Toaplan</td><td>2</td><td>320×240, rotate 270°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Hitachi HD647180X MCU @ 10.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fireshrka">fireshrka</a></td><td>Fire Shark (earlier)</td><td>1989</td><td>Toaplan</td><td>2</td><td>320×240, rotate 270°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Hitachi HD647180X MCU @ 10.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fireshrkd">fireshrkd</a></td><td>Fire Shark (Korea, set 1, easier)</td><td>1990</td><td>Toaplan (Dooyong license)</td><td>2</td><td>320×240, rotate 270°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Hitachi HD647180X MCU @ 10.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fireshrkdh">fireshrkdh</a></td><td>Fire Shark (Korea, set 2, harder)</td><td>1990</td><td>Toaplan (Dooyong license)</td><td>2</td><td>320×240, rotate 270°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Hitachi HD647180X MCU @ 10.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fnshark">fnshark</a></td><td>Flyin&#x27; Shark (bootleg of Hishou Zame)</td><td>1987</td><td>bootleg</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 7.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3526 OPL @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fsharkbt">fsharkbt</a></td><td>Flying Shark (bootleg with 8741)</td><td>1987</td><td>bootleg</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 7.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz; Intel 8741A @ 1.75 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fshark">fshark</a></td><td>Flying Shark (World)</td><td>1987</td><td>Toaplan / Taito</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 7.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fsharkb">fsharkb</a></td><td>Flying Shark (World, bootleg)</td><td>1987</td><td>bootleg</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 7.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gulfwar2">gulfwar2</a></td><td>Gulf War II (set 1)</td><td>1991</td><td>Comad</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 7.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gulfwar2a">gulfwar2a</a></td><td>Gulf War II (set 2)</td><td>1991</td><td>Comad</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 7.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hellfire1">hellfire1</a></td><td>Hellfire (1P set)</td><td>1989</td><td>Toaplan (Taito license)</td><td>2</td><td>320×240, rotate 0°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hellfire1a">hellfire1a</a></td><td>Hellfire (1P set, older)</td><td>1989</td><td>Toaplan (Taito license)</td><td>2</td><td>320×240, rotate 0°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hellfire">hellfire</a></td><td>Hellfire (2P set)</td><td>1989</td><td>Toaplan (Taito license)</td><td>2</td><td>320×240, rotate 0°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hellfire2a">hellfire2a</a></td><td>Hellfire (2P set, older)</td><td>1989</td><td>Toaplan (Taito license)</td><td>2</td><td>320×240, rotate 0°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hishouza">hishouza</a></td><td>Hishou Zame (Japan)</td><td>1987</td><td>Toaplan / Taito</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 7.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hishouzab">hishouzab</a></td><td>Hishou Zame (Japan, bootleg)</td><td>1987</td><td>bootleg</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 7.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hyperpac">hyperpac</a></td><td>Hyper Pacman</td><td>1995</td><td>SemiCom</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz; Atmel AT89C52 @ 16.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hyperpacb">hyperpacb</a></td><td>Hyper Pacman (bootleg)</td><td>1995</td><td>bootleg</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/samesamecn">samesamecn</a></td><td>Jiao! Jiao! Jiao! (China)</td><td>1990</td><td>Toaplan (Hong Kong Honest Trading license)</td><td>2</td><td>320×240, rotate 270°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Hitachi HD647180X MCU @ 10.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ktigera">ktigera</a></td><td>Kyukyoku Tiger (Japan, 2 player alternate)</td><td>1987</td><td>Toaplan / Taito</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 7.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ktiger">ktiger</a></td><td>Kyukyoku Tiger (Japan, 2 player cooperative)</td><td>1989</td><td>Toaplan / Taito</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 7.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mcheonru">mcheonru</a></td><td>Macheonlu (Korea)</td><td>1999</td><td>SemiCom / AceVer</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/3in1semi">3in1semi</a></td><td>New HyperMan (3-in-1 with Cookie &amp; Bibi &amp; HyperMan) (set 1)</td><td>1998</td><td>SemiCom / XESS</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/3in1semia">3in1semia</a></td><td>New HyperMan (3-in-1 with Cookie &amp; Bibi &amp; HyperMan) (set 2)</td><td>1998</td><td>SemiCom / XESS</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/outzone">outzone</a></td><td>Out Zone</td><td>1990</td><td>Toaplan</td><td>2</td><td>320×240, rotate 270°, 55.16 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/outzoneh">outzoneh</a></td><td>Out Zone (harder)</td><td>1990</td><td>Toaplan</td><td>2</td><td>320×240, rotate 270°, 55.16 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/outzonea">outzonea</a></td><td>Out Zone (old set)</td><td>1990</td><td>Toaplan</td><td>2</td><td>320×240, rotate 270°, 55.16 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/outzoneb">outzoneb</a></td><td>Out Zone (older set)</td><td>1990</td><td>Toaplan</td><td>2</td><td>320×240, rotate 270°, 55.16 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/outzonec">outzonec</a></td><td>Out Zone (oldest set)</td><td>1990</td><td>Toaplan</td><td>2</td><td>320×240, rotate 270°, 55.16 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/outzonecv">outzonecv</a></td><td>Out Zone (Zero Wing TP-015 PCB conversion)</td><td>1990</td><td>Toaplan</td><td>2</td><td>320×240, rotate 270°, 55.16 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pzlbreak">pzlbreak</a></td><td>Puzzle Break (set 1)</td><td>1997</td><td>SemiCom / Tirano</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pzlbreaka">pzlbreaka</a></td><td>Puzzle Break (set 2)</td><td>1997</td><td>SemiCom / Tirano</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/moremore">moremore</a></td><td>Puzzle Express More More (Korea)</td><td>1999</td><td>SemiCom / Exit</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/moremorp">moremorp</a></td><td>Puzzle Express More More Plus</td><td>1999</td><td>SemiCom / Exit</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/4in1boot">4in1boot</a></td><td>Puzzle King (PacMan 2, Tetris, HyperMan 2, Snow Bros.)</td><td>2002</td><td>K1 Soft</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rallybik">rallybik</a></td><td>Rally Bike (Europe, US) / Dash Yarou (Japan)</td><td>1988</td><td>Toaplan / Taito</td><td>2</td><td>320×240, rotate 270°, 55.16 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/samesame">samesame</a></td><td>Same! Same! Same! (Japan, 1P set)</td><td>1989</td><td>Toaplan</td><td>2</td><td>320×240, rotate 270°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Hitachi HD647180X MCU @ 10.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/samesamenh">samesamenh</a></td><td>Same! Same! Same! (Japan, 1P set, NEW VER! hack)</td><td>2015</td><td>hack (trap15)</td><td>2</td><td>320×240, rotate 270°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Hitachi HD647180X MCU @ 10.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/samesame2">samesame2</a></td><td>Same! Same! Same! (Japan, 2P set)</td><td>1989</td><td>Toaplan</td><td>2</td><td>320×240, rotate 270°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Hitachi HD647180X MCU @ 10.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/skysharkb">skysharkb</a></td><td>Sky Shark (bootleg)</td><td>1987</td><td>bootleg</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 7.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/skyshark">skyshark</a></td><td>Sky Shark (US, set 1)</td><td>1987</td><td>Toaplan / Taito America (Romstar license)</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 7.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/skysharka">skysharka</a></td><td>Sky Shark (US, set 2)</td><td>1987</td><td>Toaplan / Taito America (Romstar license)</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 7.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/snowbrosd">snowbrosd</a></td><td>Snow Bros. - Nick &amp; Tom (Dooyong license)</td><td>1990</td><td>Toaplan (Dooyong license)</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 6.00 MHz</td><td>YM3812 OPL2 @ 3.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/snowbrosj">snowbrosj</a></td><td>Snow Bros. - Nick &amp; Tom (Japan)</td><td>1990</td><td>Toaplan</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 6.00 MHz</td><td>YM3812 OPL2 @ 3.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/snowbros">snowbros</a></td><td>Snow Bros. - Nick &amp; Tom (set 1)</td><td>1990</td><td>Toaplan</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 6.00 MHz</td><td>YM3812 OPL2 @ 3.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/snowbrosa">snowbrosa</a></td><td>Snow Bros. - Nick &amp; Tom (set 2)</td><td>1990</td><td>Toaplan</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 6.00 MHz</td><td>YM3812 OPL2 @ 3.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/snowbrosb">snowbrosb</a></td><td>Snow Bros. - Nick &amp; Tom (set 3)</td><td>1990</td><td>Toaplan</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 6.00 MHz</td><td>YM3812 OPL2 @ 3.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/snowbrosc">snowbrosc</a></td><td>Snow Bros. - Nick &amp; Tom (set 4)</td><td>1990</td><td>Toaplan</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 6.00 MHz</td><td>YM3812 OPL2 @ 3.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/suhosong">suhosong</a></td><td>Suhoseong (Korea)</td><td>1997</td><td>SemiCom</td><td>1</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>only_buttons, 6 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/toppyrap">toppyrap</a></td><td>Toppy &amp; Rappy</td><td>1996</td><td>SemiCom</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/truxton">truxton</a></td><td>Truxton (Europe, US) / Tatsujin (Japan)</td><td>1988</td><td>Toaplan / Taito</td><td>2</td><td>320×240, rotate 270°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/twincobru">twincobru</a></td><td>Twin Cobra (US)</td><td>1987</td><td>Toaplan / Taito America (Romstar license)</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/twincobr">twincobr</a></td><td>Twin Cobra (World)</td><td>1987</td><td>Toaplan / Taito</td><td>2</td><td>320×240, rotate 270°, 54.88 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz; Texas Instruments TMS320C10 @ 14.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/twinkle">twinkle</a></td><td>Twinkle (set 1)</td><td>1997</td><td>SemiCom / Tirano</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/twinklea">twinklea</a></td><td>Twinkle (set 2)</td><td>1997</td><td>SemiCom / Tirano</td><td>2</td><td>256×224, rotate 0°, 57.50 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/vimanaj">vimanaj</a></td><td>Vimana (Japan)</td><td>1991</td><td>Toaplan</td><td>2</td><td>320×240, rotate 270°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Hitachi HD647180X MCU @ 10.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/vimanan">vimanan</a></td><td>Vimana (World)</td><td>1991</td><td>Toaplan</td><td>2</td><td>320×240, rotate 270°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Hitachi HD647180X MCU @ 10.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/vimana">vimana</a></td><td>Vimana (World, rev A)</td><td>1991</td><td>Toaplan</td><td>2</td><td>320×240, rotate 270°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Hitachi HD647180X MCU @ 10.00 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/zerowing1">zerowing1</a></td><td>Zero Wing (1P set)</td><td>1989</td><td>Toaplan</td><td>2</td><td>320×240, rotate 0°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/zerowing">zerowing</a></td><td>Zero Wing (2P set)</td><td>1989</td><td>Toaplan</td><td>2</td><td>320×240, rotate 0°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/zerowingw">zerowingw</a></td><td>Zero Wing (2P set, Williams license)</td><td>1989</td><td>Toaplan (Williams license)</td><td>2</td><td>320×240, rotate 0°, 57.61 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 3.50 MHz</td><td>YM3812 OPL2 @ 3.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

</details>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Toaplan68K_Pocket.zip](Toaplan68K_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 |
|---|---|
| A | Button 1 |
| B | Button 2 |
| X | Button 3 |
| Y | Button 4 |
| Select | Coin |
| Start | Start |
| L | 2P Start / Bet |
| R | Pause |

*Packaged definition: Cores/bazset.Toaplan68K/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="guide-history"></a>

## Did you know?

- The MAME reference covers **74 ROM-set entries**. Regional, revision, bootleg and prototype variants may be separate entries rather than separate game families.
- The MAME year fields run from **1987** (Flyin' Shark (bootleg of Hishou Zame)) to **2015** (Same! Same! Same! (Japan, 1P set, NEW VER! hack)). These fields can include bootleg, hack or prototype records and are not necessarily a release chronology.
- The most frequent manufacturer field is **Toaplan** (25/74 entries).
- The most common listed CPU is **Motorola MC68000** (74/74 entries); audio hardware is recorded per set in the table below.

*Source: the linked MAME machine records in the [set-by-set metadata audit](../docs/MAME_METADATA_AUDIT.tsv).*


<a name="guide-tips"></a>

## Playing tips

- Pocket button reference: A = Button 1; B = Button 2; X = Button 3; Y = Button 4; L = 2P Start / Bet; R = Pause; Start = Start; Select = Coin. The full shipped mapping, including other controllers, is in the table above.
- Check the matching MAME row for the selected game before playing: original joystick types and button counts vary between sets.

*Pocket assignments are taken from the input.json inside the shipped ZIP; original cabinet controls come from the linked MAME records.*


<a name="guide-buttons"></a>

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

<a name="guide-install"></a>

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

<a name="guide-source"></a>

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
