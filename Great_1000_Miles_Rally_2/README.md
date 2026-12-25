<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#great_1000_miles_rally_2"><img src="../docs/assets/readme/gtmr2.jpg" alt="Great 1000 Miles Rally 2 arcade marquee" width="800"></a>

# Great 1000 Miles Rally 2

**KANEKO / 1995 / ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-B01%20(1.0.1)-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Release](https://img.shields.io/badge/STATUS-Hardware%20tested-2ea44f?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_Core_B01-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Great_1000_Miles_Rally_2/Great1000MilesRally2_Pocket.zip) [![ROM Builder](https://img.shields.io/badge/ROM_BUILDER-Windows_EXE-f5bc2b?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Great_1000_Miles_Rally_2/BAZSET_Rally2_ROM_Builder.exe) [![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[Follow BAZSET](https://www.patreon.com/c/bazset) / [X / Twitter](https://x.com/bazset_) / [FPGA Source](source/) / [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#great_1000_miles_rally_2) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.1 (B01/P001) · Horizontal**

Owner-tested; Dock/multiplayer not independently verified.

**One-credit challenge**

Pick one tricky corner. Brake early on your first run and a little later on your second. Compare how straight the car is when you accelerate out.

## Welcome to Great 1000 Miles Rally 2!

Race classic sports cars along winding, timed courses in Kaneko's 1995 overhead arcade racer. Also known as Mille Miglia 2, the sequel challenges players to complete each stage against the clock.

| Pocket guide | Racing · 1.0.1 (B01/P001) |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Owner-tested. Dock/multiplayer not independently verified |
| ROM input | `gtmr2.zip` (gtmr2a merged) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gtmr2a"><img src="../docs/assets/references/great_1000_miles_rally_2/mame/gtmr2a.png" alt="Great 1000 Miles Rally 2 — original arcade gameplay screenshot" width="220"></a><br><b>Great 1000 Miles Rally 2</b><br><a href="https://data.spludlow.co.uk/mame/machine/gtmr2a">MAME set: gtmr2a</a></td><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gtmr2u"><img src="../docs/assets/references/great_1000_miles_rally_2/mame/gtmr2u.png" alt="Great 1000 Miles Rally 2 (USA) — original arcade gameplay screenshot" width="220"></a><br><b>Great 1000 Miles Rally 2 (USA)</b><br><a href="https://data.spludlow.co.uk/mame/machine/gtmr2u">MAME set: gtmr2u</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gtmr2u">gtmr2u</a></td><td>Great 1000 Miles Rally 2 USA (95/07/11)</td><td>1995</td><td>Kaneko</td><td>2</td><td>320×240, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 16.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 8-way, 8 button(s); dial; paddle; joy 8-way, 2 button(s)</td></tr>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gtmr2a">gtmr2a</a></td><td>Mille Miglia 2: Great 1000 Miles Rally (95/04/04)</td><td>1995</td><td>Kaneko</td><td>2</td><td>320×240, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 16.00 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 8-way, 8 button(s); dial; paddle; joy 8-way, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Great1000MilesRally2_Pocket.zip](Great1000MilesRally2_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| Y | Brake | Brake |
| B | Accelerate | Accelerate |
| L | Pause | Pause |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.Rally2/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Screenshots & arcade artwork

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/references/great_1000_miles_rally_2/great-1000-miles-rally-2-original-arcade-flyer-8feaf691.webp" alt="Great 1000 Miles Rally 2 original arcade flyer" width="420">
</p>

</details>

<table>
<tr><td align="center" width="50%"><img src="../docs/assets/references/great_1000_miles_rally_2/original-arcade-title-screen-42b13f0a.webp" alt="Original arcade title screen" width="320"><br><b>Original arcade title screen</b></td><td align="center" width="50%"><img src="../docs/assets/references/great_1000_miles_rally_2/original-arcade-gameplay-4eed7c9e.webp" alt="Original arcade gameplay" width="320"><br><b>Original arcade gameplay</b></td></tr>
</table>

*Historical reference images, not captures of the Pocket core. Flyer, screenshots and title artwork: [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/31640-mille-miglia-2-great-1000-miles-rally). Game imagery belongs to its respective rights holders.*

<a name="guide-history"></a>

## Did you know?

- Kaneko released the game in 1995 as a sequel to its original Great 1000 Miles Rally.
- The arcade game lets players choose from ten cars.
- Original cabinets supported joystick/buttons or steering wheel/pedal configurations.

[Arcade history](https://gamesdb.launchbox-app.com/games/details/31640-mille-miglia-2-great-1000-miles-rally)

<a name="play-tips"></a>

<a name="guide-tips"></a>

## Playing tips

Watch the corner indicators, brake early for tight bends, and accelerate on the exits to make the timer.

<a name="arcade-board"></a>

<a name="guide-board"></a>

## Inside the arcade hardware

- Motorola 68000 main CPU; dual OKI MSM6295 sample playback; Kaneko Toybox interface.
- Original display: 320 x 240 horizontal (4:3).
- [MAME Kaneko driver](https://github.com/mamedev/mame/blob/mame0289/src/mame/kaneko/kaneko16.cpp)

## Game information

| Item | Details |
|---|---|
| Developer / publisher | Kaneko |
| Year | 1995 |
| Genre | Racing |
| Pocket core | B01 / 1.0.1 (P001) |
| Status | Released / owner hardware-tested |
| Supported set | Mille Miglia 2 (gtmr2a) |
| Dock / multiplayer | Not independently verified |

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## Pocket controls

| Pocket control | Arcade action |
|---|---|
| D-pad | Steer |
| B | Accelerate |
| Y | Brake |
| Start | Start |
| Select | Coin |
| L | Pause |

<img src="../docs/assets/controls-great_1000_miles_rally_2.svg" alt="Pocket Rally 2 control guide" width="600">

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## ROM Builder & installation

[Download the ROM-free Pocket ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Great_1000_Miles_Rally_2/Great1000MilesRally2_Pocket.zip). The native standalone Windows GUI EXE is included. [Download standalone ROM Builder](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Great_1000_Miles_Rally_2/BAZSET_Rally2_ROM_Builder.exe). Extract the SD folders, run the builder with your own MAME 0.289 merged gtmr2.zip, then select the SD root. It verifies the input and creates Assets/gtmr2/common/Great 1000 Miles Rally 2.rom (43,122,688 bytes). No game ROMs are supplied.

See [START_HERE](START_HERE.txt) and the [ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md).

<a name="guide-source"></a>

## Developer information, build & credits

Owner confirmed P001 worked perfectly on Pocket. B01 keeps the exact FPGA image and updates only public packaging. Fitter: 12,056 ALMs / 252 M10Ks; minimum reported timing slack +0.087 ns, 132 analyzed rows, zero physical memory audit failures. See [build instructions](BUILD.md), [source hashes](SOURCE_SHA256.json), [timing receipt](TIMING_QUALIFICATION.json) and [validation](RELEASE_VALIDATION.json). [Notices](NOTICE.txt), [license](LICENSE), [MAME BSD notice](MAME-BSD-3-Clause.txt). Thanks to the original Kaneko core contributors, FX68K, JT6295, MAME and Analogue.

[Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

[Patreon](https://www.patreon.com/bazset) / [X](https://x.com/bazset_)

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

Compatibility update 1.0.1: Great 1000 Miles Rally 2 (USA). Existing FPGA bitstream unchanged. New ROMs are produced by the included Windows builder from your own MAME archives. No game ROMs included. The builder now uses readable game-title filenames; rebuild existing ROMs if desired.
