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

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome

Double Dragon, Double Dragon II, China Gate, Xain'd Sleena, Battle Lane and more in one Arcade Multi core. Owner-tested on Analogue Pocket. 36 selectable sets. Pick another game from the core settings menu with **Arcade Game**.

<a name="play-controls"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

<details><summary>View all 36 game/set screenshots</summary>

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/battlane"><img src="../docs/assets/references/technos6809/mame/battlane.png" alt="Battle Lane! Vol. 5 — original arcade gameplay screenshot" width="220"></a><br><b>Battle Lane! Vol. 5</b><br><a href="https://data.spludlow.co.uk/mame/machine/battlane">MAME set: battlane</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/battlane2"><img src="../docs/assets/references/technos6809/mame/battlane2.png" alt="Battle Lane! Vol. 5 (Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Battle Lane! Vol. 5 (Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/battlane2">MAME set: battlane2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/battlane3"><img src="../docs/assets/references/technos6809/mame/battlane3.png" alt="Battle Lane! Vol. 5 (Set 3) — original arcade gameplay screenshot" width="220"></a><br><b>Battle Lane! Vol. 5 (Set 3)</b><br><a href="https://data.spludlow.co.uk/mame/machine/battlane3">MAME set: battlane3</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/chinagat"><img src="../docs/assets/references/technos6809/mame/chinagat.png" alt="China Gate — original arcade gameplay screenshot" width="220"></a><br><b>China Gate</b><br><a href="https://data.spludlow.co.uk/mame/machine/chinagat">MAME set: chinagat</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddungeon"><img src="../docs/assets/references/technos6809/mame/ddungeon.png" alt="Dangerous Dungeons — original arcade gameplay screenshot" width="220"></a><br><b>Dangerous Dungeons</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddungeon">MAME set: ddungeon</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddungeone"><img src="../docs/assets/references/technos6809/mame/ddungeone.png" alt="Dangerous Dungeons (Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Dangerous Dungeons (Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddungeone">MAME set: ddungeone</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/darktowr"><img src="../docs/assets/references/technos6809/mame/darktowr.png" alt="Dark Tower — original arcade gameplay screenshot" width="220"></a><br><b>Dark Tower</b><br><a href="https://data.spludlow.co.uk/mame/machine/darktowr">MAME set: darktowr</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragon"><img src="../docs/assets/references/technos6809/mame/ddragon.png" alt="Double Dragon — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragon">MAME set: ddragon</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragonbl"><img src="../docs/assets/references/technos6809/mame/ddragonbl.png" alt="Double Dragon (Bootleg With HD6309) — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon (Bootleg With HD6309)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragonbl">MAME set: ddragonbl</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragonbla"><img src="../docs/assets/references/technos6809/mame/ddragonbla.png" alt="Double Dragon (Bootleg With MC6803) — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon (Bootleg With MC6803)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragonbla">MAME set: ddragonbla</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragonbl2"><img src="../docs/assets/references/technos6809/mame/ddragonbl2.png" alt="Double Dragon (Bootleg) — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon (Bootleg)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragonbl2">MAME set: ddragonbl2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragonj"><img src="../docs/assets/references/technos6809/mame/ddragonj.png" alt="Double Dragon (Japan Set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon (Japan Set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragonj">MAME set: ddragonj</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragonja"><img src="../docs/assets/references/technos6809/mame/ddragonja.png" alt="Double Dragon (Japan Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon (Japan Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragonja">MAME set: ddragonja</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragonu"><img src="../docs/assets/references/technos6809/mame/ddragonu.png" alt="Double Dragon (US Set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon (US Set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragonu">MAME set: ddragonu</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragonua"><img src="../docs/assets/references/technos6809/mame/ddragonua.png" alt="Double Dragon (US Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon (US Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragonua">MAME set: ddragonua</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragonub"><img src="../docs/assets/references/technos6809/mame/ddragonub.png" alt="Double Dragon (US Set 3) — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon (US Set 3)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragonub">MAME set: ddragonub</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragona"><img src="../docs/assets/references/technos6809/mame/ddragona.png" alt="Double Dragon (World Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon (World Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragona">MAME set: ddragona</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragon2"><img src="../docs/assets/references/technos6809/mame/ddragon2.png" alt="Double Dragon II- The Revenge — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon II- The Revenge</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragon2">MAME set: ddragon2</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragon2j"><img src="../docs/assets/references/technos6809/mame/ddragon2j.png" alt="Double Dragon II- The Revenge (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon II- The Revenge (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragon2j">MAME set: ddragon2j</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragon2u"><img src="../docs/assets/references/technos6809/mame/ddragon2u.png" alt="Double Dragon II- The Revenge (US) — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon II- The Revenge (US)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragon2u">MAME set: ddragon2u</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddragon2bl"><img src="../docs/assets/references/technos6809/mame/ddragon2bl.png" alt="Double Dragon II- The Revenge (US, Bootleg) — original arcade gameplay screenshot" width="220"></a><br><b>Double Dragon II- The Revenge (US, Bootleg)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddragon2bl">MAME set: ddragon2bl</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/saiyugoub1"><img src="../docs/assets/references/technos6809/mame/saiyugoub1.png" alt="Sai Yu Gou Ma Roku (Japan Bootleg 1) — original arcade gameplay screenshot" width="220"></a><br><b>Sai Yu Gou Ma Roku (Japan Bootleg 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/saiyugoub1">MAME set: saiyugoub1</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/saiyugoub2"><img src="../docs/assets/references/technos6809/mame/saiyugoub2.png" alt="Sai Yu Gou Ma Roku (Japan Bootleg 2) — original arcade gameplay screenshot" width="220"></a><br><b>Sai Yu Gou Ma Roku (Japan Bootleg 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/saiyugoub2">MAME set: saiyugoub2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/saiyugou"><img src="../docs/assets/references/technos6809/mame/saiyugou.png" alt="Sai Yu Gou Ma Roku (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Sai Yu Gou Ma Roku (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/saiyugou">MAME set: saiyugou</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/solrwarr"><img src="../docs/assets/references/technos6809/mame/solrwarr.png" alt="Solar-Warrior (US) — original arcade gameplay screenshot" width="220"></a><br><b>Solar-Warrior (US)</b><br><a href="https://data.spludlow.co.uk/mame/machine/solrwarr">MAME set: solrwarr</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/stoffy"><img src="../docs/assets/references/technos6809/mame/stoffy.png" alt="Super Toffy — original arcade gameplay screenshot" width="220"></a><br><b>Super Toffy</b><br><a href="https://data.spludlow.co.uk/mame/machine/stoffy">MAME set: stoffy</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/stoffyu"><img src="../docs/assets/references/technos6809/mame/stoffyu.png" alt="Super Toffy (Unico License) — original arcade gameplay screenshot" width="220"></a><br><b>Super Toffy (Unico License)</b><br><a href="https://data.spludlow.co.uk/mame/machine/stoffyu">MAME set: stoffyu</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/tstrike"><img src="../docs/assets/references/technos6809/mame/tstrike.png" alt="Thunder Strike — original arcade gameplay screenshot" width="220"></a><br><b>Thunder Strike</b><br><a href="https://data.spludlow.co.uk/mame/machine/tstrike">MAME set: tstrike</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/tstrikea"><img src="../docs/assets/references/technos6809/mame/tstrikea.png" alt="Thunder Strike (Set 2, Older) — original arcade gameplay screenshot" width="220"></a><br><b>Thunder Strike (Set 2, Older)</b><br><a href="https://data.spludlow.co.uk/mame/machine/tstrikea">MAME set: tstrikea</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/toffy"><img src="../docs/assets/references/technos6809/mame/toffy.png" alt="Toffy — original arcade gameplay screenshot" width="220"></a><br><b>Toffy</b><br><a href="https://data.spludlow.co.uk/mame/machine/toffy">MAME set: toffy</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/toffya"><img src="../docs/assets/references/technos6809/mame/toffya.png" alt="Toffy (Unencrypted) — original arcade gameplay screenshot" width="220"></a><br><b>Toffy (Unencrypted)</b><br><a href="https://data.spludlow.co.uk/mame/machine/toffya">MAME set: toffya</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/xsleena"><img src="../docs/assets/references/technos6809/mame/xsleena.png" alt="Xain&#x27;d Sleena — original arcade gameplay screenshot" width="220"></a><br><b>Xain&#x27;d Sleena</b><br><a href="https://data.spludlow.co.uk/mame/machine/xsleena">MAME set: xsleena</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/xsleenaba"><img src="../docs/assets/references/technos6809/mame/xsleenaba.png" alt="Xain&#x27;d Sleena (Bootleg, Bugfixed) — original arcade gameplay screenshot" width="220"></a><br><b>Xain&#x27;d Sleena (Bootleg, Bugfixed)</b><br><a href="https://data.spludlow.co.uk/mame/machine/xsleenaba">MAME set: xsleenaba</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/xsleenab"><img src="../docs/assets/references/technos6809/mame/xsleenab.png" alt="Xain&#x27;d Sleena (Bootleg, Set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Xain&#x27;d Sleena (Bootleg, Set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/xsleenab">MAME set: xsleenab</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/xsleenabb"><img src="../docs/assets/references/technos6809/mame/xsleenabb.png" alt="Xain&#x27;d Sleena (Bootleg, Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Xain&#x27;d Sleena (Bootleg, Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/xsleenabb">MAME set: xsleenabb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/xsleenaj"><img src="../docs/assets/references/technos6809/mame/xsleenaj.png" alt="Xain&#x27;d Sleena (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Xain&#x27;d Sleena (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/xsleenaj">MAME set: xsleenaj</a></td></tr>
</table>

