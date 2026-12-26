<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/fantasia/"><img src="../docs/assets/references/expro02/expro02-title.webp" alt="EXPRO-02 Arcade Collection marquee" width="800"></a>

# EXPRO-02 Arcade Collection

**KANEKO • COMAD • 1990–2002 • ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.0-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge) ![Games](https://img.shields.io/badge/GAMES-34_sets-f5bc2b?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.0-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Fantasia/EXPRO02_Pocket.zip)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [FPGA Source](source/) • [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [native Windows ROM Builder](BAZSET_EXPRO02_ROM_Builder.exe) (recommended) or the [MRA + EXP2 recipes and compatibility notes](mra/README.md).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Games](#game-list) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Known issues](#known-issues) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/fantasia/) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 · Horizontal and vertical games**

Tested by BAZSET on a real Analogue Pocket. Not every one of the 34 sets has been played on hardware.

**One-credit challenge**

Claim 80% of the screen before the timer runs out — and never get caught out in the open while you're drawing.

## 🕹️ Welcome to the EXPRO-02 Arcade Collection!

In 1990 Kaneko took the classic *Qix* formula, put a hidden picture behind the playfield and created **Gals Panic** — one of the most successful Qix-style games ever made. Its EXPRO-02 board added zoom and scroll effects, and a few years later Korea's Comad built a whole family of look-alike games on similar hardware: **Fantasia**, **New Fantasia**, **Fantasy '95**, **Miss World '96**, **Super Model**, **Zip & Zap** and more.

Steer your marker around the edge, cut into the playfield to claim territory and reveal the picture underneath, while the bouncing enemies try to catch your unfinished line.

This core brings **34 game sets** from that family to the Analogue Pocket through the BAZSET openFPGA project.

> **Adult content:** several games in this family contain nudity (sets marked *Nude* or *Explicit*). Choose your sets accordingly.

| Pocket guide | Qix-style puzzle · 1.0.0 |
| :--- | :--- |
| Original display | Horizontal and vertical, per game |
| Multiplayer | Not verified on Pocket |
| ROM input | Your own MAME ZIPs for each set (see [the game list](#game-list)) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

<details><summary>View all 34 game/set screenshots</summary>

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fantasiaa"><img src="../docs/assets/references/fantasia/mame/fantasiaa.png" alt="Fantasia (940307 PCB) — original arcade gameplay screenshot" width="220"></a><br><b>Fantasia (940307 PCB)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fantasiaa">MAME set: fantasiaa</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fantasia"><img src="../docs/assets/references/fantasia/mame/fantasia.png" alt="Fantasia (940429 PCB, set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Fantasia (940429 PCB, set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fantasia">MAME set: fantasia</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fantasiab"><img src="../docs/assets/references/fantasia/mame/fantasiab.png" alt="Fantasia (940429 PCB, set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Fantasia (940429 PCB, set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fantasiab">MAME set: fantasiab</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fantasian"><img src="../docs/assets/references/fantasia/mame/fantasian.png" alt="Fantasia (940803 PCB) — original arcade gameplay screenshot" width="220"></a><br><b>Fantasia (940803 PCB)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fantasian">MAME set: fantasian</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fantsia2n"><img src="../docs/assets/references/fantasia/mame/fantsia2n.png" alt="Fantasia II (1998) — original arcade gameplay screenshot" width="220"></a><br><b>Fantasia II (1998)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fantsia2n">MAME set: fantsia2n</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fantsia2"><img src="../docs/assets/references/fantasia/mame/fantsia2.png" alt="Fantasia II (Explicit) — original arcade gameplay screenshot" width="220"></a><br><b>Fantasia II (Explicit)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fantsia2">MAME set: fantsia2</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fantsia2a"><img src="../docs/assets/references/fantasia/mame/fantsia2a.png" alt="Fantasia II (Less Explicit) — original arcade gameplay screenshot" width="220"></a><br><b>Fantasia II (Less Explicit)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fantsia2a">MAME set: fantsia2a</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fantsy95"><img src="../docs/assets/references/fantasia/mame/fantsy95.png" alt="Fantasy &#x27;95 — original arcade gameplay screenshot" width="220"></a><br><b>Fantasy &#x27;95</b><br><a href="https://data.spludlow.co.uk/mame/machine/fantsy95">MAME set: fantsy95</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galhustl"><img src="../docs/assets/references/fantasia/mame/galhustl.png" alt="Gals Hustler (set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Gals Hustler (set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/galhustl">MAME set: galhustl</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galhustla"><img src="../docs/assets/references/fantasia/mame/galhustla.png" alt="Gals Hustler (set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Gals Hustler (set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/galhustla">MAME set: galhustla</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galsnew"><img src="../docs/assets/references/fantasia/mame/galsnew.png" alt="Gals Panic (Export, EXPRO-02 PCB) — original arcade gameplay screenshot" width="220"></a><br><b>Gals Panic (Export, EXPRO-02 PCB)</b><br><a href="https://data.spludlow.co.uk/mame/machine/galsnew">MAME set: galsnew</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galsnewj"><img src="../docs/assets/references/fantasia/mame/galsnewj.png" alt="Gals Panic (Japan, EXPRO-02 PCB) — original arcade gameplay screenshot" width="220"></a><br><b>Gals Panic (Japan, EXPRO-02 PCB)</b><br><a href="https://data.spludlow.co.uk/mame/machine/galsnewj">MAME set: galsnewj</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galsnewk"><img src="../docs/assets/references/fantasia/mame/galsnewk.png" alt="Gals Panic (Korea, EXPRO-02 PCB) — original arcade gameplay screenshot" width="220"></a><br><b>Gals Panic (Korea, EXPRO-02 PCB)</b><br><a href="https://data.spludlow.co.uk/mame/machine/galsnewk">MAME set: galsnewk</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galsnewt"><img src="../docs/assets/references/fantasia/mame/galsnewt.png" alt="Gals Panic (Taiwan, EXPRO-02 PCB) — original arcade gameplay screenshot" width="220"></a><br><b>Gals Panic (Taiwan, EXPRO-02 PCB)</b><br><a href="https://data.spludlow.co.uk/mame/machine/galsnewt">MAME set: galsnewt</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galsnewu"><img src="../docs/assets/references/fantasia/mame/galsnewu.png" alt="Gals Panic (US, EXPRO-02 PCB) — original arcade gameplay screenshot" width="220"></a><br><b>Gals Panic (US, EXPRO-02 PCB)</b><br><a href="https://data.spludlow.co.uk/mame/machine/galsnewu">MAME set: galsnewu</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hotnight"><img src="../docs/assets/references/fantasia/mame/hotnight.png" alt="Hot Night — original arcade gameplay screenshot" width="220"></a><br><b>Hot Night</b><br><a href="https://data.spludlow.co.uk/mame/machine/hotnight">MAME set: hotnight</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/missmw96"><img src="../docs/assets/references/fantasia/mame/missmw96.png" alt="Miss Mister World &#x27;96 (Nude) — original arcade gameplay screenshot" width="220"></a><br><b>Miss Mister World &#x27;96 (Nude)</b><br><a href="https://data.spludlow.co.uk/mame/machine/missmw96">MAME set: missmw96</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/missw96"><img src="../docs/assets/references/fantasia/mame/missw96.png" alt="Miss World &#x27;96 (Nude) (C-3000A PCB, set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Miss World &#x27;96 (Nude) (C-3000A PCB, set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/missw96">MAME set: missw96</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/missw96a"><img src="../docs/assets/references/fantasia/mame/missw96a.png" alt="Miss World &#x27;96 (Nude) (C-3000A PCB, set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Miss World &#x27;96 (Nude) (C-3000A PCB, set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/missw96a">MAME set: missw96a</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/missw96b"><img src="../docs/assets/references/fantasia/mame/missw96b.png" alt="Miss World &#x27;96 (Nude) (C-3000A PCB, set 3) — original arcade gameplay screenshot" width="220"></a><br><b>Miss World &#x27;96 (Nude) (C-3000A PCB, set 3)</b><br><a href="https://data.spludlow.co.uk/mame/machine/missw96b">MAME set: missw96b</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/missw96c"><img src="../docs/assets/references/fantasia/mame/missw96c.png" alt="Miss World &#x27;96 (Nude) (C-3000B PCB) — original arcade gameplay screenshot" width="220"></a><br><b>Miss World &#x27;96 (Nude) (C-3000B PCB)</b><br><a href="https://data.spludlow.co.uk/mame/machine/missw96c">MAME set: missw96c</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/missw02"><img src="../docs/assets/references/fantasia/mame/missw02.png" alt="Miss World 2002 — original arcade gameplay screenshot" width="220"></a><br><b>Miss World 2002</b><br><a href="https://data.spludlow.co.uk/mame/machine/missw02">MAME set: missw02</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/missw02d"><img src="../docs/assets/references/fantasia/mame/missw02d.png" alt="Miss World 2002 (Daigom license) — original arcade gameplay screenshot" width="220"></a><br><b>Miss World 2002 (Daigom license)</b><br><a href="https://data.spludlow.co.uk/mame/machine/missw02d">MAME set: missw02d</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/newfanta"><img src="../docs/assets/references/fantasia/mame/newfanta.png" alt="New Fantasia (1994 copyright) — original arcade gameplay screenshot" width="220"></a><br><b>New Fantasia (1994 copyright)</b><br><a href="https://data.spludlow.co.uk/mame/machine/newfanta">MAME set: newfanta</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/newfant"><img src="../docs/assets/references/fantasia/mame/newfant.png" alt="New Fantasia (1995 copyright) — original arcade gameplay screenshot" width="220"></a><br><b>New Fantasia (1995 copyright)</b><br><a href="https://data.spludlow.co.uk/mame/machine/newfant">MAME set: newfant</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pgalvip"><img src="../docs/assets/references/fantasia/mame/pgalvip.png" alt="Pocket Gals V.I.P (set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Pocket Gals V.I.P (set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/pgalvip">MAME set: pgalvip</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pgalvipa"><img src="../docs/assets/references/fantasia/mame/pgalvipa.png" alt="Pocket Gals V.I.P (set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Pocket Gals V.I.P (set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/pgalvipa">MAME set: pgalvipa</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/smissw"><img src="../docs/assets/references/fantasia/mame/smissw.png" alt="Super Miss World — original arcade gameplay screenshot" width="220"></a><br><b>Super Miss World</b><br><a href="https://data.spludlow.co.uk/mame/machine/smissw">MAME set: smissw</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/supmodel"><img src="../docs/assets/references/fantasia/mame/supmodel.png" alt="Super Model — original arcade gameplay screenshot" width="220"></a><br><b>Super Model</b><br><a href="https://data.spludlow.co.uk/mame/machine/supmodel">MAME set: supmodel</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/supmodl2"><img src="../docs/assets/references/fantasia/mame/supmodl2.png" alt="Super Model II — original arcade gameplay screenshot" width="220"></a><br><b>Super Model II</b><br><a href="https://data.spludlow.co.uk/mame/machine/supmodl2">MAME set: supmodl2</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wownfanta"><img src="../docs/assets/references/fantasia/mame/wownfanta.png" alt="WOW New Fantasia — original arcade gameplay screenshot" width="220"></a><br><b>WOW New Fantasia</b><br><a href="https://data.spludlow.co.uk/mame/machine/wownfanta">MAME set: wownfanta</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wownfant"><img src="../docs/assets/references/fantasia/mame/wownfant.png" alt="WOW New Fantasia (Explicit) — original arcade gameplay screenshot" width="220"></a><br><b>WOW New Fantasia (Explicit)</b><br><a href="https://data.spludlow.co.uk/mame/machine/wownfant">MAME set: wownfant</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/zipzap"><img src="../docs/assets/references/fantasia/mame/zipzap.png" alt="Zip &amp; Zap (Explicit) — original arcade gameplay screenshot" width="220"></a><br><b>Zip &amp; Zap (Explicit)</b><br><a href="https://data.spludlow.co.uk/mame/machine/zipzap">MAME set: zipzap</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/zipzapa"><img src="../docs/assets/references/fantasia/mame/zipzapa.png" alt="Zip &amp; Zap (Less Explicit) — original arcade gameplay screenshot" width="220"></a><br><b>Zip &amp; Zap (Less Explicit)</b><br><a href="https://data.spludlow.co.uk/mame/machine/zipzapa">MAME set: zipzapa</a></td></tr>
</table>

</details>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

<details><summary>View MAME data for all 34 supported sets</summary>

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fantasiaa">fantasiaa</a></td><td>Fantasia (940307 PCB)</td><td>1994</td><td>Comad &amp; New Japan System</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fantasia">fantasia</a></td><td>Fantasia (940429 PCB, set 1)</td><td>1994</td><td>Comad &amp; New Japan System</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fantasiab">fantasiab</a></td><td>Fantasia (940429 PCB, set 2)</td><td>1994</td><td>Comad &amp; New Japan System</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fantasian">fantasian</a></td><td>Fantasia (940803 PCB)</td><td>1994</td><td>Comad &amp; New Japan System</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 10.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fantsia2n">fantsia2n</a></td><td>Fantasia II (1998)</td><td>1998</td><td>Comad</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fantsia2">fantsia2</a></td><td>Fantasia II (Explicit)</td><td>1997</td><td>Comad</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fantsia2a">fantsia2a</a></td><td>Fantasia II (Less Explicit)</td><td>1997</td><td>Comad</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fantsy95">fantsy95</a></td><td>Fantasy &#x27;95</td><td>1995</td><td>Hi-max Technology Inc.</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 10.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galhustl">galhustl</a></td><td>Gals Hustler (set 1)</td><td>1997</td><td>ACE International</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 1.06 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galhustla">galhustla</a></td><td>Gals Hustler (set 2)</td><td>1997</td><td>ACE International</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 1.06 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galsnew">galsnew</a></td><td>Gals Panic (Export, EXPRO-02 PCB)</td><td>1990</td><td>Kaneko</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galsnewj">galsnewj</a></td><td>Gals Panic (Japan, EXPRO-02 PCB)</td><td>1990</td><td>Kaneko (Taito license)</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galsnewk">galsnewk</a></td><td>Gals Panic (Korea, EXPRO-02 PCB)</td><td>1990</td><td>Kaneko (Inter license)</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galsnewt">galsnewt</a></td><td>Gals Panic (Taiwan, EXPRO-02 PCB)</td><td>1990</td><td>Kaneko</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galsnewu">galsnewu</a></td><td>Gals Panic (US, EXPRO-02 PCB)</td><td>1990</td><td>Kaneko</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hotnight">hotnight</a></td><td>Hot Night</td><td>1994</td><td>Bulldog Amusements Inc.</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 10.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/missmw96">missmw96</a></td><td>Miss Mister World &#x27;96 (Nude)</td><td>1996</td><td>Comad</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 10.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/missw96">missw96</a></td><td>Miss World &#x27;96 (Nude) (C-3000A PCB, set 1)</td><td>1996</td><td>Comad</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 10.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/missw96a">missw96a</a></td><td>Miss World &#x27;96 (Nude) (C-3000A PCB, set 2)</td><td>1996</td><td>Comad</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 10.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/missw96b">missw96b</a></td><td>Miss World &#x27;96 (Nude) (C-3000A PCB, set 3)</td><td>1996</td><td>Comad</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 10.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/missw96c">missw96c</a></td><td>Miss World &#x27;96 (Nude) (C-3000B PCB)</td><td>1996</td><td>Comad</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 10.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/missw02">missw02</a></td><td>Miss World 2002</td><td>2002</td><td>Comad</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/missw02d">missw02d</a></td><td>Miss World 2002 (Daigom license)</td><td>2002</td><td>Daigom</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/newfanta">newfanta</a></td><td>New Fantasia (1994 copyright)</td><td>1994</td><td>Comad &amp; New Japan System</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 10.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/newfant">newfant</a></td><td>New Fantasia (1995 copyright)</td><td>1995</td><td>Comad &amp; New Japan System</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 10.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pgalvip">pgalvip</a></td><td>Pocket Gals V.I.P (set 1)</td><td>1996</td><td>ACE International / Afega</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 1.06 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pgalvipa">pgalvipa</a></td><td>Pocket Gals V.I.P (set 2)</td><td>1997</td><td>&lt;unknown&gt;</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 1.06 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/smissw">smissw</a></td><td>Super Miss World</td><td>1996</td><td>Comad</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/supmodel">supmodel</a></td><td>Super Model</td><td>1994</td><td>Comad &amp; New Japan System</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 1.58 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/supmodl2">supmodl2</a></td><td>Super Model II</td><td>1997</td><td>Comad</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wownfanta">wownfanta</a></td><td>WOW New Fantasia</td><td>2002</td><td>Comad</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wownfant">wownfant</a></td><td>WOW New Fantasia (Explicit)</td><td>2002</td><td>Comad</td><td>2</td><td>256×224, rotate 0°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/zipzap">zipzap</a></td><td>Zip &amp; Zap (Explicit)</td><td>1995</td><td>Barko Corp</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 1.06 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/zipzapa">zipzapa</a></td><td>Zip &amp; Zap (Less Explicit)</td><td>1995</td><td>Barko Corp</td><td>2</td><td>256×224, rotate 90°, 59.70 Hz</td><td>Motorola MC68000 @ 12.00 MHz</td><td>OKI MSM6295 ADPCM @ 1.06 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
</tbody></table>

</details>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [EXPRO02_Pocket.zip](EXPRO02_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Shot | Shot |
| B | Shot 2 | Shot 2 |
| X | Shot 3 (if used) | Shot 3 (if used) |
| Y | Pause | Pause |
| L | Tilt | — |
| R | Service | — |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.EXPRO02/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Screenshots

<table>
<tr>
<td align="center" width="33%">
<img src="../docs/assets/references/expro02/pocket-gameplay-start.webp" alt="Fantasia gameplay on the Analogue Pocket, start of a round" width="224"><br>
<b>Fantasia — a fresh round</b>
</td>
<td align="center" width="33%">
<img src="../docs/assets/references/expro02/pocket-gameplay-reveal.webp" alt="Fantasia gameplay on the Analogue Pocket, first area claimed" width="224"><br>
<b>Fantasia — claiming territory</b>
</td>
<td align="center" width="33%">
<img src="../docs/assets/references/expro02/sim-gals-panic-intro.webp" alt="Gals Panic EXPRO-02 attract intro" width="224"><br>
<b>Gals Panic — EXPRO-02 intro</b>
</td>
</tr>
</table>

*The two Fantasia images are BAZSET's own captures from an Analogue Pocket during development. The Gals Panic image is a frame from BAZSET's simulation of this core's logic running the game's own program; it is not a Pocket screen capture. Game imagery © its respective rights holders (Kaneko, Comad).*

<a name="guide-history"></a>

## 💡 Did you know?

- **Qix with a twist:** Gals Panic asks you to reveal 80% of a silhouetted picture within the time limit while avoiding the enemies, a Qix-style rule set Kaneko had already explored on Taito's *Super Qix*.
- **The EXPRO-02 upgrade:** The EXPRO-02 version of Gals Panic added zoom-in/zoom-out scroll effects and new "Push Start" and "100% Clear" screens. Taito distributed it in Japan.
- **Family resemblance:** MAME's driver notes that the Comad games run on hardware similar to Gals Panic. Fantasy '95 was published by Hi-max Technology, but it runs on a Comad PCB.
- **Regional edits:** In the Korean EXPRO-02 version of Gals Panic, the pictures of the girls are replaced by objects or animals.

*Game history sources: [Arcade History — Gals Panic!](https://www.arcade-history.com/game/922/), [Wikipedia — Gals Panic](https://en.wikipedia.org/wiki/Gals_Panic), [Giant Bomb — Gals Panic](https://www.giantbomb.com/gals-panic/3030-27129/) and the MAME `galpanic` driver notes.*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Small, quick cuts along the edge are far safer than long greedy lines. Enemies can only hurt you while you're out in the open, so finish each line before they turn towards you.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

- **Main processor:** Motorola 68000
- **Sound hardware:** OKI MSM6295 ADPCM
- **Graphics:** two 256 × 256 bitmap layers, a Kaneko VU-002 sprite generator and, on Kaneko's EXPRO-02 board, a VIEW2 tilemap chip.
- **Original display:** Horizontal or vertical, depending on the game.

Original arcade features are not a claim of Pocket feature qualification.

## 📋 Game information

| | Details |
| --- | --- |
| Developers | Kaneko, Comad and licensees |
| Years | 1990–2002 |
| Genre | Qix-style puzzle |
| Main processor | Motorola 68000 |
| Sound hardware | OKI MSM6295 |
| Core platform | Analogue Pocket |
| Pocket port | BAZSET |
| Core version | 1.0.0 |
| Core release date | December 20, 2026 |

<a name="game-list"></a>

## 🎰 Supported games (34 sets)

| Family | Sets (MAME name) |
| --- | --- |
| Gals Panic (Kaneko, EXPRO-02) | Export `galsnew`, US `galsnewu`, Japan `galsnewj`, Korea `galsnewk`, Taiwan `galsnewt` |
| Fantasia (Comad) | 940429 set 1 `fantasia`, 940307 `fantasiaa`, 940429 set 2 `fantasiab`, 940803 `fantasian` |
| New Fantasia / WOW New Fantasia | `newfant`, `newfanta`, `wownfant`, `wownfanta` |
| Fantasia II | Explicit `fantsia2`, Less Explicit `fantsia2a`, 1998 `fantsia2n` |
| Fantasy '95 | `fantsy95` |
| Miss World '96 / Miss Mister World '96 | `missw96`, `missw96a`, `missw96b`, `missw96c`, `missmw96` |
| Miss World 2002 | `missw02`, Daigom license `missw02d` |
| Super Miss World | `smissw` |
| Super Model / Super Model II | `supmodel`, `supmodl2` |
| Hot Night | `hotnight` |
| Gals Hustler | `galhustl`, `galhustla` |
| Pocket Gals V.I.P | `pgalvip`, `pgalvipa` |
| Zip & Zap | Explicit `zipzap`, Less Explicit `zipzapa` |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

<img src="../docs/assets/controls-expro02.svg" alt="Illustrated EXPRO-02 Arcade Collection control guide" width="850">

| Button | Action |
| --- | --- |
| D-pad | Movement |
| A | Shot |
| B | Shot 2 |
| X | Shot 3 (if used) |
| Y | Pause |
| SELECT | Insert coin |
| START | Start game |
| L | Tilt |
| R | Service |

Button names come from the core's packaged `input.json`. DIP switch settings are available as raw SWA/SWB bytes in the core settings menu.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 Installation

1. [Download the Pocket core ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Fantasia/EXPRO02_Pocket.zip).
2. Extract it to the root of your SD card, keeping the `Cores`, `Platforms`, `Presets` and `Assets` folders at the root.
3. On Windows 10/11, run `BAZSET_EXPRO02_ROM_Builder.exe` and select the MAME ZIPs you lawfully own.
4. Choose the game/revision and your SD card root. The builder writes the exact `.bin` file to `Assets/expro02/common/` and verifies its checksum.
5. Launch **EXPRO02** from the openFPGA **Arcade Multi** menu and pick the game.

Prefer MRA tools? See the [MRA + EXP2 guide](mra/README.md): the MRA output must be wrapped with the included `exp2_wrap.py` to make the Pocket asset.

> **No copyrighted game ROMs are included.** The original arcade ROMs must be supplied separately.

<a name="known-issues"></a>

## ⚠️ Known issues

- **CONTINUE screen text appears upside down** in Fantasia after losing a round. Gameplay is unaffected.
- **Miss World 2002 (`missw02`)** needs exact u81/u80 program chips; BAZSET has not been able to verify it with a real ROM set yet (33 of 34 sets verified byte-for-byte with both the builder and the MRA path).
- Not every set has been played on Pocket hardware. Please [report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml) if a game misbehaves.

<a name="guide-source"></a>

## ⚙️ Developer information

| Item | Details |
| --- | --- |
| FPGA target | Cyclone V 5CEBA4F23C8 |
| Build software | Intel Quartus Prime 17.0 |
| FPGA source | [source/](source/) |
| Build notes | [BUILD.md](BUILD.md) |
| Release provenance | [RELEASE_PROVENANCE.md](RELEASE_PROVENANCE.md) |
| ROM Builder source | Included in the release ZIP under `ROM_BUILDER_SOURCE/` |
| Required ROM asset | `Assets/expro02/common/<Game>.bin` — 11,534,352 bytes (EXP2 container) |

### Building from source

Open the Quartus project in [source/](source/) with Intel Quartus Prime and Cyclone V support (target 5CEBA4F23C8), or run `quartus_sh --flow compile ap_core` from the project directory. See [BUILD.md](BUILD.md).

No game ROMs are required for synthesis. A newly built bitstream is not a hardware-tested release.

### Pocket memory notes

The Pocket port keeps the two bitmap layers in the Pocket's PSRAM using synchronous burst mode. On real hardware the PSRAM never returns the first word of a chip row in that mode, so this core maps each 64-word block into its own row and never touches a row's first word. It also uses four single SDRAM reads per sprite row, as the MiSTer version does.

### Source code and credits

- [FPGA source code](source/)
- [MRA recipes and qualification](mra/README.md)
- [Notices and upstream credits](NOTICE.txt)
- [Licensing information](LICENSE)

---

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
