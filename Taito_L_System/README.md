<a name="cabinet"></a>
<div align="center">
<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#taito_l_system"><img src="../docs/assets/arcade/taitol-bazset.webp" alt="Taito L System — Raimais racing craft and mechanical insect" width="800"></a>

# Taito L System

**TAITO &middot; 1988-1993 &middot; ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-1.0.0-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/POCKET-Download_available-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_1.0.0-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_L_System/Taito_L_System_Pocket.zip)

[![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder_EXE-238636?style=for-the-badge&logo=windows)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_L_System/BAZSET_Taito_L_System_ROM_Builder.exe)

[![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) &middot; [FPGA Source](source/) &middot; [All BAZSET Cores](../)

[Controls](#play-controls) &middot; [Setup](#pocket-setup) &middot; [Playing tips](#play-tips) &middot; [Hardware](#arcade-board) &middot; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#taito_l_system) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 (P005) · Horizontal and vertical**

Owner-tested; formal timing closure outstanding; Dock/multiplayer not independently verified.

**One-credit challenge**

Play one round of Plotting and one of Puzznic. In each game, call the next match before you move the first block.

## Welcome to Taito L System!

Thirteen arcade game families and 35 individually selectable variants on a single Pocket core. Taito's late-eighties and early-nineties puzzle games, martial arts, wrestling, shooters and maze action come together in Arcade Multi. This is BAZSET's Pocket adaptation of decoryah's Taito L System FPGA implementation; the exact P005 bitstream was owner-tested working on real hardware.

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

<details><summary>View all 35 game/set screenshots</summary>

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/horshoes"><img src="../docs/assets/references/taito_l_system/mame/horshoes.png" alt="American Horseshoes (US) — original arcade gameplay screenshot" width="220"></a><br><b>American Horseshoes (US)</b><br><a href="https://data.spludlow.co.uk/mame/machine/horshoes">MAME set: horshoes</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/cachat"><img src="../docs/assets/references/taito_l_system/mame/cachat.png" alt="Cachat (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Cachat (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/cachat">MAME set: cachat</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/champwrj"><img src="../docs/assets/references/taito_l_system/mame/champwrj.png" alt="Champion Wrestler (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Champion Wrestler (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/champwrj">MAME set: champwrj</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/champwru"><img src="../docs/assets/references/taito_l_system/mame/champwru.png" alt="Champion Wrestler (US) — original arcade gameplay screenshot" width="220"></a><br><b>Champion Wrestler (US)</b><br><a href="https://data.spludlow.co.uk/mame/machine/champwru">MAME set: champwru</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/champwr"><img src="../docs/assets/references/taito_l_system/mame/champwr.png" alt="Champion Wrestler (World) — original arcade gameplay screenshot" width="220"></a><br><b>Champion Wrestler (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/champwr">MAME set: champwr</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/cubybop"><img src="../docs/assets/references/taito_l_system/mame/cubybop.png" alt="Cuby Bop (Japan, location test) — original arcade gameplay screenshot" width="220"></a><br><b>Cuby Bop (Japan, location test)</b><br><a href="https://data.spludlow.co.uk/mame/machine/cubybop">MAME set: cubybop</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/evilston"><img src="../docs/assets/references/taito_l_system/mame/evilston.png" alt="Evil Stone — original arcade gameplay screenshot" width="220"></a><br><b>Evil Stone</b><br><a href="https://data.spludlow.co.uk/mame/machine/evilston">MAME set: evilston</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fhawkj"><img src="../docs/assets/references/taito_l_system/mame/fhawkj.png" alt="Fighting Hawk (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Fighting Hawk (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fhawkj">MAME set: fhawkj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/fhawk"><img src="../docs/assets/references/taito_l_system/mame/fhawk.png" alt="Fighting Hawk (World) — original arcade gameplay screenshot" width="220"></a><br><b>Fighting Hawk (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/fhawk">MAME set: fhawk</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/flipull"><img src="../docs/assets/references/taito_l_system/mame/flipull.png" alt="Flipull (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Flipull (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/flipull">MAME set: flipull</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/kurikintj"><img src="../docs/assets/references/taito_l_system/mame/kurikintj.png" alt="Kuri Kinton (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Kuri Kinton (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/kurikintj">MAME set: kurikintj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/kurikintu"><img src="../docs/assets/references/taito_l_system/mame/kurikintu.png" alt="Kuri Kinton (US) — original arcade gameplay screenshot" width="220"></a><br><b>Kuri Kinton (US)</b><br><a href="https://data.spludlow.co.uk/mame/machine/kurikintu">MAME set: kurikintu</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/kurikintw"><img src="../docs/assets/references/taito_l_system/mame/kurikintw.png" alt="Kuri Kinton (US, World Games license) — original arcade gameplay screenshot" width="220"></a><br><b>Kuri Kinton (US, World Games license)</b><br><a href="https://data.spludlow.co.uk/mame/machine/kurikintw">MAME set: kurikintw</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/kurikint"><img src="../docs/assets/references/taito_l_system/mame/kurikint.png" alt="Kuri Kinton (World) — original arcade gameplay screenshot" width="220"></a><br><b>Kuri Kinton (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/kurikint">MAME set: kurikint</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/kurikinta"><img src="../docs/assets/references/taito_l_system/mame/kurikinta.png" alt="Kuri Kinton (World, prototype) — original arcade gameplay screenshot" width="220"></a><br><b>Kuri Kinton (World, prototype)</b><br><a href="https://data.spludlow.co.uk/mame/machine/kurikinta">MAME set: kurikinta</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/lagirl"><img src="../docs/assets/references/taito_l_system/mame/lagirl.png" alt="LA Girl — original arcade gameplay screenshot" width="220"></a><br><b>LA Girl</b><br><a href="https://data.spludlow.co.uk/mame/machine/lagirl">MAME set: lagirl</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/palamedj"><img src="../docs/assets/references/taito_l_system/mame/palamedj.png" alt="Palamedes (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Palamedes (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/palamedj">MAME set: palamedj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/palamed"><img src="../docs/assets/references/taito_l_system/mame/palamed.png" alt="Palamedes (US) — original arcade gameplay screenshot" width="220"></a><br><b>Palamedes (US)</b><br><a href="https://data.spludlow.co.uk/mame/machine/palamed">MAME set: palamed</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/plgirls"><img src="../docs/assets/references/taito_l_system/mame/plgirls.png" alt="Play Girls — original arcade gameplay screenshot" width="220"></a><br><b>Play Girls</b><br><a href="https://data.spludlow.co.uk/mame/machine/plgirls">MAME set: plgirls</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/plgirls2"><img src="../docs/assets/references/taito_l_system/mame/plgirls2.png" alt="Play Girls 2 (Europe) — original arcade gameplay screenshot" width="220"></a><br><b>Play Girls 2 (Europe)</b><br><a href="https://data.spludlow.co.uk/mame/machine/plgirls2">MAME set: plgirls2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/plgirls2j"><img src="../docs/assets/references/taito_l_system/mame/plgirls2j.png" alt="Play Girls 2 (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Play Girls 2 (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/plgirls2j">MAME set: plgirls2j</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/plottingu"><img src="../docs/assets/references/taito_l_system/mame/plottingu.png" alt="Plotting (US) — original arcade gameplay screenshot" width="220"></a><br><b>Plotting (US)</b><br><a href="https://data.spludlow.co.uk/mame/machine/plottingu">MAME set: plottingu</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/plotting"><img src="../docs/assets/references/taito_l_system/mame/plotting.png" alt="Plotting (World set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Plotting (World set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/plotting">MAME set: plotting</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/plottinga"><img src="../docs/assets/references/taito_l_system/mame/plottinga.png" alt="Plotting (World set 2, protected) — original arcade gameplay screenshot" width="220"></a><br><b>Plotting (World set 2, protected)</b><br><a href="https://data.spludlow.co.uk/mame/machine/plottinga">MAME set: plottinga</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/plottingb"><img src="../docs/assets/references/taito_l_system/mame/plottingb.png" alt="Plotting (World set 3, earliest version) — original arcade gameplay screenshot" width="220"></a><br><b>Plotting (World set 3, earliest version)</b><br><a href="https://data.spludlow.co.uk/mame/machine/plottingb">MAME set: plottingb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/puzznicb"><img src="../docs/assets/references/taito_l_system/mame/puzznicb.png" alt="Puzznic (bootleg, set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Puzznic (bootleg, set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/puzznicb">MAME set: puzznicb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/puzznicba"><img src="../docs/assets/references/taito_l_system/mame/puzznicba.png" alt="Puzznic (bootleg, set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Puzznic (bootleg, set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/puzznicba">MAME set: puzznicba</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/puzznici"><img src="../docs/assets/references/taito_l_system/mame/puzznici.png" alt="Puzznic (Italian bootleg) — original arcade gameplay screenshot" width="220"></a><br><b>Puzznic (Italian bootleg)</b><br><a href="https://data.spludlow.co.uk/mame/machine/puzznici">MAME set: puzznici</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/puzznicj"><img src="../docs/assets/references/taito_l_system/mame/puzznicj.png" alt="Puzznic (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Puzznic (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/puzznicj">MAME set: puzznicj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/puzznicu"><img src="../docs/assets/references/taito_l_system/mame/puzznicu.png" alt="Puzznic (US) — original arcade gameplay screenshot" width="220"></a><br><b>Puzznic (US)</b><br><a href="https://data.spludlow.co.uk/mame/machine/puzznicu">MAME set: puzznicu</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/puzznic"><img src="../docs/assets/references/taito_l_system/mame/puzznic.png" alt="Puzznic (World) — original arcade gameplay screenshot" width="220"></a><br><b>Puzznic (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/puzznic">MAME set: puzznic</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/raimaisjo"><img src="../docs/assets/references/taito_l_system/mame/raimaisjo.png" alt="Raimais (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Raimais (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/raimaisjo">MAME set: raimaisjo</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/raimaisj"><img src="../docs/assets/references/taito_l_system/mame/raimaisj.png" alt="Raimais (Japan, rev 1) — original arcade gameplay screenshot" width="220"></a><br><b>Raimais (Japan, rev 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/raimaisj">MAME set: raimaisj</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/raimais"><img src="../docs/assets/references/taito_l_system/mame/raimais.png" alt="Raimais (World, rev 1) — original arcade gameplay screenshot" width="220"></a><br><b>Raimais (World, rev 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/raimais">MAME set: raimais</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/tubeit"><img src="../docs/assets/references/taito_l_system/mame/tubeit.png" alt="Tube-It — original arcade gameplay screenshot" width="220"></a><br><b>Tube-It</b><br><a href="https://data.spludlow.co.uk/mame/machine/tubeit">MAME set: tubeit</a></td></tr>
</table>

</details>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

<details><summary>View MAME data for all 35 supported sets</summary>

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/horshoes">horshoes</a></td><td>American Horseshoes (US)</td><td>1990</td><td>Taito America</td><td>1</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>trackball, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/cachat">cachat</a></td><td>Cachat (Japan)</td><td>1993</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/champwrj">champwrj</a></td><td>Champion Wrestler (Japan)</td><td>1989</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 3.00 MHz; OKI MSM5205 ADPCM @ 384.0 kHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/champwru">champwru</a></td><td>Champion Wrestler (US)</td><td>1989</td><td>Taito America</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 3.00 MHz; OKI MSM5205 ADPCM @ 384.0 kHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/champwr">champwr</a></td><td>Champion Wrestler (World)</td><td>1989</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 3.00 MHz; OKI MSM5205 ADPCM @ 384.0 kHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/cubybop">cubybop</a></td><td>Cuby Bop (Japan, location test)</td><td>199?</td><td>Hot-B</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/evilston">evilston</a></td><td>Evil Stone</td><td>1990</td><td>Spacy Industrial</td><td>2</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 4-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fhawkj">fhawkj</a></td><td>Fighting Hawk (Japan)</td><td>1988</td><td>Taito</td><td>2</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/fhawk">fhawk</a></td><td>Fighting Hawk (World)</td><td>1988</td><td>Taito</td><td>2</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/flipull">flipull</a></td><td>Flipull (Japan)</td><td>1989</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/kurikintj">kurikintj</a></td><td>Kuri Kinton (Japan)</td><td>1988</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/kurikintu">kurikintu</a></td><td>Kuri Kinton (US)</td><td>1988</td><td>Taito America</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/kurikintw">kurikintw</a></td><td>Kuri Kinton (US, World Games license)</td><td>1988</td><td>Taito (World Games license)</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/kurikint">kurikint</a></td><td>Kuri Kinton (World)</td><td>1988</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/kurikinta">kurikinta</a></td><td>Kuri Kinton (World, prototype)</td><td>1988</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 3.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/lagirl">lagirl</a></td><td>LA Girl</td><td>1992</td><td>bootleg</td><td>2</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/palamedj">palamedj</a></td><td>Palamedes (Japan)</td><td>1990</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/palamed">palamed</a></td><td>Palamedes (US)</td><td>1990</td><td>Hot-B</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/plgirls">plgirls</a></td><td>Play Girls</td><td>1992</td><td>Hot-B</td><td>2</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/plgirls2">plgirls2</a></td><td>Play Girls 2 (Europe)</td><td>1993</td><td>Hot-B</td><td>2</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/plgirls2j">plgirls2j</a></td><td>Play Girls 2 (Japan)</td><td>1993</td><td>Hot-B</td><td>2</td><td>320×224, rotate 270°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/plottingu">plottingu</a></td><td>Plotting (US)</td><td>1989</td><td>Taito America</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/plotting">plotting</a></td><td>Plotting (World set 1)</td><td>1989</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/plottinga">plottinga</a></td><td>Plotting (World set 2, protected)</td><td>1989</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/plottingb">plottingb</a></td><td>Plotting (World set 3, earliest version)</td><td>1989</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/puzznicb">puzznicb</a></td><td>Puzznic (bootleg, set 1)</td><td>1989</td><td>bootleg</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/puzznicba">puzznicba</a></td><td>Puzznic (bootleg, set 2)</td><td>1989</td><td>bootleg</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/puzznici">puzznici</a></td><td>Puzznic (Italian bootleg)</td><td>1989</td><td>bootleg</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/puzznicj">puzznicj</a></td><td>Puzznic (Japan)</td><td>1989</td><td>Taito / Animation 20</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Motorola MC68705P3 @ 3.58 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/puzznicu">puzznicu</a></td><td>Puzznic (US)</td><td>1989</td><td>Taito America</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Motorola MC68705P3 @ 3.58 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/puzznic">puzznic</a></td><td>Puzznic (World)</td><td>1989</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Motorola MC68705P3 @ 3.58 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/raimaisjo">raimaisjo</a></td><td>Raimais (Japan)</td><td>1988</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/raimaisj">raimaisj</a></td><td>Raimais (Japan, rev 1)</td><td>1988</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/raimais">raimais</a></td><td>Raimais (World, rev 1)</td><td>1988</td><td>Taito</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2610 OPNB @ 8.00 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/tubeit">tubeit</a></td><td>Tube-It</td><td>1993</td><td>bootleg</td><td>2</td><td>320×224, rotate 0°, 60.00 Hz</td><td>Taito TC0090LVC @ 6.67 MHz</td><td>YM2203 OPN @ 3.33 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

</details>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Taito_L_System_Pocket.zip](Taito_L_System_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Action 1 | Action 1 |
| B | Action 2 | Action 2 |
| Start | Start | Start |
| Select | Coin | Coin |
| X | Start 2P | — |
| R | Pause | Pause |

*Packaged definition: Cores/bazset.TaitoLSystem/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Supported games

| Game family | Primary MAME set | Original display |
| --- | --- | --- |
| American Horseshoes | horshoes.zip | Vertical |
| Champion Wrestler | champwr.zip | Horizontal |
| Cuby Bop | cubybop.zip | Horizontal |
| Evil Stone | evilston.zip | Vertical |
| Fighting Hawk | fhawk.zip | Vertical |
| Kuri Kinton | kurikint.zip | Horizontal |
| Palamedes | palamed.zip | Horizontal |
| Play Girls | plgirls.zip | Vertical |
| Play Girls 2 | plgirls2.zip | Vertical |
| Plotting / Flipull | plotting.zip | Horizontal |
| Puzznic | puzznic.zip | Horizontal |
| Raimais | raimais.zip | Horizontal |
| Tube-It / Cachat | tubeit.zip | Horizontal |

<details><summary>All 35 variants and exact MAME input ZIP names</summary>

| Variant | Input ZIP(s) | Builder output |
| --- | --- | --- |
| American Horseshoes (US) | horshoes.zip | horshoes.rom |
| Cachat (Japan) | cachat.zip | cachat.rom |
| Champion Wrestler (Japan) | champwrj.zip, champwr.zip | champwrj.rom |
| Champion Wrestler (US) | champwru.zip, champwr.zip | champwru.rom |
| Champion Wrestler (World) | champwr.zip | champwr.rom |
| Cuby Bop (Japan, location test) | cubybop.zip | cubybop.rom |
| Evil Stone | evilston.zip | evilston.rom |
| Fighting Hawk (Japan) | fhawkj.zip, fhawk.zip | fhawkj.rom |
| Fighting Hawk (World) | fhawk.zip | fhawk.rom |
| Flipull (Japan) | flipull.zip, plotting.zip | flipull.rom |
| Kuri Kinton (Japan) | kurikintj.zip, kurikint.zip | kurikintj.rom |
| Kuri Kinton (US) | kurikintu.zip, kurikint.zip | kurikintu.rom |
| Kuri Kinton (US, World Games license) | kurikintw.zip, kurikint.zip | kurikintw.rom |
| Kuri Kinton (World) | kurikint.zip | kurikint.rom |
| Kuri Kinton (World, prototype) | kurikinta.zip, kurikint.zip | kurikinta.rom |
| LA Girl | lagirl.zip, plgirls.zip | lagirl.rom |
| Palamedes (Japan) | palamedj.zip, palamed.zip | palamedj.rom |
| Palamedes (US) | palamed.zip | palamed.rom |
| Play Girls | plgirls.zip | plgirls.rom |
| Play Girls 2 (Europe) | plgirls2.zip | plgirls2.rom |
| Play Girls 2 (Japan) | plgirls2j.zip, plgirls2.zip | plgirls2j.rom |
| Plotting (US) | plottingu.zip, plotting.zip | plottingu.rom |
| Plotting (World set 1) | plotting.zip | plotting.rom |
| Plotting (World set 2, protected) | plottinga.zip, plotting.zip | plottinga.rom |
| Plotting (World set 3, earliest version) | plottingb.zip, plotting.zip | plottingb.rom |
| Puzznic (bootleg, set 1) | puzznicb.zip, puzznic.zip | puzznicb.rom |
| Puzznic (bootleg, set 2) | puzznicba.zip, puzznic.zip | puzznicba.rom |
| Puzznic (Italian bootleg) | puzznici.zip, puzznic.zip | puzznici.rom |
| Puzznic (Japan) | puzznicj.zip, puzznic.zip | puzznicj.rom |
| Puzznic (US) | puzznicu.zip, puzznic.zip | puzznicu.rom |
| Puzznic (World) | puzznic.zip | puzznic.rom |
| Raimais (Japan) | raimaisjo.zip, raimais.zip | raimaisjo.rom |
| Raimais (Japan, rev 1) | raimaisj.zip, raimais.zip | raimaisj.rom |
| Raimais (World, rev 1) | raimais.zip | raimais.rom |
| Tube-It | tubeit.zip, cachat.zip | tubeit.rom |

</details>

[Compatibility dashboard](../docs/COMPATIBILITY.md) &middot; [What's new](../docs/WHATS_NEW.md) &middot; [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>
## Screenshots and arcade artwork

[View the colour marquee](../docs/assets/arcade/taitol-bazset.webp) · [Pocket preview](../docs/assets/marquees/taitol.png) · [Original Raimais artwork](https://images.launchbox-app.com/e80497e8-bbf0-4ede-a0ed-82705685c3b0.jpg)

<table><tr><td align="center"><img src="../docs/assets/references/taito_l_system/american-horseshoes-mame-title-or-attract-screen-ae930162.webp" alt="American Horseshoes MAME title or attract screen" width="240"><br>American Horseshoes</td><td align="center"><img src="../docs/assets/references/taito_l_system/champion-wrestler-mame-title-or-attract-screen-9a1dd9eb.webp" alt="Champion Wrestler MAME title or attract screen" width="240"><br>Champion Wrestler</td><td align="center"><img src="../docs/assets/references/taito_l_system/cuby-bop-mame-title-or-attract-screen-00a726f2.webp" alt="Cuby Bop MAME title or attract screen" width="240"><br>Cuby Bop</td><td align="center"><img src="../docs/assets/references/taito_l_system/evil-stone-mame-title-or-attract-screen-6f5ebbfb.webp" alt="Evil Stone MAME title or attract screen" width="240"><br>Evil Stone</td></tr><tr><td align="center"><img src="../docs/assets/references/taito_l_system/fighting-hawk-mame-title-or-attract-screen-35fe5302.webp" alt="Fighting Hawk MAME title or attract screen" width="240"><br>Fighting Hawk</td><td align="center"><img src="../docs/assets/references/taito_l_system/kuri-kinton-mame-title-or-attract-screen-eb8aa23b.webp" alt="Kuri Kinton MAME title or attract screen" width="240"><br>Kuri Kinton</td><td align="center"><img src="../docs/assets/references/taito_l_system/palamedes-mame-title-or-attract-screen-6b0146ac.webp" alt="Palamedes MAME title or attract screen" width="240"><br>Palamedes</td><td align="center"><img src="../docs/assets/references/taito_l_system/play-girls-mame-title-or-attract-screen-794d3615.webp" alt="Play Girls MAME title or attract screen" width="240"><br>Play Girls</td></tr><tr><td align="center"><img src="../docs/assets/references/taito_l_system/play-girls-2-mame-title-or-attract-screen-14dec53e.webp" alt="Play Girls 2 MAME title or attract screen" width="240"><br>Play Girls 2</td><td align="center"><img src="../docs/assets/references/taito_l_system/plotting-flipull-mame-title-or-attract-screen-fd9cf19f.webp" alt="Plotting / Flipull MAME title or attract screen" width="240"><br>Plotting / Flipull</td><td align="center"><img src="../docs/assets/references/taito_l_system/puzznic-mame-title-or-attract-screen-e314d02b.webp" alt="Puzznic MAME title or attract screen" width="240"><br>Puzznic</td><td align="center"><img src="../docs/assets/references/taito_l_system/raimais-mame-title-or-attract-screen-0c7eff85.webp" alt="Raimais MAME title or attract screen" width="240"><br>Raimais</td></tr><tr><td align="center"><img src="../docs/assets/references/taito_l_system/tube-it-mame-title-screen-56da76bf.webp" alt="Tube-It MAME title screen" width="240"><br>Tube-It</td></tr></table>

The title and attract screens are references from MAME 0.289, documented by [decoryah's upstream project](https://github.com/decoryah/Arcade-TaitoLSystem_MiSTer), not Pocket captures. Game names and imagery belong to their respective rights holders.

<a name="guide-history"></a>

## Did you know?

- The TC0090LVC combines a Z80 with the video section: two scrolling tile layers, a text layer, sprites, a palette and bitmap mode.
- The board varies between one, two or three Z80s depending on the game.
- Flipull is the Japanese version of Plotting, while Cachat is the Japanese counterpart of Tube-It.
- American Horseshoes uses a trackball on the original cabinet. The Pocket port exposes digital controls; original specialized input fidelity and external controllers are not independently verified.

Source: [upstream implementation and board notes](https://github.com/decoryah/Arcade-TaitoLSystem_MiSTer) and [MAME Taito L driver](https://github.com/mamedev/mame/blob/master/src/mame/taito/taito_l.cpp).

<a name="play-tips"></a>
<a name="guide-tips"></a>

## Playing tips

- **Plotting / Flipull:** Match and clear the blocks with careful shots.
- **Puzznic:** Move blocks into matching groups.
- **Palamedes:** Match dice to clear the screen.
- **Kuri Kinton:** Fight your way through the stages.
- **Fighting Hawk:** Dodge and shoot through enemy waves.
- **Champion Wrestler:** Time your moves in the ring.
- **Raimais:** Navigate the maze and avoid enemies.

<a name="arcade-board"></a>
<a name="guide-board"></a>

## Original arcade hardware

| | Details |
| --- | --- |
| Manufacturer | Taito |
| CPU | 1-3 Z80 CPUs depending on the board |
| Video | TC0090LVC tile, sprite, text and bitmap modes |
| Audio | YM2203 or YM2610, with MSM5205 where used |
| Native Pocket raster | 320 x 224, per-game rotation |

## Game information

| | Details |
| --- | --- |
| Arcade games | 13 game families, 35 selectable variants |
| Arcade years | 1988–1993 |
| Arcade company | Taito |
| Genres | Puzzle, maze, fighting, sports and shooting |
| Pocket port | BAZSET for Analogue Pocket |
| Pocket category | Arcade Multi |
| Release | 1.0.0 (P005) |
| Status | Owner-tested on Pocket. Formal timing closure remains outstanding. |

<a name="play-controls"></a>
<a name="guide-buttons"></a>

## Pocket controls

<img src="../docs/assets/controls-taitol.svg" alt="Taito L System Pocket control mapping" width="850">

| Button | Action |
| --- | --- |
| D-pad | Move / steer |
| A | Action 1 |
| B | Action 2 |
| Select | Coin |
| Start | Start |
| X | Start 2P |
| R | Mappable Pause |

Game-specific controls may vary. Dock and multiplayer are not independently verified.

<a name="pocket-setup"></a>
<a name="guide-install"></a>

## ROM Builder and installation

[Quick start](START_HERE.txt) · [Release checksums](RELEASE_SHA256.json) · [Pocket artwork guide](../docs/ROM_BUILDER_GUIDE.md#pocket-menu-artwork)

**Already installed?** Copy only `Platforms/_images/taitol.bin` from the ZIP to the same location on your SD card to update the menu picture. Your existing ROMs and saves can stay in place.

1. Download and extract the ROM-free ZIP. Copy its Cores, Platforms and Assets folders to the root of your Pocket SD card.
2. Run the included standalone Windows ROM Builder EXE, choose your own compatible MAME 0.289 archive(s), choose the SD root and verify/build.
3. The builder creates the verified ROM at `Assets/taitol/bazset.TaitoLSystem/roms/<set>.rom` (3,803,184 bytes per variant). No ROMs are included.
4. Open Arcade Multi / Taito L System and select the desired game.

[Download the native Windows ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Taito_L_System/BAZSET_Taito_L_System_ROM_Builder.exe) &middot; [Beginner ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md)

<a name="guide-source"></a>

## Developer information

- Owner-reported P005 works perfectly. The exact checked bitstream is retained, without a new Quartus build.
- Thirteen startup simulation families matched the baseline. The native GUI builder was revalidated against all 35 variant checksums; official Library package validator exited 0.
- Formal timing not closed: minimum cold-corner setup slack -0.599 ns, external SDRAM timing coverage incomplete. Hardware approval does not certify timing or all game variants/features.
- [Build instructions](BUILD.md) &middot; [Development notes](DEVELOPMENT.md) &middot; [Release SHA-256 and qualification](RELEASE_SHA256.json) &middot; [Source](source/).

## Credits and licenses

Thanks to [decoryah](https://github.com/decoryah/Arcade-TaitoLSystem_MiSTer), MAME contributors, TV80, Jotego and the module authors. Upstream revision c1c0df31a1a23e53c3c3e947f55851760e21c286; GPLv3 and component notices are preserved. See [NOTICE](NOTICE.md) and [GPL license](COPYING-GPL-3.0.txt).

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
