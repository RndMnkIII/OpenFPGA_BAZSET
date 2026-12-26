<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#gorf"><img src="../docs/assets/readme/gorf.jpg" alt="Gorf arcade marquee" width="800"></a>

# Gorf

**DAVE NUTTING ASSOCIATES / MIDWAY • 1981 • ANALOGUE POCKET**

![CORE](https://img.shields.io/badge/CORE-1.1.0-16a34a?style=for-the-badge) ![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge)

[![Download](https://img.shields.io/badge/DOWNLOAD-Gorf_Pocket.zip-395f9f?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Gorf/Gorf_Pocket.zip)

[Windows ROM Builder](BAZSET_Gorf_ROM_Builder.exe) · [ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md) | [Build from source](BUILD.md)

[Patreon](https://www.patreon.com/c/bazset) • [X / Twitter](https://x.com/bazset_) • [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#gorf) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.1.0 (B02) · Vertical**

Owner-tested with speech; multiplayer not independently verified.

**One-credit challenge**

Keep a tally of where you lose your first ship across three credits. Which mission forces you to change tactics?

## 🕹️ Welcome to Gorf!

Five distinct space battles, a taunting synthesised voice and a distinctive arcade control make Gorf one of Midway's memorable early multi-stage shooters.

BAZSET Gorf 1.1.0 (B02) is now released for Analogue Pocket, based on the owner-tested P016 build with synthesized speech restored.

> **Speech is working in B02!** BAZSET uses an independently implemented SC-01 synthesizer with BSD-licensed mathematical reference material from MAME, not the separately requested third-party VHDL. The original [approval request](https://github.com/shufps/votrax-sc01a-vhdl/issues/4) is historical only. The arcade logic author confirmed GPL permission in [Astrocade issue #32](https://github.com/MiSTer-devel/Arcade-Astrocade_MiSTer/issues/32).

### Arcade history

- The original arcade features five different missions.
- Its unusual pistol-grip joystick incorporated a fire trigger.
- The Votrax SC-01 provided synthesized speech.
- The arcade hardware belongs to the Bally Midway Astrocade family.

Historical arcade references and cabinet imagery: [Museum of the Game](https://www.arcade-museum.com/Videogame/gorf) · [Arcade History](https://www.arcade-history.com/?id=991&n=gorf-model-873&page=detail) · [ArcadeRTFM](https://arcadertfm.com/m/gorf). These are references, not Pocket captures.

| Pocket guide | Space shooter · 1.1.0 (B02) |
| :--- | :--- |
| Original display | Vertical |
| Multiplayer | Owner-tested with speech. Multiplayer not independently verified |
| ROM input | `gorf.zip` (World, 8 chips) and `votrsc01.zip` (`sc01.bin`) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/gorf"><img src="../docs/assets/references/gorf/mame/gorf.png" alt="Gorf — original arcade gameplay screenshot" width="220"></a><br><b>Gorf</b><br><a href="https://data.spludlow.co.uk/mame/machine/gorf">MAME set: gorf</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/gorf">gorf</a></td><td>Gorf</td><td>1981</td><td>Dave Nutting Associates / Midway</td><td>2</td><td>352×240, rotate 270°, 60.05 Hz</td><td>Zilog Z80 @ 1.79 MHz</td><td>Astrocade Custom I/O @ 1.79 MHz; Votrax SC-01 @ 756.0 kHz</td><td>joy 8-way, 1 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [Gorf_Pocket.zip](Gorf_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Fire | Fire |
| B | Fire (alternate) | Fire (alternate) |
| Start | Start | Start |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.Gorf/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Original arcade artwork & screenshots

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/references/gorf/gorf-original-north-american-promotional-flyer-de6196c9.webp" alt="Gorf — Original North American promotional flyer" width="390">
</p>

</details>

<table>
<tr><td align="center" width="50%"><img src="../docs/assets/references/gorf/gorf-original-north-american-promotional-flyer-de6196c9.webp" alt="Original North American promotional flyer" width="320"><br><b>Original North American promotional flyer</b></td><td align="center" width="50%"><img src="../docs/assets/references/gorf/original-arcade-gameplay-mission-sequence-4e9eb673.webp" alt="Original arcade gameplay, mission sequence" width="320"><br><b>Original arcade gameplay, mission sequence</b></td></tr>
<tr><td align="center" width="50%"><img src="../docs/assets/references/gorf/another-arcade-mission-6978e66b.webp" alt="Another arcade mission" width="320"><br><b>Another arcade mission</b></td><td align="center" width="50%"><img src="../docs/assets/references/gorf/original-arcade-circuit-board-442ef720.webp" alt="Original arcade circuit board" width="320"><br><b>Original arcade circuit board</b></td></tr>
</table>

*Images are original arcade references from the [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/images/29811-gorf), not BAZSET Pocket captures. Game imagery belongs to its respective rights holders.*

[Explore more arcade imagery](https://gamesdb.launchbox-app.com/games/images/29811-gorf) · [Additional arcade reference](https://www.worldradiohistory.com/Archive-All-Music/Cash-Box/80s/1981/CB-1981-04-18.pdf#page=57)

<a name="guide-history"></a>

## 💡 Did you know?

- The original cabinet challenges players across five missions.
- The Votrax SC-01 speech chip gives the opponent its distinctive voice.
- The original controller is a pistol-grip joystick with a firing trigger.
- It belongs to Midway’s Astrocade hardware family.

*Historical references: [Arcade history](https://www.arcade-museum.com/Videogame/gorf) · [Additional reference](https://www.worldradiohistory.com/Archive-All-Music/Cash-Box/80s/1981/CB-1981-04-18.pdf#page=57).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Treat each mission as a different challenge; learn the attack patterns before going for a long scoring run.

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

Zilog Z80; Astrocade sound with Votrax SC-01; vertical display.

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

Original arcade: joystick and trigger. Pocket controls: D-pad moves, A or B fires, Select inserts a coin, Start starts the game. External controller and multiplayer behavior have not been independently verified.

## 📋 Game information

| | Details |
| --- | --- |
| Original developer / publisher | Dave Nutting Associates / Midway |
| Original arcade era | 1981 |
| Genre | Space shooter |
| Original hardware | Bally Midway Astrocade family |
| CPU | Zilog Z80 |
| Sound | Astrocade custom sound and Votrax SC-01 |
| Original display | Vertical |
| Platform target | Analogue Pocket |
| Release | 1.1.0 (B02/P016), December 11, 2026 |
| Status | Released; owner-confirmed on Pocket; speech restored and owner-tested |

## ⚙️ Progress and source

- [Corresponding B02 FPGA source](source/P016_SC01_TIMING/) ([B01 archive](source/P014_IRQ_AND_CDC/)) and [build instructions](BUILD.md).
- [Verification source and testbenches](verification/) — generic external-data loading, host command interface, video/audio/input and package validation.
- [Development qualification record](DEVELOPMENT.md).
- [P004 asset-builder prototype and source review](P004_QUALIFICATION.md).
- [P005 upstream provenance and remaining permissions](P005_PROVENANCE.md).
- [P006 synthetic platform robustness verification](P006_QUALIFICATION.md).
- [P007 minimum configuration and generic memory qualification](P007_MINIMUM_CONFIGURATION.md).
- [P008 actual host-command stress qualification](P008_HOST_COMMAND_STRESS.md).
- [Essential hardware provenance and historical pause checkpoint](P008_ESSENTIAL_PROVENANCE_FOLLOWUP.md).
- [P009 arcade logic integration resumed](P009_ARCADE_LOGIC_RESUMED.md).
- [BAZSET branding staging](branding_preview_NOT_INSTALLABLE/) — not an SD installation package.

The public release retains the exact FPGA bitstream confirmed on Pocket. See [release checksums](RELEASE_SHA256.json) and [build instructions](BUILD.md). Independent speech RTL is included; no game ROM, Votrax chip ROM, or phoneme data is distributed.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 Installation

1. [Download Gorf_Pocket.zip](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Gorf/Gorf_Pocket.zip) and extract it.
2. Copy Cores and Platforms to your Pocket SD root.
3. Run the included Windows GUI (ROM Builder/BAZSET_Gorf_ROM_Builder.exe). Select your own World gorf.zip and votrsc01.zip (containing sc01.bin), then select the SD root and build gorf.rom. The included Python 3/Tkinter GUI remains available as a fallback.
4. Save the result at Assets/gorf/common/gorf.rom on your SD card (create the folders if necessary).
5. Launch Gorf in openFPGA.

The native B02 Windows builder reproduces both existing Python reference outputs byte-for-byte; World is owner-tested, Program 1 is builder-verified only. The B02 builder produces a 33,280-byte asset. **B01 assets are incompatible and must be rebuilt.** No original ROMs are included. CLI: `python "ROM Builder/gorf_b02_builder.py" gorf.zip votrsc01.zip gorf.rom`. Optional `--revision program1` is builder-verified; World is the hardware-tested revision.

[Beginner ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md) | [Report a bug](https://github.com/bazset/OpenFPGA_BAZSET/issues)

---

<a name="guide-source"></a>

## Credits and upstream references

- **Original arcade:** Jamie Fenton and Dave Nutting Associates; Midway Manufacturing.
- **MiSTer arcade hardware reference:** [Arcade-Astrocade_MiSTer](https://github.com/MiSTer-devel/Arcade-Astrocade_MiSTer), Mike Coates, based on the work of MikeJ and fellow contributors. Reggs contributed speech support. Additional CPU and hardware contributors are credited in the upstream source headers.
- **SC-01 speech implementation:** BAZSET independent RTL; BSD-3-Clause mathematical reference from [MAME Votrax](https://github.com/mamedev/mame/blob/master/src/devices/sound/votrax.cpp), Olivier Galibert and contributors. The separately requested shufps VHDL is not included.
- **Hardware documentation:** [MAME](https://github.com/mamedev/mame) and [MAME's asset policy](https://docs.mamedev.org/whatis.html).
- **Platform framework reference:** [Analogue openFPGA developer documentation](https://www.analogue.co/developer/docs/openfpga/overview).
- **Platform adaptation, original verification fixtures and branding:** BAZSET.

Upstream licences and notices apply to their respective source files. The corresponding arcade RTL, CPU and Pocket framework source are included with original headers; [notices](NOTICE.txt) and [GPL license text](COPYING) accompany the release. No original game ROMs, speech chip ROMs or phoneme data are included. The references above do not grant rights to redistribute ROM data. Game names and historical references belong to their respective rights holders.

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
