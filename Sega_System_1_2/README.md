<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#sega_system_1_2"><img src="../docs/assets/readme/segasys12.jpg" alt="Sega System 1 / System 2 arcade marquee" width="800"></a>

# Sega System 1 / System 2

**SEGA · 1983–1987 ARCADE ERA · ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-B01%20(P001)-238636?style=for-the-badge) ![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-PUBLIC%20BETA-238636?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Public_beta_B01-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_1_2/SegaSystem12_Pocket.zip) [![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge&logo=bookstack&logoColor=0b1727)](../docs/ROM_BUILDER_GUIDE.md)

[Public Pocket FPGA source](source/) · [Full ROM catalogue](#game-and-mame-rom-catalogue) · [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#sega_system_1_2) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.1 (P001) · Varies by title**

Owner smoke test passed; full catalogue and multiplayer unverified.

**One-credit challenge**

In Wonder Boy in Monster Land, explore the first stretch for doors. Compare what you can buy on a careful run with a straight sprint.

## 🕹️ Welcome to Sega System 1 / System 2!

I spent a long time developing and refining my Sega System 1/2 core for MiSTer FPGA, building on the excellent original work by MiSTer-X and Blackwine. From Wonder Boy to Monster Land, I have worked on sound, sprite behaviour, scrolling, game-specific compatibility and lots of fun optional extras. Now it's time to bring that work to the Analogue Pocket!

This is one **Arcade Multi** core, covering a whole family of Sega arcade classics rather than separate downloads for every game. Rescue hostages in Choplifter, gather little birds in Flicky, race against the clock in Wonder Boy and equip your hero for the next boss in Monster Land.

**1.0.1 (P001) public beta is available!** Owner reported successful Pocket operation on December 11, 2026. All 59 ROM asset checksums passed; individual catalogue gameplay and timing closure are not fully qualified.

**[Download SegaSystem12_Pocket.zip](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_1_2/SegaSystem12_Pocket.zip)** (ROM-free).

| Pocket guide | Arcade Multi · 1.0.1 (P001) |
| :--- | :--- |
| Original display | Varies by title |
| Multiplayer | Owner smoke test passed. Full catalogue and multiplayer unverified |
| ROM input | [59 game/version profiles](#game-and-mame-rom-catalogue) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

<details><summary>View all 59 game/set screenshots</summary>

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/4dwarrio"><img src="../docs/assets/references/sega_system_1_2/mame/4dwarrio.png" alt="4-D Warriors (315-5162) — original arcade gameplay screenshot" width="220"></a><br><b>4-D Warriors (315-5162)</b><br><a href="https://data.spludlow.co.uk/mame/machine/4dwarrio">MAME set: 4dwarrio</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/brain"><img src="../docs/assets/references/sega_system_1_2/mame/brain.png" alt="Brain — original arcade gameplay screenshot" width="220"></a><br><b>Brain</b><br><a href="https://data.spludlow.co.uk/mame/machine/brain">MAME set: brain</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/bullfgt"><img src="../docs/assets/references/sega_system_1_2/mame/bullfgt.png" alt="Bullfight (315-5065) — original arcade gameplay screenshot" width="220"></a><br><b>Bullfight (315-5065)</b><br><a href="https://data.spludlow.co.uk/mame/machine/bullfgt">MAME set: bullfgt</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/chopliftu"><img src="../docs/assets/references/sega_system_1_2/mame/chopliftu.png" alt="Choplifter (unprotected) — original arcade gameplay screenshot" width="220"></a><br><b>Choplifter (unprotected)</b><br><a href="https://data.spludlow.co.uk/mame/machine/chopliftu">MAME set: chopliftu</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dakkochn"><img src="../docs/assets/references/sega_system_1_2/mame/dakkochn.png" alt="Dakkochan House — original arcade gameplay screenshot" width="220"></a><br><b>Dakkochan House</b><br><a href="https://data.spludlow.co.uk/mame/machine/dakkochn">MAME set: dakkochn</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/flickya"><img src="../docs/assets/references/sega_system_1_2/mame/flickya.png" alt="Flicky (128k Version (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Flicky (128k Version (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/flickya">MAME set: flickya</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/flickys2"><img src="../docs/assets/references/sega_system_1_2/mame/flickys2.png" alt="Flicky (128k Version (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Flicky (128k Version (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/flickys2">MAME set: flickys2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/flicky"><img src="../docs/assets/references/sega_system_1_2/mame/flicky.png" alt="Flicky (128k Version, 315-5051) — original arcade gameplay screenshot" width="220"></a><br><b>Flicky (128k Version, 315-5051)</b><br><a href="https://data.spludlow.co.uk/mame/machine/flicky">MAME set: flicky</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/flickyo"><img src="../docs/assets/references/sega_system_1_2/mame/flickyo.png" alt="Flicky (64k Version (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Flicky (64k Version (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/flickyo">MAME set: flickyo</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/flickys1"><img src="../docs/assets/references/sega_system_1_2/mame/flickys1.png" alt="Flicky (64k Version (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Flicky (64k Version (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/flickys1">MAME set: flickys1</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/flickyup"><img src="../docs/assets/references/sega_system_1_2/mame/flickyup.png" alt="Flicky (64k Version (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Flicky (64k Version (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/flickyup">MAME set: flickyup</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gardia"><img src="../docs/assets/references/sega_system_1_2/mame/gardia.png" alt="Gardia (317-0006) — original arcade gameplay screenshot" width="220"></a><br><b>Gardia (317-0006)</b><br><a href="https://data.spludlow.co.uk/mame/machine/gardia">MAME set: gardia</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gardiab"><img src="../docs/assets/references/sega_system_1_2/mame/gardiab.png" alt="Gardia (317-0007? (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Gardia (317-0007? (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/gardiab">MAME set: gardiab</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/imsorryj"><img src="../docs/assets/references/sega_system_1_2/mame/imsorryj.png" alt="Gonbee no I&#x27;m Sorry (315-5110 (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Gonbee no I&#x27;m Sorry (315-5110 (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/imsorryj">MAME set: imsorryj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hvymetal"><img src="../docs/assets/references/sega_system_1_2/mame/hvymetal.png" alt="Heavy Metal (315-5135) — original arcade gameplay screenshot" width="220"></a><br><b>Heavy Metal (315-5135)</b><br><a href="https://data.spludlow.co.uk/mame/machine/hvymetal">MAME set: hvymetal</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/imsorry"><img src="../docs/assets/references/sega_system_1_2/mame/imsorry.png" alt="I&#x27;m Sorry — original arcade gameplay screenshot" width="220"></a><br><b>I&#x27;m Sorry</b><br><a href="https://data.spludlow.co.uk/mame/machine/imsorry">MAME set: imsorry</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mrvikingj"><img src="../docs/assets/references/sega_system_1_2/mame/mrvikingj.png" alt="Mister Viking (315-5041 (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Mister Viking (315-5041 (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/mrvikingj">MAME set: mrvikingj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mrviking"><img src="../docs/assets/references/sega_system_1_2/mame/mrviking.png" alt="Mister Viking (315-5041) — original arcade gameplay screenshot" width="220"></a><br><b>Mister Viking (315-5041)</b><br><a href="https://data.spludlow.co.uk/mame/machine/mrviking">MAME set: mrviking</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/myhero"><img src="../docs/assets/references/sega_system_1_2/mame/myhero.png" alt="My Hero — original arcade gameplay screenshot" width="220"></a><br><b>My Hero</b><br><a href="https://data.spludlow.co.uk/mame/machine/myhero">MAME set: myhero</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/myherobl"><img src="../docs/assets/references/sega_system_1_2/mame/myherobl.png" alt="My Hero (bootleg (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>My Hero (bootleg (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/myherobl">MAME set: myherobl</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ninja"><img src="../docs/assets/references/sega_system_1_2/mame/ninja.png" alt="Ninja (315-5102) (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Ninja (315-5102) (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ninja">MAME set: ninja</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/nprinceso"><img src="../docs/assets/references/sega_system_1_2/mame/nprinceso.png" alt="Ninja Princess (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Ninja Princess (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/nprinceso">MAME set: nprinceso</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/nobb"><img src="../docs/assets/references/sega_system_1_2/mame/nobb.png" alt="Noboranka (bootleg) — original arcade gameplay screenshot" width="220"></a><br><b>Noboranka (bootleg)</b><br><a href="https://data.spludlow.co.uk/mame/machine/nobb">MAME set: nobb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pitfall2a"><img src="../docs/assets/references/sega_system_1_2/mame/pitfall2a.png" alt="Pitfall II (315-5093 (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Pitfall II (315-5093 (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/pitfall2a">MAME set: pitfall2a</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pitfall2"><img src="../docs/assets/references/sega_system_1_2/mame/pitfall2.png" alt="Pitfall II (315-5093) — original arcade gameplay screenshot" width="220"></a><br><b>Pitfall II (315-5093)</b><br><a href="https://data.spludlow.co.uk/mame/machine/pitfall2">MAME set: pitfall2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pitfall2u"><img src="../docs/assets/references/sega_system_1_2/mame/pitfall2u.png" alt="Pitfall II (not encrypted) (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Pitfall II (not encrypted) (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/pitfall2u">MAME set: pitfall2u</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/raflesia"><img src="../docs/assets/references/sega_system_1_2/mame/raflesia.png" alt="Rafflesia (315-5162) — original arcade gameplay screenshot" width="220"></a><br><b>Rafflesia (315-5162)</b><br><a href="https://data.spludlow.co.uk/mame/machine/raflesia">MAME set: raflesia</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/raflesiau"><img src="../docs/assets/references/sega_system_1_2/mame/raflesiau.png" alt="Rafflesia (not encrypted) (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Rafflesia (not encrypted) (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/raflesiau">MAME set: raflesiau</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/reguluso"><img src="../docs/assets/references/sega_system_1_2/mame/reguluso.png" alt="Regulus (315-5033) (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Regulus (315-5033) (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/reguluso">MAME set: reguluso</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/regulus"><img src="../docs/assets/references/sega_system_1_2/mame/regulus.png" alt="Regulus (315-5033, Rev A.) — original arcade gameplay screenshot" width="220"></a><br><b>Regulus (315-5033, Rev A.)</b><br><a href="https://data.spludlow.co.uk/mame/machine/regulus">MAME set: regulus</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/regulusu"><img src="../docs/assets/references/sega_system_1_2/mame/regulusu.png" alt="Regulus (not encrypted) (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Regulus (not encrypted) (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/regulusu">MAME set: regulusu</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ssanchan"><img src="../docs/assets/references/sega_system_1_2/mame/ssanchan.png" alt="Sanrin San Chan (Japan (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Sanrin San Chan (Japan (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ssanchan">MAME set: ssanchan</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/seganinj"><img src="../docs/assets/references/sega_system_1_2/mame/seganinj.png" alt="Sega Ninja (315-5102) — original arcade gameplay screenshot" width="220"></a><br><b>Sega Ninja (315-5102)</b><br><a href="https://data.spludlow.co.uk/mame/machine/seganinj">MAME set: seganinj</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/sscandal"><img src="../docs/assets/references/sega_system_1_2/mame/sscandal.png" alt="Seishun Scandal (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Seishun Scandal (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/sscandal">MAME set: sscandal</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/spattera"><img src="../docs/assets/references/sega_system_1_2/mame/spattera.png" alt="Spatter (315-5099) (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Spatter (315-5099) (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/spattera">MAME set: spattera</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/spatter"><img src="../docs/assets/references/sega_system_1_2/mame/spatter.png" alt="Spatter (315-5xxx) — original arcade gameplay screenshot" width="220"></a><br><b>Spatter (315-5xxx)</b><br><a href="https://data.spludlow.co.uk/mame/machine/spatter">MAME set: spatter</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/starjacks"><img src="../docs/assets/references/sega_system_1_2/mame/starjacks.png" alt="Star Jacker — original arcade gameplay screenshot" width="220"></a><br><b>Star Jacker</b><br><a href="https://data.spludlow.co.uk/mame/machine/starjacks">MAME set: starjacks</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/starjack"><img src="../docs/assets/references/sega_system_1_2/mame/starjack.png" alt="Star Jacker (Sega) — original arcade gameplay screenshot" width="220"></a><br><b>Star Jacker (Sega)</b><br><a href="https://data.spludlow.co.uk/mame/machine/starjack">MAME set: starjack</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/swat"><img src="../docs/assets/references/sega_system_1_2/mame/swat.png" alt="SWAT (315-5048) — original arcade gameplay screenshot" width="220"></a><br><b>SWAT (315-5048)</b><br><a href="https://data.spludlow.co.uk/mame/machine/swat">MAME set: swat</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/teddybbo"><img src="../docs/assets/references/sega_system_1_2/mame/teddybbo.png" alt="TeddyBoy Blues (315-5115 (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>TeddyBoy Blues (315-5115 (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/teddybbo">MAME set: teddybbo</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/teddybb"><img src="../docs/assets/references/sega_system_1_2/mame/teddybb.png" alt="TeddyBoy Blues (315-5115, New Ver.) — original arcade gameplay screenshot" width="220"></a><br><b>TeddyBoy Blues (315-5115, New Ver.)</b><br><a href="https://data.spludlow.co.uk/mame/machine/teddybb">MAME set: teddybb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/thetogyu"><img src="../docs/assets/references/sega_system_1_2/mame/thetogyu.png" alt="The Togyu (315-5065 (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>The Togyu (315-5065 (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/thetogyu">MAME set: thetogyu</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/tokisens"><img src="../docs/assets/references/sega_system_1_2/mame/tokisens.png" alt="Toki no Senshi - Chrono Soldier (MC-8123, 317-0040) - source staged — original arcade gameplay screenshot" width="220"></a><br><b>Toki no Senshi - Chrono Soldier (MC-8123, 317-0040) - source staged</b><br><a href="https://data.spludlow.co.uk/mame/machine/tokisens">MAME set: tokisens</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/tokisensa"><img src="../docs/assets/references/sega_system_1_2/mame/tokisensa.png" alt="Toki no Senshi - Chrono Soldier (prototype?) (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Toki no Senshi - Chrono Soldier (prototype?) (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/tokisensa">MAME set: tokisensa</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ufosensi"><img src="../docs/assets/references/sega_system_1_2/mame/ufosensi.png" alt="UFO Senshi Yohko Chan (MC-8123, 317-0064) - source staged — original arcade gameplay screenshot" width="220"></a><br><b>UFO Senshi Yohko Chan (MC-8123, 317-0064) - source staged</b><br><a href="https://data.spludlow.co.uk/mame/machine/ufosensi">MAME set: ufosensi</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/upndown"><img src="../docs/assets/references/sega_system_1_2/mame/upndown.png" alt="Up&quot;n Down (315-5030) — original arcade gameplay screenshot" width="220"></a><br><b>Up&quot;n Down (315-5030)</b><br><a href="https://data.spludlow.co.uk/mame/machine/upndown">MAME set: upndown</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/upndownu"><img src="../docs/assets/references/sega_system_1_2/mame/upndownu.png" alt="Up&#x27;n Down (not encrypted) (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Up&#x27;n Down (not encrypted) (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/upndownu">MAME set: upndownu</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wmatch"><img src="../docs/assets/references/sega_system_1_2/mame/wmatch.png" alt="Water Match (315-5064) — original arcade gameplay screenshot" width="220"></a><br><b>Water Match (315-5064)</b><br><a href="https://data.spludlow.co.uk/mame/machine/wmatch">MAME set: wmatch</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wboy4"><img src="../docs/assets/references/sega_system_1_2/mame/wboy4.png" alt="Wonder Boy (315-5162 (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Wonder Boy (315-5162 (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/wboy4">MAME set: wboy4</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wboyu"><img src="../docs/assets/references/sega_system_1_2/mame/wboyu.png" alt="Wonder Boy (prototype?) (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Wonder Boy (prototype?) (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/wboyu">MAME set: wboyu</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wboy"><img src="../docs/assets/references/sega_system_1_2/mame/wboy.png" alt="Wonder Boy (set 1, 315-5177) — original arcade gameplay screenshot" width="220"></a><br><b>Wonder Boy (set 1, 315-5177)</b><br><a href="https://data.spludlow.co.uk/mame/machine/wboy">MAME set: wboy</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wboy2"><img src="../docs/assets/references/sega_system_1_2/mame/wboy2.png" alt="Wonder Boy (set 2 (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Wonder Boy (set 2 (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/wboy2">MAME set: wboy2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wboyo"><img src="../docs/assets/references/sega_system_1_2/mame/wboyo.png" alt="Wonder Boy (set 2 (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Wonder Boy (set 2 (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/wboyo">MAME set: wboyo</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wboy3"><img src="../docs/assets/references/sega_system_1_2/mame/wboy3.png" alt="Wonder Boy (set 3 (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Wonder Boy (set 3 (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/wboy3">MAME set: wboy3</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wbdeluxe"><img src="../docs/assets/references/sega_system_1_2/mame/wbdeluxe.png" alt="Wonder Boy Deluxe (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Wonder Boy Deluxe (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/wbdeluxe">MAME set: wbdeluxe</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wbmlvcd"><img src="../docs/assets/references/sega_system_1_2/mame/wbmlvcd.png" alt="Wonder Boy in Monster Land (English - Virtual Console Decrypted) — original arcade gameplay screenshot" width="220"></a><br><b>Wonder Boy in Monster Land (English - Virtual Console Decrypted)</b><br><a href="https://data.spludlow.co.uk/mame/machine/wbmlvcd">MAME set: wbmlvcd</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wbml"><img src="../docs/assets/references/sega_system_1_2/mame/wbml.png" alt="Wonder Boy in Monster Land (Japan New Ver., MC-8123) — original arcade gameplay screenshot" width="220"></a><br><b>Wonder Boy in Monster Land (Japan New Ver., MC-8123)</b><br><a href="https://data.spludlow.co.uk/mame/machine/wbml">MAME set: wbml</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wbmlvc"><img src="../docs/assets/references/sega_system_1_2/mame/wbmlvc.png" alt="Wonder Boy: Monster Land (English (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Wonder Boy: Monster Land (English (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/wbmlvc">MAME set: wbmlvc</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wbmljo"><img src="../docs/assets/references/sega_system_1_2/mame/wbmljo.png" alt="Wonder Boy: Monster Land (Japan Old Ver. (B22 source-only candidate) — original arcade gameplay screenshot" width="220"></a><br><b>Wonder Boy: Monster Land (Japan Old Ver. (B22 source-only candidate)</b><br><a href="https://data.spludlow.co.uk/mame/machine/wbmljo">MAME set: wbmljo</a></td></tr>
</table>

</details>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

<details><summary>View MAME data for all 59 supported sets</summary>

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/4dwarrio">4dwarrio</a></td><td>4-D Warriors (315-5162)</td><td>1985</td><td>Coreland / Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5162 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/brain">brain</a></td><td>Brain</td><td>1986</td><td>Coreland / Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/bullfgt">bullfgt</a></td><td>Bullfight (315-5065)</td><td>1984</td><td>Coreland / Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5065 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/chopliftu">chopliftu</a></td><td>Choplifter (unprotected)</td><td>1985</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dakkochn">dakkochn</a></td><td>DakkoChan House (MC-8123B, 317-5014)</td><td>1987</td><td>White Board</td><td>1</td><td>512×224, rotate 0°, 60.10 Hz</td><td>MC-8123 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>mahjong, 22 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/flicky">flicky</a></td><td>Flicky (128k Version, 315-5051)</td><td>1984</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5051 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/flickya">flickya</a></td><td>Flicky (128k Version, 315-5051, larger ROMs)</td><td>1984</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5051 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/flickys2">flickys2</a></td><td>Flicky (128k Version, not encrypted)</td><td>1984</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/flickyo">flickyo</a></td><td>Flicky (64k Version, 315-5051, set 1)</td><td>1984</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5051 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/flickys1">flickys1</a></td><td>Flicky (64k Version, 315-5051, set 2)</td><td>1984</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5051 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/flickyup">flickyup</a></td><td>Flicky (64k Version, on Up&#x27;n Down boardset, set 1)</td><td>1984</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5051 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gardia">gardia</a></td><td>Gardia (317-0006)</td><td>1986</td><td>Coreland / Sega</td><td>2</td><td>512×224, rotate 270°, 60.10 Hz</td><td>Sega 317-0006 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gardiab">gardiab</a></td><td>Gardia (317-0007?, bootleg)</td><td>1986</td><td>bootleg</td><td>2</td><td>512×224, rotate 270°, 60.10 Hz</td><td>Sega 317-0007 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/imsorryj">imsorryj</a></td><td>Gonbee no I&#x27;m Sorry (315-5110, Japan)</td><td>1985</td><td>Coreland / Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5110 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hvymetal">hvymetal</a></td><td>Heavy Metal (315-5135)</td><td>1985</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5135 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/imsorry">imsorry</a></td><td>I&#x27;m Sorry (315-5110, US)</td><td>1985</td><td>Coreland / Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5110 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mrviking">mrviking</a></td><td>Mister Viking (315-5041)</td><td>1984</td><td>Sega</td><td>2</td><td>479×224, rotate 270°, 60.10 Hz</td><td>Sega 315-5041 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mrvikingj">mrvikingj</a></td><td>Mister Viking (315-5041, Japan)</td><td>1984</td><td>Sega</td><td>2</td><td>479×224, rotate 270°, 60.10 Hz</td><td>Sega 315-5041 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/myherobl">myherobl</a></td><td>My Hero (bootleg, 315-5132 encryption)</td><td>1985</td><td>bootleg</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5132 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/myhero">myhero</a></td><td>My Hero (US, not encrypted)</td><td>1985</td><td>Coreland / Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ninja">ninja</a></td><td>Ninja (315-5102)</td><td>1985</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5102 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/nprinceso">nprinceso</a></td><td>Ninja Princess (Japan, 315-5098, 128k Ver.)</td><td>1985</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5098 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/nobb">nobb</a></td><td>Noboranka (Japan, bootleg)</td><td>1986</td><td>bootleg (Game Electronics)</td><td>2</td><td>512×224, rotate 270°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pitfall2">pitfall2</a></td><td>Pitfall II (315-5093)</td><td>1985</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5093 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pitfall2a">pitfall2a</a></td><td>Pitfall II (315-5093, Flicky Conversion)</td><td>1985</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5093 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pitfall2u">pitfall2u</a></td><td>Pitfall II (not encrypted)</td><td>1985</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/raflesia">raflesia</a></td><td>Rafflesia (315-5162)</td><td>1986</td><td>Coreland / Sega</td><td>2</td><td>512×224, rotate 270°, 60.10 Hz</td><td>Sega 315-5162 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/raflesiau">raflesiau</a></td><td>Rafflesia (not encrypted)</td><td>1986</td><td>Coreland / Sega</td><td>2</td><td>512×224, rotate 270°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/reguluso">reguluso</a></td><td>Regulus (315-5033)</td><td>1983</td><td>Sega</td><td>2</td><td>512×224, rotate 270°, 60.10 Hz</td><td>Sega 315-5033 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/regulus">regulus</a></td><td>Regulus (315-5033, Rev A.)</td><td>1983</td><td>Sega</td><td>2</td><td>512×224, rotate 270°, 60.10 Hz</td><td>Sega 315-5033 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/regulusu">regulusu</a></td><td>Regulus (not encrypted)</td><td>1983</td><td>Sega</td><td>2</td><td>512×224, rotate 270°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ssanchan">ssanchan</a></td><td>Sanrin San Chan (Japan, 315-5096)</td><td>1984</td><td>Sega</td><td>2</td><td>479×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5096 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/seganinj">seganinj</a></td><td>Sega Ninja (315-5102)</td><td>1985</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5102 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/sscandal">sscandal</a></td><td>Seishun Scandal (315-5132, Japan)</td><td>1985</td><td>Coreland / Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5132 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/spatter">spatter</a></td><td>Spatter (315-5096)</td><td>1984</td><td>Sega</td><td>2</td><td>479×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5096 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/spattera">spattera</a></td><td>Spatter (315-5099)</td><td>1984</td><td>Sega</td><td>2</td><td>479×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5099 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/starjack">starjack</a></td><td>Star Jacker (Sega)</td><td>1983</td><td>Sega</td><td>2</td><td>479×224, rotate 270°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz; Zilog Z80 @ 2.50 MHz</td><td>SN76489A @ 2.50 MHz; SN76489A @ 1.25 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/starjacks">starjacks</a></td><td>Star Jacker (Stern Electronics)</td><td>1983</td><td>Sega (Stern Electronics license)</td><td>2</td><td>479×224, rotate 270°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz; Zilog Z80 @ 2.50 MHz</td><td>SN76489A @ 2.50 MHz; SN76489A @ 1.25 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/swat">swat</a></td><td>SWAT (315-5048)</td><td>1984</td><td>Coreland / Sega</td><td>2</td><td>512×224, rotate 270°, 60.10 Hz</td><td>Sega 315-5048 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/teddybb">teddybb</a></td><td>TeddyBoy Blues (315-5115, New Ver.)</td><td>1985</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5155 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/teddybbo">teddybbo</a></td><td>TeddyBoy Blues (315-5115, Old Ver.)</td><td>1985</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5155 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/thetogyu">thetogyu</a></td><td>The Togyu (315-5065, Japan)</td><td>1984</td><td>Coreland / Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5065 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/tokisens">tokisens</a></td><td>Toki no Senshi - Chrono Soldier (MC-8123, 317-0040)</td><td>1987</td><td>Sega</td><td>2</td><td>512×224, rotate 90°, 60.10 Hz</td><td>MC-8123 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/tokisensa">tokisensa</a></td><td>Toki no Senshi - Chrono Soldier (prototype?)</td><td>1987</td><td>Sega</td><td>2</td><td>512×224, rotate 90°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ufosensi">ufosensi</a></td><td>Ufo Senshi Yohko Chan (MC-8123, 317-0064)</td><td>1988</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>MC-8123 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/upndown">upndown</a></td><td>Up&#x27;n Down (315-5030)</td><td>1983</td><td>Sega</td><td>2</td><td>512×224, rotate 270°, 60.10 Hz</td><td>Sega 315-5098 @ 4.00 MHz; Zilog Z80 @ 2.50 MHz</td><td>SN76489A @ 2.50 MHz</td><td>joy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/upndownu">upndownu</a></td><td>Up&#x27;n Down (not encrypted)</td><td>1983</td><td>Sega</td><td>2</td><td>512×224, rotate 270°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wmatch">wmatch</a></td><td>Water Match (315-5064)</td><td>1984</td><td>Sega</td><td>2</td><td>479×224, rotate 270°, 60.10 Hz</td><td>Sega 315-5064 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>doublejoy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wboy4">wboy4</a></td><td>Wonder Boy (315-5162, 4-D Warriors Conversion)</td><td>1986</td><td>Escape (Sega license)</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5162 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 2-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wboyu">wboyu</a></td><td>Wonder Boy (prototype?)</td><td>1986</td><td>Escape (Sega license)</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 2-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wboy">wboy</a></td><td>Wonder Boy (set 1, 315-5177)</td><td>1986</td><td>Escape (Sega license)</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5177 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 2-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wboyo">wboyo</a></td><td>Wonder Boy (set 2, 315-5135)</td><td>1986</td><td>Escape (Sega license)</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5135 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 2-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wboy2">wboy2</a></td><td>Wonder Boy (set 2, 315-5178)</td><td>1986</td><td>Escape (Sega license)</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5178 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 2-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wboy3">wboy3</a></td><td>Wonder Boy (set 3, 315-5135)</td><td>1986</td><td>Escape (Sega license)</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Sega 315-5135 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 2-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wbdeluxe">wbdeluxe</a></td><td>Wonder Boy Deluxe</td><td>1986</td><td>hack (Vision Electronics)</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 2-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wbmlvcd">wbmlvcd</a></td><td>Wonder Boy: Monster Land (decrypted bootleg of English, Virtual Console release)</td><td>2009</td><td>bootleg (mpatou)</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wbmlvc">wbmlvc</a></td><td>Wonder Boy: Monster Land (English, Virtual Console)</td><td>2009</td><td>Sega</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wbml">wbml</a></td><td>Wonder Boy: Monster Land (Japan New Ver., MC-8123, 317-0043)</td><td>1987</td><td>Sega / Westone</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>MC-8123 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wbmljo">wbmljo</a></td><td>Wonder Boy: Monster Land (Japan Old Ver., MC-8123, 317-0043)</td><td>1987</td><td>Sega / Westone</td><td>2</td><td>512×224, rotate 0°, 60.10 Hz</td><td>MC-8123 @ 4.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>SN76489A @ 2.00 MHz; SN76489A @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

</details>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [SegaSystem12_Pocket.zip](SegaSystem12_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Action 1 | Action 1 |
| B | Action 2 | Action 2 |
| X | Action 3 | Action 3 |
| L | Start 2P | Start 1P |
| R | Pause | Pause |
| Start | Start 1P | Start 2P |
| Select | Coin 1 | Coin 2 |

*Packaged definition: Cores/bazset.SegaSystem12/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Screenshots & arcade artwork

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<a href="https://gamesdb.launchbox-app.com/games/images/8425-wonder-boy-monster-land"><img src="../docs/assets/sega-system12/wbml-flyer.jpg" alt="Wonder Boy in Monster Land original North American arcade promotional flyer" width="420"></a>
</p>

</details>

<table>
<tr>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/8425-wonder-boy-monster-land"><img src="../docs/assets/sega-system12/wbml-gameplay.png" alt="Wonder Boy in Monster Land original arcade gameplay" width="320"></a><br><b>Wonder Boy in Monster Land</b><br>Buy equipment, discover doors and battle monsters.</td>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/8423-wonder-boy"><img src="../docs/assets/sega-system12/wboy-gameplay.png" alt="Wonder Boy original arcade gameplay" width="320"></a><br><b>Wonder Boy</b><br>Jump, throw axes and grab fruit before your vitality runs out.</td>
</tr>
<tr>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/29046-flicky"><img src="../docs/assets/sega-system12/flicky-gameplay.png" alt="Flicky original arcade gameplay" width="320"></a><br><b>Flicky</b><br>Gather chicks and carry them to safety.</td>
<td align="center" width="50%"><a href="https://gamesdb.launchbox-app.com/games/images/8481-choplifter"><img src="../docs/assets/sega-system12/choplift-gameplay.png" alt="Choplifter original arcade gameplay" width="320"></a><br><b>Choplifter</b><br>Rescue hostages and return them to base.</td>
</tr>
</table>

*Original arcade references, not captures of this Pocket port. The artwork and screenshots link to their respective LaunchBox arcade entries. Original artwork belongs to Sega and the respective rights holders.*

<a name="guide-history"></a>

## 💡 Did you know?

- **A whole arcade family:** Sega introduced System 1 in 1983, followed by System 2 in 1985. The boards hosted many genres, from shooters to platform games.
- **From platformer to adventure:** The 1987 Monster Land sequel added gold, shops, equipment and a journey through twelve rounds, ending with the MEKA Dragon.
- **Two sound chips:** The original hardware uses two SN76496-family PSGs at different clock rates, giving its music and effects their distinctive character.
- **Shared hardware:** The same family powered Flicky, Choplifter, Sega Ninja and Wonder Boy.

*History sources: [System 16](https://www.system16.com/hardware.php?id=693) · [Monster Land arcade history](https://arcades.world/games/sega/wonder-boy-monster-land) · [MAME System 1/2 driver](https://github.com/mamedev/mame/blob/master/src/mame/sega/system1.cpp).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🎯 Playing tips

- **Wonder Boy in Monster Land:** Look for doors, collect gold, and buy useful equipment as you go. Don't let the hourglass run down.
- **Wonder Boy:** Pick up fruit to replenish vitality and keep moving. Learn the jumps before trying speedier routes.
- **Flicky:** Build up a train of chicks, then bring them to the exit. Avoid enemies until the group is safe.
- **Choplifter:** Land near hostages, let them board, and return to base. Avoid unnecessary fire around the people you're rescuing.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

<a href="https://gamesdb.launchbox-app.com/games/images/8425-wonder-boy-monster-land"><img src="../docs/assets/sega-system12/wbml-pcb.png" alt="Original Wonder Boy in Monster Land arcade PCB" width="380"></a>

*Original arcade circuitry reference: [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/8425-wonder-boy-monster-land).*

- **Processors:** Zilog Z80 main and sound CPUs.
- **Audio:** Two SN76496-family PSGs, clocked at different rates.
- **Video:** Tile layers, sprites and hardware collision detection. Native image dimensions and orientation differ by game; System 2 incorporates additional scrolling capabilities.
- **Protected versions:** Certain boards rely on encrypted CPUs or protection hardware. A game profile does not establish that every protected variant works on the Pocket.

## 📋 Game information

| | Details |
| --- | --- |
| Original arcade hardware | Sega System 1 / System 2 |
| Arcade era | 1983–1987 |
| Genres | Platformer, puzzle, shooter, action and more |
| Target platform | Analogue Pocket / openFPGA |
| Core format | Arcade Multi |
| MiSTer baseline | BAZSET B24 (October 2026 source preview) |
| Pocket development snapshot | P001 |
| Current ROM catalogue | 59 game/version profiles |
| Status | **Released - B01 public beta; owner smoke test passed** |

## Game and MAME ROM catalogue

The actual B01 instance catalogue contains 59 game/version profiles (57 standard catalogue entries, two experimental special-control entries: Dakkochan House and Water Match). MAME parent archives may also be required for split/merged sets; the builder discovers them recursively. A filename alone does not guarantee the required checksums match.

| Game / revision | MAME set | Pocket asset |
|---|---|---|
| 4-D Warriors (315-5162) | `4dwarrio.zip` | `4dwarrio.rom` |
| Brain | `brain.zip` | `brain.rom` |
| Bullfight (315-5065) | `bullfgt.zip` | `bullfgt.rom` |
| Choplifter (unprotected) | `chopliftu.zip` | `chopliftu.rom` |
| Dakkochan House | `dakkochn.zip` | `dakkochn.rom` |
| Flicky (128k Version (B22 source-only candidate) | `flickya.zip` | `flickya.rom` |
| Flicky (128k Version (B22 source-only candidate) | `flickys2.zip` | `flickys2.rom` |
| Flicky (128k Version, 315-5051) | `flicky.zip` | `flicky.rom` |
| Flicky (64k Version (B22 source-only candidate) | `flickyo.zip` | `flickyo.rom` |
| Flicky (64k Version (B22 source-only candidate) | `flickys1.zip` | `flickys1.rom` |
| Flicky (64k Version (B22 source-only candidate) | `flickyup.zip` | `flickyup.rom` |
| Gardia (317-0006) | `gardia.zip` | `gardia.rom` |
| Gardia (317-0007_ (B22 source-only candidate) | `gardiab.zip` | `gardiab.rom` |
| Gonbee no I'm Sorry (315-5110 (B22 source-only candidate) | `imsorryj.zip` | `imsorryj.rom` |
| Heavy Metal (315-5135) | `hvymetal.zip` | `hvymetal.rom` |
| I'm Sorry | `imsorry.zip` | `imsorry.rom` |
| Mister Viking (315-5041 (B22 source-only candidate) | `mrvikingj.zip` | `mrvikingj.rom` |
| Mister Viking (315-5041) | `mrviking.zip` | `mrviking.rom` |
| My Hero (bootleg (B22 source-only candidate) | `myherobl.zip` | `myherobl.rom` |
| My Hero | `myhero.zip` | `myhero.rom` |
| Ninja (315-5102) (B22 source-only candidate) | `ninja.zip` | `ninja.rom` |
| Noboranka (bootleg) | `nobb.zip` | `nobb.rom` |
| Pitfall II (315-5093 (B22 source-only candidate) | `pitfall2a.zip` | `pitfall2a.rom` |
| Pitfall II (315-5093) | `pitfall2.zip` | `pitfall2.rom` |
| Pitfall II (not encrypted) (B22 source-only candidate) | `pitfall2u.zip` | `pitfall2u.rom` |
| Rafflesia (315-5162) | `raflesia.zip` | `raflesia.rom` |
| Rafflesia (not encrypted) (B22 source-only candidate) | `raflesiau.zip` | `raflesiau.rom` |
| Regulus (315-5033) (B22 source-only candidate) | `reguluso.zip` | `reguluso.rom` |
| Regulus (315-5033, Rev A.) | `regulus.zip` | `regulus.rom` |
| Regulus (not encrypted) (B22 source-only candidate) | `regulusu.zip` | `regulusu.rom` |
| Sanrin San Chan (Japan (B22 source-only candidate) | `ssanchan.zip` | `ssanchan.rom` |
| Sega Ninja (315-5102) | `seganinj.zip` | `seganinj.rom` |
| Spatter (315-5099) (B22 source-only candidate) | `spattera.zip` | `spattera.rom` |
| Spatter (315-5xxx) | `spatter.zip` | `spatter.rom` |
| Star Jacker (Sega) | `starjack.zip` | `starjack.rom` |
| Star Jacker | `starjacks.zip` | `starjacks.rom` |
| SWAT (315-5048) | `swat.zip` | `swat.rom` |
| TeddyBoy Blues (315-5115 (B22 source-only candidate) | `teddybbo.zip` | `teddybbo.rom` |
| TeddyBoy Blues (315-5115, New Ver.) | `teddybb.zip` | `teddybb.rom` |
| The Togyu (315-5065 (B22 source-only candidate) | `thetogyu.zip` | `thetogyu.rom` |
| Toki no Senshi - Chrono Soldier (MC-8123, 317-0040) - source staged | `tokisens.zip` | `tokisens.rom` |
| Toki no Senshi - Chrono Soldier (prototype_) (B22 source-only candidate) | `tokisensa.zip` | `tokisensa.rom` |
| UFO Senshi Yohko Chan (MC-8123, 317-0064) - source staged | `ufosensi.zip` | `ufosensi.rom` |
| Up'n Down (not encrypted) (B22 source-only candidate) | `upndownu.zip` | `upndownu.rom` |
| Up_n Down (315-5030) | `upndown.zip` | `upndown.rom` |
| Water Match (315-5064) | `wmatch.zip` | `wmatch.rom` |
| Wonder Boy (315-5162 (B22 source-only candidate) | `wboy4.zip` | `wboy4.rom` |
| Wonder Boy (prototype_) (B22 source-only candidate) | `wboyu.zip` | `wboyu.rom` |
| Wonder Boy (set 1, 315-5177) | `wboy.zip` | `wboy.rom` |
| Wonder Boy (set 2 (B22 source-only candidate) | `wboy2.zip` | `wboy2.rom` |
| Wonder Boy (set 2 (B22 source-only candidate) | `wboyo.zip` | `wboyo.rom` |
| Wonder Boy (set 3 (B22 source-only candidate) | `wboy3.zip` | `wboy3.rom` |
| Wonder Boy Deluxe (B22 source-only candidate) | `wbdeluxe.zip` | `wbdeluxe.rom` |
| Wonder Boy in Monster Land (English - Virtual Console Decrypted) | `wbmlvcd.zip` | `wbmlvcd.rom` |
| Wonder Boy in Monster Land (Japan New Ver., MC-8123) | `wbml.zip` | `wbml.rom` |
| Wonder Boy_ Monster Land (English (B22 source-only candidate) | `wbmlvc.zip` | `wbmlvc.rom` |
| Wonder Boy_ Monster Land (Japan Old Ver. (B22 source-only candidate) | `wbmljo.zip` | `wbmljo.rom` |


<a name="play-controls"></a>

<a name="guide-buttons"></a>

## Pocket controls and Monster Land cheats

Per-game controls and DIP options use the supplied APF instances. The seven optional Monster Land cheats are beta, off by default, and nonpersistent; the supported cheat instance is `wbmlvcd`, not `wbmlvc`. Other games do not expose the cheat menu. Jukebox, replays and high-score extras are omitted. Special controls and multiplayer are not fully tested.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## Batch ROM Builder & installation

1. [Download the ROM-free Pocket ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Sega_System_1_2/SegaSystem12_Pocket.zip).
2. Extract to your Pocket SD root.
3. Run **ROM Builder / Build All Games.bat** on Windows, choose your own MAME ROM collection folder and the SD root; click **BUILD ALL GAMES** once.
4. Run **Verify Pocket ROMs.bat** against the SD root. Files must be in `Assets/segasys12/common/`; missing files trigger framework ROM ID 1. Matching existing files are preserved; incompatible files are not silently overwritten.
5. Eject safely and choose the Sega System 1 / 2 Arcade Multi entry in openFPGA.

No copyrighted ROMs are included. See [BUILD.md](BUILD.md), [qualification](BUILD_QUALIFICATION.json) and [compatibility](COMPATIBILITY.txt). The fitted build has positive global setup/hold and SDRAM margins, but unresolved reset recovery (-13.210 ns); it is not fully timing-closed.

<a name="guide-source"></a>

## 🔧 Developer information

### From MiSTer to the Pocket

My earlier MiSTer work included the following enhancements and investigations:

- System 2 sound-command handshake and addressing, original mono balance and optional enhanced stereo.
- Native picture-width corrections, flipped scrolling and cocktail-mode sprite orientation work.
- Wonder Boy and Monster Land game-specific optional cheats and high-score handling.
- ROM configuration and decryption verification for Chrono Soldier and UFO Senshi Yohko Chan, and investigations into Choplifter and protected titles.
- Raster and memory efficiency improvements.

These are historical MiSTer development features, **not a promise that they are already available on the Pocket**. The goal is to preserve the original arcade behaviour first, then qualify useful optional features.

### Current Pocket release

B01 public beta (P001); owner smoke test passed. 59 selectable profiles; full gameplay checks pending. See BUILD.md.

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>

Two additional selectable Japanese titles: Ninja Princess (Japan), Seishun Scandal (Japan). All 59 game definition ROM hashes verified with the native Windows builder. Original FPGA bitstream unchanged.
