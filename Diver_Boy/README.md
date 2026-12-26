<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#diver_boy"><img src="../docs/assets/arcade/diver_boy/marquee-color.jpg" alt="Diver Boy marquee" width="800"></a>

# Diver Boy

**Gamart • 1992 • ANALOGUE POCKET**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![CORE](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Diver_Boy/DiverBoy_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Diver_Boy/BAZSET_DiverBoy_ROM_Builder.exe)

**Released · 1.0.0 (P001) · Horizontal**

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipe](mra/README.md) · [Source](source/) · [All BAZSET cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## 🕹️ Welcome to Diver Boy!

Diver Boy is an underwater platform game from Spain. You leap off the surface, swim between rock ledges and clear each screen of pearls while fish and other sea life close in.

| Pocket guide | Platform action · Released |
| :--- | :--- |
| Original display | Horizontal |
| Players | 1-2; only player 1 is verified on Pocket |
| ROM input | `diverboy.zip` |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/diverboy"><img src="../docs/assets/references/diver_boy/mame/diverboy.png" alt="Diver Boy — original arcade gameplay screenshot" width="220"></a><br><b>Diver Boy</b><br><a href="https://data.spludlow.co.uk/mame/machine/diverboy">MAME set: diverboy</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/diverboy">diverboy</a></td><td>Diver Boy</td><td>1992</td><td>Gamart (Electronic Devices Italy license)</td><td>2</td><td>318×240, rotate 0°, 60.00 Hz</td><td>Motorola MC68000 @ 12.00 MHz; Zilog Z80 @ 4.00 MHz</td><td>OKI MSM6295 ADPCM @ 1.32 MHz</td><td>joy 8-way, 2 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [DiverBoy_Pocket.zip](DiverBoy_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Dive / Fire | Dive / Fire |
| B | Continue (Alt) | Continue (Alt) |
| Start | Start 1P | Start 2P |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.DiverBoy/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Screenshots

<table>
<tr><td align="center" width="50%"><img src="../docs/assets/references/diver_boy/title.webp" alt="Diver Boy: Title screen" width="380"><br><b>Title screen</b></td><td align="center" width="50%"><img src="../docs/assets/references/diver_boy/level2.webp" alt="Diver Boy: The first stage" width="380"><br><b>The first stage</b></td></tr>
<tr><td align="center" width="50%"><img src="../docs/assets/references/diver_boy/map.webp" alt="Diver Boy: The island map" width="380"><br><b>The island map</b></td><td align="center" width="50%"><img src="../docs/assets/references/diver_boy/level.webp" alt="Diver Boy: Pearls and rock ledges" width="380"><br><b>Pearls and rock ledges</b></td></tr>
</table>

*Captured from this core's video output in simulation, not photographed on a Pocket. Diver Boy and its artwork belong to their respective owners.*

<a name="guide-history"></a>

## 💡 Did you know?

- Gamart was a freelance group based near Barcelona, Spain.
- The group left a hidden message in the game with its postal address, phone number and fax number.
- Electronic Devices published the game in Italy.

*References: [The Cutting Room Floor](https://tcrf.net/Diver_Boy) · [Museum of the Game](https://arcade-museum.com/Videogame/diverboy)*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Finding it hard? Open the core settings menu, set Difficulty to Easy and Lives to 3, then choose Restart Game.

<a name="arcade-board"></a>

## 🛠️ Inside the arcade hardware

The board uses a 68000 main CPU, a Z80 for sound and an OKI MSM6295 sample chip. Everything on screen is drawn with sprites, including the backgrounds.

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

| Pocket | Game action |
|---|---|
| D-pad | Move |
| A | Dive / Fire |
| B | Continue (Alt) |
| Select | Coin |
| Start | Player 1 start |

The core settings menu on the Pocket has **Lives**, **Difficulty**, **Coinage**, **Free Play** and **Restart Game**. Changed settings take effect after Restart Game.

## Supported games and ROMs

| Game | Required local archives | Pocket output | Bytes |
|---|---|---|---:|
| Diver Boy | diverboy.zip | diverboy.rom | 2523136 |

The archive needs all 11 chips from the MAME `diverboy` set. The builder checks each chip's CRC.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 Installation

1. Download the [ROM-free ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Diver_Boy/DiverBoy_Pocket.zip) and extract it to the root of your Pocket SD card.
2. Find your own `diverboy.zip`.
3. Run `BAZSET_DiverBoy_ROM_Builder.exe`, choose that ZIP, then choose the SD card root.
4. Check that `diverboy.rom` is in `Assets/diverboy/common/`. The [MRA recipe](mra/README.md) is an alternative.
5. Open openFPGA > Arcade > Diver Boy.

No game ROMs are included. The [illustrated ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md) shows each step.

## Testing and known limits

The owner confirmed that this exact bitstream works on Analogue Pocket. Timing passes at all four corners with +0.863 ns worst setup slack. The memory timing assumes board delays, because Analogue does not publish them. See the [verification notes](verification/README.md).

- High scores are not saved when you quit.
- Dock and player 2 are not verified.
- There is no pause or save state.
- One garbled frame (1/60 second) can appear when the island map changes to a stage. It was seen in simulation.

<a name="guide-source"></a>

## Credits and references

- Diver Boy arcade core, Pocket port, BAZFRAME framework and Windows ROM Builder: BAZSET.
- [fx68k](https://github.com/ijor/fx68k) 68000 core: Jorge Cwik, GPL-3.0.
- [TV80](https://github.com/hutch31/tv80) Z80 core: Guy Hutchison, MIT-style licence.
- Hardware behaviour follows [MAME](https://github.com/mamedev/mame) research.

Diver Boy and its artwork belong to their respective owners. This project is not affiliated with or endorsed by them.

[Build instructions](BUILD.md) · [Notices](NOTICE.txt) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

<div align="center">

## Follow BAZSET

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
