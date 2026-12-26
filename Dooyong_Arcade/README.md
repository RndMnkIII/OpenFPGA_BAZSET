<a name="cabinet"></a>
<div align="center">
<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#dooyong_arcade"><img src="../docs/assets/arcade/dooyong-bazset.webp" alt="Dooyong Arcade — original fighter jet marquee" width="800"></a>

# Dooyong Arcade

**DOOYONG &middot; 1990-1996 &middot; ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.1-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.1-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Dooyong_Arcade/Dooyong_Arcade_Pocket.zip)

[![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder_EXE-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Dooyong_Arcade/BAZSET_Dooyong_ROM_Builder.exe)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) &middot; [FPGA Source](source/) &middot; [All BAZSET Cores](../)

[Controls](#play-controls) &middot; [Setup](#pocket-setup) &middot; [Playing tips](#play-tips) &middot; [Hardware](#arcade-board) &middot; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#dooyong_arcade) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 (P004) · Horizontal and vertical**

Owner-tested; formal timing failed (-10.791 ns); Dock/multiplayer not independently verified.

**One-credit challenge**

Pick a vertical shooter and try a run watching the space around your ship. On the next credit look farther up the screen. Which view gives you more warning?

## Welcome to Dooyong Arcade!

Ten arcade game families and 25 selectable MAME variants, ranging from vertical shoot-'em-ups to puzzle games. BAZSET's Analogue Pocket adaptation of shmupfan's Dooyong FPGA core is available as a ROM-free public package. Barry tested the identical P004 FPGA bitstream on hardware and reported that it seems perfect; formal timing qualification is outstanding.

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

<details><summary>View all 25 game/set screenshots</summary>

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/bluehawk"><img src="../docs/assets/references/dooyong_arcade/mame/bluehawk.png" alt="Blue Hawk — original arcade gameplay screenshot" width="220"></a><br><b>Blue Hawk</b><br><a href="https://data.spludlow.co.uk/mame/machine/bluehawk">MAME set: bluehawk</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/bluehawkn"><img src="../docs/assets/references/dooyong_arcade/mame/bluehawkn.png" alt="Blue Hawk (Japan, NTC license, set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Blue Hawk (Japan, NTC license, set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/bluehawkn">MAME set: bluehawkn</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/bluehawkna"><img src="../docs/assets/references/dooyong_arcade/mame/bluehawkna.png" alt="Blue Hawk (Japan, NTC license, set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Blue Hawk (Japan, NTC license, set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/bluehawkna">MAME set: bluehawkna</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ddaydoo"><img src="../docs/assets/references/dooyong_arcade/mame/ddaydoo.png" alt="Chulgyeok D-Day (Korea) — original arcade gameplay screenshot" width="220"></a><br><b>Chulgyeok D-Day (Korea)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ddaydoo">MAME set: ddaydoo</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/flytiger"><img src="../docs/assets/references/dooyong_arcade/mame/flytiger.png" alt="Flying Tiger (set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Flying Tiger (set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/flytiger">MAME set: flytiger</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/flytigera"><img src="../docs/assets/references/dooyong_arcade/mame/flytigera.png" alt="Flying Tiger (set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Flying Tiger (set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/flytigera">MAME set: flytigera</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gulfstrmm"><img src="../docs/assets/references/dooyong_arcade/mame/gulfstrmm.png" alt="Gulf Storm (Japan, Media Shoji license) — original arcade gameplay screenshot" width="220"></a><br><b>Gulf Storm (Japan, Media Shoji license)</b><br><a href="https://data.spludlow.co.uk/mame/machine/gulfstrmm">MAME set: gulfstrmm</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gulfstrmk"><img src="../docs/assets/references/dooyong_arcade/mame/gulfstrmk.png" alt="Gulf Storm (Korea) — original arcade gameplay screenshot" width="220"></a><br><b>Gulf Storm (Korea)</b><br><a href="https://data.spludlow.co.uk/mame/machine/gulfstrmk">MAME set: gulfstrmk</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gulfstrm"><img src="../docs/assets/references/dooyong_arcade/mame/gulfstrm.png" alt="Gulf Storm (set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Gulf Storm (set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/gulfstrm">MAME set: gulfstrm</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gulfstrma"><img src="../docs/assets/references/dooyong_arcade/mame/gulfstrma.png" alt="Gulf Storm (set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Gulf Storm (set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/gulfstrma">MAME set: gulfstrma</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gulfstrmb"><img src="../docs/assets/references/dooyong_arcade/mame/gulfstrmb.png" alt="Gulf Storm (set 3) — original arcade gameplay screenshot" width="220"></a><br><b>Gulf Storm (set 3)</b><br><a href="https://data.spludlow.co.uk/mame/machine/gulfstrmb">MAME set: gulfstrmb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gundl94"><img src="../docs/assets/references/dooyong_arcade/mame/gundl94.png" alt="Gun Dealer &#x27;94 — original arcade gameplay screenshot" width="220"></a><br><b>Gun Dealer &#x27;94</b><br><a href="https://data.spludlow.co.uk/mame/machine/gundl94">MAME set: gundl94</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/polluxn"><img src="../docs/assets/references/dooyong_arcade/mame/polluxn.png" alt="Pollux (Japan, NTC license, distributed by Atlus) — original arcade gameplay screenshot" width="220"></a><br><b>Pollux (Japan, NTC license, distributed by Atlus)</b><br><a href="https://data.spludlow.co.uk/mame/machine/polluxn">MAME set: polluxn</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pollux"><img src="../docs/assets/references/dooyong_arcade/mame/pollux.png" alt="Pollux (set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Pollux (set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/pollux">MAME set: pollux</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/polluxa"><img src="../docs/assets/references/dooyong_arcade/mame/polluxa.png" alt="Pollux (set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Pollux (set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/polluxa">MAME set: polluxa</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/polluxa2"><img src="../docs/assets/references/dooyong_arcade/mame/polluxa2.png" alt="Pollux (set 3) — original arcade gameplay screenshot" width="220"></a><br><b>Pollux (set 3)</b><br><a href="https://data.spludlow.co.uk/mame/machine/polluxa2">MAME set: polluxa2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/popbingo"><img src="../docs/assets/references/dooyong_arcade/mame/popbingo.png" alt="Pop Bingo — original arcade gameplay screenshot" width="220"></a><br><b>Pop Bingo</b><br><a href="https://data.spludlow.co.uk/mame/machine/popbingo">MAME set: popbingo</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/primella"><img src="../docs/assets/references/dooyong_arcade/mame/primella.png" alt="Primella (Japan, NTC license) — original arcade gameplay screenshot" width="220"></a><br><b>Primella (Japan, NTC license)</b><br><a href="https://data.spludlow.co.uk/mame/machine/primella">MAME set: primella</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rshark"><img src="../docs/assets/references/dooyong_arcade/mame/rshark.png" alt="R-Shark (set 1) — original arcade gameplay screenshot" width="220"></a><br><b>R-Shark (set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rshark">MAME set: rshark</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rsharka"><img src="../docs/assets/references/dooyong_arcade/mame/rsharka.png" alt="R-Shark (set 2) — original arcade gameplay screenshot" width="220"></a><br><b>R-Shark (set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/rsharka">MAME set: rsharka</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/sadari"><img src="../docs/assets/references/dooyong_arcade/mame/sadari.png" alt="Sadari (Japan, NTC license) — original arcade gameplay screenshot" width="220"></a><br><b>Sadari (Japan, NTC license)</b><br><a href="https://data.spludlow.co.uk/mame/machine/sadari">MAME set: sadari</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/superxm"><img src="../docs/assets/references/dooyong_arcade/mame/superxm.png" alt="Super-X (Mitchell) — original arcade gameplay screenshot" width="220"></a><br><b>Super-X (Mitchell)</b><br><a href="https://data.spludlow.co.uk/mame/machine/superxm">MAME set: superxm</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/superx"><img src="../docs/assets/references/dooyong_arcade/mame/superx.png" alt="Super-X (NTC) — original arcade gameplay screenshot" width="220"></a><br><b>Super-X (NTC)</b><br><a href="https://data.spludlow.co.uk/mame/machine/superx">MAME set: superx</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/lastday"><img src="../docs/assets/references/dooyong_arcade/mame/lastday.png" alt="The Last Day (set 1) — original arcade gameplay screenshot" width="220"></a><br><b>The Last Day (set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/lastday">MAME set: lastday</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/lastdaya"><img src="../docs/assets/references/dooyong_arcade/mame/lastdaya.png" alt="The Last Day (set 2) — original arcade gameplay screenshot" width="220"></a><br><b>The Last Day (set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/lastdaya">MAME set: lastdaya</a></td></tr>
</table>

</details>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

<details><summary>View MAME data for all 25 supported sets</summary>

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/bluehawk">bluehawk</a></td><td>Blue Hawk</td><td>1993</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/bluehawkn">bluehawkn</a></td><td>Blue Hawk (Japan, NTC license, set 1)</td><td>1993</td><td>Dooyong (NTC license)</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/bluehawkna">bluehawkna</a></td><td>Blue Hawk (Japan, NTC license, set 2)</td><td>1993</td><td>Dooyong (NTC license)</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ddaydoo">ddaydoo</a></td><td>Chulgyeok D-Day (Korea)</td><td>1990</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/flytiger">flytiger</a></td><td>Flying Tiger (set 1)</td><td>1992</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/flytigera">flytigera</a></td><td>Flying Tiger (set 2)</td><td>1992</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gulfstrmm">gulfstrmm</a></td><td>Gulf Storm (Japan, Media Shoji license)</td><td>1991</td><td>Dooyong (Media Shoji license)</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gulfstrmk">gulfstrmk</a></td><td>Gulf Storm (Korea)</td><td>1991</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gulfstrm">gulfstrm</a></td><td>Gulf Storm (set 1)</td><td>1991</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gulfstrma">gulfstrma</a></td><td>Gulf Storm (set 2)</td><td>1991</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gulfstrmb">gulfstrmb</a></td><td>Gulf Storm (set 3)</td><td>1991</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gundl94">gundl94</a></td><td>Gun Dealer &#x27;94</td><td>1994</td><td>Dooyong</td><td>2</td><td>384×256, rotate 0°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/polluxn">polluxn</a></td><td>Pollux (Japan, NTC license, distributed by Atlus)</td><td>1991</td><td>Dooyong (NTC / Atlus license)</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pollux">pollux</a></td><td>Pollux (set 1)</td><td>1991</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/polluxa">polluxa</a></td><td>Pollux (set 2)</td><td>1991</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/polluxa2">polluxa2</a></td><td>Pollux (set 3)</td><td>1991</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/popbingo">popbingo</a></td><td>Pop Bingo</td><td>1996</td><td>Dooyong</td><td>2</td><td>384×240, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 10.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/primella">primella</a></td><td>Primella (Japan, NTC license)</td><td>1994</td><td>Dooyong (NTC license)</td><td>2</td><td>384×256, rotate 0°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rshark">rshark</a></td><td>R-Shark (set 1)</td><td>1995</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rsharka">rsharka</a></td><td>R-Shark (set 2)</td><td>1995</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/sadari">sadari</a></td><td>Sadari (Japan, NTC license)</td><td>1993</td><td>Dooyong (NTC license)</td><td>2</td><td>384×256, rotate 0°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/superxm">superxm</a></td><td>Super-X (Mitchell)</td><td>1994</td><td>Dooyong (Mitchell license)</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/superx">superx</a></td><td>Super-X (NTC)</td><td>1994</td><td>Dooyong (NTC license)</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Motorola MC68000 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 4.00 MHz; OKI MSM6295 ADPCM @ 1.00 MHz</td><td>joy 8-way, 4 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/lastday">lastday</a></td><td>The Last Day (set 1)</td><td>1990</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/lastdaya">lastdaya</a></td><td>The Last Day (set 2)</td><td>1990</td><td>Dooyong</td><td>2</td><td>384×240, rotate 270°, 60.00 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 4.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

</details>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Dooyong_Arcade_Pocket.zip](Dooyong_Arcade_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Action 1 | Action 1 |
| B | Action 2 | Action 2 |
| X | Action 3 | Action 3 |
| L | Service | Service |
| Start | Start | Start |
| Select | Coin | Coin |
| R | Pause | Pause |

*Packaged definition: Cores/bazset.Dooyong/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Supported games

| Game family | Primary MAME ZIP | Year | Display | CPU | Sound |
| --- | --- | --- | --- | --- | --- |
| The Last Day | lastday.zip | 1990 | Vertical | Z80 | 2x YM2203 |
| Gulf Storm | gulfstrm.zip | 1991 | Vertical | Z80 | 2x YM2203 |
| Pollux | pollux.zip | 1991 | Vertical | Z80 | 2x YM2203 |
| Flying Tiger | flytiger.zip | 1992 | Vertical | Z80 | YM2151 + M6295 |
| Blue Hawk | bluehawk.zip | 1993 | Vertical | Z80 | YM2151 + M6295 |
| Sadari | sadari.zip | 1993 | Horizontal | Z80 | YM2151 + M6295 |
| Gun Dealer '94 / Primella | gundl94.zip | 1994 | Horizontal | Z80 | YM2151 + M6295 |
| Super-X | superx.zip | 1994 | Vertical | 68000 | YM2151 + M6295 |
| R-Shark | rshark.zip | 1995 | Vertical | 68000 | YM2151 + M6295 |
| Pop Bingo | popbingo.zip | 1996 | Horizontal | 68000 | YM2151 + M6295 |

<details><summary>All 25 variants and exact MAME input ZIP names</summary>

| Variant | Input ZIP(s) | Builder output |
| --- | --- | --- |
| The Last Day (set 1) | lastday.zip | lastday.rom |
| The Last Day (set 2) | lastdaya.zip, lastday.zip | lastdaya.rom |
| Chulgyeok D-Day (Korea) | ddaydoo.zip, lastday.zip | ddaydoo.rom |
| Gulf Storm (set 1) | gulfstrm.zip | gulfstrm.rom |
| Gulf Storm (set 2) | gulfstrma.zip, gulfstrm.zip | gulfstrma.rom |
| Gulf Storm (set 3) | gulfstrmb.zip, gulfstrm.zip | gulfstrmb.rom |
| Gulf Storm (Japan, Media Shoji license) | gulfstrmm.zip, gulfstrm.zip | gulfstrmm.rom |
| Gulf Storm (Korea) | gulfstrmk.zip, gulfstrm.zip | gulfstrmk.rom |
| Pollux (set 1) | pollux.zip | pollux.rom |
| Pollux (set 2) | polluxa.zip, pollux.zip | polluxa.rom |
| Pollux (set 3) | polluxa2.zip, pollux.zip | polluxa2.rom |
| Pollux (Japan, NTC license, distributed by Atlus) | polluxn.zip, pollux.zip | polluxn.rom |
| Blue Hawk | bluehawk.zip | bluehawk.rom |
| Blue Hawk (Japan, NTC license, set 1) | bluehawkn.zip, bluehawk.zip | bluehawkn.rom |
| Blue Hawk (Japan, NTC license, set 2) | bluehawkna.zip, bluehawk.zip | bluehawkna.rom |
| Flying Tiger (set 1) | flytiger.zip | flytiger.rom |
| Flying Tiger (set 2) | flytigera.zip, flytiger.zip | flytigera.rom |
| Sadari (Japan, NTC license) | sadari.zip | sadari.rom |
| Gun Dealer '94 | gundl94.zip | gundl94.rom |
| Primella (Japan, NTC license) | primella.zip, gundl94.zip | primella.rom |
| Super-X (NTC) | superx.zip | superx.rom |
| Super-X (Mitchell) | superxm.zip, superx.zip | superxm.rom |
| R-Shark (set 1) | rshark.zip | rshark.rom |
| R-Shark (set 2) | rsharka.zip, rshark.zip | rsharka.rom |
| Pop Bingo | popbingo.zip | popbingo.rom |

</details>

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>
## Screenshots and arcade artwork

[Colour marquee](../docs/assets/arcade/dooyong-bazset.webp) · [Pocket grayscale preview](../docs/assets/marquees/dooyong.png)

<img src="../docs/assets/references/dooyong_arcade/the-last-day-upstream-simulation-reference-7bb0d5f8.webp" width="23%" alt="The Last Day upstream simulation reference"> <img src="../docs/assets/references/dooyong_arcade/gulf-storm-upstream-simulation-reference-7e4a5f24.webp" width="23%" alt="Gulf Storm upstream simulation reference"> <img src="../docs/assets/references/dooyong_arcade/pollux-upstream-simulation-reference-e1486897.webp" width="23%" alt="Pollux upstream simulation reference"> <img src="../docs/assets/references/dooyong_arcade/flying-tiger-upstream-simulation-reference-93430e80.webp" width="23%" alt="Flying Tiger upstream simulation reference"> <img src="../docs/assets/references/dooyong_arcade/blue-hawk-upstream-simulation-reference-19feb7b6.webp" width="23%" alt="Blue Hawk upstream simulation reference"> <img src="../docs/assets/references/dooyong_arcade/sadari-upstream-simulation-reference-40ad1529.webp" width="23%" alt="Sadari upstream simulation reference"> <img src="../docs/assets/references/dooyong_arcade/gun-dealer-94-primella-upstream-simulation-refer-fabcc128.webp" width="23%" alt="Gun Dealer &#x27;94 / Primella upstream simulation reference"> <img src="../docs/assets/references/dooyong_arcade/super-x-upstream-simulation-reference-f2623892.webp" width="23%" alt="Super-X upstream simulation reference"> <img src="../docs/assets/references/dooyong_arcade/r-shark-upstream-simulation-reference-e0ff1687.webp" width="23%" alt="R-Shark upstream simulation reference"> <img src="../docs/assets/references/dooyong_arcade/pop-bingo-upstream-simulation-reference-797ab0aa.webp" width="23%" alt="Pop Bingo upstream simulation reference"> 

Reference imagery from [shmupfan's original RTL simulation gallery](https://github.com/shmupfan/Arcade-Dooyong_MiSTer); these are not Pocket captures. The original BAZSET fighter-jet marquee is an owner-approved new design, not official game artwork.

<a name="guide-history"></a>

## Did you know?

- Dooyong's earlier boards use a Z80 main CPU; Super-X, R-Shark and Pop Bingo use a 68000.
- The Last Day, Gulf Storm and Pollux use two YM2203 chips; later games use YM2151 and OKI M6295.
- One upstream renderer handles ROM tilemaps, text and both sprite formats across the game families.
- Primella is an alternate of Gun Dealer '94, while Chulgyeok D-Day is a Korean alternate of The Last Day.

Source: [upstream board/game table](https://github.com/shmupfan/Arcade-Dooyong_MiSTer) and [MAME Dooyong driver](https://github.com/mamedev/mame/blob/master/src/mame/dooyong/dooyong.cpp).

<a name="play-tips"></a>
<a name="guide-tips"></a>

## Playing tips

- For the vertical shooters, use small movements to weave through enemy fire and learn the attack patterns.
- For the horizontal puzzle games, take time to plan your matches and watch the board.

<a name="arcade-board"></a>
<a name="guide-board"></a>

## Original arcade hardware

| | Details |
| --- | --- |
| Manufacturer | Dooyong and licensees |
| Main CPU | Z80 or 68000 |
| Sound | YM2203, YM2151, OKI M6295 |
| Video | ROM tilemaps, sprites, text |
| Pocket scaler | 384 x 240 or 384 x 256; per-game orientation |

## Game information

| | Details |
| --- | --- |
| Arcade games | 10 families, 25 variants |
| Years | 1990-1996 |
| Genres | Shooting and puzzle |
| Pocket category | Arcade Multi |
| Release | 1.0.0 (P004) |
| Status | Owner-tested; experimental timing, worst slack -10.791 ns |

<a name="play-controls"></a>
<a name="guide-buttons"></a>

## Pocket controls

<img src="../docs/assets/controls-dooyong.svg" alt="Dooyong Pocket control mapping" width="850">

| Button | Action |
| --- | --- |
| D-pad | Move |
| A | Action 1 |
| B | Action 2 |
| X | Action 3 |
| Select | Coin |
| Start | Start |
| L | Service |
| R | Mappable Pause |

Game-specific actions vary. Dock, multiplayer and reset-free switching have not been independently verified.

<a name="pocket-setup"></a>
<a name="guide-install"></a>

## ROM Builder and installation

[Quick start](START_HERE.txt) · [Release checksums](RELEASE_SHA256.json) · [Pocket artwork guide](../docs/ROM_BUILDER_GUIDE.md#pocket-menu-artwork)

1. Extract the ROM-free ZIP and merge Cores, Platforms and Assets at the root of the SD card.
2. Run the included native Windows GUI ROM Builder EXE with your own lawful MAME 0.289 archives.
3. Choose the SD root and verify/build. Each output is 7,602,180 bytes at <code>Assets/dooyong/bazset.Dooyong/roms/&lt;set&gt;.rom</code>.
4. Select Arcade Multi / Dooyong Arcade and choose a game.

[Download the native Windows ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Dooyong_Arcade/BAZSET_Dooyong_ROM_Builder.exe) · [Beginner ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md)

<a name="guide-source"></a>

## Developer information

- Exact owner-tested P004 compressed bitstream retained, no Quartus rebuild.
- Official openfpga-validator 0.7.0 exited 0 on the exact ROM-free archive. 25 variant ROM Builder checksums verified; synthetic full-image APF/SDRAM/SRAM loader passed.
- 16,481 / 18,480 ALMs (89%); formal timing failed, worst slack -10.791 ns, external memory timing coverage incomplete. This is not certification of every game or feature.
- [Build instructions](BUILD.md) · [Development notes](DEVELOPMENT.md) · [Release SHA-256](RELEASE_SHA256.json) · [Source](source/).

## Credits and licenses

Thanks to [shmupfan](https://github.com/shmupfan/Arcade-Dooyong_MiSTer), MAME contributors, Daniel Wallner, Jorge Cwik, Jose Tejada and the module authors. Upstream revision 8f261968bd4dba40a359580fce1e913276a0f171; GPL-3.0-or-later with component notices preserved. See [CREDITS](CREDITS.md) and [LICENSE](LICENSE).

---

<div align="center">

## Pocket Library

Listed in the [Pocket Library as bazset.Dooyong](https://github.com/openfpga-library/analogue-pocket/blob/main/_data/cores/bazset.Dooyong.yml).

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>


### 1.0.1 — artwork-only update (2026-12-17)
Reframed the existing arcade artwork and regenerated the exact native 521 × 165 grayscale marquee. FPGA bitstream, MRA recipes and ROM builder are unchanged.
