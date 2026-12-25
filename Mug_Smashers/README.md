<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#mug_smashers"><img src="../docs/assets/readme/mugsmash.jpg" alt="Mug Smashers arcade marquee" width="800"></a>

# Mug Smashers

**Electronic Devices • 1990 • ANALOGUE POCKET**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-238636?style=for-the-badge)

[![DOWNLOAD](https://img.shields.io/badge/DOWNLOAD-Pocket%20ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mug_Smashers/MugSmashers_Pocket.zip)
![VERSION](https://img.shields.io/badge/CORE-1.0.0%20(P012)-238636?style=for-the-badge)

[ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md) | [All BAZSET Cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>


**ROM generation:** [MRA recipes and compatibility notes](mra/README.md) (the existing ROM Builder remains available where applicable).

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## Game information

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/#mug_smashers) · [Compatibility](../docs/COMPATIBILITY.md)

**Released · 1.0.0 (P012) · Horizontal**

Owner-tested; multiplayer not independently verified.

**One-credit challenge**

Try to keep every enemy on the same side of the screen. How long can you hold that position before you need to jump or turn?

## 🕹️ Welcome to Mug Smashers!

A bold, colourful early-1990s street brawler from Italy. Take on gangs of enemies, grab weapons and battle through the streets in classic side-scrolling arcade style.

| Pocket guide | Scrolling beat-em-up · 1.0.0 (P012) |
| :--- | :--- |
| Original display | Horizontal |
| Multiplayer | Owner-tested. Multiplayer not independently verified |
| ROM input | `mugsmash.zip` |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/mugsmash"><img src="../docs/assets/references/mug_smashers/mame/mugsmash.png" alt="Mug Smashers — original arcade gameplay screenshot" width="220"></a><br><b>Mug Smashers</b><br><a href="https://data.spludlow.co.uk/mame/machine/mugsmash">MAME set: mugsmash</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/mugsmash">mugsmash</a></td><td>Mug Smashers</td><td>1990?</td><td>Electronic Devices Italy / 3D Games England</td><td>2</td><td>320×240, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>YM2151 OPM @ 3.58 MHz; OKI MSM6295 ADPCM @ 1.12 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [MugSmashers_Pocket.zip](MugSmashers_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 |
|---|---|
| B | Punch |
| A | Jump |
| X | Kick |
| Start | Start |
| Select | Coin |

*Packaged definition: Cores/bazset.MugSmashers/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Original arcade artwork & screenshots

<details>
<summary>View the original arcade artwork</summary>

<p align="center">
<img src="../docs/assets/mug-smashers-title.webp" alt="Mug Smashers original arcade title screen" width="520">
</p>

</details>

<table>
<tr><td align="center" width="50%"><img src="../docs/assets/references/mug_smashers/original-arcade-marquee-75b4486a.webp" alt="Original arcade marquee" width="320"><br><b>Original arcade marquee</b></td><td align="center" width="50%"><img src="../docs/assets/references/mug_smashers/original-arcade-title-screen-bd0c1c60.webp" alt="Original arcade title screen" width="320"><br><b>Original arcade title screen</b></td></tr>
</table>

*Images are original arcade references from the [LaunchBox Games Database](https://gamesdb.launchbox-app.com/games/details/37755), not BAZSET Pocket captures. Game imagery belongs to its respective rights holders.*

[Explore more arcade imagery](https://gamesdb.launchbox-app.com/games/details/37755) · [Additional arcade reference](https://www.mobygames.com/game/77261/mug-smashers/screenshots/arcade/830689/)

<a name="guide-history"></a>

## 💡 Did you know?

- Arcade History credits Electronic Devices in Milan and the English studio 3-D Games.
- The original cabinet accommodates two players.
- The original hardware pairs a Motorola 68000 with a Z80 audio processor.
- Pickup weapons include blades and tools, adding variety to the brawling.

*Historical references: [Arcade history](https://www.arcade-history.com/game/1701/mug-smashers) · [Additional reference](https://www.mobygames.com/game/77261/mug-smashers/screenshots/arcade/830689/).*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Watch for dropped weapons and use movement to keep enemies from surrounding you.

<a name="arcade-board"></a>

<a name="guide-board"></a>

## 🛠️ Inside the arcade hardware

Motorola 68000; Zilog Z80; Yamaha YM2151 and OKI6295.

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

Original arcade: eight-way joystick, three buttons. Pocket mapping:

| Pocket input | Action |
| --- | --- |
| D-pad | Move |
| B | Punch |
| A | Jump |
| X | Kick |
| Start | Start |
| Select | Coin |

![Mug Smashers illustrated controls](../docs/assets/controls-mug_smashers.svg)

## Release 1.0.0 (P012)

The original P011 framework readiness repair was retained. P012 corrects the OKI sound effect level by +12.04 dB relative to the previous mixer, preserves FM music gain, and saturates mixed audio instead of wrapping. The owner tested P012 on original Pocket hardware and reported the result was perfect. All 144 reported timing checks were nonnegative (minimum +0.107 ns). The public archive uses the exact hardware-tested bitstream, with Library-compatible metadata. Dock, multiplayer and original PCB analog audio parity have not been independently qualified.

| | Details |
| --- | --- |
| Original publisher | Electronic Devices |
| Original arcade era | 1990 |
| Genre | Scrolling beat-em-up |
| Target platform | Analogue Pocket |
| Display | Horizontal |
| Status | Released, owner hardware tested |
| FPGA revision | P012 |

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## ROM Builder and installation

1. Download and extract the Pocket ZIP directly to the root of the SD card.
2. Run BAZSET_MugSmashers_Pocket_ROM_Builder.exe on Windows.
3. Select your own compatible mugsmash.zip and the SD card root.
4. The builder checks the input chip CRCs and final SHA-256, creating Assets/mugsmash/common/mugsmash.rom (6,062,080 bytes).
5. Launch Mug Smashers from openFPGA.

No original game ROMs are included. [Illustrated guide](../docs/ROM_BUILDER_GUIDE.md) | [ROM Builder source](tools/rom_builder/) | [Beginner instructions](START_HERE.txt).

<a name="guide-source"></a>

## Developer information

[Build instructions](BUILD.md) | [Exact corresponding FPGA sources](source/) | [Source hashes](P012_SOURCE_SHA256.json) | [Release verification](RELEASE_VERIFICATION.json) | [License and notices](NOTICE.txt).

The source hierarchy is self-contained for Quartus Prime 17.0.2 Lite with Cyclone V support; it requires no game ROM to compile. The original framework headers and upstream licenses are retained.

## Credits and references

Original arcade title: Electronic Devices. [Museum of the Game — Mug Smashers](https://www.arcade-museum.com/Videogame/mug-smashers) provides historical reference information. FPGA implementation by BAZSET, with FX68K, JT51/JT6295, TV80 and Analogue Pocket Framework contributions; see the included upstream licenses and notices. Game names and historical references belong to their respective rights holders.

<div align="center">

## Follow BAZSET

[Watch BAZSET Sundays on Patreon](https://www.patreon.com/collection/2550315?view=expanded) · My FPGA video roundup

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[![Patreon](https://img.shields.io/badge/CHAT%20%26%20QUIPS-Patreon-181818?style=for-the-badge&logo=patreon&logoColor=white)](https://www.patreon.com/c/bazset) [![Discord](https://img.shields.io/badge/JOIN-Slop_Goblins-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/epjZXhukK) [![X](https://img.shields.io/badge/FOLLOW-%40bazset__-181818?style=for-the-badge&logo=x&logoColor=white)](https://x.com/bazset_)

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