</details>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

<details><summary>View MAME data for all 36 supported sets</summary>

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/battlane">battlane</a></td><td>Battle Lane! Vol. 5 (set 1)</td><td>1986</td><td>Technos Japan (Taito license)</td><td>2</td><td>240×256, rotate 90°, 60.00 Hz</td><td>Motorola MC6809E @ 1.50 MHz</td><td>YM3526 OPL @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/battlane2">battlane2</a></td><td>Battle Lane! Vol. 5 (set 2)</td><td>1986</td><td>Technos Japan (Taito license)</td><td>2</td><td>240×256, rotate 90°, 60.00 Hz</td><td>Motorola MC6809E @ 1.50 MHz</td><td>YM3526 OPL @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/battlane3">battlane3</a></td><td>Battle Lane! Vol. 5 (set 3)</td><td>1986</td><td>Technos Japan (Taito license)</td><td>2</td><td>240×256, rotate 90°, 60.00 Hz</td><td>Motorola MC6809E @ 1.50 MHz</td><td>YM3526 OPL @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/chinagat">chinagat</a></td><td>China Gate (US)</td><td>1988</td><td>Technos Japan (Taito / Romstar license)</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309 @ 6.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.06 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddungeon">ddungeon</a></td><td>Dangerous Dungeons (set 1)</td><td>1992</td><td>The Game Room</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD63701Y0 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz; Motorola MC68705P3 @ 4.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 4-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddungeone">ddungeone</a></td><td>Dangerous Dungeons (set 2)</td><td>1992</td><td>East Coast Coin Company</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD63701Y0 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz; Motorola MC68705P3 @ 4.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 4-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/darktowr">darktowr</a></td><td>Dark Tower</td><td>1992</td><td>The Game Room</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD63701Y0 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz; Motorola MC68705P3 @ 4.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 4-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragonbl">ddragonbl</a></td><td>Double Dragon (bootleg with HD6309)</td><td>1987</td><td>bootleg</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD6309E @ 1.50 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragonbla">ddragonbla</a></td><td>Double Dragon (bootleg with MC6803)</td><td>1987</td><td>bootleg</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Motorola MC6803 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragonbl2">ddragonbl2</a></td><td>Double Dragon (bootleg)</td><td>1987</td><td>bootleg</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD63701Y0 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragonj">ddragonj</a></td><td>Double Dragon (Japan set 1)</td><td>1987</td><td>Technos Japan</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD63701Y0 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragonja">ddragonja</a></td><td>Double Dragon (Japan set 2)</td><td>1987</td><td>Technos Japan</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD63701Y0 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragonu">ddragonu</a></td><td>Double Dragon (US set 1)</td><td>1987</td><td>Technos Japan (Taito America license)</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD63701Y0 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragonua">ddragonua</a></td><td>Double Dragon (US set 2)</td><td>1987</td><td>Technos Japan (Taito America license)</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD63701Y0 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragonub">ddragonub</a></td><td>Double Dragon (US set 3)</td><td>1987</td><td>Technos Japan (Taito America license)</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD63701Y0 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragon">ddragon</a></td><td>Double Dragon (World set 1)</td><td>1987</td><td>Technos Japan (Taito license)</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD63701Y0 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragona">ddragona</a></td><td>Double Dragon (World set 2)</td><td>1987</td><td>Technos Japan (Taito license)</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD63701Y0 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragon2j">ddragon2j</a></td><td>Double Dragon II: The Revenge (Japan)</td><td>1988</td><td>Technos Japan</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Zilog Z80 @ 4.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.06 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragon2u">ddragon2u</a></td><td>Double Dragon II: The Revenge (US)</td><td>1988</td><td>Technos Japan</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Zilog Z80 @ 4.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.06 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragon2bl">ddragon2bl</a></td><td>Double Dragon II: The Revenge (US, bootleg)</td><td>1988</td><td>bootleg</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Zilog Z80 @ 4.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.06 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddragon2">ddragon2</a></td><td>Double Dragon II: The Revenge (World)</td><td>1988</td><td>Technos Japan</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Zilog Z80 @ 4.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.06 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/saiyugoub1">saiyugoub1</a></td><td>Sai Yu Gou Ma Roku (Japan bootleg 1)</td><td>1988</td><td>bootleg</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Motorola MC6809E @ 1.50 MHz; Zilog Z80 @ 3.58 MHz; Intel 8748 @ 9.26 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 386.0 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/saiyugoub2">saiyugoub2</a></td><td>Sai Yu Gou Ma Roku (Japan bootleg 2)</td><td>1988</td><td>bootleg</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Motorola MC6809E @ 1.50 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2203 OPN @ 3.58 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/saiyugou">saiyugou</a></td><td>Sai Yu Gou Ma Roku (Japan)</td><td>1988</td><td>Technos Japan</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309 @ 6.00 MHz; Zilog Z80 @ 3.58 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.06 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/solrwarr">solrwarr</a></td><td>Solar-Warrior (US)</td><td>1986</td><td>Technos Japan (Taito / Memetron license)</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Motorola MC6809E @ 1.50 MHz; Motorola MC6809 @ 6.00 MHz; Motorola MC68705P5 @ 3.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/stoffy">stoffy</a></td><td>Super Toffy</td><td>1994</td><td>Midas</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz</td><td>joy 4-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/stoffyu">stoffyu</a></td><td>Super Toffy (Unico license)</td><td>1994</td><td>Midas (Unico license)</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz</td><td>joy 4-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/tstrike">tstrike</a></td><td>Thunder Strike (set 1)</td><td>1991</td><td>East Coast Coin Company</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD63701Y0 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz; Motorola MC68705P3 @ 4.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/tstrikea">tstrikea</a></td><td>Thunder Strike (set 2, older)</td><td>1991</td><td>The Game Room</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Hitachi HD63701Y0 @ 6.00 MHz; Motorola MC6809 @ 6.00 MHz; Motorola MC68705P3 @ 4.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM5205 ADPCM @ 375.0 kHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/toffy">toffy</a></td><td>Toffy (encrypted)</td><td>1993</td><td>Midas</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz</td><td>joy 4-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/toffya">toffya</a></td><td>Toffy (unencrypted)</td><td>1993</td><td>Midas</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Hitachi HD6309E @ 3.00 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2151 OPM @ 3.58 MHz</td><td>joy 4-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/xsleenaba">xsleenaba</a></td><td>Xain&#x27;d Sleena (bootleg, bugfixed)</td><td>1987</td><td>bootleg</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Motorola MC6809E @ 1.50 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/xsleenab">xsleenab</a></td><td>Xain&#x27;d Sleena (bootleg, set 1)</td><td>1986</td><td>bootleg</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Motorola MC6809E @ 1.50 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/xsleenabb">xsleenabb</a></td><td>Xain&#x27;d Sleena (bootleg, set 2)</td><td>1987</td><td>bootleg</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Motorola MC6809E @ 1.50 MHz; Motorola MC6809 @ 6.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/xsleenaj">xsleenaj</a></td><td>Xain&#x27;d Sleena (Japan)</td><td>1986</td><td>Technos Japan</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Motorola MC6809E @ 1.50 MHz; Motorola MC6809 @ 6.00 MHz; Motorola MC68705P5 @ 3.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/xsleena">xsleena</a></td><td>Xain&#x27;d Sleena (World)</td><td>1986</td><td>Technos Japan (Taito license)</td><td>2</td><td>256×240, rotate 0°, 57.44 Hz</td><td>Motorola MC6809E @ 1.50 MHz; Motorola MC6809 @ 6.00 MHz; Motorola MC68705P5 @ 3.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

