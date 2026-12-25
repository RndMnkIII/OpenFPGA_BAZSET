<a name="cabinet"></a>
<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#irem_m62"><img src="../docs/assets/arcade/iremm62-kungfu.png" alt="Irem M62 — Kung-Fu Master fighting scene" width="800"></a>

# Irem M62

**IREM &middot; 1984–1986 &middot; ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.2-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.2-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Irem_M62/IremM62_Pocket.zip)

[![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder_EXE-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Irem_M62/BAZSET_Irem_M62_ROM_Builder.exe)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) &middot; [FPGA Source](source/) &middot; [All BAZSET Cores](../)

[Controls](#play-controls) &middot; [Setup](#pocket-setup) &middot; [Playing tips](#play-tips) &middot; [Hardware](#arcade-board) &middot; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#irem_m62) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.2 (P014) · Horizontal and vertical**

Owner-tested; multiplayer and Dock not independently verified.

**One-credit challenge**

Start with Lode Runner. Dig a trap and get past the first guard without doubling back. Then try Kung-Fu Master and see how quickly you can switch directions.

## Welcome to Irem M62!

Eleven arcade classics in a single Arcade Multi core: run and dig through the Lode Runner series, fight through Kung-Fu Master, explore caves with Spelunker, and take on Kid Niki, Horizon, The Battle-Road and Youjyuden. The exact P014 core was tested by BAZSET on Pocket and reported working perfectly. The first public release retains that bitstream.

[Compatibility](../docs/COMPATIBILITY.md) &middot; [What's new](../docs/WHATS_NEW.md) &middot; [Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

<details><summary>View all 15 game/set screenshots</summary>

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/horizon"><img src="../docs/assets/references/irem_m62/mame/horizon.png" alt="Horizon (Irem) — original arcade gameplay screenshot" width="220"></a><br><b>Horizon (Irem)</b><br><a href="https://data.spludlow.co.uk/mame/machine/horizon">MAME set: horizon</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/yanchamr"><img src="../docs/assets/references/irem_m62/mame/yanchamr.png" alt="Kaiketsu Yanchamaru (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Kaiketsu Yanchamaru (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/yanchamr">MAME set: yanchamr</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/kidniki"><img src="../docs/assets/references/irem_m62/mame/kidniki.png" alt="Kid Niki- Radical Ninja — original arcade gameplay screenshot" width="220"></a><br><b>Kid Niki- Radical Ninja</b><br><a href="https://data.spludlow.co.uk/mame/machine/kidniki">MAME set: kidniki</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/kungfum"><img src="../docs/assets/references/irem_m62/mame/kungfum.png" alt="Kung-Fu Master — original arcade gameplay screenshot" width="220"></a><br><b>Kung-Fu Master</b><br><a href="https://data.spludlow.co.uk/mame/machine/kungfum">MAME set: kungfum</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ldrun"><img src="../docs/assets/references/irem_m62/mame/ldrun.png" alt="Lode Runner — original arcade gameplay screenshot" width="220"></a><br><b>Lode Runner</b><br><a href="https://data.spludlow.co.uk/mame/machine/ldrun">MAME set: ldrun</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ldrun2"><img src="../docs/assets/references/irem_m62/mame/ldrun2.png" alt="Lode Runner II- The Bungeling Strikes Back — original arcade gameplay screenshot" width="220"></a><br><b>Lode Runner II- The Bungeling Strikes Back</b><br><a href="https://data.spludlow.co.uk/mame/machine/ldrun2">MAME set: ldrun2</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ldrun3jc"><img src="../docs/assets/references/irem_m62/mame/ldrun3jc.png" alt="Lode Runner III (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Lode Runner III (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ldrun3jc">MAME set: ldrun3jc</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ldrun3"><img src="../docs/assets/references/irem_m62/mame/ldrun3.png" alt="Lode Runner III- The Golden Labyrinth — original arcade gameplay screenshot" width="220"></a><br><b>Lode Runner III- The Golden Labyrinth</b><br><a href="https://data.spludlow.co.uk/mame/machine/ldrun3">MAME set: ldrun3</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ldrun4"><img src="../docs/assets/references/irem_m62/mame/ldrun4.png" alt="Lode Runner IV- Teikoku Karano Dasshutsu — original arcade gameplay screenshot" width="220"></a><br><b>Lode Runner IV- Teikoku Karano Dasshutsu</b><br><a href="https://data.spludlow.co.uk/mame/machine/ldrun4">MAME set: ldrun4</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/spartanx"><img src="../docs/assets/references/irem_m62/mame/spartanx.png" alt="Spartan X (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Spartan X (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/spartanx">MAME set: spartanx</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/spelunkr"><img src="../docs/assets/references/irem_m62/mame/spelunkr.png" alt="Spelunker — original arcade gameplay screenshot" width="220"></a><br><b>Spelunker</b><br><a href="https://data.spludlow.co.uk/mame/machine/spelunkr">MAME set: spelunkr</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/spelunkrj"><img src="../docs/assets/references/irem_m62/mame/spelunkrj.png" alt="Spelunker (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Spelunker (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/spelunkrj">MAME set: spelunkrj</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/spelunk2"><img src="../docs/assets/references/irem_m62/mame/spelunk2.png" alt="Spelunker II - 23 no Kagi — original arcade gameplay screenshot" width="220"></a><br><b>Spelunker II - 23 no Kagi</b><br><a href="https://data.spludlow.co.uk/mame/machine/spelunk2">MAME set: spelunk2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/battroad"><img src="../docs/assets/references/irem_m62/mame/battroad.png" alt="The Battle-Road — original arcade gameplay screenshot" width="220"></a><br><b>The Battle-Road</b><br><a href="https://data.spludlow.co.uk/mame/machine/battroad">MAME set: battroad</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/youjyudn"><img src="../docs/assets/references/irem_m62/mame/youjyudn.png" alt="Youjyuden — original arcade gameplay screenshot" width="220"></a><br><b>Youjyuden</b><br><a href="https://data.spludlow.co.uk/mame/machine/youjyudn">MAME set: youjyudn</a></td></tr>
</table>

</details>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

<details><summary>View MAME data for all 15 supported sets</summary>

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/horizon">horizon</a></td><td>Horizon (Irem)</td><td>1985</td><td>Irem</td><td>2</td><td>256×256, rotate 0°, 56.34 Hz</td><td>Zilog Z80 @ 4.00 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/yanchamr">yanchamr</a></td><td>Kaiketsu Yanchamaru (Japan)</td><td>1986</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>Zilog Z80 @ 4.00 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/kidniki">kidniki</a></td><td>Kid Niki - Radical Ninja (World)</td><td>1986</td><td>Irem</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>Zilog Z80 @ 4.00 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/kungfum">kungfum</a></td><td>Kung-Fu Master (World)</td><td>1984</td><td>Irem</td><td>2</td><td>256×256, rotate 0°, 56.34 Hz</td><td>Zilog Z80 @ 3.07 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ldrun">ldrun</a></td><td>Lode Runner (set 1)</td><td>1984</td><td>Irem (licensed from Broderbund)</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>Zilog Z80 @ 4.00 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ldrun2">ldrun2</a></td><td>Lode Runner II - The Bungeling Strikes Back</td><td>1984</td><td>Irem (licensed from Broderbund)</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>Zilog Z80 @ 4.00 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ldrun3jc">ldrun3jc</a></td><td>Lode Runner III - Majin no Fukkatsu (Japan, rev. C)</td><td>1985</td><td>Irem (licensed from Broderbund)</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>Zilog Z80 @ 4.00 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ldrun3">ldrun3</a></td><td>Lode Runner III - The Golden Labyrinth</td><td>1985</td><td>Irem (licensed from Broderbund)</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>Zilog Z80 @ 4.00 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ldrun4">ldrun4</a></td><td>Lode Runner IV - Teikoku Karano Dasshutsu (Japan)</td><td>1986</td><td>Irem (licensed from Broderbund)</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>Zilog Z80 @ 4.00 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/spartanx">spartanx</a></td><td>Spartan X (Japan)</td><td>1984</td><td>Irem</td><td>2</td><td>256×256, rotate 0°, 56.34 Hz</td><td>Zilog Z80 @ 3.07 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/spelunkr">spelunkr</a></td><td>Spelunker</td><td>1985</td><td>Irem (licensed from Broderbund)</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>Zilog Z80 @ 4.00 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/spelunkrj">spelunkrj</a></td><td>Spelunker (Japan)</td><td>1985</td><td>Irem (licensed from Broderbund)</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>Zilog Z80 @ 4.00 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/spelunk2">spelunk2</a></td><td>Spelunker II - 23 no Kagi (Japan)</td><td>1986</td><td>Irem (licensed from Broderbund)</td><td>2</td><td>384×256, rotate 0°, 55.02 Hz</td><td>Zilog Z80 @ 4.00 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/battroad">battroad</a></td><td>The Battle-Road</td><td>1984</td><td>Irem</td><td>2</td><td>256×256, rotate 90°, 56.34 Hz</td><td>Zilog Z80 @ 3.07 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/youjyudn">youjyudn</a></td><td>Youjyuden (Japan)</td><td>1986</td><td>Irem</td><td>2</td><td>256×256, rotate 270°, 56.34 Hz</td><td>Zilog Z80 @ 3.07 MHz; Motorola MC6803 @ 3.58 MHz</td><td>AY-3-8910A PSG @ 894.9 kHz; OKI MSM5205 ADPCM @ 384.0 kHz; Netlist Sound Device</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

</details>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [IremM62_Pocket.zip](IremM62_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Action 1 | Action 1 |
| B | Action 2 | Action 2 |
| Start | Start | Start |
| Select | Coin | Coin |
| X | Start 2P | — |

*Packaged definition: Cores/bazset.IremM62/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Supported arcade games

| Game | MAME input | Year | Native raster | Rotation |
| --- | --- | --- | --- | --- |
| Lode Runner | `ldrun.zip` | 1984 | 384 x 256 | 0 degrees |
| Lode Runner II: The Bungeling Strikes Back | `ldrun2.zip` | 1984 | 384 x 256 | 0 degrees |
| Lode Runner III: The Golden Labyrinth | `ldrun3.zip` | 1985 | 384 x 256 | 0 degrees |
| Lode Runner IV | `ldrun4.zip` | 1986 | 384 x 256 | 0 degrees |
| Kung-Fu Master | `kungfum.zip` | 1984 | 256 x 256 | 0 degrees |
| Horizon | `horizon.zip` | 1985 | 256 x 256 | 0 degrees |
| The Battle-Road | `battroad.zip` | 1984 | 256 x 256 | 90 degrees |
| Kid Niki: Radical Ninja | `kidniki.zip` | 1986 | 384 x 256 | 0 degrees |
| Spelunker | `spelunkr.zip` | 1985 | 384 x 256 | 0 degrees |
| Spelunker II | `spelunk2.zip` | 1986 | 384 x 256 | 0 degrees |
| Youjyuden | `youjyudn.zip` | 1986 | 256 x 256 | 270 degrees |

### Additional selectable ROM sets

These curated variants use the existing released FPGA hardware profiles. Parent ZIPs may be needed for split sets; availability in the builder is not a separate hardware-playtest claim.

| Game / variant | Matching MAME ZIP(s) |
| --- | --- |
| Spartan X (Japan) | `spartanx.zip` + `kungfum.zip` |
| Spelunker (Japan) | `spelunkrj.zip` + `spelunkr.zip` |
| Lode Runner III (Japan) | `ldrun3jc.zip` + `ldrun3.zip` |
| Kaiketsu Yanchamaru (Japan) | `yanchamr.zip` + `kidniki.zip` |

Lot Lot is not included (upstream incomplete).

<a name="arcade-gallery"></a>
## Screenshots and arcade artwork

[View the colour marquee](../docs/assets/arcade/iremm62-kungfu.png) · [Pocket preview](../docs/assets/marquees/iremm62.png) · [Original Kung-Fu Master artwork](../docs/assets/references/irem_m62/historical-arcade-flyer-0c9c7c00.webp)

<table><tr><td align="center"><img src="../docs/assets/references/irem_m62/kung-fu-master-original-arcade-gameplay-759a962c.webp" alt="Kung-Fu Master original arcade gameplay" width="320"><br>Kung-Fu Master</td><td align="center"><img src="../docs/assets/references/irem_m62/kid-niki-original-arcade-gameplay-f2d63c9b.webp" alt="Kid Niki original arcade gameplay" width="320"><br>Kid Niki</td></tr></table>
<details><summary>Original Kung-Fu Master arcade flyer</summary><img src="../docs/assets/references/irem_m62/historical-arcade-flyer-0c9c7c00.webp" width="420" alt="Historical arcade flyer"></details>

Historical reference images, not Pocket captures: [Kung-Fu Master gallery](https://gamesdb.launchbox-app.com/games/images/8406-kung-fu-master) and [Kid Niki gallery](https://gamesdb.launchbox-app.com/games/images/20377-kid-niki-radical-ninja). Original arcade artwork belongs to its respective rights holders. Pocket system slate is the owner-tested original BAZSET design.

<a name="guide-history"></a>

## Did you know?

- Irem M62 supports several very different arcade genres across a shared hardware family.
- The core includes all four Irem Lode Runner titles.
- Kung-Fu Master was released in 1984; it follows Thomas as he fights through successive floors.
- Kid Niki (1986), also known as Kaiketsu Yanchamaru in Japan, is a side-scrolling action platformer.

Sources: [MAME M62 driver](https://github.com/mamedev/mame/blob/master/src/mame/irem/m62.cpp), [upstream implementation](https://github.com/MiSTer-devel/Arcade-IremM62_MiSTer), [Kung-Fu Master history](https://gamesdb.launchbox-app.com/games/details/8406-kung-fu-master), [Kid Niki history](https://gamesdb.launchbox-app.com/games/details/20377-kid-niki-radical-ninja).

<a name="play-tips"></a>
<a name="guide-tips"></a>

## Playing tips

Lode Runner: dig strategically and plan an escape route. Kung-Fu Master: alternate punches and kicks and learn enemy patterns. Kid Niki: time jumps and attacks. Spelunker: approach hazards cautiously and use your tools deliberately.

<a name="arcade-board"></a>
<a name="guide-board"></a>

## Original arcade hardware

| | Details |
| --- | --- |
| Manufacturer | Irem |
| Main CPU | Z80 |
| Sound | 6800-family sound CPU, AY-compatible PSG and MSM5205 ADPCM |
| Video | 256 x 256 or 384 x 256 native; horizontal and vertical modes |

## Game information

| | Details |
| --- | --- |
| Arcade games | 11 original game titles, 15 selectable sets |
| Arcade years | 1984–1986 |
| Arcade company | Irem |
| Genres | Brawling, platforming, racing and shooting |
| Pocket port | BAZSET for Analogue Pocket |
| Pocket category | Arcade Multi |
| Core version | 1.0.2 (B01 / P014) |
| Status | Owner-tested working; 120 reported timing checks pass |

<a name="play-controls"></a>
<a name="guide-buttons"></a>

## Pocket controls

<img src="../docs/assets/controls-irem_m62.svg" alt="Pocket controller map" width="850">

| Button | Action |
| --- | --- |
| D-pad | Move |
| A / B | Game-specific action 1 / action 2 |
| Select | Insert coin |
| Start | Start 1P |
| X | Start 2P |

Kung-Fu Master: kick/punch; Kid Niki: fire/jump. Other game actions follow their original controls. Dock and multiplayer are not independently qualified.

<a name="pocket-setup"></a>
<a name="guide-install"></a>

## ROM Builder and installation

[Quick start](START_HERE.txt) · [Release checksums](RELEASE_SHA256.json) · [Pocket artwork guide](../docs/ROM_BUILDER_GUIDE.md#pocket-menu-artwork)

**Already installed?** Copy only `Platforms/_images/iremm62.bin` from the ZIP to the same location on your SD card to update the menu picture. Your existing ROMs and saves can stay in place.

1. [Download the ROM-free Pocket ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Irem_M62/IremM62_Pocket.zip) and extract to your PC.
2. Copy Cores, Platforms and Assets to your Pocket SD root.
3. Run the included [native Windows BAZSET GUI ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Irem_M62/BAZSET_Irem_M62_ROM_Builder.exe). Use your own lawful arcade ROM archives from the table above.
4. Choose the SD root and build the desired games. The output is `Assets/iremm62/bazset.IremM62/roms/<set>.rom` (657,700 bytes per game).
5. Launch Arcade Multi > Irem M62 and choose the game.

No game ROMs included. No Python required to use the GUI. [Beginner tutorial](../docs/ROM_BUILDER_GUIDE.md).

<a name="guide-source"></a>

## Developer information and credits

[Source](source/) | [Build instructions](BUILD.md) | [Qualification](DEVELOPMENT.md) | [Checksums](RELEASE_SHA256.json) | [Notices](NOTICE.txt)

Original Irem arcade titles. Existing [MiSTer M62 FPGA implementation](https://github.com/MiSTer-devel/Arcade-IremM62_MiSTer) at commit `8324124866ca9957a6fbbf7912291f2c6bb035b7`, based on PACE by Mark McDougall (tcdev), enhanced by Gyorgy Szombathelyi, with all component contributors credited in original headers. Pocket adaptation, verification and packaging by BAZSET. See component licenses; no original game ROMs are distributed.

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


## Compatibility update

Compatibility update 1.0.2: Spartan X (Japan), Spelunker (Japan), Lode Runner III (Japan). Existing FPGA bitstream unchanged. New ROMs are produced by the included Windows builder from your own MAME archives. No game ROMs included.


## Compatibility update

Compatibility update 1.0.2: Kaiketsu Yanchamaru (Japan). Existing FPGA bitstream unchanged. New ROMs are produced by the included Windows builder from your own MAME archives. No game ROMs included.
