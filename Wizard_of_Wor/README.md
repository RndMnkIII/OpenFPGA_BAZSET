<a name="cabinet"></a>
<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong>OpenFPGA COLLECTION</strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#wizard_of_wor"><img src="../docs/assets/readme/wizardofwor.webp" width="800" alt="Wizard of Wor original Midway marquee"></a>

# Wizard of Wor

**MIDWAY / DAVE NUTTING ASSOCIATES · 1980 · ANALOGUE POCKET**

![STATUS](https://img.shields.io/badge/STATUS-RELEASED-22863a?style=for-the-badge) [![Download](https://img.shields.io/badge/DOWNLOAD-Pocket_1.0.0-238636?style=for-the-badge&logo=github)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Wizard_of_Wor/WizardOfWor_Pocket.zip) [![ROM Builder](https://img.shields.io/badge/ROM_BUILDER-Windows-f5bc2b?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Wizard_of_Wor/BAZSET_Wizard_of_Wor_ROM_Builder.exe)

[Download ROM-free ZIP](WizardOfWor_Pocket.zip) | [Windows ROM Builder](BAZSET_Wizard_of_Wor_ROM_Builder.exe) | [All BAZSET cores](../)

[Controls](#play-controls) · [Setup](#pocket-setup) · [Hardware](#arcade-board) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#wizard_of_wor)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome to Wizard of Wor!

Enter a deadly dungeon, watch the radar, and battle creatures in the maze. The original arcade supports cooperative or competitive two-player action. This standalone Pocket core uses the Astrocade hardware family that also powered Gorf, with Wizard of Wor-specific controls.

**Released 1.0.0 (P017) · Horizontal · Owner-tested on Pocket.** The new input matrix prevents Player 1 Start from triggering tilt/reset; the owner confirmed the resulting build works. Dock and multiplayer have not been independently qualified. SC-01 speech support requires your own original chip ROM; speech accuracy was not separately verified in this play test.

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/wow"><img src="../docs/assets/references/wizard_of_wor/mame/wow.png" alt="Wizard of Wor — original arcade gameplay screenshot" width="220"></a><br><b>Wizard of Wor</b><br><a href="https://data.spludlow.co.uk/mame/machine/wow">MAME set: wow</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/wow">wow</a></td><td>Wizard of Wor</td><td>1980</td><td>Dave Nutting Associates / Midway</td><td>2</td><td>352×240, rotate 0°, 60.05 Hz</td><td>Zilog Z80 @ 1.79 MHz</td><td>Astrocade Custom I/O @ 1.79 MHz; Votrax SC-01 @ 756.0 kHz; RC Filter</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [WizardOfWor_Pocket.zip](WizardOfWor_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Fire | Fire |
| B | Button 2 | Button 2 |
| Start | Player 1 Start | Player 2 Start |
| Select | Coin | Coin |
| L | Player 2 Start | — |

*Packaged definition: Cores/bazset.Wizard of Wor/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="guide-history"></a>

## Did you know?

- MAME lists the machine as **Wizard of Wor** (1980), manufacturer field **Dave Nutting Associates / Midway**.
- The original MAME record lists **2** player(s), with display **352×240, rotate 0°, 60.05 Hz** and controls **joy 8-way, 2 button(s)**.
- The recorded hardware includes CPU **Zilog Z80 @ 1.79 MHz** and audio **Astrocade Custom I/O @ 1.79 MHz; Votrax SC-01 @ 756.0 kHz; RC Filter**.

*Source: the linked MAME machine records in the [set-by-set metadata audit](../docs/MAME_METADATA_AUDIT.tsv).*


## Supported game

| Game | Arcade ROM ZIP | Speech chip ZIP | Generated ROM |
| --- | --- | --- | --- |
| Wizard of Wor (World) | `wow.zip` | `votrsc01.zip` (SC-01, not SC-01A) | `Wizard of Wor.rom` |

The builder verifies the seven program chips and the speech chip data, assembles the 33,280-byte ROM, and checks the complete SHA-256 against the owner-tested asset. No commercial game or speech ROMs are included.

## Original arcade artwork

<img src="../docs/assets/arcade/wizardofwor.webp" width="800" alt="Original Wizard of Wor Midway marquee">

*Owner-supplied original Midway marquee artwork; original rights remain with their holders. The Pocket uses a 521 x 165 grayscale conversion of this same image.* [Pocket marquee preview](../docs/assets/marquees/wizardofwor.png) · [Original sales flyer](https://flyers.arcade-museum.com/videogames/show/1308) · [Arcade record and imagery](https://gamesdb.launchbox-app.com/games/images/40173-wizard-of-wor)



## Arcade gameplay reference

<img src="../docs/assets/references/wizard_of_wor/wow-mame-reference.webp" width="260" alt="wow original arcade gameplay reference">

*Original arcade/MAME reference imagery, not a capture from the Pocket core.* [Artwork sources](../docs/assets/references/README.md)

<a name="guide-tips"></a>

## Playing tips

Watch the radar and keep track of the maze entrances. Use corners and long corridors to line up shots before creatures approach. Two-player cooperation is part of the original arcade design.

<a name="arcade-board"></a>

## Arcade hardware

| Component | Original hardware |
| --- | --- |
| Board family | Bally Astrocade |
| CPU | Zilog Z80 |
| Sound | Custom Astrocade audio and Votrax SC-01 speech |
| Display | Horizontal raster |
| Original game | Dave Nutting Associates / Midway |

Source: [MAME 0.289 Astrocade driver](https://github.com/mamedev/mame/blob/mame0289/src/mame/bally/astrocde.cpp).

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## Pocket controls

| Pocket | Action |
| --- | --- |
| D-pad | Move / aim |
| A | Fire |
| B | Button 2 |
| Select | Insert credit |
| Start | Player 1 Start |
| L | Player 2 Start |

The input matrix also maps the second controller's corresponding inputs; the owner has not independently qualified a full two-player or Dock test.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## Installation

1. Download [WizardOfWor_Pocket.zip](WizardOfWor_Pocket.zip). Extract Cores, Platforms and Assets to the root of the Pocket SD card.
2. Run [BAZSET Wizard of Wor ROM Builder](BAZSET_Wizard_of_Wor_ROM_Builder.exe) on Windows.
3. Choose your own MAME 0.289 `wow.zip` and `votrsc01.zip`, then choose the SD root. Click Verify & Build.
4. The verified output is `Assets/wizardofwor/common/Wizard of Wor.rom`. Launch Wizard of Wor from openFPGA.

Earlier private testers: the public platform folder is `wizardofwor`, not `wowprobe`. Use the builder to populate the new path. The core ID is unchanged; Gorf is unaffected.

<a name="guide-source"></a>

## Release and credits

The exact owner-tested P017 FPGA bitstream is published with its corresponding source and licenses. All reported timing checks passed (minimum slack +0.119 ns). See [build instructions](BUILD.md), [SHA-256 receipt](RELEASE_SHA256.json), and [NOTICE](NOTICE.txt).

Astrocade RTL: MikeJ / FPGA Arcade, Michael Coates (MacroFPGA), Reggs and contributors. T80: Daniel Wallner, Sorgelig, TobiFlex, MikeJ and contributors. SC-01 implementation uses the BSD-3-Clause behavioral reference by Olivier Galibert; see [SC01 license](SC01_DIGITAL_LICENSE.txt). BAZSET Pocket adaptation and Wizard of Wor controls.

<div align="center">

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) · [Discord](https://discord.gg/epjZXhukK) · [X](https://x.com/bazset_) · [Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/)

**Happy Gaming!**

</div>
