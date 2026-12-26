<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OPENFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#namcosystem1"><img src="../docs/assets/arcade/namcosystem1/marquee-color.jpg" alt="Namco System 1 Multicore arcade marquee" width="800"></a>

# Namco System 1 Multicore

**NAMCO SYSTEM 1 + SYSTEM 86 · 1986–1991 · ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-1.0.0-8b5cf6?style=for-the-badge) ![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-Released-22863a?style=for-the-badge)

**1.0.0 · Released December 25, 2026 · Arcade Multi**

[![Download core](https://img.shields.io/badge/DOWNLOAD-ROM--FREE_CORE_ZIP-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NamcoSystem1/NamcoSystem1_Pocket.zip)

[![Download ROM Builder](https://img.shields.io/badge/DOWNLOAD-WINDOWS_ROM_BUILDER-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NamcoSystem1/BAZSET_NamcoSystem1_ROM_Builder.exe)

[Installation](#pocket-setup) · [Controls](#play-controls) · [Playing tips](#play-tips) · [Hardware](#arcade-board) · [Supported games](#arcade-gallery) · [MRA recipes](mra/README.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) · [X / Twitter](https://x.com/bazset_) · [Discord](https://discord.gg/epjZXhukK) · [All BAZSET cores](../)

</div>

**ROM generation:** Use the included Windows ROM Builder or the 51 offline [MRA conversion recipes](mra/README.md). The package contains the core and tools only; supply your own legally obtained MAME ROM archives.

---

## At a glance

[Welcome](#welcome) · [Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#namcosystem1) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 · 51 selectable MRA sets · 2 Namco board families · ROM-free package**

<a name="welcome"></a>

## 🕹️ Welcome to Namco System 1 Multicore

Bring a broad slice of Namco's late-1980s arcade catalogue to the Analogue Pocket. This release combines **Namco System 1** and **Namco System 86** in one openFPGA Arcade Multi entry, with 51 selectable MRA game and revision sets.

The lineup includes arcade favourites such as *Rolling Thunder*, *Splatterhouse*, *Galaga '88*, *Pac-Mania* and *Dragon Spirit*, alongside sports, action, puzzle and other Namco releases. Select a game from the core's **Arcade Game** setting rather than installing a separate core for every title.

The release is **owner-tested on Analogue Pocket**. The testing record is deliberately specific: the T08 release bitstreams match the tested build, all 51 ROM-builder outputs match the tested ROM outputs, and all 51 MRA recipes match the builder output. This does not mean every game has been individually play-tested. See [Testing and known limits](#testing).

**Quick links:** [Public Pocket Manager](https://bazset.github.io/OpenFPGA_BAZSET/pocket-manager/) · [Compatibility dashboard](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

<details><summary>View all 51 game/set screenshots</summary>

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/bakutotu"><img src="../docs/assets/references/namco_system1/mame/bakutotu.png" alt="Bakutotsu Kijuutei — original arcade gameplay screenshot" width="220"></a><br><b>Bakutotsu Kijuutei</b><br><a href="https://data.spludlow.co.uk/mame/machine/bakutotu">MAME set: bakutotu</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/berabohm"><img src="../docs/assets/references/namco_system1/mame/berabohm.png" alt="Chou Zetsurinjin Berabowman — original arcade gameplay screenshot" width="220"></a><br><b>Chou Zetsurinjin Berabowman</b><br><a href="https://data.spludlow.co.uk/mame/machine/berabohm">MAME set: berabohm</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/berabohmb"><img src="../docs/assets/references/namco_system1/mame/berabohmb.png" alt="Chou Zetsurinjin Berabowman (Japan, Rev B) — original arcade gameplay screenshot" width="220"></a><br><b>Chou Zetsurinjin Berabowman (Japan, Rev B)</b><br><a href="https://data.spludlow.co.uk/mame/machine/berabohmb">MAME set: berabohmb</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/blastoff"><img src="../docs/assets/references/namco_system1/mame/blastoff.png" alt="Blast Off — original arcade gameplay screenshot" width="220"></a><br><b>Blast Off</b><br><a href="https://data.spludlow.co.uk/mame/machine/blastoff">MAME set: blastoff</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/blazer"><img src="../docs/assets/references/namco_system1/mame/blazer.png" alt="Blazer — original arcade gameplay screenshot" width="220"></a><br><b>Blazer</b><br><a href="https://data.spludlow.co.uk/mame/machine/blazer">MAME set: blazer</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/boxyboy"><img src="../docs/assets/references/namco_system1/mame/boxyboy.png" alt="Boxy Boy — original arcade gameplay screenshot" width="220"></a><br><b>Boxy Boy</b><br><a href="https://data.spludlow.co.uk/mame/machine/boxyboy">MAME set: boxyboy</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/boxyboya"><img src="../docs/assets/references/namco_system1/mame/boxyboya.png" alt="Boxy Boy (SB) — original arcade gameplay screenshot" width="220"></a><br><b>Boxy Boy (SB)</b><br><a href="https://data.spludlow.co.uk/mame/machine/boxyboya">MAME set: boxyboya</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dangseed"><img src="../docs/assets/references/namco_system1/mame/dangseed.png" alt="Dangerous Seed — original arcade gameplay screenshot" width="220"></a><br><b>Dangerous Seed</b><br><a href="https://data.spludlow.co.uk/mame/machine/dangseed">MAME set: dangseed</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dspirit"><img src="../docs/assets/references/namco_system1/mame/dspirit.png" alt="Dragon Spirit — original arcade gameplay screenshot" width="220"></a><br><b>Dragon Spirit</b><br><a href="https://data.spludlow.co.uk/mame/machine/dspirit">MAME set: dspirit</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dspirit1"><img src="../docs/assets/references/namco_system1/mame/dspirit1.png" alt="Dragon Spirit (Old Version (DS1)) — original arcade gameplay screenshot" width="220"></a><br><b>Dragon Spirit (Old Version (DS1))</b><br><a href="https://data.spludlow.co.uk/mame/machine/dspirit1">MAME set: dspirit1</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dspirit2"><img src="../docs/assets/references/namco_system1/mame/dspirit2.png" alt="Dragon Spirit (DS2) — original arcade gameplay screenshot" width="220"></a><br><b>Dragon Spirit (DS2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/dspirit2">MAME set: dspirit2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/faceoff"><img src="../docs/assets/references/namco_system1/mame/faceoff.png" alt="Face Off — original arcade gameplay screenshot" width="220"></a><br><b>Face Off</b><br><a href="https://data.spludlow.co.uk/mame/machine/faceoff">MAME set: faceoff</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galaga88"><img src="../docs/assets/references/namco_system1/mame/galaga88.png" alt="Galaga &#x27;88 — original arcade gameplay screenshot" width="220"></a><br><b>Galaga &#x27;88</b><br><a href="https://data.spludlow.co.uk/mame/machine/galaga88">MAME set: galaga88</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galaga88a"><img src="../docs/assets/references/namco_system1/mame/galaga88a.png" alt="Galaga &#x27;88 (02-03-88) — original arcade gameplay screenshot" width="220"></a><br><b>Galaga &#x27;88 (02-03-88)</b><br><a href="https://data.spludlow.co.uk/mame/machine/galaga88a">MAME set: galaga88a</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galaga88j"><img src="../docs/assets/references/namco_system1/mame/galaga88j.png" alt="Galaga &#x27;88 (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Galaga &#x27;88 (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/galaga88j">MAME set: galaga88j</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/genpeitd"><img src="../docs/assets/references/namco_system1/mame/genpeitd.png" alt="Genpei ToumaDen — original arcade gameplay screenshot" width="220"></a><br><b>Genpei ToumaDen</b><br><a href="https://data.spludlow.co.uk/mame/machine/genpeitd">MAME set: genpeitd</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hopmappy"><img src="../docs/assets/references/namco_system1/mame/hopmappy.png" alt="Hopping Mappy — original arcade gameplay screenshot" width="220"></a><br><b>Hopping Mappy</b><br><a href="https://data.spludlow.co.uk/mame/machine/hopmappy">MAME set: hopmappy</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mmaze"><img src="../docs/assets/references/namco_system1/mame/mmaze.png" alt="Marchen Maze — original arcade gameplay screenshot" width="220"></a><br><b>Marchen Maze</b><br><a href="https://data.spludlow.co.uk/mame/machine/mmaze">MAME set: mmaze</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mmaze2"><img src="../docs/assets/references/namco_system1/mame/mmaze2.png" alt="Marchen Maze (Japan, Hack) — original arcade gameplay screenshot" width="220"></a><br><b>Marchen Maze (Japan, Hack)</b><br><a href="https://data.spludlow.co.uk/mame/machine/mmaze2">MAME set: mmaze2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pacmania"><img src="../docs/assets/references/namco_system1/mame/pacmania.png" alt="Pac-Mania — original arcade gameplay screenshot" width="220"></a><br><b>Pac-Mania</b><br><a href="https://data.spludlow.co.uk/mame/machine/pacmania">MAME set: pacmania</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pacmaniaj"><img src="../docs/assets/references/namco_system1/mame/pacmaniaj.png" alt="Pac-Mania (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Pac-Mania (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/pacmaniaj">MAME set: pacmaniaj</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pacmaniao"><img src="../docs/assets/references/namco_system1/mame/pacmaniao.png" alt="Pac-Mania (111187 Sound Program) — original arcade gameplay screenshot" width="220"></a><br><b>Pac-Mania (111187 Sound Program)</b><br><a href="https://data.spludlow.co.uk/mame/machine/pacmaniao">MAME set: pacmaniao</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pistoldm"><img src="../docs/assets/references/namco_system1/mame/pistoldm.png" alt="Pistol Daimyo No Bouken — original arcade gameplay screenshot" width="220"></a><br><b>Pistol Daimyo No Bouken</b><br><a href="https://data.spludlow.co.uk/mame/machine/pistoldm">MAME set: pistoldm</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/puzlclub"><img src="../docs/assets/references/namco_system1/mame/puzlclub.png" alt="Puzzle Club — original arcade gameplay screenshot" width="220"></a><br><b>Puzzle Club</b><br><a href="https://data.spludlow.co.uk/mame/machine/puzlclub">MAME set: puzlclub</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/quester"><img src="../docs/assets/references/namco_system1/mame/quester.png" alt="Quester — original arcade gameplay screenshot" width="220"></a><br><b>Quester</b><br><a href="https://data.spludlow.co.uk/mame/machine/quester">MAME set: quester</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/questers"><img src="../docs/assets/references/namco_system1/mame/questers.png" alt="Quester Special Edition (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Quester Special Edition (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/questers">MAME set: questers</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/roishtar"><img src="../docs/assets/references/namco_system1/mame/roishtar.png" alt="The Return Of Ishtar — original arcade gameplay screenshot" width="220"></a><br><b>The Return Of Ishtar</b><br><a href="https://data.spludlow.co.uk/mame/machine/roishtar">MAME set: roishtar</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rompers"><img src="../docs/assets/references/namco_system1/mame/rompers.png" alt="Rompers — original arcade gameplay screenshot" width="220"></a><br><b>Rompers</b><br><a href="https://data.spludlow.co.uk/mame/machine/rompers">MAME set: rompers</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/romperso"><img src="../docs/assets/references/namco_system1/mame/romperso.png" alt="Rompers (Japan, Old Version) — original arcade gameplay screenshot" width="220"></a><br><b>Rompers (Japan, Old Version)</b><br><a href="https://data.spludlow.co.uk/mame/machine/romperso">MAME set: romperso</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rthunder"><img src="../docs/assets/references/namco_system1/mame/rthunder.png" alt="Rolling Thunder — original arcade gameplay screenshot" width="220"></a><br><b>Rolling Thunder</b><br><a href="https://data.spludlow.co.uk/mame/machine/rthunder">MAME set: rthunder</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rthunder0"><img src="../docs/assets/references/namco_system1/mame/rthunder0.png" alt="Rolling Thunder (Oldest) — original arcade gameplay screenshot" width="220"></a><br><b>Rolling Thunder (Oldest)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rthunder0">MAME set: rthunder0</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rthunder1"><img src="../docs/assets/references/namco_system1/mame/rthunder1.png" alt="Rolling Thunder (Rev 1) — original arcade gameplay screenshot" width="220"></a><br><b>Rolling Thunder (Rev 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rthunder1">MAME set: rthunder1</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rthunder2"><img src="../docs/assets/references/namco_system1/mame/rthunder2.png" alt="Rolling Thunder (Rev 2) — original arcade gameplay screenshot" width="220"></a><br><b>Rolling Thunder (Rev 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rthunder2">MAME set: rthunder2</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rthundera"><img src="../docs/assets/references/namco_system1/mame/rthundera.png" alt="Rolling Thunder (Rev 3, Hack) — original arcade gameplay screenshot" width="220"></a><br><b>Rolling Thunder (Rev 3, Hack)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rthundera">MAME set: rthundera</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/shadowld"><img src="../docs/assets/references/namco_system1/mame/shadowld.png" alt="Shadowland — original arcade gameplay screenshot" width="220"></a><br><b>Shadowland</b><br><a href="https://data.spludlow.co.uk/mame/machine/shadowld">MAME set: shadowld</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/skykiddx"><img src="../docs/assets/references/namco_system1/mame/skykiddx.png" alt="Sky Kid Deluxe — original arcade gameplay screenshot" width="220"></a><br><b>Sky Kid Deluxe</b><br><a href="https://data.spludlow.co.uk/mame/machine/skykiddx">MAME set: skykiddx</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/skykiddxo"><img src="../docs/assets/references/namco_system1/mame/skykiddxo.png" alt="Sky Kid Deluxe (Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Sky Kid Deluxe (Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/skykiddxo">MAME set: skykiddxo</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/soukobdx"><img src="../docs/assets/references/namco_system1/mame/soukobdx.png" alt="Souko Ban Deluxe (Japan, SB1) — original arcade gameplay screenshot" width="220"></a><br><b>Souko Ban Deluxe (Japan, SB1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/soukobdx">MAME set: soukobdx</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/splatter"><img src="../docs/assets/references/namco_system1/mame/splatter.png" alt="Splatterhouse — original arcade gameplay screenshot" width="220"></a><br><b>Splatterhouse</b><br><a href="https://data.spludlow.co.uk/mame/machine/splatter">MAME set: splatter</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/splatter2"><img src="../docs/assets/references/namco_system1/mame/splatter2.png" alt="Splatterhouse (World, Old Version (SH2)) — original arcade gameplay screenshot" width="220"></a><br><b>Splatterhouse (World, Old Version (SH2))</b><br><a href="https://data.spludlow.co.uk/mame/machine/splatter2">MAME set: splatter2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/splatterj"><img src="../docs/assets/references/namco_system1/mame/splatterj.png" alt="Splatterhouse (Japan, SH1) — original arcade gameplay screenshot" width="220"></a><br><b>Splatterhouse (Japan, SH1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/splatterj">MAME set: splatterj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/tankfrce"><img src="../docs/assets/references/namco_system1/mame/tankfrce.png" alt="Tank Force — original arcade gameplay screenshot" width="220"></a><br><b>Tank Force</b><br><a href="https://data.spludlow.co.uk/mame/machine/tankfrce">MAME set: tankfrce</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/tankfrce4"><img src="../docs/assets/references/namco_system1/mame/tankfrce4.png" alt="Tank Force (US, 4 Players) — original arcade gameplay screenshot" width="220"></a><br><b>Tank Force (US, 4 Players)</b><br><a href="https://data.spludlow.co.uk/mame/machine/tankfrce4">MAME set: tankfrce4</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/tankfrcej"><img src="../docs/assets/references/namco_system1/mame/tankfrcej.png" alt="Tank Force (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Tank Force (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/tankfrcej">MAME set: tankfrcej</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wldcourt"><img src="../docs/assets/references/namco_system1/mame/wldcourt.png" alt="Pro Tennis World Court — original arcade gameplay screenshot" width="220"></a><br><b>Pro Tennis World Court</b><br><a href="https://data.spludlow.co.uk/mame/machine/wldcourt">MAME set: wldcourt</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wndrmomo"><img src="../docs/assets/references/namco_system1/mame/wndrmomo.png" alt="Wonder Momo — original arcade gameplay screenshot" width="220"></a><br><b>Wonder Momo</b><br><a href="https://data.spludlow.co.uk/mame/machine/wndrmomo">MAME set: wndrmomo</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ws"><img src="../docs/assets/references/namco_system1/mame/ws.png" alt="Pro Yakyuu World Stadium — original arcade gameplay screenshot" width="220"></a><br><b>Pro Yakyuu World Stadium</b><br><a href="https://data.spludlow.co.uk/mame/machine/ws">MAME set: ws</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ws89"><img src="../docs/assets/references/namco_system1/mame/ws89.png" alt="Pro Yakyuu World Stadium &#x27;89 (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Pro Yakyuu World Stadium &#x27;89 (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ws89">MAME set: ws89</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ws90"><img src="../docs/assets/references/namco_system1/mame/ws90.png" alt="Pro Yakyuu World Stadium &#x27;90 (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Pro Yakyuu World Stadium &#x27;90 (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ws90">MAME set: ws90</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/youkaidk1"><img src="../docs/assets/references/namco_system1/mame/youkaidk1.png" alt="Youkai Douchuuki (Japan, Old Version (YD1)) — original arcade gameplay screenshot" width="220"></a><br><b>Youkai Douchuuki (Japan, Old Version (YD1))</b><br><a href="https://data.spludlow.co.uk/mame/machine/youkaidk1">MAME set: youkaidk1</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/youkaidk2"><img src="../docs/assets/references/namco_system1/mame/youkaidk2.png" alt="Youkai Douchuuki (Japan, New Version (YD2, Rev B)) — original arcade gameplay screenshot" width="220"></a><br><b>Youkai Douchuuki (Japan, New Version (YD2, Rev B))</b><br><a href="https://data.spludlow.co.uk/mame/machine/youkaidk2">MAME set: youkaidk2</a></td></tr>
</table>

</details>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

<details><summary>View MAME data for all 51 supported sets</summary>

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/bakutotu">bakutotu</a></td><td>Bakutotsu Kijuutei</td><td>1988</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/berabohm">berabohm</a></td><td>Chou Zetsurinjin Berabowman (Japan, Rev C)</td><td>1988</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 6 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/berabohmb">berabohmb</a></td><td>Chou Zetsurinjin Berabowman (Japan, Rev B)</td><td>1988</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 6 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/blastoff">blastoff</a></td><td>Blast Off (Japan)</td><td>1989</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/blazer">blazer</a></td><td>Blazer (Japan)</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/boxyboy">boxyboy</a></td><td>Boxy Boy (World, SB2)</td><td>1990</td><td>Namco</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/boxyboya">boxyboya</a></td><td>Boxy Boy (SB?)</td><td>1990</td><td>Namco</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dangseed">dangseed</a></td><td>Dangerous Seed (Japan)</td><td>1989</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dspirit">dspirit</a></td><td>Dragon Spirit (new version (DS3))</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dspirit1">dspirit1</a></td><td>Dragon Spirit (old version (DS1))</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dspirit2">dspirit2</a></td><td>Dragon Spirit (DS2)</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/faceoff">faceoff</a></td><td>Face Off (Japan 2 Players)</td><td>1988</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>doublejoy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galaga88">galaga88</a></td><td>Galaga &#x27;88</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 270°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galaga88a">galaga88a</a></td><td>Galaga &#x27;88 (02-03-88)</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galaga88j">galaga88j</a></td><td>Galaga &#x27;88 (Japan)</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/genpeitd">genpeitd</a></td><td>Genpei ToumaDen</td><td>1986</td><td>Namco</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 24.0 kHz; Namco 63701X @ 6.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hopmappy">hopmappy</a></td><td>Hopping Mappy</td><td>1986</td><td>Namco</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 24.0 kHz</td><td>joy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mmaze">mmaze</a></td><td>Marchen Maze (Japan)</td><td>1988</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mmaze2">mmaze2</a></td><td>Marchen Maze (Japan, hack?)</td><td>1988</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pacmania">pacmania</a></td><td>Pac-Mania</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 270°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pacmaniaj">pacmaniaj</a></td><td>Pac-Mania (Japan)</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pacmaniao">pacmaniao</a></td><td>Pac-Mania (111187 sound program)</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 270°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pistoldm">pistoldm</a></td><td>Pistol Daimyo no Bouken (Japan)</td><td>1990</td><td>Namco</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/puzlclub">puzlclub</a></td><td>Puzzle Club (Japan prototype)</td><td>1990</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/quester">quester</a></td><td>Quester (Japan)</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>dial, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/questers">questers</a></td><td>Quester Special Edition (Japan)</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>dial, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/roishtar">roishtar</a></td><td>The Return of Ishtar</td><td>1986</td><td>Namco</td><td>1</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 24.0 kHz</td><td>doublejoy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rompers">rompers</a></td><td>Rompers (Japan, new version (Rev B))</td><td>1989</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/romperso">romperso</a></td><td>Rompers (Japan, old version)</td><td>1989</td><td>Namco</td><td>2</td><td>288×224, rotate 90°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rthunder">rthunder</a></td><td>Rolling Thunder (rev 3)</td><td>1986</td><td>Namco</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 24.0 kHz; Namco 63701X @ 6.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rthunder0">rthunder0</a></td><td>Rolling Thunder (oldest)</td><td>1986</td><td>Namco</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 24.0 kHz; Namco 63701X @ 6.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rthunder1">rthunder1</a></td><td>Rolling Thunder (rev 1)</td><td>1986</td><td>Namco</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 24.0 kHz; Namco 63701X @ 6.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rthunder2">rthunder2</a></td><td>Rolling Thunder (rev 2)</td><td>1986</td><td>Namco</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 24.0 kHz; Namco 63701X @ 6.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rthundera">rthundera</a></td><td>Rolling Thunder (rev 3, hack)</td><td>1986</td><td>bootleg</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 24.0 kHz; Namco 63701X @ 6.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/shadowld">shadowld</a></td><td>Shadowland (YD3)</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/skykiddx">skykiddx</a></td><td>Sky Kid Deluxe (set 1)</td><td>1986</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 24.0 kHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/skykiddxo">skykiddxo</a></td><td>Sky Kid Deluxe (set 2)</td><td>1986</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 24.0 kHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/soukobdx">soukobdx</a></td><td>Souko Ban Deluxe (Japan, SB1)</td><td>1990</td><td>Namco</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/splatter">splatter</a></td><td>Splatterhouse (World, new version (SH3))</td><td>1988</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/splatter2">splatter2</a></td><td>Splatterhouse (World, old version (SH2))</td><td>1988</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/splatterj">splatterj</a></td><td>Splatterhouse (Japan, SH1)</td><td>1988</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/tankfrce">tankfrce</a></td><td>Tank Force (US, 2 Players)</td><td>1991</td><td>Namco</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/tankfrce4">tankfrce4</a></td><td>Tank Force (US, 4 Players)</td><td>1991</td><td>Namco</td><td>4</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/tankfrcej">tankfrcej</a></td><td>Tank Force (Japan)</td><td>1991</td><td>Namco</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wldcourt">wldcourt</a></td><td>Pro Tennis World Court (Japan)</td><td>1988</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wndrmomo">wndrmomo</a></td><td>Wonder Momo</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 0°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 24.0 kHz; Namco 63701X @ 6.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ws">ws</a></td><td>Pro Yakyuu World Stadium (Japan)</td><td>1988</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ws89">ws89</a></td><td>Pro Yakyuu World Stadium &#x27;89 (Japan)</td><td>1989</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ws90">ws90</a></td><td>Pro Yakyuu World Stadium &#x27;90 (Japan)</td><td>1990</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/youkaidk1">youkaidk1</a></td><td>Youkai Douchuuki (Japan, old version (YD1))</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/youkaidk2">youkaidk2</a></td><td>Youkai Douchuuki (Japan, new version (YD2, Rev B))</td><td>1987</td><td>Namco</td><td>2</td><td>288×224, rotate 180°, 60.61 Hz</td><td>Motorola MC6809E @ 1.54 MHz; Hitachi HD63701V0 @ 6.14 MHz</td><td>YM2151 OPM @ 3.58 MHz; Namco CUS30 @ 12.0 kHz; 8-Bit R-2R DAC</td><td>joy 8-way, 3 button(s)</td></tr>
</tbody></table>

</details>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Analogue Pocket controls

The following mapping is read directly from the input.json included in the shipped NamcoSystem1_Pocket.zip. It documents the core's default Pocket controller mapping. Individual arcade games may use fewer buttons or different cabinet layouts; consult the original-control column in the MAME table above for each set.

| Pocket input | Core input | Typical arcade use |
|---|---|---|
| D-pad | Directional input | Move / navigate |
| A | Button 1 | Game action |
| B | Button 2 | Game action |
| X | Button 3 | Game action |
| Y | Button 4 | Game action |
| L | Button 5 | Game action |
| Select | Coin | Insert credit |
| Start | Start | Player 1 start |
| R | 2P Start | Player 2 start |

*The mapping is a shared core layout, not a claim that every supported game uses all five action buttons. The input definition declares no separate analog dial mapping.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

- **Check each game's original controls.** The supported library includes standard joysticks, 4-way joysticks, dial controls and dual-joystick layouts. The MAME hardware table above identifies the controls reported for each set.
- **Start with the D-pad and the buttons the game needs.** A/B/X/Y/L map to Buttons 1–5; many games use fewer than five.
- **Insert credits with Select.** Start begins Player 1; R is mapped to Player 2 Start.
- **For dial and dual-stick titles, expect a shared Pocket mapping.** The shipped input definition has a D-pad and buttons, not a dedicated analog dial or a second physical joystick. The exact feel may therefore differ from the original cabinet.
- **Choose the right revision.** Where multiple regional or revision sets are listed, use the version you intend to play. The MRA guide explains parent archives and exact ROM output hashes.

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

This release brings together two related but distinct Namco arcade platforms. The supported MRA set list resolves to **40 MAME records in namcos1.cpp and 11 in namcos86.cpp**. The core package includes separate FPGA bitstreams named system1 and system86.

MAME's machine records identify the Motorola MC6809E and Hitachi HD63701V0 among the processors, and Yamaha YM2151 plus Namco CUS30 among the audio devices. The exact device list and clocks can vary by machine record; the complete per-set data is in the linked table above.

For the **original System 1 board**, the System 16 hardware reference describes three 6809 processors (main, sub/graphics and sound), an HD63701 microcontroller, a Yamaha YM2151 FM chip, Yamaha YM3012 DACs and Namco's custom eight-channel PSG. Its video hardware uses multiple scrolling tilemap playfields, fixed tilemap layers and hardware sprites. These are original arcade-board characteristics, not a claim that each feature has been separately qualified in this Pocket port. System 86 is documented separately in the MAME driver.

The Pocket video metadata provides a 288 × 224, 4:3 scaler mode, with unrotated and 90° / 270° rotation options. This supports the collection's portrait-oriented arcade games. MAME's per-set records show the original display rotation for each game; the selected Pocket scaler orientation can be adjusted in the Pocket display options.

**Primary technical references:**
- [System 16 — Namco System 1 hardware overview](https://www.system16.com/hardware.php?id=524)
- [MAME — Namco System 1 driver](https://github.com/mamedev/mame/blob/master/src/mame/namco/namcos1.cpp)
- [MAME — Namco System 86 driver](https://github.com/mamedev/mame/blob/master/src/mame/namco/namcos86.cpp)
- [Rodimus — Arcade-NamcoSystem1_MiSTer upstream project](https://github.com/RodimusFVC/Arcade-NamcoSystem1_MiSTer)

<a name="guide-history"></a>

## 💡 Did you know?

- **Two board families in one Pocket entry:** The release contains separate system1 and system86 FPGA bitstreams rather than treating every title as the same arcade board.
- **A long Namco run:** The MAME records represented by the 51 supported sets span 1986 through 1991.
- **Not just joystick games:** The catalogue includes dial-controlled Quester sets, dual-joystick titles such as The Return of Ishtar, and Tank Force's four-player set.
- **Regional and revision coverage matters:** The 51 MRA entries include distinct revisions and regional variants. The screenshot gallery and MAME hardware table preserve those set distinctions instead of collapsing them into one generic game entry.

*Historical set names, release years, original controls and hardware fields are sourced from the corresponding MAME machine records and driver files. MAME year fields describe the machine record, not a BAZSET release date.*

## 📋 Game information

| | Details |
|---|---|
| Arcade manufacturer | Namco |
| Original arcade period represented | 1986–1991 |
| Board families | Namco System 1 and Namco System 86 |
| Pocket platform | Analogue Pocket / openFPGA |
| Platform category | Arcade Multi |
| Core version | 1.0.0 |
| Selectable MRA sets | 51 |
| Pocket port / ROM Builder | BAZSET |
| Original core | Rodimus |
| Release status | Released |

<a name="arcade-gallery"></a>

## 🕹️ Supported games and ROM sets

The list below covers all 51 selectable MRA entries. Regional, revision and alternate sets are shown separately because they produce distinct output files. For source archive requirements, exact output byte counts and SHA-256 hashes, use the [MRA recipe and checksum reference](mra/README.md).

<details>
<summary>View all 51 supported sets and required ROM archives</summary>

Split/clone sets need the parent archive listed in the table as well. For exact output sizes and SHA-256 checksums, see the [MRA recipe audit](mra/README.md).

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

</details>

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 Installation / getting started

### Option 1 — BAZSET Pocket Manager

1. Open the [public Pocket Manager](https://bazset.github.io/OpenFPGA_BAZSET/pocket-manager/) and refresh the catalogue.
2. Find **Namco System 1 Multicore** and install version **1.0.0** to your Pocket SD card.
3. Supply your own compatible MAME ROM ZIP archives when the manager or ROM Builder requests them.
4. On the Pocket, open **openFPGA → Arcade Multi → Namco System 1 Multicore**.
5. Select the desired title using the core's **Arcade Game** setting.

### Option 2 — Manual installation and Windows ROM Builder

1. Download [NamcoSystem1_Pocket.zip](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NamcoSystem1/NamcoSystem1_Pocket.zip).
2. Extract the ZIP and copy its Assets, Cores and Platforms folders to the root of the Pocket SD card.
3. Run [BAZSET_NamcoSystem1_ROM_Builder.exe](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NamcoSystem1/BAZSET_NamcoSystem1_ROM_Builder.exe) on Windows.
4. Choose the game/revision, select your own MAME ZIP archive or extracted ROM folder, and set the output destination to the Pocket SD card root.
5. Run **VERIFY & BUILD ROM**. The builder validates the required source files and writes the converted output under Assets/namcos1/common/.
6. Safely eject the card, launch the core, and select the game from **Arcade Game**.

### ROM archive notes

- Use the archive names shown in the supported-set table and [MRA recipe guide](mra/README.md).
- Clone/revision sets may require their parent archive as well as the set-specific archive. The builder and recipe guide identify these relationships.
- Keep your source ZIPs intact; the builder reads the archives and writes the converted .rom files to the Pocket asset folder.
- The release package is ROM-free. **No game ROMs are included.** You must provide files you are legally entitled to use.

<a name="testing"></a>

## 🧪 Testing and known limits

The release receipt and verification notes record the following:

- **Owner-tested release build:** The owner reports the T08 test pack as working on Analogue Pocket on December 25, 2026. The two released bitstreams are byte-identical to the tested bitstreams.
- **ROM conversion:** 51 of 51 builder outputs match the ROM outputs from the tested pack.
- **MRA parity:** 51 of 51 MRA recipes match the Windows builder output.
- **Timing:** Worst setup slack recorded as **+0.650 ns** in the release receipt. See [timing summary](verification/timing_summary.txt).
- **Not individually qualified:** The 51/51 conversion and recipe checks verify output parity, not 51 separate gameplay sessions on hardware.
- **Known limitations:** No mappable Pause function; high scores are not saved; games use their default DIP-switch settings. Dock behaviour and Player 2 operation were not verified in the release test.
- **Formal regression:** The formal Golden Rule 63 boot-regression evidence gate was not run.

For the exact test scope, consult [verification/README.md](verification/README.md) and [RELEASE_RECEIPT.json](RELEASE_RECEIPT.json). Please report reproducible problems through [GitHub Issues](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml).

<a name="guide-source"></a>

## Developer information and release notes

- [Build instructions](BUILD.md)
- [MRA recipes and per-output SHA-256 hashes](mra/README.md)
- [Release receipt](RELEASE_RECEIPT.json)
- [Verification notes](verification/README.md)
- [Compatibility dashboard](../docs/COMPATIBILITY.md)
- [ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md)

### Credits and license

- **Original Namco System 1 / System 86 MiSTer core:** Rodimus — [Arcade-NamcoSystem1_MiSTer](https://github.com/RodimusFVC/Arcade-NamcoSystem1_MiSTer). Public Pocket release is with permission, as recorded in [NOTICE.txt](NOTICE.txt).
- **Analogue Pocket port, packaging and Windows ROM Builder:** BAZSET.
- **Chip models:** Include BSD-3-Clause work based on MAME; see the individual source headers and [NOTICE.txt](NOTICE.txt).
- **Licenses:** The core's MIT notice and component-level license files are retained in the source tree. Review the bundled [license file](metadata/Cores/bazset.NamcoSystem1/LICENSE.txt) and notices before reusing source components.

The games and their artwork remain the property of their respective rights holders. This project is not affiliated with or endorsed by Namco.

---

<div align="center">

## Follow BAZSET

Follow the arcade builds on [Patreon](https://www.patreon.com/c/bazset), catch releases on [X / Twitter](https://x.com/bazset_), and join the community on [Discord](https://discord.gg/epjZXhukK).

**Happy Gaming!**

</div>
