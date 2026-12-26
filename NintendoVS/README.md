<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#nintendovs"><img src="../docs/assets/arcade/nintendovs/marquee-color.jpg" alt="Nintendo VS. System marquee" width="800"></a>

# Nintendo VS. System

**Nintendo VS. arcade board · ANALOGUE POCKET · Arcade Multi**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![CORE](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NintendoVS/NintendoVS_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NintendoVS/BAZSET_NintendoVS_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipes](mra/README.md) · [Source](source/) · [All BAZSET cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Games](#arcade-board)

</div>

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome

Vs. Super Mario Bros., Vs. Duck Hunt, Vs. Excitebike, Vs. Castlevania, Vs. Dr. Mario and more Nintendo VS. System arcade games in one Arcade Multi core. Owner-tested on Analogue Pocket. 28 games. Choose one from the list when the core starts.

<a name="play-controls"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

<details><summary>View all 28 game/set screenshots</summary>

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rbibb"><img src="../docs/assets/references/nintendo_vs/mame/rbibb.png" alt="Vs Atari RBI Baseball — original arcade gameplay screenshot" width="220"></a><br><b>Vs Atari RBI Baseball</b><br><a href="https://data.spludlow.co.uk/mame/machine/rbibb">MAME set: rbibb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/btlecity"><img src="../docs/assets/references/nintendo_vs/mame/btlecity.png" alt="Vs Battle City — original arcade gameplay screenshot" width="220"></a><br><b>Vs Battle City</b><br><a href="https://data.spludlow.co.uk/mame/machine/btlecity">MAME set: btlecity</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/cstlevna"><img src="../docs/assets/references/nintendo_vs/mame/cstlevna.png" alt="Vs Castlevania — original arcade gameplay screenshot" width="220"></a><br><b>Vs Castlevania</b><br><a href="https://data.spludlow.co.uk/mame/machine/cstlevna">MAME set: cstlevna</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/cluclu"><img src="../docs/assets/references/nintendo_vs/mame/cluclu.png" alt="Vs Clu Clu Land — original arcade gameplay screenshot" width="220"></a><br><b>Vs Clu Clu Land</b><br><a href="https://data.spludlow.co.uk/mame/machine/cluclu">MAME set: cluclu</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/drmario"><img src="../docs/assets/references/nintendo_vs/mame/drmario.png" alt="Vs Dr Mario — original arcade gameplay screenshot" width="220"></a><br><b>Vs Dr Mario</b><br><a href="https://data.spludlow.co.uk/mame/machine/drmario">MAME set: drmario</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/duckhunt"><img src="../docs/assets/references/nintendo_vs/mame/duckhunt.png" alt="Vs Duck Hunt — original arcade gameplay screenshot" width="220"></a><br><b>Vs Duck Hunt</b><br><a href="https://data.spludlow.co.uk/mame/machine/duckhunt">MAME set: duckhunt</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/excitebk"><img src="../docs/assets/references/nintendo_vs/mame/excitebk.png" alt="Vs Excitebike — original arcade gameplay screenshot" width="220"></a><br><b>Vs Excitebike</b><br><a href="https://data.spludlow.co.uk/mame/machine/excitebk">MAME set: excitebk</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/vsfdf"><img src="../docs/assets/references/nintendo_vs/mame/vsfdf.png" alt="Vs Freedom Force — original arcade gameplay screenshot" width="220"></a><br><b>Vs Freedom Force</b><br><a href="https://data.spludlow.co.uk/mame/machine/vsfdf">MAME set: vsfdf</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/vsgradus"><img src="../docs/assets/references/nintendo_vs/mame/vsgradus.png" alt="Vs Gradius — original arcade gameplay screenshot" width="220"></a><br><b>Vs Gradius</b><br><a href="https://data.spludlow.co.uk/mame/machine/vsgradus">MAME set: vsgradus</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/vsgshoe"><img src="../docs/assets/references/nintendo_vs/mame/vsgshoe.png" alt="Vs Gumshoe — original arcade gameplay screenshot" width="220"></a><br><b>Vs Gumshoe</b><br><a href="https://data.spludlow.co.uk/mame/machine/vsgshoe">MAME set: vsgshoe</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/hogalley"><img src="../docs/assets/references/nintendo_vs/mame/hogalley.png" alt="Vs Hogans Alley — original arcade gameplay screenshot" width="220"></a><br><b>Vs Hogans Alley</b><br><a href="https://data.spludlow.co.uk/mame/machine/hogalley">MAME set: hogalley</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/iceclimb"><img src="../docs/assets/references/nintendo_vs/mame/iceclimb.png" alt="Vs Ice Climber — original arcade gameplay screenshot" width="220"></a><br><b>Vs Ice Climber</b><br><a href="https://data.spludlow.co.uk/mame/machine/iceclimb">MAME set: iceclimb</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/nvs_machrider"><img src="../docs/assets/references/nintendo_vs/mame/nvs_machrider.png" alt="Vs Mach Rider — original arcade gameplay screenshot" width="220"></a><br><b>Vs Mach Rider</b><br><a href="https://data.spludlow.co.uk/mame/machine/nvs_machrider">MAME set: nvs_machrider</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/nvs_mightybj"><img src="../docs/assets/references/nintendo_vs/mame/nvs_mightybj.png" alt="Vs Mighty Bomb Jack — original arcade gameplay screenshot" width="220"></a><br><b>Vs Mighty Bomb Jack</b><br><a href="https://data.spludlow.co.uk/mame/machine/nvs_mightybj">MAME set: nvs_mightybj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/jajamaru"><img src="../docs/assets/references/nintendo_vs/mame/jajamaru.png" alt="Vs Ninja Jajamaru Kun — original arcade gameplay screenshot" width="220"></a><br><b>Vs Ninja Jajamaru Kun</b><br><a href="https://data.spludlow.co.uk/mame/machine/jajamaru">MAME set: jajamaru</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/vspinbal"><img src="../docs/assets/references/nintendo_vs/mame/vspinbal.png" alt="Vs Pinball — original arcade gameplay screenshot" width="220"></a><br><b>Vs Pinball</b><br><a href="https://data.spludlow.co.uk/mame/machine/vspinbal">MAME set: vspinbal</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/bnglngby"><img src="../docs/assets/references/nintendo_vs/mame/bnglngby.png" alt="Vs Raid On Bungeling Bay — original arcade gameplay screenshot" width="220"></a><br><b>Vs Raid On Bungeling Bay</b><br><a href="https://data.spludlow.co.uk/mame/machine/bnglngby">MAME set: bnglngby</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/vsslalom"><img src="../docs/assets/references/nintendo_vs/mame/vsslalom.png" alt="Vs Slalom — original arcade gameplay screenshot" width="220"></a><br><b>Vs Slalom</b><br><a href="https://data.spludlow.co.uk/mame/machine/vsslalom">MAME set: vsslalom</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/vssoccer"><img src="../docs/assets/references/nintendo_vs/mame/vssoccer.png" alt="Vs Soccer — original arcade gameplay screenshot" width="220"></a><br><b>Vs Soccer</b><br><a href="https://data.spludlow.co.uk/mame/machine/vssoccer">MAME set: vssoccer</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/starlstr"><img src="../docs/assets/references/nintendo_vs/mame/starlstr.png" alt="Vs Star Luster — original arcade gameplay screenshot" width="220"></a><br><b>Vs Star Luster</b><br><a href="https://data.spludlow.co.uk/mame/machine/starlstr">MAME set: starlstr</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/smgolf"><img src="../docs/assets/references/nintendo_vs/mame/smgolf.png" alt="Vs Stroke and Match Golf — original arcade gameplay screenshot" width="220"></a><br><b>Vs Stroke and Match Golf</b><br><a href="https://data.spludlow.co.uk/mame/machine/smgolf">MAME set: smgolf</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/suprmrio"><img src="../docs/assets/references/nintendo_vs/mame/suprmrio.png" alt="Vs Super Mario Bros — original arcade gameplay screenshot" width="220"></a><br><b>Vs Super Mario Bros</b><br><a href="https://data.spludlow.co.uk/mame/machine/suprmrio">MAME set: suprmrio</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/vsskykid"><img src="../docs/assets/references/nintendo_vs/mame/vsskykid.png" alt="Vs Super SkyKid — original arcade gameplay screenshot" width="220"></a><br><b>Vs Super SkyKid</b><br><a href="https://data.spludlow.co.uk/mame/machine/vsskykid">MAME set: vsskykid</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/supxevs"><img src="../docs/assets/references/nintendo_vs/mame/supxevs.png" alt="Vs Super Xevious — original arcade gameplay screenshot" width="220"></a><br><b>Vs Super Xevious</b><br><a href="https://data.spludlow.co.uk/mame/machine/supxevs">MAME set: supxevs</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/vstetris"><img src="../docs/assets/references/nintendo_vs/mame/vstetris.png" alt="Vs Tetris — original arcade gameplay screenshot" width="220"></a><br><b>Vs Tetris</b><br><a href="https://data.spludlow.co.uk/mame/machine/vstetris">MAME set: vstetris</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/goonies"><img src="../docs/assets/references/nintendo_vs/mame/goonies.png" alt="Vs The Goonies — original arcade gameplay screenshot" width="220"></a><br><b>Vs The Goonies</b><br><a href="https://data.spludlow.co.uk/mame/machine/goonies">MAME set: goonies</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/tkoboxng"><img src="../docs/assets/references/nintendo_vs/mame/tkoboxng.png" alt="Vs TKO Boxing — original arcade gameplay screenshot" width="220"></a><br><b>Vs TKO Boxing</b><br><a href="https://data.spludlow.co.uk/mame/machine/tkoboxng">MAME set: tkoboxng</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/topgun"><img src="../docs/assets/references/nintendo_vs/mame/topgun.png" alt="Vs Top Gun — original arcade gameplay screenshot" width="220"></a><br><b>Vs Top Gun</b><br><a href="https://data.spludlow.co.uk/mame/machine/topgun">MAME set: topgun</a></td></tr>
</table>

</details>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

<details><summary>View MAME data for all 28 supported sets</summary>

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rbibb">rbibb</a></td><td>Vs. Atari R.B.I. Baseball (set 1)</td><td>1986</td><td>Namco</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/btlecity">btlecity</a></td><td>Vs. Battle City</td><td>1985</td><td>Namco</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/cstlevna">cstlevna</a></td><td>Vs. Castlevania</td><td>1987</td><td>Konami</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/cluclu">cluclu</a></td><td>Vs. Clu Clu Land</td><td>1984</td><td>Nintendo</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/drmario">drmario</a></td><td>Vs. Dr. Mario</td><td>1990</td><td>Nintendo</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/duckhunt">duckhunt</a></td><td>Vs. Duck Hunt (set DH3 E)</td><td>1985</td><td>Nintendo</td><td>1</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>lightgun, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/excitebk">excitebk</a></td><td>Vs. Excitebike (set EB4-3 E)</td><td>1984</td><td>Nintendo</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/vsfdf">vsfdf</a></td><td>Vs. Freedom Force</td><td>1988</td><td>Sunsoft</td><td>1</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>lightgun, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/vsgradus">vsgradus</a></td><td>Vs. Gradius (US, set GR E)</td><td>1986</td><td>Konami</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/vsgshoe">vsgshoe</a></td><td>Vs. Gumshoe (set GM5)</td><td>1986</td><td>Nintendo</td><td>1</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>lightgun, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/hogalley">hogalley</a></td><td>Vs. Hogan&#x27;s Alley (set HA4-1 E-1)</td><td>1985</td><td>Nintendo</td><td>1</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>lightgun, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/iceclimb">iceclimb</a></td><td>Vs. Ice Climber (set IC4-4 B-1)</td><td>1984</td><td>Nintendo</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/nvs_machrider">nvs_machrider</a></td><td>Vs. Mach Rider (Endurance Course Version)</td><td>1985</td><td>Nintendo</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/nvs_mightybj">nvs_mightybj</a></td><td>Vs. Mighty Bomb Jack (Japan)</td><td>1986</td><td>Tecmo</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/jajamaru">jajamaru</a></td><td>Vs. Ninja Jajamaru Kun (Japan)</td><td>1985</td><td>Jaleco</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/vspinbal">vspinbal</a></td><td>Vs. Pinball (US, set PN4 E-1)</td><td>1984</td><td>Nintendo</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/bnglngby">bnglngby</a></td><td>Vs. Raid on Bungeling Bay (RD4-2 B)</td><td>1985</td><td>Nintendo / Broderbund Software Inc.</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/vsslalom">vsslalom</a></td><td>Vs. Slalom</td><td>1986</td><td>Rare Coin-It Inc.</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/vssoccer">vssoccer</a></td><td>Vs. Soccer (set SC4-2 A)</td><td>1985</td><td>Nintendo</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/starlstr">starlstr</a></td><td>Vs. Star Luster</td><td>1985</td><td>Namco</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/smgolf">smgolf</a></td><td>Vs. Stroke &amp; Match Golf (Men Version, set GF4-2 F)</td><td>1984</td><td>Nintendo</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/suprmrio">suprmrio</a></td><td>Vs. Super Mario Bros. (set SM4-4 E)</td><td>1986</td><td>Nintendo</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/vsskykid">vsskykid</a></td><td>Vs. Super SkyKid</td><td>1985</td><td>Namco</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/supxevs">supxevs</a></td><td>Vs. Super Xevious</td><td>1986</td><td>Namco</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/tkoboxng">tkoboxng</a></td><td>Vs. T.K.O. Boxing</td><td>1987</td><td>Namco / Data East USA</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/vstetris">vstetris</a></td><td>Vs. Tetris</td><td>1987</td><td>Academysoft-Elorg</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/goonies">goonies</a></td><td>Vs. The Goonies (set E)</td><td>1986</td><td>Konami</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/topgun">topgun</a></td><td>Vs. Top Gun</td><td>1987</td><td>Konami</td><td>2</td><td>256×240, rotate 0°, 60.10 Hz</td><td>Ricoh RP2A03 @ 1.79 MHz</td><td>Ricoh RP2A03 @ 1.79 MHz; RP2A03 APU @ 1.79 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

</details>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [NintendoVS_Pocket.zip](NintendoVS_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | A | A |
| B | B | B |
| Start | Start | Start |
| Select | Coin | Coin |
| R | Start 2P | — |

*Packaged definition: Cores/bazset.NintendoVS/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="guide-history"></a>

## Did you know?

- The MAME reference covers **28 ROM-set entries**. Regional, revision, bootleg and prototype variants may be separate entries rather than separate game families.
- The MAME year fields run from **1984** (Vs. Clu Clu Land) to **1990** (Vs. Dr. Mario). These fields can include bootleg, hack or prototype records and are not necessarily a release chronology.
- The most frequent manufacturer field is **Nintendo** (12/28 entries).
- The most common listed CPU is **Ricoh RP2A03** (28/28 entries); audio hardware is recorded per set in the table below.

*Source: the linked MAME machine records in the [set-by-set metadata audit](../docs/MAME_METADATA_AUDIT.tsv).*


<a name="guide-tips"></a>

## Playing tips

- Pocket button reference: A = A; B = B; R = Start 2P; Start = Start; Select = Coin. The full shipped mapping, including other controllers, is in the table above.
- Check the matching MAME row for the selected game before playing: original joystick types and button counts vary between sets.
- For multiplayer titles, check the Controller 2 and later columns in the Pocket mapping table; not every game uses every controller slot.

*Pocket assignments are taken from the input.json inside the shipped ZIP; original cabinet controls come from the linked MAME records.*


<a name="guide-buttons"></a>

## Pocket controls

| Pocket | Game action |
|---|---|
| D-pad | Move (light-gun games: aim the cursor) |
| A / B | Arcade buttons (A fires in light-gun games) |
| Select | Coin |
| Start | Start |
| R | Start 2P |

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## Installation

1. Download the [ROM-free ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/NintendoVS/NintendoVS_Pocket.zip) and extract it to the root of your Pocket SD card.
2. Run `BAZSET_NintendoVS_ROM_Builder.exe`, choose a game version and your own MAME ZIP or folder.
3. Choose the SD card root and build. Files go to `Assets/nintendovs/common/`.
4. Open openFPGA > Arcade Multi > Nintendo VS. System Multicore.

No game ROMs are included.

## Testing and known limits

Owner-tested; timing passes (+1.062 ns worst setup slack); not every set individually verified; no save file, so high scores are not kept; no DIP switch menu; Dock and player 2 not verified; two-screen sets and Vs. Platoon are not supported. See the [verification notes](verification/README.md).

<a name="arcade-board"></a>

## Supported games and ROMs

Split sets also need their parent archive.

| Game | MAME archives | Pocket output |
|---|---|---|
| Vs Atari RBI Baseball | rbibb.zip | rbibb.rom |
| Vs Battle City | btlecity.zip | btlecity.rom |
| Vs Castlevania | cstlevna.zip | cstlevna.rom |
| Vs Clu Clu Land | cluclu.zip | cluclu.rom |
| Vs Dr Mario | drmario.zip | drmario.rom |
| Vs Duck Hunt | duckhunt.zip | duckhunt.rom |
| Vs Excitebike | excitebk.zip | excitebk.rom |
| Vs Freedom Force | vsfdf.zip | vsfdf.rom |
| Vs Gradius | vsgradus.zip | vsgradus.rom |
| Vs Gumshoe | vsgshoe.zip | vsgshoe.rom |
| Vs Hogans Alley | hogalley.zip | hogalley.rom |
| Vs Ice Climber | iceclimb.zip | iceclimb.rom |
| Vs Mach Rider | nvs_machrider.zip | nvs_machrider.rom |
| Vs Mighty Bomb Jack | nvs_mightybj.zip | nvs_mightybj.rom |
| Vs Ninja Jajamaru Kun | jajamaru.zip | jajamaru.rom |
| Vs Pinball | vspinbal.zip | vspinbal.rom |
| Vs Raid On Bungeling Bay | bnglngby.zip | bnglngby.rom |
| Vs Slalom | vsslalom.zip | vsslalom.rom |
| Vs Soccer | vssoccer.zip | vssoccer.rom |
| Vs Star Luster | starlstr.zip | starlstr.rom |
| Vs Stroke and Match Golf | smgolf.zip | smgolf.rom |
| Vs Super Mario Bros | suprmrio.zip | suprmrio.rom |
| Vs Super SkyKid | vsskykid.zip | vsskykid.rom |
| Vs Super Xevious | supxevs.zip | supxevs.rom |
| Vs TKO Boxing | tkoboxng.zip | tkoboxng.rom |
| Vs Tetris | vstetris.zip | vstetris.rom |
| Vs The Goonies | goonies.zip | goonies.rom |
| Vs Top Gun | topgun.zip | topgun.rom |

<a name="guide-source"></a>

## Credits

- Nintendo VS. System arcade core: **RodimusFVC** ([Arcade-NintendoVS_MiSTer](https://github.com/RodimusFVC/Arcade-NintendoVS_MiSTer)). Released on Pocket with permission.
- Analogue Pocket port and Windows ROM Builder: BAZSET.
- Chip cores and their upstream authors (T65, T80 and others): see [NOTICE](NOTICE.txt).

The games and their artwork belong to their respective owners. This project is not affiliated with or endorsed by them.

[Build instructions](BUILD.md) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

<div align="center">

## Follow BAZSET

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset), catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK).

**Happy Gaming!**

</div>
