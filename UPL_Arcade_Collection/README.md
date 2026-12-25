<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> &nbsp; **OPENFPGA COLLECTION**

<img src="../docs/assets/arcade/upl-arcade-collection-final.webp" width="800" alt="UPL Arcade Collection">

# UPL Arcade Collection

**UPL • 1987–1989 • ANALOGUE POCKET**

![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![Games](https://img.shields.io/badge/SETS-16-395f9f?style=for-the-badge)

**Released - 1.0.0 (P010) - Owner-tested on Analogue Pocket.**

[Download the ROM-free core ZIP](UPL_Arcade_Collection_Pocket.zip) | [Windows ROM Builder](BAZSET_UPL_ROM_Builder.exe)

[Arcade website](https://bazset.github.io/OpenFPGA_BAZSET/#upl_arcade_collection) · [All cores](../) · [Follow BAZSET](https://www.patreon.com/c/bazset)

[Games](#games) · [Controls](#play-controls) · [Availability](#pocket-setup) · [Development](#development) · [Arcade history](#arcade-board)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome to UPL Arcade Collection!

This core collects five UPL arcade game families across 16 supported ROM sets: Ninja-Kid II, Mutant Night, Ark Area, Atomic Robo-Kid and Omega Fighter. Related Ninja-Kid II release variants remain listed as separate ROM sets.

## Games

Five UPL arcade families and 16 selectable sets in a single Arcade Multi core: colorful platforming, multidirectional combat, mechanical worlds and vertical shooting.

| Game | Year | MAME parent ZIP | Display | Genre |
| --- | --- | --- | --- | --- |
| **Ninja-Kid II** | 1987 | `ninjakd2.zip` | Horizontal | Action platformer |
| **Mutant Night** | 1987 | `mnight.zip` | Horizontal | Action platformer |
| **Ark Area** | 1988 | `arkarea.zip` | Horizontal | Multidirectional shooter |
| **Atomic Robo-Kid** | 1988 | `robokid.zip` | Horizontal | Scrolling shooter |
| **Omega Fighter** | 1989 | `omegaf.zip` | Vertical | Vertical shooter |

All 16 sets are selectable. The additional sets have passed local ROM conversion and simulation. The owner confirmed the P010 build works on Pocket.

| Selectable set | MAME ZIP |
| --- | --- |
| Ark Area | `arkarea.zip` |
| Atomic Robo-Kid (Japan Type-2 Set 1) | `robokidj.zip` |
| Atomic Robo-Kid (Japan Type-2 Set 2) | `robokidj2.zip` |
| Atomic Robo-Kid (Japan) | `robokidj3.zip` |
| Atomic Robo-Kid | `robokid.zip` |
| JT 104 | `jt104.zip` |
| Mutant Night (Japan) | `mnightj.zip` |
| Mutant Night | `mnight.zip` |
| Ninja Kid II | `ninjakd2.zip` |
| Ninja-Kid II (Set 2) | `ninjakd2a.zip` |
| Ninja-Kid II (Set 3) | `ninjakd2b.zip` |
| Ninja-Kid II (Set 4) | `ninjakd2c.zip` |
| Omega Fighter (Set 2) | `omegafa.zip` |
| Omega Fighter Special | `omegafs.zip` |
| Omega Fighter | `omegaf.zip` |
| Rad Action | `rdaction.zip` |

### Ninja-Kid II (1987)

<img src="../docs/assets/references/upl_arcade_collection/ninja-kid-ii-historical-gameplay-reference-e3b7fb93.webp" alt="Ninja-Kid II historical gameplay reference" width="480">

Leap between ledges, use wall rebounds and tackle the monsters in every arena. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=ninjakd2).

*Reference imagery: Nintendo / HAMSTER; not a Pocket capture.*

### Mutant Night (1987)

<img src="../docs/assets/references/upl_arcade_collection/mutant-night-historical-gameplay-reference-a72f8eee.webp" alt="Mutant Night historical gameplay reference" width="480">

Guide the unusual one-eyed hero through surreal alien stages and use power-ups to overcome enemies. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=mnight).

*Reference imagery: Nintendo / HAMSTER; not a Pocket capture.*

### Ark Area (1988)

<img src="../docs/assets/references/upl_arcade_collection/ark-area-historical-gameplay-reference-df753e2c.webp" alt="Ark Area historical gameplay reference" width="480">

Survive waves of enemies across arena-like science-fiction battlefields. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=arkarea).

*Reference imagery: Nintendo / HAMSTER; not a Pocket capture.*

### Atomic Robo-Kid (1988)

<img src="../docs/assets/references/upl_arcade_collection/atomic-robo-kid-historical-gameplay-reference-b87ac232.webp" alt="Atomic Robo-Kid MAME arcade reference" width="480">

Fly through branching mechanical worlds, collect weapons and take on enormous bosses. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=robokid).

