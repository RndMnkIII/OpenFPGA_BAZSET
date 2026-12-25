<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#taito_f2"><img src="../docs/assets/arcade/taito-f2/marquee-20261212.webp" alt="Taito F2 Arcade Collection marquee" width="800"></a>

# Taito F2 Arcade Collection

**TAITO · 1988–1993 · ANALOGUE POCKET**

![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-RELEASED-16803c?style=for-the-badge)

**Released · 1.0.1 (P101) · Arcade Multi · 42 selectable arcade sets**

[![Download core](https://img.shields.io/badge/DOWNLOAD-1.0.1-16803c?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_F2/Taito_F2_Pocket.zip) [![Windows ROM Builder](https://img.shields.io/badge/ROM_BUILDER-Windows-2563eb?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_F2/BAZSET_Taito_F2_ROM_Builder.exe)

[Beginner ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md)

[Arcade website](https://bazset.github.io/OpenFPGA_BAZSET/#taito_f2) · [All BAZSET cores](../README.md) · [Follow BAZSET](https://www.patreon.com/c/bazset)

[Controls](#play-controls) · [Availability](#pocket-setup) · [Game catalogue](#game-and-mame-rom-catalogue) · [Playing tips](#play-tips) · [Hardware](#arcade-board) · [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome to Taito F2!

Taito's late-1980s and early-1990s arcade family covers a wonderfully varied range of games: boxing, platforming, beat 'em ups, overhead rally racing, football, quiz games and shooting. I've brought the existing MiSTer FPGA implementation to Analogue Pocket as a single Arcade Multi core. Pick up a hammer in Don Doko Don, roll through twisting mazes in Cameltry, fight poachers in Growl, or take on the dramatic space battles of Metal Black.

| Pocket guide | Taito F2 Arcade Multi |
| --- | --- |
| Catalogue | 42 selectable sets (26 primary MAME 0.277 sets and 16 curated variants), 25 distinct hardware modes |
| Original display | Mixed horizontal and vertical (three CCW titles) |
| ROM input | Your own matching MAME ZIPs, listed below |
| Current status | Released; owner-approved P101 hardware test |
| Public downloads | [ROM-free core ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_F2/Taito_F2_Pocket.zip) · [Windows ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_F2/BAZSET_Taito_F2_ROM_Builder.exe) |

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

<details><summary>View all 42 game/set screenshots</summary>

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/koshien"><img src="../docs/assets/references/taito_f2/mame/koshien.png" alt="Ah Eikou no Koshien (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Ah Eikou no Koshien (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/koshien">MAME set: koshien</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/cameltryj"><img src="../docs/assets/references/taito_f2/mame/cameltryj.png" alt="Cameltry (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Cameltry (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/cameltryj">MAME set: cameltryj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/cameltry"><img src="../docs/assets/references/taito_f2/mame/cameltry.png" alt="Cameltry (World, YM2610) — original arcade gameplay screenshot" width="220"></a><br><b>Cameltry (World, YM2610)</b><br><a href="https://data.spludlow.co.uk/mame/machine/cameltry">MAME set: cameltry</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/qcrayon2"><img src="../docs/assets/references/taito_f2/mame/qcrayon2.png" alt="Crayon Shinchan Orato Asobo (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Crayon Shinchan Orato Asobo (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/qcrayon2">MAME set: qcrayon2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/deadconx"><img src="../docs/assets/references/taito_f2/mame/deadconx.png" alt="Dead Connection (World) — original arcade gameplay screenshot" width="220"></a><br><b>Dead Connection (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/deadconx">MAME set: deadconx</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dinorexj"><img src="../docs/assets/references/taito_f2/mame/dinorexj.png" alt="Dino Rex (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Dino Rex (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/dinorexj">MAME set: dinorexj</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dinorex"><img src="../docs/assets/references/taito_f2/mame/dinorex.png" alt="Dino Rex (World) — original arcade gameplay screenshot" width="220"></a><br><b>Dino Rex (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/dinorex">MAME set: dinorex</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dondokodj"><img src="../docs/assets/references/taito_f2/mame/dondokodj.png" alt="Don Doko Don (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Don Doko Don (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/dondokodj">MAME set: dondokodj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dondokod"><img src="../docs/assets/references/taito_f2/mame/dondokod.png" alt="Don Doko Don (World, rev 1) — original arcade gameplay screenshot" width="220"></a><br><b>Don Doko Don (World, rev 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/dondokod">MAME set: dondokod</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/driftout"><img src="../docs/assets/references/taito_f2/mame/driftout.png" alt="Drift Out (Europe) — original arcade gameplay screenshot" width="220"></a><br><b>Drift Out (Europe)</b><br><a href="https://data.spludlow.co.uk/mame/machine/driftout">MAME set: driftout</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/driftoutj"><img src="../docs/assets/references/taito_f2/mame/driftoutj.png" alt="Drift Out (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Drift Out (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/driftoutj">MAME set: driftoutj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/euroch92j"><img src="../docs/assets/references/taito_f2/mame/euroch92j.png" alt="Euro Champ &#x27;92 (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Euro Champ &#x27;92 (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/euroch92j">MAME set: euroch92j</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/euroch92"><img src="../docs/assets/references/taito_f2/mame/euroch92.png" alt="Euro Champ &#x27;92 (World) — original arcade gameplay screenshot" width="220"></a><br><b>Euro Champ &#x27;92 (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/euroch92">MAME set: euroch92</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/finalbj"><img src="../docs/assets/references/taito_f2/mame/finalbj.png" alt="Final Blow (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Final Blow (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/finalbj">MAME set: finalbj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/finalb"><img src="../docs/assets/references/taito_f2/mame/finalb.png" alt="Final Blow (World) — original arcade gameplay screenshot" width="220"></a><br><b>Final Blow (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/finalb">MAME set: finalb</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/footchmp"><img src="../docs/assets/references/taito_f2/mame/footchmp.png" alt="Football Champ / Euro Football Champ (World) — original arcade gameplay screenshot" width="220"></a><br><b>Football Champ / Euro Football Champ (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/footchmp">MAME set: footchmp</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/growl"><img src="../docs/assets/references/taito_f2/mame/growl.png" alt="Growl (World, Rev 1) — original arcade gameplay screenshot" width="220"></a><br><b>Growl (World, Rev 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/growl">MAME set: growl</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gunfrontj"><img src="../docs/assets/references/taito_f2/mame/gunfrontj.png" alt="Gun &amp; Frontier (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Gun &amp; Frontier (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/gunfrontj">MAME set: gunfrontj</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gunfront"><img src="../docs/assets/references/taito_f2/mame/gunfront.png" alt="Gun &amp; Frontier (World) — original arcade gameplay screenshot" width="220"></a><br><b>Gun &amp; Frontier (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/gunfront">MAME set: gunfront</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/htherou"><img src="../docs/assets/references/taito_f2/mame/htherou.png" alt="Hat Trick Hero (USA) — original arcade gameplay screenshot" width="220"></a><br><b>Hat Trick Hero (USA)</b><br><a href="https://data.spludlow.co.uk/mame/machine/htherou">MAME set: htherou</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/liquidk"><img src="../docs/assets/references/taito_f2/mame/liquidk.png" alt="Liquid Kids (World) — original arcade gameplay screenshot" width="220"></a><br><b>Liquid Kids (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/liquidk">MAME set: liquidk</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/majest12j"><img src="../docs/assets/references/taito_f2/mame/majest12j.png" alt="Majestic Twelve (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Majestic Twelve (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/majest12j">MAME set: majest12j</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/megablstj"><img src="../docs/assets/references/taito_f2/mame/megablstj.png" alt="Mega Blast (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Mega Blast (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/megablstj">MAME set: megablstj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/megablst"><img src="../docs/assets/references/taito_f2/mame/megablst.png" alt="Mega Blast (World) — original arcade gameplay screenshot" width="220"></a><br><b>Mega Blast (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/megablst">MAME set: megablst</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/metalbj"><img src="../docs/assets/references/taito_f2/mame/metalbj.png" alt="Metal Black (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Metal Black (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/metalbj">MAME set: metalbj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/metalb"><img src="../docs/assets/references/taito_f2/mame/metalb.png" alt="Metal Black (World) — original arcade gameplay screenshot" width="220"></a><br><b>Metal Black (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/metalb">MAME set: metalb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mizubaku"><img src="../docs/assets/references/taito_f2/mame/mizubaku.png" alt="Mizubaku Daibouken (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Mizubaku Daibouken (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/mizubaku">MAME set: mizubaku</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pulirulaj"><img src="../docs/assets/references/taito_f2/mame/pulirulaj.png" alt="PuLiRuLa (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>PuLiRuLa (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/pulirulaj">MAME set: pulirulaj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pulirula"><img src="../docs/assets/references/taito_f2/mame/pulirula.png" alt="PuLiRuLa (World, dual PCB) — original arcade gameplay screenshot" width="220"></a><br><b>PuLiRuLa (World, dual PCB)</b><br><a href="https://data.spludlow.co.uk/mame/machine/pulirula">MAME set: pulirula</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/qzchikyu"><img src="../docs/assets/references/taito_f2/mame/qzchikyu.png" alt="Quiz Chikyu Bouei Gun (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Quiz Chikyu Bouei Gun (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/qzchikyu">MAME set: qzchikyu</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/qcrayon"><img src="../docs/assets/references/taito_f2/mame/qcrayon.png" alt="Quiz Crayon Shinchan (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Quiz Crayon Shinchan (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/qcrayon">MAME set: qcrayon</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/quizhq"><img src="../docs/assets/references/taito_f2/mame/quizhq.png" alt="Quiz H.Q. (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Quiz H.Q. (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/quizhq">MAME set: quizhq</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/qjinsei"><img src="../docs/assets/references/taito_f2/mame/qjinsei.png" alt="Quiz Jinsei Gekijoh (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Quiz Jinsei Gekijoh (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/qjinsei">MAME set: qjinsei</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/qzquest"><img src="../docs/assets/references/taito_f2/mame/qzquest.png" alt="Quiz Quest - Hime to Yuusha no Monogatari (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Quiz Quest - Hime to Yuusha no Monogatari (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/qzquest">MAME set: qzquest</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/qtorimon"><img src="../docs/assets/references/taito_f2/mame/qtorimon.png" alt="Quiz Torimonochou (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Quiz Torimonochou (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/qtorimon">MAME set: qtorimon</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/runark"><img src="../docs/assets/references/taito_f2/mame/runark.png" alt="Runark (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Runark (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/runark">MAME set: runark</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/solfigtr"><img src="../docs/assets/references/taito_f2/mame/solfigtr.png" alt="Solitary Fighter (World) — original arcade gameplay screenshot" width="220"></a><br><b>Solitary Fighter (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/solfigtr">MAME set: solfigtr</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ssi"><img src="../docs/assets/references/taito_f2/mame/ssi.png" alt="Super Space Invaders &#x27;91 (World, revised code, Rev 1) — original arcade gameplay screenshot" width="220"></a><br><b>Super Space Invaders &#x27;91 (World, revised code, Rev 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ssi">MAME set: ssi</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ninjakj"><img src="../docs/assets/references/taito_f2/mame/ninjakj.png" alt="The Ninja Kids (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>The Ninja Kids (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ninjakj">MAME set: ninjakj</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ninjak"><img src="../docs/assets/references/taito_f2/mame/ninjak.png" alt="The Ninja Kids (World) — original arcade gameplay screenshot" width="220"></a><br><b>The Ninja Kids (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ninjak">MAME set: ninjak</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/thundfoxj"><img src="../docs/assets/references/taito_f2/mame/thundfoxj.png" alt="Thunder Fox (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Thunder Fox (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/thundfoxj">MAME set: thundfoxj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/thundfox"><img src="../docs/assets/references/taito_f2/mame/thundfox.png" alt="Thunder Fox (World, rev 1) — original arcade gameplay screenshot" width="220"></a><br><b>Thunder Fox (World, rev 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/thundfox">MAME set: thundfox</a></td></tr>
</table>

</details>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

<details><summary>View MAME data for all 42 supported sets</summary>

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/koshien">koshien</a></td><td>Ah Eikou no Koshien (Japan)</td><td>1990</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/cameltryj">cameltryj</a></td><td>Cameltry (Japan, YM2610)</td><td>1989</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>dial, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/cameltry">cameltry</a></td><td>Cameltry (World, YM2610)</td><td>1989</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>dial, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/qcrayon2">qcrayon2</a></td><td>Crayon Shinchan Orato Asobo (Japan)</td><td>1993</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/deadconx">deadconx</a></td><td>Dead Connection (World)</td><td>1992</td><td>Taito</td><td>4</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dinorexj">dinorexj</a></td><td>Dino Rex (Japan)</td><td>1992</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dinorex">dinorex</a></td><td>Dino Rex (World)</td><td>1992</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dondokodj">dondokodj</a></td><td>Don Doko Don (Japan, rev 1)</td><td>1989</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dondokod">dondokod</a></td><td>Don Doko Don (World, rev 1)</td><td>1989</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/driftout">driftout</a></td><td>Drift Out (Europe)</td><td>1991</td><td>Visco</td><td>2</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s); dial</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/driftoutj">driftoutj</a></td><td>Drift Out (Japan)</td><td>1991</td><td>Visco</td><td>2</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s); dial</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/euroch92j">euroch92j</a></td><td>Euro Champ &#x27;92 (Japan)</td><td>1992</td><td>Taito</td><td>4</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/euroch92">euroch92</a></td><td>Euro Champ &#x27;92 (World)</td><td>1992</td><td>Taito</td><td>4</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/finalbj">finalbj</a></td><td>Final Blow (Japan)</td><td>1988</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 5 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/finalb">finalb</a></td><td>Final Blow (World)</td><td>1988</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 5 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/footchmp">footchmp</a></td><td>Football Champ / Euro Football Champ (World)</td><td>1990</td><td>Taito</td><td>4</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/growl">growl</a></td><td>Growl (World, Rev 1)</td><td>1990</td><td>Taito</td><td>4</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gunfront">gunfront</a></td><td>Gun &amp; Frontier (World)</td><td>1990</td><td>Taito</td><td>2</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gunfrontj">gunfrontj</a></td><td>Gun Frontier (Japan)</td><td>1990</td><td>Taito</td><td>2</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/htherou">htherou</a></td><td>Hat Trick Hero (US)</td><td>1990</td><td>Taito America</td><td>4</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/liquidk">liquidk</a></td><td>Liquid Kids (World)</td><td>1990</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/majest12j">majest12j</a></td><td>Majestic Twelve - The Space Invaders Part IV (Japan)</td><td>1990</td><td>Taito</td><td>2</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/megablstj">megablstj</a></td><td>Mega Blast (Japan)</td><td>1989</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz; NEC uPD78C11 @ 12.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/megablst">megablst</a></td><td>Mega Blast (World)</td><td>1989</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz; NEC uPD78C11 @ 12.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/metalbj">metalbj</a></td><td>Metal Black (Japan)</td><td>1991</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/metalb">metalb</a></td><td>Metal Black (World)</td><td>1991</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mizubaku">mizubaku</a></td><td>Mizubaku Daibouken (Japan)</td><td>1990</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pulirulaj">pulirulaj</a></td><td>PuLiRuLa (Japan)</td><td>1991</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pulirula">pulirula</a></td><td>PuLiRuLa (World, dual PCB)</td><td>1991</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/qzchikyu">qzchikyu</a></td><td>Quiz Chikyu Bouei Gun (Japan)</td><td>1991</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>only_buttons, 5 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/qcrayon">qcrayon</a></td><td>Quiz Crayon Shinchan (Japan)</td><td>1993</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>only_buttons, 5 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/quizhq">quizhq</a></td><td>Quiz H.Q. (Japan)</td><td>1990</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>only_buttons, 5 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/qjinsei">qjinsei</a></td><td>Quiz Jinsei Gekijoh (Japan)</td><td>1992</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>only_buttons, 5 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/qzquest">qzquest</a></td><td>Quiz Quest - Hime to Yuusha no Monogatari (Japan)</td><td>1991</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>only_buttons, 5 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/qtorimon">qtorimon</a></td><td>Quiz Torimonochou (Japan)</td><td>1990</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>only_buttons, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/runark">runark</a></td><td>Runark (Japan)</td><td>1990</td><td>Taito</td><td>4</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/solfigtr">solfigtr</a></td><td>Solitary Fighter (World)</td><td>1991</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ssi">ssi</a></td><td>Super Space Invaders &#x27;91 (World, revised code, Rev 1)</td><td>1990</td><td>Taito</td><td>2</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ninjakj">ninjakj</a></td><td>The Ninja Kids (Japan)</td><td>1990</td><td>Taito</td><td>4</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ninjak">ninjak</a></td><td>The Ninja Kids (World)</td><td>1990</td><td>Taito</td><td>4</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/thundfoxj">thundfoxj</a></td><td>Thunder Fox (Japan, rev 1)</td><td>1990</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/thundfox">thundfox</a></td><td>Thunder Fox (World, rev 1)</td><td>1990</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
</tbody></table>

</details>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Taito_F2_Pocket.zip](Taito_F2_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 | Controller 3 | Controller 4 |
|---|---|---|---|---|
| A | Action 1 | Action 1 | Action 1 | Action 1 |
| B | Action 2 | Action 2 | Action 2 | Action 2 |
| X | Action 3 | Action 3 | Action 3 | Action 3 |
| Y | Action 4 | Action 4 | Action 4 | Action 4 |
| L | Action 5 | Action 5 | Action 5 | Action 5 |
| R | Pause | Pause | Pause | Pause |
| Start | Start | Start | Start | Start |
| Select | Coin | Coin | Coin | Coin |

*Packaged definition: Cores/bazset.TaitoF2/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="guide-history"></a>

## Did you know?

- The MAME reference covers **42 ROM-set entries**. Regional, revision, bootleg and prototype variants may be separate entries rather than separate game families.
- The MAME year fields run from **1988** (Final Blow (Japan)) to **1993** (Quiz Crayon Shinchan (Japan)). These fields can include bootleg, hack or prototype records and are not necessarily a release chronology.
- The most frequent manufacturer field is **Taito** (39/42 entries).
- The most common listed CPU is **Motorola MC68000** (42/42 entries); audio hardware is recorded per set in the table below.

*Source: the linked MAME machine records in the [set-by-set metadata audit](../docs/MAME_METADATA_AUDIT.tsv).*


## Release notes — 1.0.1 (P101)

- Owner tested P101 on Analogue Pocket and approved it for public release on December 13, 2026.
- Final Blow: fixed the fitted 6bpp sprite-row corruption that caused vertical stripes across boxer portraits and fighters. Post-fit functional checks verified 768 row readouts and 12,288 pixels with zero mismatches, including 4bpp regression.
- Earlier hardware testing reported Don Doko Don, Growl, Dead Connection, Liquid Kids, Cameltry and Metal Black working well after flicker fixes.
- Quartus fit and constrained timing passed (+0.037 ns worst slack). The public ZIP retains the exact owner-tested bitstream.
- Full per-title and Dock/multiplayer qualification is not claimed. See [known issues](KNOWN_ISSUES.md).

## Game and MAME ROM catalogue

The released selection is the exact primary-set library from the upstream MRA descriptors, not a claim that every game has passed hardware validation. Years are as listed in those descriptors; regional copyright/release dates can differ.

| Game / selected version | Year | MAME ZIP | Original display |
| --- | ---: | --- | --- |
| Ah Eikou no Koshien (Japan) | 1990 | `koshien.zip` | Horizontal |
| Cameltry (World, YM2610) | 1989 | `cameltry.zip` | Horizontal |
| Crayon Shinchan Orato Asobo (Japan) | 1993 | `qcrayon2.zip` | Horizontal |
| Dead Connection (World) | 1992 | `deadconx.zip` | Horizontal |
| Dino Rex (World) | 1992 | `dinorex.zip` | Horizontal |
| Don Doko Don (World, rev 1) | 1989 | `dondokod.zip` | Horizontal |
| Drift Out (Europe) | 1991 | `driftout.zip` | Vertical (CCW) |
| Euro Champ '92 (World) | 1992 | `euroch92.zip` | Horizontal |
| Final Blow (World) | 1988 | `finalb.zip` | Horizontal |
| Football Champ / Euro Football Champ (World) | 1990 | `footchmp.zip` | Horizontal |
| Growl (World, Rev 1) | 1990 | `growl.zip` | Horizontal |
| Gun & Frontier (World) | 1990 | `gunfront.zip` | Vertical (CCW) |
| Liquid Kids (World) | 1990 | `liquidk.zip` | Horizontal |
| Mega Blast (World) | 1989 | `megablst.zip` | Horizontal |
| Metal Black (World) | 1991 | `metalb.zip` | Horizontal |
| PuLiRuLa (World, dual PCB) | 1991 | `pulirula.zip` | Horizontal |
| Quiz Chikyu Bouei Gun (Japan) | 1991 | `qzchikyu.zip` | Horizontal |
| Quiz Crayon Shinchan (Japan) | 1993 | `qcrayon.zip` | Horizontal |
| Quiz H.Q. (Japan) | 1990 | `quizhq.zip` | Horizontal |
| Quiz Jinsei Gekijoh (Japan) | 1992 | `qjinsei.zip` | Horizontal |
| Quiz Quest - Hime to Yuusha no Monogatari (Japan) | 1991 | `qzquest.zip` | Horizontal |
| Quiz Torimonochou (Japan) | 1990 | `qtorimon.zip` | Horizontal |
| Solitary Fighter (World) | 1991 | `solfigtr.zip` | Horizontal |
| Super Space Invaders '91 (World, rev 1) | 1990 | `ssi.zip` | Vertical (CCW) |
| The Ninja Kids (World) | 1990 | `ninjak.zip` | Horizontal |
| Thunder Fox (World, rev 1) | 1990 | `thundfox.zip` | Horizontal |

### Additional selectable ROM sets

These curated variants use the existing released FPGA hardware profiles. Parent ZIPs may be needed for split sets; availability in the builder is not a separate hardware-playtest claim.

| Game / variant | Matching MAME ZIP(s) |
| --- | --- |
| Cameltry (Japan) | `cameltryj.zip` + `cameltry.zip` |
| Dino Rex (Japan) | `dinorexj.zip` + `dinorex.zip` |
| Don Doko Don (Japan) | `dondokodj.zip` + `dondokod.zip` |
| Drift Out (Japan) | `driftoutj.zip` + `driftout.zip` |
| Euro Champ '92 (Japan) | `euroch92j.zip` + `euroch92.zip` |
| Final Blow (Japan) | `finalbj.zip` + `finalb.zip` |
| Hat Trick Hero (USA) | `htherou.zip` + `footchmp.zip` |
| Runark (Japan) | `runark.zip` + `growl.zip` |
| Gun & Frontier (Japan) | `gunfrontj.zip` + `gunfront.zip` |
| Mizubaku Daibouken (Japan) | `mizubaku.zip` + `liquidk.zip` |
| Mega Blast (Japan) | `megablstj.zip` + `megablst.zip` |
| Metal Black (Japan) | `metalbj.zip` + `metalb.zip` |
| PuLiRuLa (Japan) | `pulirulaj.zip` + `pulirula.zip` |
| Majestic Twelve (Japan) | `majest12j.zip` + `ssi.zip` |
| The Ninja Kids (Japan) | `ninjakj.zip` + `ninjak.zip` |
| Thunder Fox (Japan) | `thundfoxj.zip` + `thundfox.zip` |

<a name="guide-tips"></a>

## Play tips

- **Don Doko Don:** line up enemies before using the hammer; make the most of each platform.
- **Cameltry:** rotate the maze gradually to build momentum without overshooting turns.
- **Final Blow:** watch the other boxer's guard and timing before committing to a punch.
- **Metal Black:** collect energy and plan when to fire the beam.
- **Liquid Kids:** use the water attack to clear space and work through the platforms.
- **Growl:** keep moving and avoid being surrounded by enemies.

## Arcade board

The platform combines scrolling and scaling sprite hardware, multiple scrolling tile backgrounds, rotation/zoom effects on supported games, and Yamaha sound hardware. The Pocket port adapts the original memory architecture to the handheld's SDRAM and native video/controller interfaces. The original arcade orientation varies per title; rotation is title-specific; full per-title verification is not claimed.

[Upstream MiSTer core and hardware notes](https://github.com/MiSTer-devel/Arcade-TaitoF2_MiSTer) · [System 16 F2 hardware reference](https://www.system16.com/hardware.php?id=661)

<a name="guide-buttons"></a>

## Play controls

| Pocket | Default mapping |
| --- | --- |
| D-pad | Direction / game-specific movement |
| A / B / X / Y | Actions 1–4; per-title mapping |
| L | Action 5, where used |
| R | Pause |
| Select | Coin |
| Start | Start |

Actions, analog conversion and multi-player layouts vary by game. Per-title input presets are included. Dock is not marked supported; multiplayer is not separately qualified.

<a name="guide-install"></a>

## Pocket setup

**Released.** Download the [ROM-free core ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_F2/Taito_F2_Pocket.zip) and included Windows GUI ROM Builder. Supply your own lawful matching game archives, run the builder and install the generated assets. Read the [standard ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) for the installation process. No game ROMs are distributed here.

## Arcade gallery

These are development simulator captures, not photographs of a Pocket running the game.

### Don Doko Don — colourful castle intro

<img src="../docs/assets/arcade/taito-f2/don-doko-don.png" alt="Don Doko Don — colourful castle intro" width="480">

*P041 simulator capture.*

### Cameltry — rotate the maze, guide the ball

<img src="../docs/assets/arcade/taito-f2/cameltry.png" alt="Cameltry — rotate the maze, guide the ball" width="480">

*P041 simulator capture.*

### Final Blow — repaired fighter sprites

<img src="../docs/assets/arcade/taito-f2/final-blow.png" alt="Final Blow — repaired fighter sprites" width="480">

*P052 simulator capture.*

[Original Don Doko Don sales flyer](https://flyers.arcade-museum.com/videogames/show/3186) · [Taito official corporate logo reference](https://taito.co.jp/en/corporate/mission-vision)

<a name="guide-source"></a>

## Developer information

- Build source/framework_P101/ap_core.qpf with Quartus Prime Lite 17.0, target ap_core. The matching QSF/QIP, APF wrapper, constraints, source HDL and CPU implementation microcode are included; the latter are not arcade game ROMs.
- From source/framework_P101, run quartus_sh --flow compile ap_core -c ap_core. Bit-reverse each byte of the resulting compressed output_files/ap_core.rbf for Pocket bitstream.rbf_r. See [release receipt](RELEASE_RECEIPT.json) for exact tested hashes.
- Native GUI builder corresponding source and manifest: [source/rom_builder](source/rom_builder/).

## Credits

Original games and imagery: Taito and their respective rights holders. The colour marquee was supplied by BAZSET and features Don Doko Don characters. FPGA development builds on the [MiSTer-devel Taito F2 core](https://github.com/MiSTer-devel/Arcade-TaitoF2_MiSTer) and its contributors. Pocket adaptation and validation: BAZSET. [Corresponding source](source/) and [license notices](Licenses/) accompany this release. Original imagery and trademarks remain with their respective rights holders; this is not an official Taito product.

[Compatibility](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md) · [BAZSET arcade](https://bazset.github.io/OpenFPGA_BAZSET/#taito_f2)

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) · [X](https://x.com/bazset_)

**Happy Gaming!**

- [Slop Goblins Discord](https://discord.gg/epjZXhukK) ? community chat.

## Compatibility update

Compatibility update 1.0.1: Cameltry (Japan), Dino Rex (Japan), Don Doko Don (Japan), Drift Out (Japan), Euro Champ '92 (Japan), Final Blow (Japan), Hat Trick Hero (USA), Runark (Japan), Gun & Frontier (Japan), Mizubaku Daibouken (Japan), Mega Blast (Japan), Metal Black (Japan), PuLiRuLa (Japan), Majestic Twelve (Japan), The Ninja Kids (Japan), Thunder Fox (Japan). Existing FPGA bitstream unchanged. New ROMs are produced by the included Windows builder from your own MAME archives. No game ROMs included.
