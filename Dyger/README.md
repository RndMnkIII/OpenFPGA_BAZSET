<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET"></a> **[OpenFPGA COLLECTION](https://bazset.github.io/OpenFPGA_BAZSET/)**

<img src="../docs/assets/readme/dyger.jpg" width="800" alt="Dyger arcade marquee">

# Dyger

**PHILKO · 1989 · ANALOGUE POCKET**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-238636?style=for-the-badge) ![CORE](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](Dyger_Pocket.zip) [![ROM Builder](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](BAZSET_Dyger_ROM_Builder.exe)

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) ? [MRA notes](mra/README.md) ? [Source lineage](../Turtle_Ship/source/) ? [All BAZSET cores](../)

</div>

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Welcome to Dyger!

This BAZSET core brings Philko's 1989 vertical shooter to the Analogue Pocket. The MAME record lists a one-player machine; the shipped input.json declares no custom button mappings, so no Pocket button actions are guessed.

## Game information

Philko’s 1989 vertical scrolling shooter, running as a standalone Pocket core with the owner-tested ROT270 display orientation. Core ID bazset.Dyger; Turtle Ship remains separate.

**Released · 1.0.0 · Vertical (270°).** Owner-tested for boot and gameplay; full-board, Dock and multiplayer qualification are not established.

## Supported game

| Arcade game | Required archive | Parent PROM archive | Output |
| --- | --- | --- | --- |
| Dyger | dyger.zip | turtship.zip when shared substitute PROMs are needed | dyger.rom |

## Original arcade gameplay reference

<img src="../docs/assets/references/dyger/dyger-mame-reference.webp" alt="Dyger original arcade gameplay screenshot from the MAME reference archive" width="420">

*Historical arcade screenshot, not a BAZSET Pocket capture. Source: [Spludlow Data Web — MAME machine entry for Dyger](https://data.spludlow.co.uk/mame/machine/dyger).*

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/dyger"><img src="../docs/assets/references/dyger/mame/dyger.png" alt="Dyger — original arcade gameplay screenshot" width="220"></a><br><b>Dyger</b><br><a href="https://data.spludlow.co.uk/mame/machine/dyger">MAME set: dyger</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/dyger">dyger</a></td><td>Dyger (Korea set 1)</td><td>1989</td><td>Philko</td><td>1</td><td>384×224, rotate 270°, 61.04 Hz</td><td>Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2203 OPN @ 4.00 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

The shipped input.json declares no custom button mappings for this core. No Pocket button actions are inferred here.

*Packaged definition: Cores/bazset.Dyger/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

<a name="guide-history"></a>

## Did you know?

- MAME lists the machine as **Dyger (Korea set 1)** (1989), manufacturer field **Philko**.
- The original MAME record lists **1** player(s), with display **384×224, rotate 270°, 61.04 Hz** and controls **joy 8-way, 3 button(s)**.
- The recorded hardware includes CPU **Zilog Z80 @ 8.00 MHz; Zilog Z80 @ 4.00 MHz** and audio **YM2203 OPN @ 4.00 MHz**.

*Source: the linked MAME machine records in the [set-by-set metadata audit](../docs/MAME_METADATA_AUDIT.tsv).*


<a name="guide-tips"></a>

## Playing tips

Watch incoming enemy formations while moving up the scrolling stage; keep room to move around incoming shots.

<a name="guide-buttons"></a>

## Hardware and Pocket controls

The standalone core reuses the exact tested Turtle Ship FPGA bitstream with a separate platform and ROT270 video configuration. The Dyger input definition does not declare explicit button mappings. The native mapping is inherited from Turtle Ship, but Dyger-specific button functions have not been individually verified; do not treat the donor game's controls as independently qualified for Dyger.

See the [shared Turtle Ship hardware guide](../Turtle_Ship/README.md) for the donor-core lineage.



<a name="guide-install"></a>

## Pocket setup and installation

1. Extract the ROM-free ZIP at the Pocket SD root. Run the [Windows ROM Builder](BAZSET_Dyger_ROM_Builder.exe) with your own dyger.zip and turtship.zip; the Turtle Ship parent supplies substitute PROMs when needed. A complete standalone or merged archive containing all required chips is also accepted. Select the SD root; output is `Assets/dyger/common/dyger.rom` (967,200 bytes). Chip CRC, size, SHA-256 and conflict-safe saving are verified. No game ROMs included.

## Known issues and qualification

The original Dyger PROMs are undumped; substitutes from the related Turtle Ship board are used. Full game, DIP and multiplayer parity are not established. The owner-tested boot/gameplay result does not establish Dock support or complete original-board parity.

<a name="guide-source"></a>

## Credits and source

The tested FPGA bitstream is unchanged from the [Turtle Ship release](../Turtle_Ship/); [source](../Turtle_Ship/source/), shared licenses and notices apply. Original artwork: [LaunchBox archive](https://gamesdb.launchbox-app.com/games/images/29059-dyger).

## Follow BAZSET

[Patreon](https://www.patreon.com/c/bazset) ? [X](https://x.com/bazset_) ? [Arcade collection](https://bazset.github.io/OpenFPGA_BAZSET/)

**Happy Gaming!**


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

- [Slop Goblins Discord](https://discord.gg/epjZXhukK) ? community chat.