*Reference imagery: The King of Grabs; not a Pocket capture.*

### Omega Fighter (1989)

<img src="../docs/assets/references/upl_arcade_collection/omega-fighter-historical-gameplay-reference-f63cf204.webp" alt="Omega Fighter historical gameplay reference" width="480">

Risk point-blank attacks against giant enemy craft for higher scores. [MAME hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=omegaf).

*Reference imagery: PlayStation / HAMSTER; not a Pocket capture.*

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

<details><summary>View all 16 game/set screenshots</summary>

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/arkarea"><img src="../docs/assets/references/upl_arcade_collection/mame/arkarea.png" alt="Ark Area — original arcade gameplay screenshot" width="220"></a><br><b>Ark Area</b><br><a href="https://data.spludlow.co.uk/mame/machine/arkarea">MAME set: arkarea</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/robokid"><img src="../docs/assets/references/upl_arcade_collection/mame/robokid.png" alt="Atomic Robo-Kid — original arcade gameplay screenshot" width="220"></a><br><b>Atomic Robo-Kid</b><br><a href="https://data.spludlow.co.uk/mame/machine/robokid">MAME set: robokid</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/robokidj"><img src="../docs/assets/references/upl_arcade_collection/mame/robokidj.png" alt="Atomic Robo-Kid (Japan Type-2 Set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Atomic Robo-Kid (Japan Type-2 Set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/robokidj">MAME set: robokidj</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/robokidj2"><img src="../docs/assets/references/upl_arcade_collection/mame/robokidj2.png" alt="Atomic Robo-Kid (Japan Type-2 Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Atomic Robo-Kid (Japan Type-2 Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/robokidj2">MAME set: robokidj2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/robokidj3"><img src="../docs/assets/references/upl_arcade_collection/mame/robokidj3.png" alt="Atomic Robo-Kid (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Atomic Robo-Kid (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/robokidj3">MAME set: robokidj3</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/jt104"><img src="../docs/assets/references/upl_arcade_collection/mame/jt104.png" alt="JT 104 / NinjaKun Ashura no Shou — original arcade gameplay screenshot" width="220"></a><br><b>JT 104 / NinjaKun Ashura no Shou</b><br><a href="https://data.spludlow.co.uk/mame/machine/jt104">MAME set: jt104</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mnight"><img src="../docs/assets/references/upl_arcade_collection/mame/mnight.png" alt="Mutant Night — original arcade gameplay screenshot" width="220"></a><br><b>Mutant Night</b><br><a href="https://data.spludlow.co.uk/mame/machine/mnight">MAME set: mnight</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mnightj"><img src="../docs/assets/references/upl_arcade_collection/mame/mnightj.png" alt="Mutant Night (Japan) — original arcade gameplay screenshot" width="220"></a><br><b>Mutant Night (Japan)</b><br><a href="https://data.spludlow.co.uk/mame/machine/mnightj">MAME set: mnightj</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ninjakd2a"><img src="../docs/assets/references/upl_arcade_collection/mame/ninjakd2a.png" alt="Ninja-Kid II (Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Ninja-Kid II (Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ninjakd2a">MAME set: ninjakd2a</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ninjakd2b"><img src="../docs/assets/references/upl_arcade_collection/mame/ninjakd2b.png" alt="Ninja-Kid II (Set 3) — original arcade gameplay screenshot" width="220"></a><br><b>Ninja-Kid II (Set 3)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ninjakd2b">MAME set: ninjakd2b</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ninjakd2"><img src="../docs/assets/references/upl_arcade_collection/mame/ninjakd2.png" alt="Ninja-Kid II / NinjaKun Ashura no Shou (set 1) — original arcade gameplay screenshot" width="220"></a><br><b>Ninja-Kid II / NinjaKun Ashura no Shou (set 1)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ninjakd2">MAME set: ninjakd2</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/ninjakd2c"><img src="../docs/assets/references/upl_arcade_collection/mame/ninjakd2c.png" alt="Ninja-Kid II / NinjaKun Ashura no Shou (set 4) — original arcade gameplay screenshot" width="220"></a><br><b>Ninja-Kid II / NinjaKun Ashura no Shou (set 4)</b><br><a href="https://data.spludlow.co.uk/mame/machine/ninjakd2c">MAME set: ninjakd2c</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/omegaf"><img src="../docs/assets/references/upl_arcade_collection/mame/omegaf.png" alt="Omega Fighter — original arcade gameplay screenshot" width="220"></a><br><b>Omega Fighter</b><br><a href="https://data.spludlow.co.uk/mame/machine/omegaf">MAME set: omegaf</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/omegafa"><img src="../docs/assets/references/upl_arcade_collection/mame/omegafa.png" alt="Omega Fighter (Set 2) — original arcade gameplay screenshot" width="220"></a><br><b>Omega Fighter (Set 2)</b><br><a href="https://data.spludlow.co.uk/mame/machine/omegafa">MAME set: omegafa</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/omegafs"><img src="../docs/assets/references/upl_arcade_collection/mame/omegafs.png" alt="Omega Fighter Special — original arcade gameplay screenshot" width="220"></a><br><b>Omega Fighter Special</b><br><a href="https://data.spludlow.co.uk/mame/machine/omegafs">MAME set: omegafs</a></td></tr>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/rdaction"><img src="../docs/assets/references/upl_arcade_collection/mame/rdaction.png" alt="Rad Action / NinjaKun Ashura no Shou — original arcade gameplay screenshot" width="220"></a><br><b>Rad Action / NinjaKun Ashura no Shou</b><br><a href="https://data.spludlow.co.uk/mame/machine/rdaction">MAME set: rdaction</a></td></tr>
</table>

