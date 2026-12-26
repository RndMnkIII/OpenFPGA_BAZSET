<a name="cabinet"></a>

<div align="center">

<a href="https://bazset.github.io/OpenFPGA_BAZSET/"><img src="../docs/assets/bazset-logo-transparent.png" width="68" alt="BAZSET" align="middle"></a> &nbsp; <strong><a href="https://bazset.github.io/OpenFPGA_BAZSET/">OpenFPGA COLLECTION</a></strong>

<a href="https://bazset.github.io/OpenFPGA_BAZSET/#mach_breakers"><img src="../docs/assets/arcade/mach_breakers/marquee-color.jpg" alt="Mach Breakers marquee" width="800"></a>

# Mach Breakers

**Namco • 1995 • ANALOGUE POCKET**

![PLATFORM](https://img.shields.io/badge/PLATFORM-openFPGA-555?style=for-the-badge) ![STATUS](https://img.shields.io/badge/STATUS-RELEASED-16a34a?style=for-the-badge) ![CORE](https://img.shields.io/badge/CORE-1.0.0-555?style=for-the-badge)

[![Download core](https://img.shields.io/badge/DOWNLOAD-CORE_ZIP-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mach_Breakers/MachBreakers_Pocket.zip) [![ROM Builder EXE](https://img.shields.io/badge/DOWNLOAD-Windows_ROM_Builder-238636?style=for-the-badge)](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mach_Breakers/BAZSET_MachBreakers_ROM_Builder.exe)

**Released · 1.0.0 (P001) · Horizontal**

[ROM Builder guide](../docs/ROM_BUILDER_GUIDE.md) · [MRA recipe](mra/README.md) · [Source](source/) · [All BAZSET cores](../)

[Controls](#play-controls) &nbsp; · &nbsp; [Setup](#pocket-setup) &nbsp; · &nbsp; [Playing tips](#play-tips) &nbsp; · &nbsp; [Hardware](#arcade-board) &nbsp; · &nbsp; [Gallery](#arcade-gallery)

</div>

---

## At a glance

[Trivia](#guide-history) · [Tips](#guide-tips) · [Hardware](#guide-board) · [Controls](#guide-buttons) · [Setup](#guide-install) · [Credits](#guide-source) · [Website](https://bazset.github.io/OpenFPGA_BAZSET/) · [Compatibility](../docs/COMPATIBILITY.md)

## 🕹️ Welcome to Mach Breakers!

Mach Breakers sends seven superhuman athletes to a five-day contest of impossible events, from Monster Drag and Ice Crusher to Deep Diver and Ground Spike. It needs only three buttons and quick hands.

| Pocket guide | Sports · Released |
| :--- | :--- |
| Original display | Horizontal |
| Players | 1-4 in the arcade; only player 1 is verified on Pocket |
| ROM input | `machbrkr.zip` + `namcoc75.zip` (World) |

[Compatibility dashboard](../docs/COMPATIBILITY.md) · [What’s new](../docs/WHATS_NEW.md) · [Report a core issue](https://github.com/bazset/OpenFPGA_BAZSET/issues/new?template=core_bug.yml)

<a name="arcade-gallery"></a>

<!-- BAZSET_MAME_SCREENSHOTS_START -->
## Game-by-game arcade screenshots

One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, revision and bootleg MRA variants remain separate. Additional custom-builder entries have one representative screenshot for the game. These are historical MAME images, **not BAZSET Pocket captures**. Each image links to the matching MAME machine record.

<table>
<tr><td align="center" width="33%"><a href="https://data.spludlow.co.uk/mame/machine/machbrkr"><img src="../docs/assets/references/mach_breakers/mame/machbrkr.png" alt="Mach Breakers (World) — original arcade gameplay screenshot" width="220"></a><br><b>Mach Breakers (World)</b><br><a href="https://data.spludlow.co.uk/mame/machine/machbrkr">MAME set: machbrkr</a></td></tr>
</table>

*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). Image attribution and exact set-name mapping are recorded in [SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*

<!-- BAZSET_MAME_SCREENSHOTS_END -->

<!-- BAZSET_MAME_METADATA_START -->
<a name="guide-board"></a>

## Verified original arcade game and hardware data

The following fields are taken from the matching MAME machine record. They describe the original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.

<table>
<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th><th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th><th>Audio devices</th><th>Original controls</th></tr></thead><tbody>
<tr><td><a href="https://data.spludlow.co.uk/mame/machine/machbrkr">machbrkr</a></td><td>Mach Breakers (World, MB2)</td><td>1995</td><td>Namco</td><td>4</td><td>288×224, rotate 0°, 59.66 Hz</td><td>Motorola MC68EC020 @ 24.19 MHz; Namco C75 (M37702) @ 16.13 MHz</td><td>Namco C352 @ 24.19 MHz</td><td>joy 8-way, 3 button(s)</td></tr>
</tbody></table>

*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). The exact set-by-set values and source URLs are recorded in [MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*

<!-- BAZSET_MAME_METADATA_END -->

<!-- BAZSET_POCKET_INPUT_START -->
## Analogue Pocket button mappings

This table is transcribed from the input.json inside the shipped [MachBreakers_Pocket.zip](MachBreakers_Pocket.zip). It documents the core's explicit Pocket button mappings; it does not infer D-pad or analog behavior.

| Pocket input | Controller 1 | Controller 2 |
|---|---|---|
| A | Button 1 | Button 1 |
| B | Button 2 | Button 2 |
| X | Button 3 | Button 3 |
| Start | Start 1P | Start 2P |
| Select | Coin | Coin |

*Packaged definition: Cores/bazset.MachBreakers/input.json. Original arcade controls are documented separately in the MAME reference table above.*

<!-- BAZSET_POCKET_INPUT_END -->

## 📸 Screenshots

<table>
<tr><td align="center" width="50%"><img src="../docs/assets/references/mach_breakers/title.webp" alt="Mach Breakers: Title screen" width="380"><br><b>Title screen</b></td><td align="center" width="50%"><img src="../docs/assets/references/mach_breakers/select.webp" alt="Mach Breakers: Character select" width="380"><br><b>Character select</b></td></tr>
<tr><td align="center" width="50%"><img src="../docs/assets/references/mach_breakers/select2.webp" alt="Mach Breakers: Seven athletes to choose from" width="380"><br><b>Seven athletes to choose from</b></td></tr>
</table>

*Captured from this core's video output in simulation, not photographed on a Pocket. Game imagery belongs to Bandai Namco Entertainment.*

<a name="guide-history"></a>

## 💡 Did you know?

- It is the sequel to Namco’s Numan Athletics from 1993.
- The title screen says 1994, but the game reached Japanese arcades in January 1995.
- The voice actors and production staff sang the character select music.

*References: [Arcade History](https://www.arcade-history.com/game/1426/mach-breakers-numan-athletics-2) · [Wikipedia](https://en.wikipedia.org/wiki/Mach_Breakers:_Numan_Athletics_2) · [StrategyWiki](https://strategywiki.org/wiki/Mach_Breakers:_Numan_Athletics_2)*

<a name="play-tips"></a>

<a name="guide-tips"></a>

## 🏆 Playing tips

Check the speed and power ratings on the character select screen. Each athlete has a different balance.

<a name="arcade-board"></a>

## 🛠️ Inside the arcade hardware

Namco's NB-2 board: a 68EC020 main CPU at 24.192 MHz, a C75 (M37702) microcontroller for sound and inputs, and the C352 sound chip. The video side draws tile layers, two rotating and zooming layers, and zoomed sprites.

<a name="play-controls"></a>

<a name="guide-buttons"></a>

## 🎮 Pocket controls

| Pocket | Game action |
|---|---|
| A | Button 1 |
| B | Button 2 |
| X | Button 3 |
| Select | Coin |
| Start | Player 1 start |

The game uses only the three buttons, not the D-pad. The core settings menu on the Pocket has **Service Mode** and **Restart Game**.

## Supported games and ROMs

| Game | Required local archives | Pocket output | Bytes |
|---|---|---|---:|
| Mach Breakers (World) | machbrkr.zip and namcoc75.zip | machbreakers.rom | 39337984 |

`namcoc75.zip` holds the C75 chip's internal ROM. MAME keeps it in a separate device archive, so put both files in the same folder. Other versions of the game are not supported in this release.

<a name="pocket-setup"></a>

<a name="guide-install"></a>

## 📥 Installation

1. Download the [ROM-free ZIP](https://github.com/bazset/OpenFPGA_BAZSET/raw/refs/heads/main/Mach_Breakers/MachBreakers_Pocket.zip) and extract it to the root of your Pocket SD card.
2. Put your own `machbrkr.zip` and `namcoc75.zip` in one folder.
3. Run `BAZSET_MachBreakers_ROM_Builder.exe`, choose that folder, then choose the SD card root.
4. Check that `machbreakers.rom` is in `Assets/machbreakers/common/`. The [MRA recipe](mra/README.md) is an alternative.
5. Open openFPGA > Arcade > Mach Breakers. The ROM is about 38 MB, so loading takes several seconds.

No game ROMs are included. The [illustrated ROM Builder tutorial](../docs/ROM_BUILDER_GUIDE.md) shows each step.

## Testing and known limits

The owner confirmed that this exact bitstream works on Analogue Pocket. Timing passes at all four corners with +0.200 ns worst setup slack. The memory timing assumes board delays, because Analogue does not publish them. See the [verification notes](verification/README.md).

- High scores and settings are not saved when you quit.
- Dock and player 2 are not verified. Players 3 and 4 are not connected.
- There is no pause, save state or DIP menu.

<a name="guide-source"></a>

## Credits and references

- NB-2 arcade core for MiSTer: [Kyle Lester](https://github.com/kyledlester/Namco_NB2_MiSTer), GPL-3.0-or-later. This port is based on commit `9318c65`.
- [TG68K.C](https://github.com/TobiFlex/TG68K.C) 68020 core: Tobias Gubener and contributors, LGPL-3.0-or-later.
- Pocket port, BAZFRAME framework and Windows ROM Builder: BAZSET.
- Hardware behaviour follows [MAME](https://github.com/mamedev/mame) research.

Mach Breakers and its artwork belong to Bandai Namco Entertainment and their respective owners. This project is not affiliated with or endorsed by them.

[Build instructions](BUILD.md) · [Notices](NOTICE.txt) · [Release receipt](RELEASE_RECEIPT.json) · [Compatibility](../docs/COMPATIBILITY.md)

<div align="center">

## Follow BAZSET

<a href="https://discord.gg/epjZXhukK"><img src="../docs/assets/slop-goblin.svg" alt="Join Slop Goblins on Discord" width="54"></a>

Follow my arcade builds on [Patreon](https://www.patreon.com/c/bazset) for Quips and previews, catch new releases on [X](https://x.com/bazset_), or join me in [Slop Goblins](https://discord.gg/epjZXhukK) to talk arcade hardware.

[Explore the arcade](https://bazset.github.io/OpenFPGA_BAZSET/) · [All cores](../) · [Back to the top](#cabinet)

**Happy Gaming!**

</div>
