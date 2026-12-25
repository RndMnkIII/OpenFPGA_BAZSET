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

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome

R-Type, R-Type II, Image Fight, Ninja Spirit, Hammerin' Harry and more of Irem M72, M81, M82, M84 and M85 in one Arcade Multi core. Owner-tested on Analogue Pocket. 14 games, 49 selectable sets. Pick another game from the core settings menu with **Arcade Game**. Vertical games keep their shape.

<a name="play-controls"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

<details><summary>View all 49 game/set screenshots</summary>

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/airduel"><img src="../docs/assets/references/irem_m72/mame/airduel.png" alt="Air Duel — original arcade gameplay screenshot" width="220"></a><br><b>Air Duel</b><br><a href="https://data.spludlow.co.uk/mame/machine/airduel">MAME set: airduel</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/airdueljm72"><img src="../docs/assets/references/irem_m72/mame/airdueljm72.png" alt="Air Duel (Japan, M72 Hardware) — original arcade gameplay screenshot" width="220"></a><br><b>Air Duel (Japan, M72 Hardware)</b><br><a href="https://data.spludlow.co.uk/mame/machine/airdueljm72">MAME set: airdueljm72</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/airduelu"><img src="../docs/assets/references/irem_m72/mame/airduelu.png" alt="Air Duel (US Location Test, M82 Hardware) — original arcade gameplay screenshot" width="220"></a><br><b>Air Duel (US Location Test, M82 Hardware)</b><br><a href="https://data.spludlow.co.uk/mame/machine/airduelu">MAME set: airduelu</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/airduelm72"><img src="../docs/assets/references/irem_m72/mame/airduelm72.png" alt="Air Duel (World, M72 Hardware) — original arcade gameplay screenshot" width="220"></a><br><b>Air Duel (World, M72 Hardware)</b><br><a href="https://data.spludlow.co.uk/mame/machine/airduelm72">MAME set: airduelm72</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gallopm72"><img src="../docs/assets/references/irem_m72/mame/gallopm72.png" alt="Armed Police Unit Gallop (Japan, M72 Hardware) — original arcade gameplay screenshot" width="220"></a><br><b>Armed Police Unit Gallop (Japan, M72 Hardware)</b><br><a href="https://data.spludlow.co.uk/mame/machine/gallopm72">MAME set: gallopm72</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gallop"><img src="../docs/assets/references/irem_m72/mame/gallop.png" alt="Armed Police Unit Gallop (Japan, M84 Hardware) — original arcade gameplay screenshot" width="220"></a><br><b>Armed Police Unit Gallop (Japan, M84 Hardware)</b><br><a href="https://data.spludlow.co.uk/mame/machine/gallop">MAME set: gallop</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/bchopper"><img src="../docs/assets/references/irem_m72/mame/bchopper.png" alt="Battle Chopper — original arcade gameplay screenshot" width="220"></a><br><b>Battle Chopper</b><br><a href="https://data.spludlow.co.uk/mame/machine/bchopper">MAME set: bchopper</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/cosmccop"><img src="../docs/assets/references/irem_m72/mame/cosmccop.png" alt="Cosmic Cop — original arcade gameplay screenshot" width="220"></a><br><b>Cosmic Cop</b><br><a href="https://data.spludlow.co.uk/mame/machine/cosmccop">MAME set: cosmccop</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dkgensanm72"><img src="../docs/assets/references/irem_m72/mame/dkgensanm72.png" alt="Daiku No Gensan (Japan, M72 Hardware) — original arcade gameplay screenshot" width="220"></a><br><b>Daiku No Gensan (Japan, M72 Hardware)</b><br><a href="https://data.spludlow.co.uk/mame/machine/dkgensanm72">MAME set: dkgensanm72</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dkgensanm82"><img src="../docs/assets/references/irem_m72/mame/dkgensanm82.png" alt="Daiku No Gensan (Japan, M82 Hardware) — original arcade gameplay screenshot" width="220"></a><br><b>Daiku No Gensan (Japan, M82 Hardware)</b><br><a href="https://data.spludlow.co.uk/mame/machine/dkgensanm82">MAME set: dkgensanm82</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dkgensan"><img src="../docs/assets/references/irem_m72/mame/dkgensan.png" alt="Daiku No Gensan (Japan, M84 Hardware, Set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Daiku No Gensan (Japan, M84 Hardware, Set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/dkgensan">MAME set: dkgensan</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dkgensana"><img src="../docs/assets/references/irem_m72/mame/dkgensana.png" alt="Daiku No Gensan (Japan, M84 Hardware, Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Daiku No Gensan (Japan, M84 Hardware, Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/dkgensana">MAME set: dkgensana</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dbreed"><img src="../docs/assets/references/irem_m72/mame/dbreed.png" alt="Dragon Breed — original arcade gameplay screenshot" width="220"></a><br><b>Dragon Breed</b><br><a href="https://data.spludlow.co.uk/mame/machine/dbreed">MAME set: dbreed</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dbreedjm72"><img src="../docs/assets/references/irem_m72/mame/dbreedjm72.png" alt="Dragon Breed (Japan, M72 Hardware) — original arcade gameplay screenshot" width="220"></a><br><b>Dragon Breed (Japan, M72 Hardware)</b><br><a href="https://data.spludlow.co.uk/mame/machine/dbreedjm72">MAME set: dbreedjm72</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dbreedm72"><img src="../docs/assets/references/irem_m72/mame/dbreedm72.png" alt="Dragon Breed (World, M72 Hardware) — original arcade gameplay screenshot" width="220"></a><br><b>Dragon Breed (World, M72 Hardware)</b><br><a href="https://data.spludlow.co.uk/mame/machine/dbreedm72">MAME set: dbreedm72</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hharry"><img src="../docs/assets/references/irem_m72/mame/hharry.png" alt="Hammerin&#x27; Harry — original arcade gameplay screenshot" width="220"></a><br><b>Hammerin&#x27; Harry</b><br><a href="https://data.spludlow.co.uk/mame/machine/hharry">MAME set: hharry</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hharryb2"><img src="../docs/assets/references/irem_m72/mame/hharryb2.png" alt="Hammerin&#x27; Harry (Playmark Bootleg) — original arcade gameplay screenshot" width="220"></a><br><b>Hammerin&#x27; Harry (Playmark Bootleg)</b><br><a href="https://data.spludlow.co.uk/mame/machine/hharryb2">MAME set: hharryb2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hharryu"><img src="../docs/assets/references/irem_m72/mame/hharryu.png" alt="Hammerin&#x27; Harry (US, M84 Hardware) — original arcade gameplay screenshot" width="220"></a><br><b>Hammerin&#x27; Harry (US, M84 Hardware)</b><br><a href="https://data.spludlow.co.uk/mame/machine/hharryu">MAME set: hharryu</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hharryb"><img src="../docs/assets/references/irem_m72/mame/hharryb.png" alt="Hammerin&#x27; Harry (World, M84 Hardware Bootleg) — original arcade gameplay screenshot" width="220"></a><br><b>Hammerin&#x27; Harry (World, M84 Hardware Bootleg)</b><br><a href="https://data.spludlow.co.uk/mame/machine/hharryb">MAME set: hharryb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/imgfight"><img src="../docs/assets/references/irem_m72/mame/imgfight.png" alt="Image Fight — original arcade gameplay screenshot" width="220"></a><br><b>Image Fight</b><br><a href="https://data.spludlow.co.uk/mame/machine/imgfight">MAME set: imgfight</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/imgfightj"><img src="../docs/assets/references/irem_m72/mame/imgfightj.png" alt="Image Fight (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Image Fight (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/imgfightj">MAME set: imgfightj</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/imgfightjb"><img src="../docs/assets/references/irem_m72/mame/imgfightjb.png" alt="Image Fight (Japan, Bootleg) — original arcade gameplay screenshot" width="220"></a><br><b>Image Fight (Japan, Bootleg)</b><br><a href="https://data.spludlow.co.uk/mame/machine/imgfightjb">MAME set: imgfightjb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/kengoj"><img src="../docs/assets/references/irem_m72/mame/kengoj.png" alt="Ken-Go (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Ken-Go (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/kengoj">MAME set: kengoj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/kengo"><img src="../docs/assets/references/irem_m72/mame/kengo.png" alt="Ken-Go (World) — original arcade gameplay screenshot" width="220"></a><br><b>Ken-Go (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/kengo">MAME set: kengo</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/loht"><img src="../docs/assets/references/irem_m72/mame/loht.png" alt="Legend Of Hero Tonma — original arcade gameplay screenshot" width="220"></a><br><b>Legend Of Hero Tonma</b><br><a href="https://data.spludlow.co.uk/mame/machine/loht">MAME set: loht</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/lohtj"><img src="../docs/assets/references/irem_m72/mame/lohtj.png" alt="Legend Of Hero Tonma (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Legend Of Hero Tonma (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/lohtj">MAME set: lohtj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/lohtb2"><img src="../docs/assets/references/irem_m72/mame/lohtb2.png" alt="Legend Of Hero Tonma (Japan, Bootleg With I8751) — original arcade gameplay screenshot" width="220"></a><br><b>Legend Of Hero Tonma (Japan, Bootleg With I8751)</b><br><a href="https://data.spludlow.co.uk/mame/machine/lohtb2">MAME set: lohtb2</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/lohtb3"><img src="../docs/assets/references/irem_m72/mame/lohtb3.png" alt="Legend Of Hero Tonma (World, Bootleg With I8751) — original arcade gameplay screenshot" width="220"></a><br><b>Legend Of Hero Tonma (World, Bootleg With I8751)</b><br><a href="https://data.spludlow.co.uk/mame/machine/lohtb3">MAME set: lohtb3</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ltswords"><img src="../docs/assets/references/irem_m72/mame/ltswords.png" alt="Lightning Swords — original arcade gameplay screenshot" width="220"></a><br><b>Lightning Swords</b><br><a href="https://data.spludlow.co.uk/mame/machine/ltswords">MAME set: ltswords</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/majtitle"><img src="../docs/assets/references/irem_m72/mame/majtitle.png" alt="Major Title — original arcade gameplay screenshot" width="220"></a><br><b>Major Title</b><br><a href="https://data.spludlow.co.uk/mame/machine/majtitle">MAME set: majtitle</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/majtitlej"><img src="../docs/assets/references/irem_m72/mame/majtitlej.png" alt="Major Title (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Major Title (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/majtitlej">MAME set: majtitlej</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mrheli"><img src="../docs/assets/references/irem_m72/mame/mrheli.png" alt="Mr. HELI No Daibouken (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Mr. HELI No Daibouken (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/mrheli">MAME set: mrheli</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/nspirit"><img src="../docs/assets/references/irem_m72/mame/nspirit.png" alt="Ninja Spirit — original arcade gameplay screenshot" width="220"></a><br><b>Ninja Spirit</b><br><a href="https://data.spludlow.co.uk/mame/machine/nspirit">MAME set: nspirit</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/poundfor"><img src="../docs/assets/references/irem_m72/mame/poundfor.png" alt="Pound For Pound — original arcade gameplay screenshot" width="220"></a><br><b>Pound For Pound</b><br><a href="https://data.spludlow.co.uk/mame/machine/poundfor">MAME set: poundfor</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/poundforj"><img src="../docs/assets/references/irem_m72/mame/poundforj.png" alt="Pound For Pound (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Pound For Pound (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/poundforj">MAME set: poundforj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/poundforu"><img src="../docs/assets/references/irem_m72/mame/poundforu.png" alt="Pound For Pound (US) — original arcade gameplay screenshot" width="220"></a><br><b>Pound For Pound (US)</b><br><a href="https://data.spludlow.co.uk/mame/machine/poundforu">MAME set: poundforu</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rtype"><img src="../docs/assets/references/irem_m72/mame/rtype.png" alt="R-Type — original arcade gameplay screenshot" width="220"></a><br><b>R-Type</b><br><a href="https://data.spludlow.co.uk/mame/machine/rtype">MAME set: rtype</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rtypejp"><img src="../docs/assets/references/irem_m72/mame/rtypejp.png" alt="R-Type (Japan Prototype) — original arcade gameplay screenshot" width="220"></a><br><b>R-Type (Japan Prototype)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rtypejp">MAME set: rtypejp</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rtypej"><img src="../docs/assets/references/irem_m72/mame/rtypej.png" alt="R-Type (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>R-Type (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rtypej">MAME set: rtypej</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rtypem82b"><img src="../docs/assets/references/irem_m72/mame/rtypem82b.png" alt="R-Type (Japan, Bootleg M82 Conversion) — original arcade gameplay screenshot" width="220"></a><br><b>R-Type (Japan, Bootleg M82 Conversion)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rtypem82b">MAME set: rtypem82b</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rtypeu"><img src="../docs/assets/references/irem_m72/mame/rtypeu.png" alt="R-Type (US) — original arcade gameplay screenshot" width="220"></a><br><b>R-Type (US)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rtypeu">MAME set: rtypeu</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rtypeb"><img src="../docs/assets/references/irem_m72/mame/rtypeb.png" alt="R-Type (World Bootleg) — original arcade gameplay screenshot" width="220"></a><br><b>R-Type (World Bootleg)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rtypeb">MAME set: rtypeb</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rtype2"><img src="../docs/assets/references/irem_m72/mame/rtype2.png" alt="R-Type II — original arcade gameplay screenshot" width="220"></a><br><b>R-Type II</b><br><a href="https://data.spludlow.co.uk/mame/machine/rtype2">MAME set: rtype2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rtype2j"><img src="../docs/assets/references/irem_m72/mame/rtype2j.png" alt="R-Type II (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>R-Type II (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rtype2j">MAME set: rtype2j</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rtype2m82b"><img src="../docs/assets/references/irem_m72/mame/rtype2m82b.png" alt="R-Type II (Japan, Bootleg M82 Conversion) — original arcade gameplay screenshot" width="220"></a><br><b>R-Type II (Japan, Bootleg M82 Conversion)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rtype2m82b">MAME set: rtype2m82b</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rtype2jc"><img src="../docs/assets/references/irem_m72/mame/rtype2jc.png" alt="R-Type II (Japan, Revision C) — original arcade gameplay screenshot" width="220"></a><br><b>R-Type II (Japan, Revision C)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rtype2jc">MAME set: rtype2jc</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/nspiritj"><img src="../docs/assets/references/irem_m72/mame/nspiritj.png" alt="Saigo No Nindou (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Saigo No Nindou (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/nspiritj">MAME set: nspiritj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/xmultipl"><img src="../docs/assets/references/irem_m72/mame/xmultipl.png" alt="X Multiply — original arcade gameplay screenshot" width="220"></a><br><b>X Multiply</b><br><a href="https://data.spludlow.co.uk/mame/machine/xmultipl">MAME set: xmultipl</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/xmultiplm72"><img src="../docs/assets/references/irem_m72/mame/xmultiplm72.png" alt="X Multiply (Japan, M72 Hardware) — original arcade gameplay screenshot" width="220"></a><br><b>X Multiply (Japan, M72 Hardware)</b><br><a href="https://data.spludlow.co.uk/mame/machine/xmultiplm72">MAME set: xmultiplm72</a></td></tr>
</table>