</details>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

<details><summary>View MAME data for all 16 supported sets</summary>

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/arkarea">arkarea</a></td><td>Ark Area</td><td>1988</td><td>UPL</td><td>2</td><td>256×192, rotate 0°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; Zilog Z80 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/robokidj3">robokidj3</a></td><td>Atomic Robo-kid (Japan)</td><td>1988</td><td>UPL</td><td>2</td><td>256×192, rotate 0°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; Zilog Z80 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/robokidj">robokidj</a></td><td>Atomic Robo-kid (Japan, Type-2, set 1)</td><td>1988</td><td>UPL</td><td>2</td><td>256×192, rotate 0°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; Zilog Z80 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/robokidj2">robokidj2</a></td><td>Atomic Robo-kid (Japan, Type-2, set 2)</td><td>1988</td><td>UPL</td><td>2</td><td>256×192, rotate 0°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; Zilog Z80 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/robokid">robokid</a></td><td>Atomic Robo-kid (World, Type-2)</td><td>1988</td><td>UPL</td><td>2</td><td>256×192, rotate 0°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; Zilog Z80 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/jt104">jt104</a></td><td>JT 104 / NinjaKun Ashura no Shou</td><td>1987</td><td>UPL (United Amusements license)</td><td>2</td><td>256×192, rotate 0°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; MC-8123 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz; Samples</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mnight">mnight</a></td><td>Mutant Night</td><td>1987</td><td>UPL</td><td>2</td><td>256×192, rotate 0°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; Zilog Z80 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mnightj">mnightj</a></td><td>Mutant Night (Japan)</td><td>1987</td><td>UPL (Kawakus license)</td><td>2</td><td>256×192, rotate 0°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; Zilog Z80 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ninjakd2">ninjakd2</a></td><td>Ninja-Kid II / NinjaKun Ashura no Shou (set 1)</td><td>1987</td><td>UPL</td><td>2</td><td>256×192, rotate 0°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; MC-8123 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz; Samples</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ninjakd2a">ninjakd2a</a></td><td>Ninja-Kid II / NinjaKun Ashura no Shou (set 2, bootleg?)</td><td>1987</td><td>UPL</td><td>2</td><td>256×192, rotate 0°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; Zilog Z80 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz; Samples</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ninjakd2b">ninjakd2b</a></td><td>Ninja-Kid II / NinjaKun Ashura no Shou (set 3, bootleg?)</td><td>1987</td><td>UPL</td><td>2</td><td>256×192, rotate 0°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; Zilog Z80 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz; Samples</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/ninjakd2c">ninjakd2c</a></td><td>Ninja-Kid II / NinjaKun Ashura no Shou (set 4)</td><td>1987</td><td>UPL</td><td>2</td><td>256×192, rotate 0°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; MC-8123 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz; Samples</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/omegaf">omegaf</a></td><td>Omega Fighter (set 1)</td><td>1989</td><td>UPL</td><td>2</td><td>256×192, rotate 270°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; Zilog Z80 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/omegafa">omegafa</a></td><td>Omega Fighter (set 2)</td><td>1989</td><td>UPL</td><td>2</td><td>256×192, rotate 270°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; Zilog Z80 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/omegafs">omegafs</a></td><td>Omega Fighter Special</td><td>1989</td><td>UPL</td><td>2</td><td>256×192, rotate 270°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; Zilog Z80 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/rdaction">rdaction</a></td><td>Rad Action / NinjaKun Ashura no Shou</td><td>1987</td><td>UPL (World Games license)</td><td>2</td><td>256×192, rotate 0°, 59.61 Hz</td><td>Zilog Z80 @ 6.00 MHz; MC-8123 @ 5.00 MHz</td><td>YM2203 OPN @ 1.50 MHz; Samples</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

