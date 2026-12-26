<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#diamond_run"><img src="../docs/assets/references/diamond_run/diamond-run-original-arcade-marquee-374f9de4.webp" alt="Diamond Run original arcade marquee" width="800"></a>

# Diamond Run

**KH VIDEO • 1989 • ANALOGUE POCKET**

![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge)

**Released • 1.0.0 (P001) • Owner-tested on Analogue Pocket.**

[Download the ROM-free core ZIP](Diamond_Run_Pocket.zip) • [Windows ROM Builder](BAZSET_DiamondRun_ROM_Builder.exe)

[All BAZSET Cores](../) · [Follow BAZSET](https://www.patreon.com/c/bazset)

[Controls](#play-controls) &nbsp; · &nbsp; [Availability](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#diamond_run) · [Compatibility](../docs/COMPATIBILITY.md)

**Released • 1.0.0 (P001) • Horizontal original display**

Owner tested the production build and reported it works perfectly.

**What to watch for**

Plan one safe tunnel toward a cluster of gems. Watch the rocks above it before digging underneath — can you turn the next falling boulder into an advantage?

## 🕹️ Welcome to Diamond Run!

Head underground in KH Video's 1989 arcade maze puzzler. Guide your miner through twisting caves, pick up diamonds, dodge creatures and think ahead before disturbing the rocks. Collect enough gems to unlock the exit and advance to the next cavern.

My existing BAZSET MiSTer Diamond Run FPGA core is now available on Analogue Pocket. The aim is to preserve the original arcade gameplay, graphics and dual-chip sound while adapting its memory and controls to openFPGA.

| Pocket guide | Maze / digging puzzle · Released |
| :--- | :--- |
| Original display | Horizontal, 256 × 224 |
| Original players | Solo; alternate play in original arcade |
| ROM input | `diamrun.zip` |
| Pocket status | Released, owner-tested |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What's new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/diamrun"><img src="../docs/assets/references/diamond_run/mame/diamrun.png" alt="Diamond Run — original arcade gameplay screenshot" width="220"></a><br><b>Diamond Run</b><br><a href="https://data.spludlow.co.uk/mame/machine/diamrun">MAME set: diamrun</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/diamrun">diamrun</a></td><td>Diamond Run</td><td>1989</td><td>KH Video</td><td>1</td><td>256×224, rotate 0°, 59.64 Hz</td><td>Motorola MC6809 @ 6.00 MHz; Zilog Z80 @ 3.00 MHz</td><td>YM2203 OPN @ 1.50 MHz</td><td>joy 4-way, 1 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

The shipped input.json declares no custom button mappings for this core. No Pocket button actions are inferred here.

*Packaged definition: Cores/bazset.DiamondRun/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Original arcade artwork & screenshots

<details>
<summary>View the arcade advertisement</summary>
<p align="center"><img src="../docs/assets/references/diamond_run/diamond-run-historical-advertisement-flyer-001c58dd.webp" alt="Diamond Run historical advertisement flyer" width="390"></p>
</details>

<table>
<tr><td align="center" width="50%"><img src="../docs/assets/references/diamond_run/diamond-run-arcade-title-screen-6a4f7a67.webp" alt="Diamond Run arcade title screen" width="320"><br><b>Arcade title screen</b></td><td align="center" width="50%"><img src="../docs/assets/references/diamond_run/diamond-run-arcade-gameplay-1f92fc44.webp" alt="Diamond Run arcade gameplay" width="320"><br><b>Arcade gameplay reference</b></td></tr>
<tr><td align="center" width="50%"><img src="../docs/assets/references/diamond_run/diamond-run-historical-advertisement-flyer-001c58dd.webp" alt="Diamond Run historical advertisement flyer" width="300"><br><b>Arcade advertisement</b></td><td align="center" width="50%"><img src="../docs/assets/references/diamond_run/diamond-run-original-arcade-marquee-374f9de4.webp" alt="Diamond Run original arcade marquee" width="320"><br><b>Arcade marquee</b></td></tr>
</table>

*Historical arcade references from the [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/35903-diamond-run), not BAZSET Pocket captures. Game imagery belongs to its respective rights holders.*

<a name="guide-history"></a>

## 💡 Did you know?

- KH Video published Diamond Run in 1989; it takes inspiration from the classic Boulder Dash style of digging and gravity puzzles.
- The exit unlocks after collecting the required number of gems, so reaching every corner is not always necessary.
- The board's sound is produced using two Yamaha YM2203 chips.
- MAME documents Diamond Run in its Ghosts'n Goblins-family driver, `capcom/gng.cpp`.

*Historical and hardware references: [Arcade History](https://www.arcade-history.com/game/635) · [Arcade Italia MAME database](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=diamrun) · [ArcadeRTFM](https://arcadertfm.com/m/diamrun).*

<a name="play-tips"></a>
<a name="guide-tips"></a>

## 🏆 Playing tips

- Look above your miner before moving into a new tunnel. Digging beneath a rock can cause it to drop.
- Use gravity to your advantage against enemies, but leave a safe escape route.
- Keep track of your remaining gems and energy rather than taking every detour.
- Approach explosive obstacles carefully: the blast can damage the player too.

<a name="arcade-board"></a>
<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

| Component | Original arcade hardware |
| --- | --- |
| Publisher / year | KH Video / 1989 |
| Main processor | Motorola MC6809 |
| Sound processor | Zilog Z80 |
| Audio | Two Yamaha YM2203 chips; mono |
| Native visible raster | 256 × 224, horizontal |
| Refresh | Approximately 59.64 Hz |
| Controls | Four-way joystick and one action button |
| MAME set | `diamrun` |

<a name="play-controls"></a>
<a name="guide-buttons"></a>

## 🎮 Pocket controls

Default Pocket controls:

| Pocket input | Action |
| --- | --- |
| D-pad | Move in four directions |
| A | Action |
| Select | Coin |
| Start | Start game |

Dock controllers, alternate-player operation and other configuration options are not independently verified.

## Release notes — 1.0.0 (P001), December 13, 2026

- First public release; the owner reported the production build works perfectly on Pocket.
- 824 native simulation frames, including accepted player inputs and active audio.
- All 120 internal timing checks passed; minimum slack +0.118 ns.
- No known gameplay issue reported in the owner test. Dock, alternate-player operation and exhaustive parity not independently verified. [Known issues](KNOWN_ISSUES.md) • [Release receipt](RELEASE_RECEIPT.json).

<a name="pocket-setup"></a>
<a name="guide-install"></a>

## 📥 ROM Builder & installation

1. Download [Diamond Run Pocket 1.0.0](Diamond_Run_Pocket.zip) and extract to the root of your Pocket SD card.
2. Run the included **DiamondRun_ROM_Builder.exe** (also available [separately](BAZSET_DiamondRun_ROM_Builder.exe)).
3. Choose your own lawful, exact MAME **diamrun.zip**. Save the generated 409,600-byte ROM as **Assets/diamrun/common/diamrun.rom**.
4. Insert the SD card. In openFPGA select Diamond Run, then its instance.

No game ROMs are included. See the [illustrated ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md). Python source and instructions are in [tools](tools/).

<a name="guide-source"></a>

## Developer information, credits & references

- Original arcade title: KH Video (1989).
- Existing MiSTer FPGA work and Pocket adaptation: BAZSET.
- JTFRAME, JT12/JT49 and associated upstream contributors; MC6809 by Greg Miller under his standard BSD option. [License notices](Licenses/).
- [Arcade history](https://www.arcade-history.com/game/635) · [Hardware reference](https://adb.arcadeitalia.net/dettaglio_mame.php?game_name=diamrun) · [Historical image gallery](https://gamesdb.launchbox-app.com/games/images/35903-diamond-run).

[Exact production HDL source and build instructions](source/) • [Package](Diamond_Run_Pocket.zip) • [Pocket marquee](../docs/assets/marquees/diamrun.png). No proprietary ROM assets are included.

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