</details>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

<details><summary>View MAME data for all 49 supported sets</summary>

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/airdueljm72">airdueljm72</a></td><td>Air Duel (Japan, M72 hardware)</td><td>1990</td><td>Irem</td><td>2</td><td>384×256, rotate 270°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/airduelu">airduelu</a></td><td>Air Duel (US location test, M82 hardware)</td><td>1990</td><td>Irem America</td><td>2</td><td>384×256, rotate 270°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/airduelm72">airduelm72</a></td><td>Air Duel (World, M72 hardware)</td><td>1990</td><td>Irem</td><td>2</td><td>384×256, rotate 270°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/airduel">airduel</a></td><td>Air Duel (World, M82 hardware)</td><td>1990</td><td>Irem</td><td>2</td><td>384×256, rotate 270°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gallopm72">gallopm72</a></td><td>Armed Police Unit Gallop (Japan, M72 hardware)</td><td>1991</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gallop">gallop</a></td><td>Armed Police Unit Gallop (Japan, M84 hardware)</td><td>1991</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V35 @ 16.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/bchopper">bchopper</a></td><td>Battle Chopper (World)</td><td>1987</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/cosmccop">cosmccop</a></td><td>Cosmic Cop (World)</td><td>1991</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V35 @ 16.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dkgensanm72">dkgensanm72</a></td><td>Daiku no Gensan (Japan, M72 hardware)</td><td>1990</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dkgensanm82">dkgensanm82</a></td><td>Daiku no Gensan (Japan, M82 hardware)</td><td>1990</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dkgensan">dkgensan</a></td><td>Daiku no Gensan (Japan, M84 hardware, set 1)</td><td>1990</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dkgensana">dkgensana</a></td><td>Daiku no Gensan (Japan, M84 hardware, set 2)</td><td>1990</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dbreedjm72">dbreedjm72</a></td><td>Dragon Breed (Japan, M72 hardware)</td><td>1989</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dbreedm72">dbreedm72</a></td><td>Dragon Breed (World, M72 hardware)</td><td>1989</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dbreed">dbreed</a></td><td>Dragon Breed (World, M81 hardware)</td><td>1989</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hharryb2">hharryb2</a></td><td>Hammerin&#x27; Harry (Playmark bootleg)</td><td>1990</td><td>bootleg (Playmark)</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hharryu">hharryu</a></td><td>Hammerin&#x27; Harry (US, M84 hardware)</td><td>1990</td><td>Irem America</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hharry">hharry</a></td><td>Hammerin&#x27; Harry (World, M81 hardware)</td><td>1990</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hharryb">hharryb</a></td><td>Hammerin&#x27; Harry (World, M84 hardware bootleg)</td><td>1990</td><td>bootleg</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/imgfightj">imgfightj</a></td><td>Image Fight (Japan)</td><td>1988</td><td>Irem</td><td>2</td><td>384×256, rotate 270°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/imgfightjb">imgfightjb</a></td><td>Image Fight (Japan, bootleg)</td><td>1988</td><td>Irem</td><td>2</td><td>384×256, rotate 270°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 80C31 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/imgfight">imgfight</a></td><td>Image Fight (World)</td><td>1988</td><td>Irem</td><td>2</td><td>384×256, rotate 270°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/kengoj">kengoj</a></td><td>Ken-Go (Japan)</td><td>1991</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V35 @ 16.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/kengo">kengo</a></td><td>Ken-Go (World)</td><td>1991</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V35 @ 16.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/lohtj">lohtj</a></td><td>Legend of Hero Tonma (Japan)</td><td>1989</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/lohtb2">lohtb2</a></td><td>Legend of Hero Tonma (Japan, bootleg with i8751)</td><td>1989</td><td>bootleg</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/loht">loht</a></td><td>Legend of Hero Tonma (World)</td><td>1989</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/lohtb3">lohtb3</a></td><td>Legend of Hero Tonma (World, bootleg with i8751)</td><td>1997</td><td>bootleg</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ltswords">ltswords</a></td><td>Lightning Swords (World)</td><td>1991</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V35 @ 16.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/majtitlej">majtitlej</a></td><td>Major Title (Japan)</td><td>1990</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/majtitle">majtitle</a></td><td>Major Title (World)</td><td>1990</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mrheli">mrheli</a></td><td>Mr. HELI no Daibouken (Japan)</td><td>1987</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/nspirit">nspirit</a></td><td>Ninja Spirit (World)</td><td>1988</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/poundforj">poundforj</a></td><td>Pound for Pound (Japan)</td><td>1990</td><td>Irem</td><td>2</td><td>384×256, rotate 270°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>trackball, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/poundforu">poundforu</a></td><td>Pound for Pound (US)</td><td>1990</td><td>Irem America</td><td>2</td><td>384×256, rotate 270°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>trackball, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/poundfor">poundfor</a></td><td>Pound for Pound (World)</td><td>1990</td><td>Irem</td><td>2</td><td>384×256, rotate 270°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>trackball, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rtypejp">rtypejp</a></td><td>R-Type (Japan prototype)</td><td>1987</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rtypej">rtypej</a></td><td>R-Type (Japan)</td><td>1987</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rtypem82b">rtypem82b</a></td><td>R-Type (Japan, bootleg M82 conversion)</td><td>2009</td><td>bootleg</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rtypeu">rtypeu</a></td><td>R-Type (US)</td><td>1987</td><td>Irem (Nintendo of America license)</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rtypeb">rtypeb</a></td><td>R-Type (World bootleg)</td><td>1987</td><td>bootleg</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rtype">rtype</a></td><td>R-Type (World)</td><td>1987</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rtype2j">rtype2j</a></td><td>R-Type II (Japan)</td><td>1989</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rtype2m82b">rtype2m82b</a></td><td>R-Type II (Japan, bootleg M82 conversion)</td><td>1997</td><td>bootleg</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rtype2jc">rtype2jc</a></td><td>R-Type II (Japan, revision C)</td><td>1989</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rtype2">rtype2</a></td><td>R-Type II (World)</td><td>1989</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/nspiritj">nspiritj</a></td><td>Saigo no Nindou (Japan)</td><td>1988</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/xmultiplm72">xmultiplm72</a></td><td>X Multiply (Japan, M72 hardware)</td><td>1989</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz; Intel 8751 @ 8.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/xmultipl">xmultipl</a></td><td>X Multiply (World, M81 hardware)</td><td>1989</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>NEC V30 @ 8.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; 8-Bit R-2R DAC</td><td>joy 8-way, 4 button(s)</td></tr>
</tbody></table>

