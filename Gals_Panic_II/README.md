<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#gals_panic_ii"><img src="../docs/assets/readme/galpani2.jpg" alt="Gals Panic II arcade marquee" width="800"></a>

# Gals Panic II

**KANEKO • 1993 • ANALOGUE POCKET**

![Core](https://img.shields.io/badge/CORE-P029-8b5cf6?style=for-the-badge) ![Platform](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![Status](https://img.shields.io/badge/STATUS-IN%20DEVELOPMENT-d97706?style=for-the-badge)

**Experimental preview · P029 · Adult themes**

**Pocket Library:** [Submission #2306](https://github.com/openfpga-library/analogue-pocket/issues/2306). Public experimental download is available; the Library accepted the submission and merged the source-list update. Listed in the [Pocket Library as bazset.gp2test](https://github.com/openfpga-library/analogue-pocket/blob/main/_data/cores/bazset.gp2test.yml).

P029 can crash and has known percentage and background issues. [Read the known issues](#preview-issues) before downloading.

[![Download](https://img.shields.io/badge/DOWNLOAD-Experimental_Pocket_ZIP-d97706?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Gals_Panic_II/GalsPanicII_Pocket.zip) [![How to install](https://img.shields.io/badge/START_HERE-ROM_Builder_Tutorial-f5bc2b?style=for-the-badge)](../docs/ROM_BUILDER_GUIDE.md)

[FPGA source](source/) • [Build instructions](BUILD.md) • [All BAZSET cores](../)

[Known issues](#preview-issues) &nbsp; · &nbsp; [Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#gals_panic_ii) · [Compatibility](../docs/COMPATIBILITY.md)

**In development · P029 (0.29.0-experimental) · Vertical**

Not fully qualified.

**What to watch for**

Compare several small cuts with one long crossing. Count how long your line is exposed instead of relying on the preview’s percentage counter.

## Welcome to Gals Panic II

Kaneko's territory-capture arcade puzzle game challenges players to draw lines and claim areas of the playfield while avoiding enemies. This BAZSET Pocket port is in active development. P029 remains available as an experimental preview. The original game contains adult-themed content; the historical images below are external references, not Pocket captures. Game ROMs are not included.

<a name="preview-issues"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/galpani2"><img src="../docs/assets/references/gals_panic_ii/mame/galpani2.png" alt="Gals Panic II (Asia) — original arcade gameplay screenshot" width="220"></a><br><b>Gals Panic II (Asia)</b><br><a href="https://data.spludlow.co.uk/mame/machine/galpani2">MAME set: galpani2</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/galpani2">galpani2</a></td><td>Gals Panic II (Asia)</td><td>1993</td><td>Kaneko</td><td>2</td><td>320×240, rotate 90°, 60.00 Hz</td><td>Motorola MC68000 @ 13.50 MHz</td><td>OKI MSM6295 ADPCM @ 2.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [GalsPanicII_Pocket.zip](GalsPanicII_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Button 1 | Button 1 |
| B | Button 2 | Button 2 |
| X | Button 3 | Button 3 |
| L | Pause | Pause |
| R | Service | Service |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.gp2test/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## Known issues — please read before downloading

- **Completion percentage:** The displayed percentage of completed playfield can sometimes be incorrect.
- **Backgrounds:** Some backgrounds intermittently fail to load or display correctly.
- **Timing:** P029 did not close strict all-corner FPGA timing (worst setup slack -0.764 ns). Runtime instability or crashes are possible.
- **Qualification:** The owner reports playable hardware with the above issues; the original P029 build receipt does not establish a separately recorded P029 hardware pass. Individual variants, Dock and diagnostic save export are not fully qualified.

The core is **in development**. P029 is an experimental preview, not a finished, fully accurate core. Back up your SD card before testing. [Report reproducible bugs](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml).

| Pocket guide | Territory puzzle · P029 |
| :--- | :--- |
| Original display | Vertical |
| Multiplayer | Not fully qualified |
| ROM input | Parent / regional MAME archives |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

## 📸 Screenshots and original arcade artwork

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/gals-panic-ii-flyer.webp" alt="Original 1993 Kaneko Gals Panic II arcade flyer" width="420">
</p>

</details>

<table>
<tr>
<td align="center" width="50%">
<img src="../docs/assets/references/gals_panic_ii/gals-panic-ii-original-arcade-title-screen-c9e84151.webp" alt="Gals Panic II original arcade title screen" width="300"><br>
<b>Original arcade title screen</b>
</td>
<td align="center" width="50%">
<img src="../docs/assets/references/gals_panic_ii/gals-panic-ii-original-kaneko-arcade-cabinet-d05e53a6.webp" alt="Gals Panic II original Kaneko arcade cabinet" width="250"><br>
<b>Original arcade cabinet</b>
</td>
</tr>
</table>

<img src="../docs/assets/references/gals_panic_ii/original-gals-panic-ii-game-logo-0349b14a.webp" alt="Original Gals Panic II game logo" width="440">

*Historical reference images, not Pocket captures. Original 1993 flyer: [The Arcade Flyer Archive](https://flyers.arcade-museum.com/videogames/show/5534); title-screen screenshot: [Museum of the Game](https://www.arcade-museum.com/Videogame/gals-panic-ii); cabinet and game logo: [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/36340-gals-panic-ii). Game imagery © Kaneko.*

<a name="guide-history"></a>

## 💡 Did you know?

- **A sequel with more variety:** The 1993 follow-up expanded the 1990 original with new enemies and improved graphics.
- **A dual-CPU arcade board:** Kaneko used two Motorola 68000 CPUs running at 13.5 MHz, alongside two OKI MSM6295 audio devices.
- **Made for vertical cabinets:** Its original raster display is rotated 90 degrees, running at 60 Hz.
- **Different editions:** Kaneko also produced regional versions, a Quiz Version and a 1994 Special Edition. The Pocket ROM Builder supports Asia, English, Special Edition and Quiz output, with variant hardware qualification still incomplete.

*History and hardware references: [Museum of the Game](https://www.arcade-museum.com/Videogame/gals-panic-ii), [MAME machine data](https://www.arcade-museum.com/tech-center/machine/galpani2), [MAME regional-set catalogue](https://adb.arcadeitalia.net/lista_mame.php?arcade_only=0&current_version=0&game_sourcefile=galpani2.cpp), and [original flyer](https://flyers.arcade-museum.com/videogames/show/5534).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Move along the existing boundary to stay out of danger. When you see an opening, draw a line and reconnect to the claimed area before enemies intercept you. Claim smaller sections first when the playfield becomes crowded.


<a name="arcade-board"></a>

<a name="guide-board"></a>

## Arcade hardware and game information

| Item | Details |
| --- | --- |
| Developer | Kaneko |
| Year | 1993 |
| Genre | Territory-capture puzzle |
| CPU | Dual Motorola 68000 (13.5 MHz each) + MCU |
| Audio | Dual OKIM6295 |
| Original display | 320 × 240 native raster, 90° vertical, 60 Hz |
| Original cabinet | JAMMA; 8-way joystick; up to 2 simultaneous players |
| Pocket port | BAZSET |
| Core | P029 (0.29.0-experimental) |
| Status | In development - P029 experimental preview with known issues |
| Core folder | bazset.gp2test |
| Asset folder | Assets/gp2_bazset/common/ |

Source for original hardware: [MAME's Gals Panic II driver by Luca Elia](https://github.com/mamedev/mame/blob/master/src/mame/kaneko/galpani2.cpp). Original arcade details do not imply Pocket qualification. Pocket multiplayer and variant support are not fully qualified.

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## Pocket controls

The archived P029 configuration maps these buttons (in-game semantics can vary by version):

| Pocket control | Mapping |
| --- | --- |
| D-pad | Movement |
| A | Button 1 |
| B | Button 2 |
| X | Button 3 |
| L | Pause |
| R | Service |
| Start | Start |
| Select | Coin |

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## Installation and ROM Builder

1. Download the [experimental Pocket ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Gals_Panic_II/GalsPanicII_Pocket.zip).
2. Extract the **Cores**, **Platforms** and **Assets** folders to the root of your Pocket SD card.
3. Run the included Windows ROM Builder with your own lawful MAME archives. Choose the regional sets you possess and a normal output folder. **Leave direct SD installation unchecked:** the automated install mode predates P029.
4. Copy the generated .rom files to Assets/gp2_bazset/common/ on the SD card.
5. Launch the Gals Panic II (Test) core and select the desired ROM file.

The builder supports Asia, English, Special Edition and Quiz output. Support in the builder does not establish each game variant has passed real-hardware validation.

**No copyrighted game ROM files are supplied.** A separate [ROM Builder ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Gals_Panic_II/GalsPanicII_ROM_Builder.zip) and [builder source](tools/rom_builder/) are also available.

<a name="guide-source"></a>

## Developer information

- FPGA target: Cyclone V 5CEBA4F23C8; Quartus Prime Lite 17.0.
- [P029 FPGA sources](source/) and [build steps](BUILD.md).
- [Source hashes](SOURCE_SHA256.json), [local dependency hashes](LOCAL_DEPENDENCIES_SHA256.json), [release verification](RELEASE_VERIFICATION.json).
- The Pocket bitstream is byte-identical to the original P029 experimental test. Metadata was corrected for Library packaging. Legacy initialization files from other games are intentionally excluded pending provenance review; the public tree is not a standalone reproducible rebuild.
- The MAME-derived image-index address lookup is not game background artwork. See [notices](NOTICE.txt) and [upstream MAME driver](https://github.com/mamedev/mame/blob/master/src/mame/kaneko/galpani2.cpp). Original source license headers remain in place.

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
