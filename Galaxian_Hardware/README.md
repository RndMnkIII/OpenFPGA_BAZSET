<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> &nbsp; **OPENFPGA COLLECTION**

<img src="../docs/assets/readme/galaxian-hardware-marquee.webp" width="800" alt="Galaxian Hardware marquee">

# Galaxian Hardware — Analogue Pocket

**Namco and related hardware · 1979 onward · 23 selectable sets**

![Status](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![Version](https://img.shields.io/badge/VERSION-1.0.1-395f9f?style=for-the-badge) ![Games](https://img.shields.io/badge/SETS-23-395f9f?style=for-the-badge)

**Released — 1.0.1 (P117, branding-only update) — Owner-tested on Analogue Pocket. v1.0.1 adds the standard BAZSET menu icon; the FPGA bitstream and ROM builder are unchanged.**

[Download ROM-free core ZIP](Galaxian_Hardware_Pocket.zip) · [Windows ROM Builder](BAZSET_Galaxian_Hardware_ROM_Builder.exe) · [ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md)

[Arcade collection](https://bazset.github.io/OpenFPGA_BAZSET/#galaxian_hardware) · [Compatibility](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md)

</div>

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome

Play the original Galaxian-family arcade hardware in one shared FPGA core. From Galaxian and Moon Cresta to Sky Base and Victory, this collection deliberately uses a compact shared board implementation rather than instantiating a separate board per game.

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

<details><summary>View all 23 game/set screenshots</summary>

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/astrians"><img src="../docs/assets/references/galaxian_hardware/mame/astrians.png" alt="Astrians — original arcade gameplay screenshot" width="220"></a><br><b>Astrians</b><br><a href="https://data.spludlow.co.uk/mame/machine/astrians">MAME set: astrians</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/azurian"><img src="../docs/assets/references/galaxian_hardware/mame/azurian.png" alt="Azurian Attack — original arcade gameplay screenshot" width="220"></a><br><b>Azurian Attack</b><br><a href="https://data.spludlow.co.uk/mame/machine/azurian">MAME set: azurian</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/blkhole"><img src="../docs/assets/references/galaxian_hardware/mame/blkhole.png" alt="Black Hole — original arcade gameplay screenshot" width="220"></a><br><b>Black Hole</b><br><a href="https://data.spludlow.co.uk/mame/machine/blkhole">MAME set: blkhole</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/catacomb"><img src="../docs/assets/references/galaxian_hardware/mame/catacomb.png" alt="Catacomb (Experimental) — original arcade gameplay screenshot" width="220"></a><br><b>Catacomb (Experimental)</b><br><a href="https://data.spludlow.co.uk/mame/machine/catacomb">MAME set: catacomb</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/redufo"><img src="../docs/assets/references/galaxian_hardware/mame/redufo.png" alt="Defend The Terra Attack On The Red UFO — original arcade gameplay screenshot" width="220"></a><br><b>Defend The Terra Attack On The Red UFO</b><br><a href="https://data.spludlow.co.uk/mame/machine/redufo">MAME set: redufo</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galaxianm"><img src="../docs/assets/references/galaxian_hardware/mame/galaxianm.png" alt="Galaxian (Midway) — original arcade gameplay screenshot" width="220"></a><br><b>Galaxian (Midway)</b><br><a href="https://data.spludlow.co.uk/mame/machine/galaxianm">MAME set: galaxianm</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galaxian"><img src="../docs/assets/references/galaxian_hardware/mame/galaxian.png" alt="Galaxian (Namco set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Galaxian (Namco set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/galaxian">MAME set: galaxian</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galaxiana"><img src="../docs/assets/references/galaxian_hardware/mame/galaxiana.png" alt="Galaxian (Namco set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Galaxian (Namco set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/galaxiana">MAME set: galaxiana</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/luctoday"><img src="../docs/assets/references/galaxian_hardware/mame/luctoday.png" alt="Lucky Today — original arcade gameplay screenshot" width="220"></a><br><b>Lucky Today</b><br><a href="https://data.spludlow.co.uk/mame/machine/luctoday">MAME set: luctoday</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/moonaln"><img src="../docs/assets/references/galaxian_hardware/mame/moonaln.png" alt="Moon Alien — original arcade gameplay screenshot" width="220"></a><br><b>Moon Alien</b><br><a href="https://data.spludlow.co.uk/mame/machine/moonaln">MAME set: moonaln</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/moonal2"><img src="../docs/assets/references/galaxian_hardware/mame/moonal2.png" alt="Moon Alien Part 2 — original arcade gameplay screenshot" width="220"></a><br><b>Moon Alien Part 2</b><br><a href="https://data.spludlow.co.uk/mame/machine/moonal2">MAME set: moonal2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mooncrst"><img src="../docs/assets/references/galaxian_hardware/mame/mooncrst.png" alt="Moon Cresta (Nichibutsu) — original arcade gameplay screenshot" width="220"></a><br><b>Moon Cresta (Nichibutsu)</b><br><a href="https://data.spludlow.co.uk/mame/machine/mooncrst">MAME set: mooncrst</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/moonqsr"><img src="../docs/assets/references/galaxian_hardware/mame/moonqsr.png" alt="Moon Quasar — original arcade gameplay screenshot" width="220"></a><br><b>Moon Quasar</b><br><a href="https://data.spludlow.co.uk/mame/machine/moonqsr">MAME set: moonqsr</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/orbitron"><img src="../docs/assets/references/galaxian_hardware/mame/orbitron.png" alt="Orbitron — original arcade gameplay screenshot" width="220"></a><br><b>Orbitron</b><br><a href="https://data.spludlow.co.uk/mame/machine/orbitron">MAME set: orbitron</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/pisces"><img src="../docs/assets/references/galaxian_hardware/mame/pisces.png" alt="Pisces — original arcade gameplay screenshot" width="220"></a><br><b>Pisces</b><br><a href="https://data.spludlow.co.uk/mame/machine/pisces">MAME set: pisces</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/skybase"><img src="../docs/assets/references/galaxian_hardware/mame/skybase.png" alt="Sky Base — original arcade gameplay screenshot" width="220"></a><br><b>Sky Base</b><br><a href="https://data.spludlow.co.uk/mame/machine/skybase">MAME set: skybase</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/streakng"><img src="../docs/assets/references/galaxian_hardware/mame/streakng.png" alt="Streaking — original arcade gameplay screenshot" width="220"></a><br><b>Streaking</b><br><a href="https://data.spludlow.co.uk/mame/machine/streakng">MAME set: streakng</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/superg"><img src="../docs/assets/references/galaxian_hardware/mame/superg.png" alt="Super Galaxians — original arcade gameplay screenshot" width="220"></a><br><b>Super Galaxians</b><br><a href="https://data.spludlow.co.uk/mame/machine/superg">MAME set: superg</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/swarm"><img src="../docs/assets/references/galaxian_hardware/mame/swarm.png" alt="Swarm — original arcade gameplay screenshot" width="220"></a><br><b>Swarm</b><br><a href="https://data.spludlow.co.uk/mame/machine/swarm">MAME set: swarm</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/tdpgal"><img src="../docs/assets/references/galaxian_hardware/mame/tdpgal.png" alt="Triple Draw Poker — original arcade gameplay screenshot" width="220"></a><br><b>Triple Draw Poker</b><br><a href="https://data.spludlow.co.uk/mame/machine/tdpgal">MAME set: tdpgal</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/uniwars"><img src="../docs/assets/references/galaxian_hardware/mame/uniwars.png" alt="UniWar S — original arcade gameplay screenshot" width="220"></a><br><b>UniWar S</b><br><a href="https://data.spludlow.co.uk/mame/machine/uniwars">MAME set: uniwars</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/victoryc"><img src="../docs/assets/references/galaxian_hardware/mame/victoryc.png" alt="Victory (Comsoft) — original arcade gameplay screenshot" width="220"></a><br><b>Victory (Comsoft)</b><br><a href="https://data.spludlow.co.uk/mame/machine/victoryc">MAME set: victoryc</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/warofbug"><img src="../docs/assets/references/galaxian_hardware/mame/warofbug.png" alt="War Of The Bugs Or Monsterous Manouvers In A Mushroom Maze — original arcade gameplay screenshot" width="220"></a><br><b>War Of The Bugs Or Monsterous Manouvers In A Mushroom Maze</b><br><a href="https://data.spludlow.co.uk/mame/machine/warofbug">MAME set: warofbug</a></td></tr>
</table>

</details>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

<details><summary>View MAME data for all 23 supported sets</summary>

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/astrians">astrians</a></td><td>Astrians (clone of Swarm)</td><td>1980</td><td>bootleg (BGV Ltd.)</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/azurian">azurian</a></td><td>Azurian Attack</td><td>1982</td><td>Rait Electronics Ltd</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/blkhole">blkhole</a></td><td>Black Hole</td><td>1981</td><td>TDS &amp; MINTS</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/catacomb">catacomb</a></td><td>Catacomb</td><td>1982</td><td>MTM Games</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/redufo">redufo</a></td><td>Defend the Terra Attack on the Red UFO</td><td>1981</td><td>Artic</td><td>2</td><td>768×224, rotate 270°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galaxianm">galaxianm</a></td><td>Galaxian (Midway set 1)</td><td>1979</td><td>Namco (Midway license)</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galaxian">galaxian</a></td><td>Galaxian (Namco set 1)</td><td>1979</td><td>Namco</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galaxiana">galaxiana</a></td><td>Galaxian (Namco set 2)</td><td>1979</td><td>Namco</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/luctoday">luctoday</a></td><td>Lucky Today</td><td>1980</td><td>Sigma</td><td>1</td><td>768×224, rotate 270°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/moonaln">moonaln</a></td><td>Moon Alien</td><td>1979</td><td>Namco / Nichibutsu (Karateco license?)</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/moonal2">moonal2</a></td><td>Moon Alien Part 2</td><td>1980</td><td>Namco / Nichibutsu</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mooncrst">mooncrst</a></td><td>Moon Cresta (Nichibutsu)</td><td>1980</td><td>Nichibutsu</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/moonqsr">moonqsr</a></td><td>Moon Quasar</td><td>1980</td><td>Nichibutsu</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/orbitron">orbitron</a></td><td>Orbitron</td><td>1982</td><td>Comsoft (Signatron USA license)</td><td>2</td><td>768×224, rotate 270°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/pisces">pisces</a></td><td>Pisces</td><td>19??</td><td>Subelectro</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/skybase">skybase</a></td><td>Sky Base</td><td>1982</td><td>Omori Electric Co., Ltd.</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/streakng">streakng</a></td><td>Streaking (set 1)</td><td>1980</td><td>Shoei</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 4-way</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/superg">superg</a></td><td>Super Galaxians (hack of &#x27;Galaxian (Namco set 2)&#x27;)</td><td>1979</td><td>hack</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/swarm">swarm</a></td><td>Swarm (bootleg?)</td><td>1979</td><td>bootleg? (Subelectro)</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/tdpgal">tdpgal</a></td><td>Triple Draw Poker (Design Labs / Thomas Automatics)</td><td>1983</td><td>Design Labs / Thomas Automatics</td><td>1</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 8-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/uniwars">uniwars</a></td><td>UniWar S</td><td>1980</td><td>Irem</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/victoryc">victoryc</a></td><td>Victory (Comsoft)</td><td>1982</td><td>Comsoft</td><td>2</td><td>768×224, rotate 270°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 8-way, 1 button(s); joy 2-way, 1 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/warofbug">warofbug</a></td><td>War of the Bugs or Monsterous Manouvers in a Mushroom Maze</td><td>1981</td><td>Armenia / Food and Fun Corp</td><td>2</td><td>768×224, rotate 90°, 60.61 Hz</td><td>Zilog Z80 @ 3.07 MHz</td><td>Discrete Sound</td><td>joy 8-way, 1 button(s)</td></tr>
</tbody></table>

</details>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Galaxian_Hardware_Pocket.zip](Galaxian_Hardware_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Fire | Fire |
| B | Fire 2 / Action | Fire 2 / Action |
| X | Button 3 | Button 3 |
| Y | Button 4 | Button 4 |
| L | Action / Service | Action / Service |
| R | Pause | Pause |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.GalaxianHardware/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Arcade gallery

<table>
<tr>
<td align="center" width="50%"><img src="../docs/assets/references/galaxian_hardware/galaxian-mame-reference.webp" alt="Galaxian original arcade gameplay reference" width="420"><br><b>Galaxian</b><br>Classic fixed-screen formations and diving attackers.</td>
<td align="center" width="50%"><img src="../docs/assets/references/galaxian_hardware/mooncrst-mame-reference.webp" alt="Moon Cresta original arcade gameplay reference" width="420"><br><b>Moon Cresta</b><br>A related early-1980s shooter in the supported board family.</td>
</tr>
</table>

*These are historical arcade/MAME reference images, not captures from the Analogue Pocket core. The collection's own marquee artwork appears above. See the [artwork reference index](../docs/assets/references/README.md).*

## Games

**Exactly 23 selectable ROM sets, covering 21 named titles:** Galaxian has three selectable revisions, alongside 20 other named games. The manifest is exhaustive; no other derivative board or unlisted clone is advertised.

| Selectable game | MAME set ID | Merged archive fallback |
| --- | --- | --- |
| Astrians | `astrians` | `galaxian.zip` |
| Azurian Attack | `azurian` | `azurian.zip` |
| Black Hole | `blkhole` | `blkhole.zip` |
| Catacomb (Experimental) | `catacomb` | `catacomb.zip` |
| Defend The Terra Attack On The Red UFO | `redufo` | `redufo.zip` |
| Galaxian (Midway) | `galaxianm` | `galaxian.zip` |
| Galaxian (Namco set 1) | `galaxian` | `galaxian.zip` |
| Galaxian (Namco set 2) | `galaxiana` | `galaxian.zip` |
| Lucky Today | `luctoday` | `luctoday.zip` |
| Moon Alien | `moonaln` | `galaxian.zip` |
| Moon Alien Part 2 | `moonal2` | `moonal2.zip` |
| Moon Cresta | `mooncrst` | `mooncrst.zip` |
| Moon Quasar | `moonqsr` | `moonqsr.zip` |
| Orbitron | `orbitron` | `orbitron.zip` |
| Pisces | `pisces` | `pisces.zip` |
| Sky Base | `skybase` | `skybase.zip` |
| Streaking | `streakng` | `streakng.zip` |
| Super Galaxians | `superg` | `galaxian.zip` |
| Swarm | `swarm` | `galaxian.zip` |
| Triple Draw Poker | `tdpgal` | `tdpgal.zip` |
| UniWar S | `uniwars` | `uniwars.zip` |
| Victory (Comsoft) | `victoryc` | `victoryc.zip` |
| War Of The Bugs Or Monsterous Manouvers In A Mushroom Maze | `warofbug` | `warofbug.zip` |

Use the corresponding set ZIP first (for example `galaxianm.zip`), or an appropriate merged parent archive per the fallback column. The builder checks the required members by CRC and SHA-1, so incomplete split archives can be rejected. Catacomb retains its original experimental designation in the manifest.

<a name="guide-history"></a>

## Did you know?

- Galaxian was introduced by Namco in 1979 and its diving enemy formations distinguish its fixed-screen shooter gameplay.
- Moon Cresta was released by Nichibutsu in 1980 on a related board architecture.
- The hardware has a vertical raster, Z80 CPU and hardware starfield. The shared FPGA recreation uses one Z80, configurable address decoding, audio and graphics.
- P117 corrects the four opposite-orientation games and Sky Base's two-bit graphics bank without duplicating the hardware engine.

[Hardware reference: MAME Galaxian family driver](https://github.com/mamedev/mame/blob/afb4e147df7f6bed9d872664387fe07bf7dbbf4d/src/mame/galaxian/galaxian.cpp)

<a name="guide-tips"></a>

## Playing tips

Watch for diving enemies breaking formation in Galaxian. Time shots to avoid incoming attacks. For Moon Cresta, keep an eye on the docking phase and enemy waves. Controls differ for the poker and other board variants.

## Arcade board

| Feature | Implementation |
| --- | --- |
| CPU | One shared Z80-compatible core |
| Display | Vertical, per-game 90° / 270° rotation |
| Hardware | Shared tile/sprite/starfield pipeline and configurable board profiles |
| Pocket build | P117, 4,026 / 18,480 ALMs |
| Supported sets | 23 (21 named titles) |
| Tested | Owner-confirmed Pocket build; 23/23 exact-ROM startup simulations |
| Dock | Not separately verified |

<a name="guide-buttons"></a>

## Play controls

| Pocket | Action |
| --- | --- |
| D-pad | Direction / movement |
| A | Fire |
| B | Fire 2 / Action |
| X / Y | Buttons 3 / 4 |
| L | Action / Service |
| R | Pause |
| Start | Start |
| Select | Coin |

[Visual Pocket controller guide](../docs/assets/controls-blood_warrior.svg) (game-specific button functions vary).

<a name="guide-install"></a>

## Pocket setup

1. Extract the [ROM-free ZIP](Galaxian_Hardware_Pocket.zip) to the root of your microSD card.
2. Run the included standalone Windows GUI ROM Builder.
3. Select your own MAME ROM ZIP directory and output folder `Assets/galaxianhw/common/` on the card.
4. Build available games and check the result. Select any generated named .rom in the Galaxian Hardware core.
5. Safely eject and launch on Pocket. No game ROMs are distributed.

[Complete ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md) · [Game manifest](metadata/supported_games.json)

## Development

One tested bitstream, only 4,026 ALMs (21.8% of Pocket capacity); 60 RAM blocks and 3 DSP blocks. All 80 internal reported timing rows passed, with worst slack +0.119 ns. Vendor external I/O board delays are not separately modeled. The owner confirmed the P117 build works perfectly on Pocket; full individual-game playthrough and Dock qualification are not claimed.

[Source/build instructions](source/BUILD.md) · [Credits](CREDITS.txt) · [T80 license](Licenses/T80-LICENSE.txt) · [Qualification and limitations](KNOWN_ISSUES.md) · [Release receipt](RELEASE_RECEIPT.json)

<a name="guide-source"></a>

## Credits and licenses

Project-specific attribution, upstream references and licensing notes are in [CREDITS.txt](CREDITS.txt). The retained source tree and upstream notices are available in [source/](source/). Preserve the original license notices when using or redistributing the code.

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) · [X](https://x.com/bazset_) · [Arcade collection](https://bazset.github.io/OpenFPGA_BAZSET/)

**Happy Gaming!**


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

- [Slop Goblins Discord](https://discord.gg/epjZXhukK) ? community chat.