</details>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [IremM72_Pocket.zip](IremM72_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 |
|---|---|
| A | Fire |
| B | Button 2 |
| X | Button 3 |
| Y | Button 4 |
| Select | Coin |
| Start | Start |
| L | 2P Start |
| R | Pause |

*Packaged definition: Cores/bazset.IremM72/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="guide-history"></a>

## Did you know?

- The MAME reference covers **49 ROM-set entries**. Regional, revision, bootleg and prototype variants may be separate entries rather than separate game families.
- The MAME year fields run from **1987** (Battle Chopper (World)) to **2009** (R-Type (Japan, bootleg M82 conversion)). These fields can include bootleg, hack or prototype records and are not necessarily a release chronology.
- The most frequent manufacturer field is **Irem** (38/49 entries).
- The most common listed CPU is **NEC V30** (44/49 entries); audio hardware is recorded per set in the table below.

*Source: the linked MAME machine records in the [set-by-set metadata audit](../docs/MAME_METADATA_AUDIT.tsv).*


<a name="guide-tips"></a>

## Playing tips

- Pocket button reference: A = Fire; B = Button 2; X = Button 3; Y = Button 4; L = 2P Start; R = Pause; Start = Start; Select = Coin. The full shipped mapping, including other controllers, is in the table above.
- Check the matching MAME row for the selected game before playing: original joystick types and button counts vary between sets.

*Pocket assignments are taken from the input.json inside the shipped ZIP; original cabinet controls come from the linked MAME records.*


<a name="guide-buttons"></a>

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

<a name="guide-install"></a>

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

<a name="guide-source"></a>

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