</details>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Technos6809_Pocket.zip](Technos6809_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 |
|---|---|
| A | Button 1 |
| B | Button 2 |
| X | Button 3 |
| Select | Coin |
| Start | Start |
| R | 2P Start |

*Packaged definition: Cores/bazset.Technos6809/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="guide-history"></a>

## Did you know?

- The MAME reference covers **36 ROM-set entries**. Regional, revision, bootleg and prototype variants may be separate entries rather than separate game families.
- The MAME year fields run from **1986** (Battle Lane! Vol. 5 (set 1)) to **1994** (Super Toffy (Unico license)). These fields can include bootleg, hack or prototype records and are not necessarily a release chronology.
- The most frequent manufacturer field is **bootleg** (9/36 entries).
- The most common listed CPU is **Hitachi HD6309E** (23/36 entries); audio hardware is recorded per set in the table below.

*Source: the linked MAME machine records in the [set-by-set metadata audit](../docs/MAME_METADATA_AUDIT.tsv).*


<a name="guide-tips"></a>

## Playing tips

- Pocket button reference: A = Button 1; B = Button 2; X = Button 3; R = 2P Start; Start = Start; Select = Coin. The full shipped mapping, including other controllers, is in the table above.
- Check the matching MAME row for the selected game before playing: original joystick types and button counts vary between sets.

*Pocket assignments are taken from the input.json inside the shipped ZIP; original cabinet controls come from the linked MAME records.*


<a name="guide-buttons"></a>

## Pocket controls

| Pocket | Game action |
|---|---|
| D-pad | Move |
| A / B / X | Buttons 1 / 2 / 3 |
| Select | Coin |
| Start | Player 1 start |
| R | Player 2 start |

<a name="pocket-setup"></a>

<a name="guide-install"></a>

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

<a name="guide-source"></a>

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