</details>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [UPL_Arcade_Collection_Pocket.zip](UPL_Arcade_Collection_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Action 1 | Action 1 |
| B | Action 2 | Action 2 |
| R | Start 2P | Start 2P |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.UPLArcade/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="guide-history"></a>

## Did you know?

- The MAME reference covers **16 ROM-set entries** grouped into **five named game families** in the core's supported-game list.
- The MAME year fields run from **1987** (JT 104 / NinjaKun Ashura no Shou) to **1989** (Omega Fighter Special). These fields can include bootleg, hack or prototype records and are not necessarily a release chronology.
- The most frequent manufacturer field is **UPL** (13/16 entries).
- The most common listed CPU is **Zilog Z80** (16/16 entries); audio hardware is recorded per set in the table below.

*Source: the linked MAME machine records in the [set-by-set metadata audit](../docs/MAME_METADATA_AUDIT.tsv).*


<a name="guide-tips"></a>

## Playing tips

- Pocket button reference: A = Action 1; B = Action 2; R = Start 2P; Start = Start; Select = Coin. The full shipped mapping, including other controllers, is in the table above.
- Check the matching MAME row for the selected game before playing: original joystick types and button counts vary between sets.
- For multiplayer titles, check the Controller 2 and later columns in the Pocket mapping table; not every game uses every controller slot.

*Pocket assignments are taken from the input.json inside the shipped ZIP; original cabinet controls come from the linked MAME records.*


<a name="guide-buttons"></a>

## Play controls

| Pocket control | Function |
| --- | --- |
| D-pad | Move |
| A | Action 1 (game-specific) |
| B | Action 2 (game-specific) |
| Select | Coin |
| Start | Player 1 start |
| R | Player 2 start / bypass the Atomic Robo-Kid setup screen |

Omega Fighter uses vertical orientation; other families use horizontal. Dock and full alternate-player behavior have not been separately qualified.

<a name="guide-install"></a>

## Pocket setup

1. Download [the ROM-free ZIP](UPL_Arcade_Collection_Pocket.zip). Extract and merge the Cores, Assets and Platforms folders into the SD root.
2. Run [BAZSET UPL ROM Builder](BAZSET_UPL_ROM_Builder.exe) on Windows. Select the folder containing your own MAME 0.289 ZIPs (merged or split, with the parent ZIP available when needed).
3. Select the output folder `Assets/uplarcade/bazset.UPLArcade/roms/` on your SD card, then click **Build all available games**. Each prepared file is 2,260,996 bytes. The builder verifies CRC and SHA-1 before packing.
4. Insert the SD card, open openFPGA > Arcade Multi > UPL Arcade Collection, and select the desired set.

No game ROMs are included. See the [illustrated ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md).

<a name="guide-source"></a>

## Release and development

- P010: owner confirmed the private build works on Pocket on December 13, 2026.
- All 16 sets passed ROM loading and board simulation; 53/53 qualification checks passed, including repeated game switching and 42 graphics cases.
- Atomic Robo-Kid CPU memory wait opportunities decreased from 23.45% to 2.94% in the measured 1,350-frame replay (87.5% fewer waits), with zero missed sprite deadlines in the final run. Arcade CPU clock rates are unchanged; this is not an overclock or a promise of zero original-board slowdown.
- Quartus fit: 15,757/18,480 ALMs, 303/308 RAM blocks; all reported timing checks passed, minimum slack +0.086 ns.
- [Known issues and testing limits](KNOWN_ISSUES.md) | [Source and build instructions](source/README.md) | [Credits and licenses](CREDITS.txt).

## Arcade board

The games share a related UPL hardware family with framebuffer-based video. Atomic Robo-Kid and Omega Fighter extend the original platform with more elaborate scrolling and shooter gameplay. The collection uses the friendlier family name rather than the engineering label “UPL Framebuffer.”

[Atomic Robo-Kid historical flyer](https://flyers.arcade-museum.com/videogames/show/5085) · [MAME UPL hardware reference](https://github.com/mamedev/mame/blob/master/src/mame/upl/ninjakd2.cpp)

Marquee artwork supplied and approved by BAZSET, featuring Atomic Robo-Kid.

Artwork and game images belong to their respective rights holders; reference screenshots are not BAZSET Pocket captures.

## Credits and licenses

Project-specific attribution, upstream references and licensing notes are in [CREDITS.txt](CREDITS.txt). The retained source tree and upstream notices are available in [source/](source/). Preserve the original license notices when using or redistributing the code.

## Follow BAZSET

- [Patreon](https://www.patreon.com/c/bazset) ? interaction, Quips and upcoming previews.
- [Slop Goblins Discord](https://discord.gg/epjZXhukK) ? community chat.
- [X](https://x.com/bazset_).

**Happy Gaming!**
